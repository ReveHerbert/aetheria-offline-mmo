// A room selects its own terrain, roster and, for guardians, an attack score.
// C = reef crab, J = medusa, S = sea serpent, D = cinder drake, W = frost wyrm.
// Each letter after the name is a timed attack. The last score is the low-health phase.
const voyages=(()=>{
 const pack=(map,roster)=>({map,roster});
 const lord=(map,roster,name,score,last)=>({map,roster,name,score,last});
 const site=(name,lore,rooms)=>({name,lore,rooms});
 return [
 site('The Drowned Belfry','A bell tolls under the sea. Leave the first fracture, then step back inside.',[
  pack(0,'CCJ'),pack(4,'SJC'),lord(4,'C','The Bell Diver','TKF','TUK')]),
 site('Glasswater Vault','Pale lights gather under the ice. Cross the tide through its narrow opening.',[
  pack(1,'JJJ'),pack(4,'JSSJ'),lord(1,'J','Velis, Unblinking','WUO','WOX')]),
 site('The Wyrm Stair','The last watchfire has gone out. Sidestep the white breath on the stairs.',[
  pack(0,'WW'),pack(0,'DCW'),lord(2,'D','Harrow of the Stair','BFO','BUO')]),
 site('Choir of Salt','A choir rises through the drowned nave. Keep moving when the voices gather.',[
  pack(4,'CJJC'),pack(4,'JJS'),lord(0,'S','Ithren of the Choir','UKF','UXT')]),
 site('The Hollow Crown','The throne has grown a heart of ice. Seek the opening between the banks.',[
  pack(1,'SCW'),pack(1,'WJJW'),lord(2,'W','The Pale Regent','WOU','WTX')]),
 site('Sanctuary of Ash','Scales fall like burnt offerings. Take cover between each sweep of the tide.',[
  pack(5,'DD'),pack(0,'DWCW'),lord(5,'D','The Ash Vicar','BTO','BWU')]),
 site('The Pearl Ossuary','The walls are lined with empty shells. Break the brood before its keeper wakes.',[
  pack(4,'CCCC'),pack(1,'SCCS'),lord(4,'CJ','Mourner in Pearl','KXF','KTW')]),
 site('The Long Eclipse','A shadow crosses the sea of clouds. Read the gaps in the spiral of stars.',[
  pack(2,'WDW'),pack(5,'JWWJ'),lord(2,'J','The Night Lens','OXW','OUX')]),
 site('Nine Fathoms','The tide brings a name erased from every chart. Leave the breaking ice.',[
  pack(1,'SSS'),pack(4,'CSJC'),lord(1,'SJ','Sular, Below the Keel','WFK','WTU')]),
 site('The Silver Reliquary','A dragon guards the vows of an extinct order. Cross its breath before the light breaks.',[
  pack(5,'WDD'),pack(2,'DDJC'),lord(0,'DW','Orath, Keeper of Vows','XBO','BTX')]),
 site('Abbey of the Last Tide','The belfry and the nave answer each other. Every dying note summons the next.',[
  lord(0,'C','Prior of Shells','TKU','TXO'),lord(4,'SJ','The Flood Saint','WFX','WTO')]),
 site('The Starless Sea','Walk where the sea has no surface. Three ancient lights stand between you and dawn.',[
  lord(4,'J','The First Lantern','OFX','OUX'),lord(1,'W','The Winter Flame','WTU','WTO'),lord(4,'S','Maw of Night','KTF','WUX')]),
 site('The Ivory Synod','A council of dragons divided the sky. Survive each judgment in turn.',[
  lord(5,'W','Iskar, the Quiet','OUW','WXT'),lord(2,'DD','Maelor, the Voice','BFX','BTO')]),
 site('The Bone Orchard','A garden of drowned offerings flowers beneath the frost. The keepers hunt in pairs.',[
  lord(1,'CS','Gardener of Teeth','KUF','KTU'),lord(4,'JJ','Our Lady of the Deep','XOW','WTX')]),
 site('Throne of the Moon','Two heirs claim an empty throne. Watch the tides for a path to the third.',[
  lord(0,'S','The Tideborn','KTW','WUX'),lord(2,'W','The Starved Prince','OXU','TOW'),lord(5,'D','Heir of the Eclipse','BXT','BWX')]),
 site('The Broken Firmament','The heavens pour through the fractured vault. Thread the rain and the falling stars.',[
  lord(2,'JW','The Astral Veil','UOX','TUW'),lord(5,'DW','Caelis, Skybreaker','BWO','BXW')]),
 site('Icebound Sepulcher','Three guardians mark the passage from deep water to everlasting ice.',[
  lord(4,'CC','The Sexton','TKX','TXF'),lord(1,'SJ','Grave of Kings','UWF','WKT'),lord(1,'W','The White Wake','OTW','XWU')]),
 site('The Last Constellation','One dragon. Three phases. No reinforcements. The sky will close behind you.',[
  lord(5,'D','Vaelora, Last of the Stars','BFO','BWTX')])
 ]
})();
