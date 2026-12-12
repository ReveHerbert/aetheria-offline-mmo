# Stillwater • Lanterns on the Sound
# Score table: mode / tonic (middle octave) / dotted pulse / lead / colour / 8-bar phrase.
# 1–7 denote modal steps, 8,9,a the octave, ninth and tenth. One word per bar.
from pathlib import Path
import numpy as np, soundfile as sf, scipy.signal as dsp, sys, json, os
from functools import lru_cache
from concurrent.futures import ProcessPoolExecutor
out=Path(__file__).resolve().parents[1]/'native/art/soundings'
out.mkdir(parents=True,exist_ok=True)
chart="""Stillwater College|Paper Moons|d 62 47 glass veil 153 624 532 34 658 765 342 21
Lysmer Quay|The Mooring Line|x 60 55 pipe bow 135 536 85 654 315 243 574 31
Stillwater Lake|Below the Lilies|M 65 43 harp air 351 42 356 853 641 53 24 31
Frost Pilgrimage|Threads of Ice|m 64 41 glass air 852 31 246 53 85 974 52 21
The Wild Sanctuary|Foxglove|d 60 50 pipe pluck 125 64 356 54 658 653 42 31
High Peak|Aerie at Dawn|x 65 44 horn bow 15 68 754 53 26 85 432 51
The Mirror Lakes|The Second Sky|L 60 45 glass veil 358 795 432 35 89 853 245 31
River of Tempests|Wind Through Rope|m 62 56 bow drum 158 754 265 32 68 975 354 21
Canopy City|Of Bark and Bells|M 62 54 harp pluck 315 42 536 895 643 246 535 31
Time Cathedral|The Hour Unheard|p 64 39 voice choir 132 51 24 653 482 31 521 11
Tideglass Hall|The Green Windows|d 60 45 voice veil 158 69 853 452 356 85 742 31
The Saltwind Banquet|Supper on the Shoal|x 62 58 pipe pluck 531 356 864 53 254 615 432 31
The Alchemist's Observatory|Little Orbits|L 63 48 glass veil 135 789 86 542 358 9a7 654 31
Meridian Stair|The Turning Key|m 65 49 harp air 182 354 29 876 358 643 527 21
The Drowned Belfry|Bronze Below|p 62 45 horn bell 151 64 235 43 681 53 247 21
Glasswater Vault|The Unblinking Glass|m 60 50 glass pulse 535 78 652 43 165 274 532 11
The Wyrm Stair|Ash on the Wind|d 65 53 horn drum 132 57 854 36 85 643 237 51
Choir of Salt|Psalm of the Drowned|m 62 42 voice choir 531 237 45 365 815 764 32 11
The Hollow Crown|Widow's Gold|p 63 47 bow veil 351 26 54 231 635 742 31 21
Sanctuary of Ash|A Flame Remembered|m 65 54 pipe bell 85 643 523 41 365 27 432 11
The Pearl Ossuary|Mother of Pearl|d 63 43 glass choir 351 426 532 65 89 74 352 21
The Long Eclipse|Umbra|p 60 48 voice pulse 121 53 461 325 658 652 47 21
Nine Fathoms|Between the Ribs|m 64 46 horn drum 15 432 31 57 825 64 347 21
The Silver Reliquary|Vow of the Lamplighter|d 62 51 bow bell 153 48 653 27 315 68 432 51
Abbey of the Last Tide|Procession in Green|d 65 46 voice choir 134 53 24 65 89 765 431 21
The Starless Sea|No North|p 65 44 horn pulse 152 63 42 317 564 235 47 11
The Ivory Synod|Liturgy for Ivory|m 63 49 bow choir 358 53 47 625 89 754 532 11
The Bone Orchard|The Orchard Sleeps|m 60 47 pipe veil 538 65 231 42 365 832 74 51
Throne of the Moon|Halo in Shadow|d 64 43 glass choir 589 753 241 65 538 9a8 75 31
The Broken Firmament|Seven Falling Stars|L 62 55 harp pulse 134 75 895 63 42 356 753 21
Icebound Sepulcher|Ivory and Snow|m 61 43 voice bell 315 86 43 27 653 842 35 21
The Last Constellation|The Last Light of Vaelora|m 62 52 horn choir 185 63 47 532 689 a98 753 21
The Oathstones|Words in Stone|d 60 56 horn drum 145 32 68 754 53 247 62 31
The Tidal Gate|Turn of the Lock|x 65 59 pipe drum 135 63 82 754 362 45 743 51
The Sunken Orrery|The Eighth Sphere|L 64 57 glass pulse 351 78 952 47 356 854 73 21
The Glass Narrows|Cutwater|m 65 60 bow pulse 125 84 32 546 83 752 431 21
The Silent Choir|The Held Breath|p 62 53 voice drum 151 237 65 42 317 643 521 11
The Inverted Sea|Over the Keel|d 63 58 harp drum 153 681 754 32 58 643 275 31
Endless Tide|The Deep Returns|m 62 56 bow pulse 135 87 654 32 468 975 52 31
Arena Lobby|The Three Pennants|x 60 51 horn pluck 15 345 68 753 425 63 54 31
The Pearl Engine|Teeth of the Tide|d 62 49 harp pulse 158 97 653 42 345 875 642 31
The Moth Cathedral|Silk on the Moon|L 60 44 voice veil 351 78 984 52 361 543 724 31
Kiln of the Sun|An Ember for the Ferryman|p 64 58 horn drum 152 654 315 86 793 532 475 21"""
parts=[line.split('|') for line in chart.splitlines()]
modes={'m':[0,2,3,5,7,8,10],'d':[0,2,3,5,7,9,10],'p':[0,1,3,5,7,8,10],'x':[0,2,4,5,7,9,10],'M':[0,2,4,5,7,9,11],'L':[0,2,4,6,7,9,11]}
sr=32000
pi=np.pi
def env(x,a): return np.sin(np.minimum(np.maximum(x,0)/a,1)*pi/2)**2
def filt(x,b,kind='lowpass'): return dsp.sosfilt(dsp.butter(2,b,btype=kind,fs=sr,output='sos'),x)
@lru_cache(maxsize=280)
def instrument(name,note):
    f=440*2**((note-69)/12)
    rng=np.random.default_rng(sum(map(ord,name))*1500+note)
    dur={'harp':4.8,'glass':5.3,'bell':8,'drum':1.9,'pipe':4.7}.get(name,7.)
    t=np.arange(int(sr*dur))/sr
    x=t*0
    if name in ['harp','glass','bell']:
        if name=='harp':
            for j in range(1,13):
                gain=np.sin(pi*j*.197)*j**(-1.32)
                x+=gain*np.cos(2*pi*f*j*(1+.000018*j*j)*t)*np.exp(-t*(.65+.55*j)*(.5+f/850))
            x+=.093*np.exp(-56*t)*filt(rng.normal(size=len(t)),[420,3800],'bandpass')
            x*=env(t,.005)
        else:
            ratios=[1,2.01,2.999,4.02,5.427,8.4] if name=='glass' else [1,.501,1.197,1.507,2.001,2.567,3.98]
            for j,r in enumerate(ratios):
                x+=[1,.25,.16,.13,.09,.045,.02][j]*np.sin(2*pi*f*r*t)*np.exp(-t*(.63+r*.44 if name=='glass' else .45+r*.18))
            x*=env(t,.012 if name=='glass' else .038)*(.92+.08*np.cos(4*pi*t))
    elif name=='drum':
        x=np.sin(2*pi*(f*t+1.6*(1-np.exp(-21*t))))*np.exp(-5*t)
        x+=.48*np.sin(2*pi*f*1.52*t)*np.exp(-9*t)
        x+=filt(rng.normal(size=len(t)),410)*np.exp(-8*t)*2.
        x*=env(t,.011)
    else:
        count={'pipe':1,'bow':4,'voice':5,'horn':2}[name]
        for k in range(count):
            jitter=rng.random()*2*pi
            vibrato=(.0019 if name=='horn' else .003)*np.sin(2*pi*t*rng.uniform(4.4,5.35)+jitter)*env(t,.37)
            delta=vibrato+.0012*np.sin(t*7.+jitter)-.012*np.exp(-t*18)+rng.normal()*(.00045 if count==1 else .002)
            ph=2*pi*f*np.cumsum((1.+delta)/sr)+jitter
            for j in range(1,13):
                hz=j*f
                if name=='pipe': v=[1,.23,.105,.044,.019,.017,0,0,0,0,0,0][j-1]
                elif name=='bow': v=j**(-1.12)*(.65+.6*np.exp(-((hz-480)/180)**2)+.18*np.exp(-((hz-1900)/400)**2))
                elif name=='horn': v=[.6,1,.52,.32,.2,.13,.075,.05,.024,.01,0,0][j-1]*np.exp(-hz/2100)
                else: v=(.30+1.35*np.exp(-((hz-540)/140)**2)+.78*np.exp(-((hz-1020)/155)**2)+.46*np.exp(-((hz-2450)/230)**2))/j
                if v>.003:x+=v*np.sin(j*ph+rng.random()*.6)*(.92+.08*np.sin(t*2.35+jitter))
        if name=='pipe':
            x+=filt(rng.normal(size=len(t)),[max(800,f*1.25),5500],'bandpass')*(.042+.18*np.exp(-12*t))
        if name=='bow':x+=filt(rng.normal(size=len(t)),[800,3400],'bandpass')*.034
        x*=env(t,{'pipe':.118,'bow':.47,'horn':.32,'voice':.63}[name])
    x*=env(dur-t,.25)
    x=x/np.sqrt(np.mean(x[:int(sr*1.25)]**2)+1e-10)
    return x.astype('f')
@lru_cache(maxsize=6)
def tail(channel,kind):
    rng=np.random.default_rng(1285+channel+kind*34)
    t=np.arange(int(sr*(3.25+kind*.86)))/sr
    ir=filt(rng.normal(size=len(t)),[130,4300],'bandpass')*env(t-.031,.055)*np.exp(-t*(2.14-.31*kind))
    ir+=filt(rng.normal(size=len(t)),[180,1250],'bandpass')*env(t-.045,.064)*np.exp(-t*(1.9-.3*kind))
    ir=ir/np.linalg.norm(ir)
    for i,delay in enumerate([.027,.049,.079,.102,.164,.232]):
        ir[round(sr*(delay+rng.uniform(-.005,.005)))]+=.4*.84**i
    return ir.astype('f')
def compose(idx):
    place,title,sc=parts[idx]
    mode,base,tempo,lead,color,*phrase=sc.split()
    assert len(phrase)==8
    scale=modes[mode]
    root=int(base)
    rng=np.random.default_rng(783+idx*121)
    beat=20/int(tempo)
    length=round(32*6*beat*sr)
    y=np.zeros((2,length),dtype='f')
    def key(d):
        return root+scale[(d-1)%7]+12*((d-1)//7)
    def play(name,deg,start,duration,v,p=0,shift=0):
        midi=key(deg)+shift
        if name=='drum':midi=34
        if name=='glass' and midi<65:midi+=12
        if name=='horn' and midi>64:midi-=12
        if name=='bell' and midi>53:midi-=12
        raw=instrument(name,midi)
        n=min(len(raw),round(duration*beat*sr))
        a=raw[:n].copy()
        rel=min(n//2,round(sr*(.67 if name in ('bow','voice','horn') else .24)))
        a[-rel:]*=np.linspace(1.,0.,rel,dtype='f')**1.25
        a*=v*rng.uniform(.90,1.07)
        initial=round((start*beat+rng.uniform(-.017,.017))*sr)
        for c in range(2):
            pos=(initial+int(.00055*sr*abs(p))*int((p<0)==(c==1)))%length
            gain=np.sqrt(.5+(.47 if c else -.47)*p)
            take=min(length-pos,n)
            y[c,pos:pos+take]+=a[:take]*gain
            if n>take:y[c,:n-take]+=a[take:]*gain
    plucks=[[0,2.1,3.,5],[0,1,3,4.5],[0,1.5,2,4],[0,.78,3.55],[0,2,4.5],[0,2.5,3.1,5.1]]
    shape=[[0,2,4,7],[0,4,7,9],[0,7,4,2],[0,4,9,7],[0,2,7,4],[0,4,2,7]]
    phr=[[int(i,16) for i in word] for word in phrase]
    arc=[1,.93,1.07,.89,1.12,1.,.92,.72]
    for b in range(32):
        part=b//8; j=b%8
        notes=phr[j].copy()
        if part==1:notes=phr[(j+4)%8][::-1] if j<6 else [[4,3,2],[5,4]][j-6]
        if part==2:notes=phr[[4,2,5,1,6,4,0,7][j]].copy()
        if part==3 and j>=6:notes=[[5,3,2],[1]][j-6]
        d=notes[0]
        # Cadences, inversions and common-tone suspensions
        chords=[(d-i-1)%7+1 for i in [0,2,4]]
        prefs=[[1,4,6,5,4,3,7,1],[6,3,4,5,6,4,2,5],[4,2,7,3,6,4,5,1],[1,6,3,4,2,6,5,1]][part]
        r=prefs[j] if prefs[j] in chords else chords[(idx+j+part)%3]
        if j==7 and part in (0,3):r=1
        if j==0 and part==0 and 1 in chords:r=1
        if r==7 and mode in 'ML':r=chords[1] if chords[1]!=7 else chords[-1]
        low=r-14 if r>=4 else r-7
        voice='voice' if color=='choir' or (color in ('veil','bell') and part==2) else 'bow'
        t=b*6.
        vel=arc[j]*[.90,.82,1.,.77][part]
        if b>29:vel*=.85
        bass=low-7 if low>=-6 else low
        play('bow',bass,t-.25,7.48,.63*vel,-.16)
        if b%2==0 or color!='air':
            play(voice,low+4,t+.02,7.1,vel*.36,.51)
        if part!=1 or j>=4:
            play('bow' if voice=='voice' else 'voice',low+2 if low+2>-8 else low+9,t+.25,6.99,vel*.29,-.45)
        if part==2 or (color=='choir' and b%2==0):
            play('horn' if lead!='horn' else 'voice',low+7,t+.5,6.38,vel*.28,.23)
        chord=low if low>=-6 else low+7
        pat=plucks[(idx+b%2+part)%6]
        deg=shape[(idx+b//2)%6]
        for k,tick in enumerate(pat):
            if k and (j==7 or (part==1 and j%2==0)):continue
            instrument_name='glass' if k==3 and (color in ('veil','air','bell') or b%4==0) else 'harp'
            v=(.485 if color=='pluck' else .335)*vel*(1 if k==0 else .7)
            play(instrument_name,chord+deg[k],t+tick,7.8,v,(-.57 if k%2==0 else .47))
        if color in ['drum','pulse'] and (part!=3 or j<5):
            play('drum',1,t,4,.34*vel,.04)
            if b%2:play('drum',1,t+4.5,3,.145*vel,-.11)
            if color=='pulse':
                for tick in (1.5,3.,4.5):play('harp',chord,t+tick,2,.19*vel,.3)
        if b%8==0 or color=='bell' and b%4==0:
            play('bell',low,t-.03,16,.21*vel,.33)
        # One lead line with a reply across the water. Give it breathing space.
        singer=[lead,('glass' if lead in ['voice','pipe','horn','bow'] else 'pipe'),lead,lead][part]
        if j in [3,7] and part==1:continue
        if len(notes)==3:rhythm=[[0,3,4.5],[.5,2.8,4.9],[0,1.5,3.],[0,2,3.5]][(idx+j+part)%4]
        elif len(notes)==2:rhythm=[0.,[2,3,4][(j+idx)%3]]
        else:rhythm=[0.]
        if singer=='horn': notes=[n-7 for n in notes]
        for k,(tick,n) in enumerate(zip(rhythm,notes)):
            stop=rhythm[k+1] if k+1<len(notes) else (5.4 if j%2 else 6.1)
            sustained=singer in ('pipe','bow','voice','horn')
            duration=stop-tick+(.48 if singer in ('bow','voice','horn') else .18) if sustained else 6.8
            play(singer,n,t+tick,duration,(.865 if singer!='glass' else .725)*vel*(.84 if k else 1),-.12)
            if part==2 and k==0:play('harp',n+7,t+tick+.075,7,.235*vel,.5)
        if (j%2 or part==2) and j!=7:
            play('glass' if lead!='glass' else 'harp',chord+11,t+4.6,7,.16*vel,.67)
    # Circular convolution leaves the hall ringing across the loop point.
    mix=y.copy()
    room=2 if color in ('choir','bell') else 1 if color in ('veil','air') else 0
    for c in range(2):
        wet=dsp.oaconvolve(.65*y[c]+.35*y[1-c],tail(c,room))
        wet[:len(wet)-length]+=wet[length:]
        mix[c]+=(.395+.034*room)*wet[:length]
    mix/=np.sqrt(np.mean(mix**2))
    mix=np.tanh(.117*mix)
    target=out/('%02d.ogg'%idx)
    with sf.SoundFile(target,'w',sr,2,format='OGG',subtype='VORBIS',compression_level=.63) as f:
        for k in range(0,length,4096): f.write(mix[:,k:k+4096].T)
    return (idx,title,round(length/sr,3),float(np.max(abs(mix))),target.stat().st_size)
if __name__=='__main__':
    os.environ['OPENBLAS_NUM_THREADS']='1'
    with ProcessPoolExecutor(4) as pool:
        for record in pool.map(compose,range(len(parts))): print(record,flush=True)

