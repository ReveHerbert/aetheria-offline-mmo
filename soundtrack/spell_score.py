r"""Stillwater spell library. Render from scratch, no imported samples.

    python soundtrack/spell_score.py

Each part has a physical attack, a pitched body and a short local reflection.
The staff notes are in just intonation around the open strings D/A or E/B.
"""
from pathlib import Path
import io, math
import numpy as np
from scipy import signal
from scipy.ndimage import uniform_filter1d
import soundfile as sf

OUT = Path(__file__).resolve().parents[1] / "native/art/spell_audio"
SR = 48000
TAU = math.tau
W = (1, 1.125, 1.25, 1.5, 5/3, 2, 2.25, 2.5, 3, 10/3, 4)
# a short, dry basic, a distinctive control, a weighty strike, a sustained
# ward or chain and an ultimate whose tail clears before the next volley.
CUES = [
    "Briar / Entangle / Thornfall / Wildwood / Old Growth",
    "Ice Needle / Permafrost / Icebreaker / Rime Shell / White Night",
    "Spark / Thunderclap / Skyfall / Forked Sky / Tempest",
    "Starbolt / Frostbind / Falling Star / Chain Lightning / Dragonsong",
    "Undertow / Stillwater / Breaker / Tideglass / Great Flood",
    "Blue Ember / Flashpoint / Combustion / Cinderwake / Blue Sun",
    "Dawn Ray / Silver Current / Lifebloom / Sanctuary / Second Dawn",
    "Briar Light / Green Thread / Living Grove / Bark Mantle / Evergreen",
    "Sun Lance / Absolution / High Bell / Golden Vault / Ascension",
    "Silk Needle / Veil Stitch / Rolling Mist / Silk Veil / Cloudbreak",
    "Sunseed / First Bud / Meadow / Rosewall / Full Bloom",
    "Pearl Bolt / Rising Tide / Seafoam / Breakwater / Spring Tide",
    "Rime Fang / Icebound Gale / Splinterstorm / Cradle of Rime / Wings of Winter",
    "Seedshot / Awaken Willow / Briar Harvest / Watchful Oak / Ancient Grove",
    "Star Lance / Gravity Well / Cometfall / Astral Conjunction / Supernova",
]
# pitches, number of flurries, onsets and timings are individual to each cast
SCORES = [
    (196,["03","0321","5300","0153","0357863"]),
    (294,["83","2358","8632","0365","3568953"]),
    (110,["60","003","830","3650","030630"]),
    (220,["53","3568","7530","0365","0356530"]),
    (196,["30","103","530","0353","10356530"]),
    (147,["30","035","530","3153","035850"]),
    (294,["03","035","0235","3035","023568"]),
    (220,["02","1235","0352","3135","013568"]),
    (196,["35","053","3053","0315","0357858"]),
    (247,["13","3135","50135","1305","135835"]),
    (294,["30","035","30253","0356","0325685"]),
    (220,["35","153","0353","3035","13053685"]),
    (147,["53","3561","8631","0356","0358650"]),
    (110,["30","025","5303","0352","0353063"]),
    (196,["85","830","8630","035","835850"]),
]
DUR = (.395, .98, 1.20, 1.32, 2.18)


def norm(x):
    return x / max(float(np.sqrt(np.mean(x*x))), 1e-10)


def section(x, lo, hi, order=2):
    return signal.sosfilt(signal.butter(order, (lo, hi), btype="bandpass", fs=SR, output="sos"), x, axis=0)


class Caster:
    def __init__(self, fam, slot):
        self.f = fam
        self.s = slot
        self.r = np.random.default_rng(945107 + 997*fam + 31*slot)
        self.root, patterns = SCORES[fam]
        self.phrase = [self.root*W[int(i)] for i in patterns[slot-1]]
        self.heal = 6 <= fam <= 11
        self.ult = slot == 5
        self.fast = slot == 1
        self.d = DUR[slot-1]*(1.11 if self.heal else 1.)*self.r.uniform(.946,1.065)
        self.out = np.zeros((int(self.d*SR),2))
        self.impact = self.d*[.147,.204,.236,.127,.234][slot-1]
        self.density = [4,10,14,12,25][slot-1]
        self.width = .39 if self.fast else .81 if self.ult else .61

    def add(self, time, x, gain, pan=0., attack=.002, tail=.07, shape=3.8):
        i=int(max(0,time)*SR)
        n=min(len(x), len(self.out)-i)
        if n<12: return
        t=np.arange(n)/SR
        env=np.sin(np.minimum(1,t/attack)*math.pi*.5)**2
        env*=np.exp(-shape*t/(n/SR))
        env*=np.minimum(1, (n-1-np.arange(n))/(min(tail, n/SR*.30)*SR))**1.55
        y=x[:n]*(gain*env)
        pan=np.clip(np.asarray(pan)*self.width,-.95,.95)
        self.out[i:i+n,0]+=y*np.sqrt(1.-pan)
        self.out[i:i+n,1]+=y*np.sqrt(1.+pan)

    def air(self,time,span,gain,lo,hi,pan=0.,atk=.008,rate=0.,fall=2.9):
        n=int(span*SR)
        t=np.arange(n)/SR
        x=norm(section(self.r.standard_normal(n),lo,hi))
        if rate:
            x*=.71+.28*np.cos(TAU*rate*t+1.6*np.sin(t*21))+.11*np.sin(t*rate*15.25)
        self.add(time,x,gain,pan,atk,shape=fall)

    def slide(self,time,span,gain,start,stop,pan=0.,atk=.003,dec=3.5,curve=6.,fm=0.):
        t=np.arange(int(span*SR))/SR
        phase=TAU*(stop*t+(start-stop)*span/curve*(-np.expm1(-curve*t/span)))
        mod=fm*np.sin(phase*1.519)*np.exp(-6.*t/span)
        x=np.sin(phase+mod)+.22*np.sin(phase*2.013+mod)*np.exp(-t*8.)
        self.add(time,x,gain,pan,atk,shape=dec)

    def note(self,time,hz,span,volume,mode="bell",pan=0.,rise=.004):
        # Damped resonators for temple bells, bowed bronze, driftwood,
        # struck quartz, breathy reed tones and plucked gut strings.
        osc={
          "bell":((1.,1.),(2.007,.47),(2.71,.19),(4.13,.14),(5.38,.10),(6.97,.055)),
          "ice":((1.,1.),(1.48,.5),(2.67,.31),(3.86,.27),(5.44,.15),(7.63,.085)),
          "wood":((1.,1.),(1.034,.41),(2.54,.56),(3.92,.31),(5.25,.25)),
          "lyre":((1.,1.),(2.,.55),(3.006,.32),(4.016,.26),(5.05,.14)),
          "reed":((1.,1.),(1.004,.34),(2.,.28),(3.001,.32),(4.998,.08)),
          "choir":((.997,.61),(1.004,.63),(2.,.40),(3.002,.25),(4.008,.15),(5.01,.07)),
        }[mode]
        t=np.arange(int(span*SR))/SR
        x=np.zeros_like(t)
        phase=TAU*hz*t+(.205 if mode in ("reed","choir") else .05)*np.sin(32*t)
        for k,w in osc:
            if k*hz<9100:
                x+=w*np.sin(k*phase+self.r.uniform(-1.3,1.3))*np.exp(-(.088*k*k)*t/span)
        self.add(time,x,volume,pan,rise,shape=2.2 if mode in ("reed","choir") else 3.8)

    def grains(self,start,span,count,texture,volume,sweep=0):
        for j in range(count):
            u=(j+self.r.random())/count
            at=start+u*span
            p=self.r.uniform(-1.,1.)
            amp=volume*self.r.uniform(.47,1.12)*(1.-u*.44)
            h=self.r.uniform(.74,1.34)*(1.+sweep*(u-.5))
            if texture=="drop":
                f=h*self.r.uniform(290,940)
                self.slide(at,self.r.uniform(.035,.104),amp,f,f*1.95,p,.002,4.,1.95,.19)
            elif texture=="twig":
                self.air(at,self.r.uniform(.009,.058),amp*.69,680*h,3800*h,p,.00065)
                self.note(at,320*h,.088,amp,"wood",p)
            elif texture=="crack":
                self.air(at,self.r.uniform(.009,.035),amp,450*h,5800*h,p,.00055)
                self.slide(at,.034,amp*.85,920*h,105*h,p,.001,4.,7.,2.8)
            elif texture=="shard":
                self.note(at,h*self.r.uniform(870,2350),self.r.uniform(.078,.27),amp,"ice",p,.0018)
                self.air(at,.031,amp*.38,1900,7940,p,.001)
            elif texture=="glint":
                self.note(at,self.root*self.r.choice(W)*2.0,.22,amp,"bell",p)
            elif texture=="ember":
                self.air(at,.034,amp,680*h,4300*h,p,.0009)
                self.slide(at,.046,amp,505*h,162*h,p,.001)

    def impact_bed(self):
        at,d=self.impact,self.d
        small=self.fast
        u=self.ult
        # The casting breath rises before the impact, with a much shorter
        # articulation on the repeatable attacks. Sub-bass stays centred.
        weight=[.42,.65,1.,.53,1.12][self.s-1]
        if self.heal: weight*=.40
        f=self.root/(2 if self.root>180 else 1)
        self.air(0,at*1.48,.16,220,1920,0.,at*.91,fall=.99)
        self.air(.002,at*1.11,.062,1260,4800,.31,at*.53,fall=.92)
        self.slide(.001,at*1.27,.14,f*.68,f*(3.25 if self.s!=3 else 2.1),-.25,at*.64,2.,1.8)
        self.slide(at,d*.48,weight,218 if small else 159,69 if small else 50,0.,.004,4.,7.)
        self.air(at,d*.44,.25*weight,69,385,0.,.003)
        if not self.heal:
            self.air(at,.04,.12,740,5200,0.,.001)
        if u:
            self.slide(at+.02,d*.65,weight*.59,f*.88,61.,0.,.025,2.4)
            self.air(at+.07,d*.68,.16,128,780,.08,.134,rate=6)

    def conjure(self):
        f,s,n,d,a,b=self.f,self.s,self.density,self.d,self.impact,self.root
        self.impact_bed()
        hit, big = self.fast,self.ult
        if f in (0,13):
            # Stem tension, a split shell, then a cluster of smaller splinters.
            self.grains(.008,d*.46,n+2,"twig",.26 if f==0 else .19,-.6)
            self.air(a,d*.62,.18,95,890,0.,.024,14.)
            self.slide(.001,d*.4,.47,590 if f==0 else 393,129 if f==0 else 86,-.25,.002,3.8,4.9,1.7)
            for i,hz in enumerate(self.phrase):
                self.note(a+i*.052,hz*(1.48 if f==0 else 1.),d*.55,.39,"wood",(-1)**i*.51)
            if s==1:
                self.grains(a+.067,.039,2,"twig",.23)
            if s in (2,4,5):
                self.slide(a*.43,.56*d,.34,b*.58,b*1.52,.24,.084,2.2,1.66,1.4)
                self.air(.14*d,.6*d,.11,1210,3710,.0,.14*d,21.,1.4)
            if f==13:
                self.note(.028,b,.86*d,.39,"reed",0.,.037)
                self.grains(a,.52*d,n//2,"glint",.089)
                if s in (2,4,5):
                    self.note(a+.075,b*1.5,d*.64,.31,"choir",-.4,.09)
                    self.grains(a+.24,.25*d,n,"twig",.19,.67)
            if big:
                for k in range(4):
                    self.slide(a+.18*k,.52,.52,132.,54.+k*3.,(-1)**k*.67,.004)
                    self.grains(a+.18*k,.15,4,"twig",.23)
        elif f in (1,12):
            # Brittle fracture expands into a pitch-bearing sheet of ice.
            self.slide(.003,d*.43,.28,1640,480 if f==1 else 209,.3,.004,4.,5.,1.)
            self.air(.004,d*.56,.125,1950,6540,-.2,.018,17)
            self.grains(a*.81,d*.46,n*(2 if s==3 else 1),"shard",.15 if s!=3 else .22,-.59)
            for i,hz in enumerate(self.phrase):
                self.note(.012+d*.44*i/len(self.phrase),hz*(1.5 if f==12 else 1),d*.64,.29,"ice",(-1)**i*.57)
            if s in (2,3,5):
                self.grains(a*.61,d*.32,n,"crack",.19)
                self.air(a,d*.51,.21,191,1360,0.,.01,28.)
            if s==4:
                self.note(.04,b,d*.79,.35,"bell",-.32)
                self.note(.10,b*1.5,d*.73,.3,"reed",.35,.17)
            if f==12 or big:
                # Broad wing strokes displace air under the ice hiss.
                for i in range(3 if big else 1):
                    t=.028+d*.21*i
                    self.air(t,d*.42,.32,94,784,(-1)**i*.43,d*.084,9.)
                    self.slide(t,d*.32,.4,b*1.7,74.,0.,.043,3.,4.,.91)
        elif f==2:
            # Channel ionisation, branching cracks and a separate thunder tail.
            self.slide(.0,d*.28,.39,1542,110,-.21,.002,4.,4.,3.2)
            self.grains(.003,d*.35,n+1,"crack",.255)
            self.air(a,d*.6,.34,90,476,0.,.006,18.)
            branches=[1,2,2,4,5][s-1]
            for i in range(branches):
                t=a+i*d*(.53/branches)
                p=0 if i==0 else (-1)**i*.89
                self.air(t,.059,.47,438,3850,p,.00095)
                self.slide(t,.26,.56,211,57,p,.003,4.,5.,2.8)
                self.air(t+.016,.43,.29,70,523,p,.014,15)
            if s in (3,5):
                self.slide(.008,a,.43,1010,95,.1,.041,1.4,1.68,1.9)
                self.air(a+.08,d*.67,.39,45,177,0.,.075,8.,1.8)
        elif f in (3,14):
            # Conducting glass, accelerating intervals, rotating overtones.
            for i,hz in enumerate(self.phrase):
                p=math.sin(i*2.39)
                t=.012+i*d*.5/len(self.phrase)
                self.note(t,hz,.56*d,.26,"bell" if f==3 else "reed",p,.005 if f==3 else .024)
                self.slide(t,.32*d,.23,hz*(1.92 if s!=4 else .61),hz*.87,-p,.009,3.,3.1,1.36)
            self.grains(a,d*.46,n,"glint",.11)
            if f==14:
                for i in range(3 if s in (2,4,5) else 2):
                    t=i*.05*d
                    self.slide(t,d*.75,.34,b*2**(i-1),b*(.27 if s!=4 else 1.5),(-1)**i*.74,.064*d,1.82,1.23,.7)
                if s==4:
                    for i in range(3):
                        self.note(.06+i*.208,b*W[[0,3,6][i]],.63,.43,"bell",i-.94)
                if big:
                    self.air(a,d*.57,.32,65,620,.1,.01,9.)
                    self.slide(a,d*.72,.57,372,45,0.,.006,3.,5.,1.43)
            elif s==4:
                for i in range(4):
                    self.grains(.016+i*.128,.084,4,"crack",.23)
            elif big:
                for i in range(4):
                    self.slide(.053*i,1.29,.21,80+7*i,173+12*i,(-1)**i*.28,.23,1.62,1.97,1.88)
                self.air(.26,1.27,.31,132,944,.1,.208,33.,1.16)
            if s==3:
                self.slide(.004,a*1.4,.46,1160,b*.42,-.33,.061,2.15,1.57,.96)
                self.air(a,.48,.28,142,1460,0.,.01)
        elif f in (4,5):
            water=f==4
            # Distinct waves for water and turbulent, sputtering flame.
            self.grains(.005,d*.65,n*2,"drop" if water else "ember",.205 if water else .17,.64 if water else -.42)
            self.air(a*.55,d*.78,.31,120,790,0.,a*.46,9 if water else 19)
            self.air(a*.77,d*.51,.13,730,3660,.37,a*.7,6 if water else 21)
            self.slide(.006,d*.4,.47,329 if water else 151,85 if water else 65,-.25,.019,3.,5.,1.2)
            for i in range([1,2,1,3,4][s-1]):
                t=a+i*d*.13
                p=(-1)**i*.66
                self.air(t,d*.37,.21,236,2050,p,.037 if water else .007,14)
                self.slide(t,d*.35,.27,b*.87,b*(1.5 if water else .54),p,.019,3.2,4.,1.5)
            if water and s in (2,4,5):
                self.note(a,b*2.,d*.58,.38,"ice",-.44)
                self.note(a+.069,b*3.,d*.62,.31,"bell",.5)
            if not water:
                self.slide(.005,d*.7,.32,120,60,0.,.006,3.3,4.,2.5)
                if s in (3,5):self.grains(a,.17*d,n,"crack",.25)
            if big:
                self.air(.43,.98,.34,66,396,-.31,.1,12.)
                self.air(.78,1.12,.28,181,1371,.5,.15,9.)
        else:
            # Each healing school has its own resonator and cadence. Echoes
            # mirror the second patient, the rebound of a veil or an ebb.
            mode=["bell","wood","bell","reed","lyre","ice"][f-6]
            for i,hz in enumerate(self.phrase):
                t=.011+d*.48*i/len(self.phrase)
                p=math.cos(2.4*i)*.74
                self.note(t,hz,.66*d,.34,mode,p,.008 if f!=9 else .024)
                self.note(t+.021,hz*.5,.63*d,.31,"choir",-p,.054*d)
            self.grains(.006,d*.55,n,"glint",.107)
            self.air(.012,d*.69,.086,500,2920,-.4,.12*d,6.)
            if f==6:
                self.slide(.0,.45*d,.31,b*.93,b*1.55,-.33,.012,3.,1.68)
            if f==7:
                self.grains(.006,.55*d,n,"twig",.14)
                self.air(.02,.45*d,.071,100,1020,.41,.035,22.)
            if f==8:
                self.note(.015,b,.86*d,.54,"bell",0.)
                if not hit:
                    self.note(.073,b*3,.74*d,.46,"bell",.33)
                    self.note(.053,b*1.5,.84*d,.41,"choir",-.4,.16)
            if f==9:
                self.slide(.011,.57*d,.29,b*1.22,b*2.,-.3,.042,2.8,2.5,.27)
                self.air(.031,.37*d,.092,1660,5040,.41,.067,20.)
            if f==10:
                for i in range(3):
                    self.note(.003+.053*i,b*[1.,1.25,1.5][i],d*.44,.31,"wood",i-.93)
            if f==11:
                self.grains(.0,.63*d,n+1,"drop",.154,.58)
                self.air(.012,d*.63,.11,130,950,.2,.11*d,7.)
            if f in (9,11) and not hit:
                self.air(d*.38,d*.49,.14,450,1800,.5,d*.086,8)
                self.note(d*.46,b*2.25,d*.48,.31,mode,.61,.038)
            if s==4:
                self.note(.02,b*.5,.76*d,.42,"reed",.0,.049)
                self.slide(.015,.51*d,.25,b*1.1,b*.51,.42,.019)
            if big:
                for k in range(4):
                    self.note(a+k*.051,b*[.5,1.,1.5,2.][k],d*.68,.33,"choir",(k-1.5)*.51,.17)

    def render(self):
        self.conjure()
        # Early stone returns are asymmetric. Late diffuse energy is short
        # on repeating attacks, longer and darker on the great invocations.
        rt=.28 if self.fast else 1.18 if self.ult else .71
        mono=self.out.mean(axis=1)
        for channel in range(2):
            t=np.arange(int(SR*rt))/SR
            ir=section(self.r.standard_normal(len(t)),290,4920,1)*np.exp(-7.*t/rt)
            ir*=np.clip((t-.015)/.018,0.,1.)
            ir*=(.15 if self.fast else .28)/np.linalg.norm(ir)
            for onset,amp in [(.016,.11),(.034,.12),(.061,.083),(.109,.052)]:
                ir[int((onset+self.r.uniform(-.003,.003))*SR)]+=amp
            self.out[:,channel]+=signal.fftconvolve(mono,ir)[:len(mono)]
        x=section(self.out,49,11500,3)
        x*=np.minimum(1,np.arange(len(x))/52)[:,None]
        x*=np.minimum(1,np.arange(len(x))[::-1]/(SR*.055))[:,None]**1.4
        # A gentle look-ahead compressor followed by an overshoot-safe
        # soft ceiling. Measure loudest 180 ms using K weighting so repeated
        # attacks remain below heavier casts, even with bright glass tails.
        e=np.sqrt(np.maximum(0,uniform_filter1d(np.mean(x*x,axis=1),int(.052*SR))))
        x/=np.maximum(1,e/max(e.max()*.45,1e-8))[:,None]**.66
        target=[-13.9,-12.95,-12.10,-12.50,-11.15][self.s-1]
        top=np.max(np.abs(x))
        drive=1.0
        for _ in range(5):
            out=np.tanh(x*drive/top)
            out*=.708/np.max(np.abs(out))
            diff=target-loud(out)
            if abs(diff)<.13:break
            drive=float(np.clip(drive*10**(diff/15),.13,3.8))
        level=loud(out)
        out*=min(1.0,10**((target-level)/20))
        return out


def loud(x):
    y=signal.lfilter([1.53512485958697,-2.69169618940638,1.19839281085285],
                     [1,-1.69065929318241,.73248077421585],x,axis=0)
    y=signal.lfilter([1,-2,1],[1,-1.99004745483398,.99007225036621],y,axis=0)
    energy=uniform_filter1d(np.sum(y*y,axis=1),int(.18*SR),mode="constant")
    return -0.691+10.*math.log10(np.max(energy))


def encode(path,x):
    for attempt in range(3):
        file=io.BytesIO()
        sf.write(file,x,SR,format="OGG",subtype="VORBIS",compression_level=.43)
        blob=file.getvalue()
        y,rate=sf.read(io.BytesIO(blob))
        assert y.shape==x.shape and rate==SR and np.all(np.isfinite(y))
        peak=20.*math.log10(np.max(np.abs(y)))
        if peak<=-2.85:break
        x*=10**((-3.12-peak)/20)
    assert peak< -2.72 and np.max(np.abs(y[-160:]))<.01
    path.write_bytes(blob)
    return [len(x)/SR,peak,loud(y),np.corrcoef(y.T)[0,1],len(blob)]


if __name__=="__main__":
    OUT.mkdir(exist_ok=True,parents=True)
    stats=[]
    for f,group in enumerate(CUES):
        for slot,title in enumerate(group.split(" / "),1):
            path=OUT/f"{f}_{slot}.ogg"
            stats.append(encode(path,Caster(f,slot).render()))
        print("Rendered",f,group,flush=True)
    for i in range(5):
        row=np.asarray(stats[i::5])
        print(f"Slot {i+1}: seconds, peak dBFS, short K dB, L/R correlation, bytes")
        print(np.round(row.min(0),2),np.round(row.max(0),2))
    print("Total",sum(r[-1] for r in stats),"bytes")
