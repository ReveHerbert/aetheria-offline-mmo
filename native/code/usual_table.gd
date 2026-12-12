extends MarginContainer

# A small, reversible exchange between the player and Lysmer's twelve visitors.
# The keepsakes last for one visit. Discovery XP persists once per guest.
const HANDS := &"lysmer_table_hands"
const PLAYER := "_seat"
const ORIGINAL := "A minute of rain"
const INK := Color("#0a1622")
const GLASS := Color("#acdfd7")
const SALT := Color("#dce8ee")
const PEARL := Color("#f0eee3")
const DUSK := Color("#a6bac9")
const COPPER := Color("#c7bca1")

# Greeting, question, answer, keepsake, and a detail the player can discover.
const TABLE := {
	"Aveline":[
		"Look who’s back. Move your cup a little. The whale likes to come up for air just there.",
		"How did you get a sea that small?",
		"I didn’t. I asked how much of it would like to travel. You should’ve seen how long the queue was.",
		"A spoonful of ocean", "A white back breaks the surface. For an instant you hear gulls."],
	"Corven":[
		"I mend doorways. Most of the work is persuading the two sides they’re still on speaking terms.",
		"What’s wrong with this one?",
		"It opens into the same kitchen sixteen years apart. Neither cook will admit the other makes better soup.",
		"A key with two shadows", "One shadow turns a moment before the other."],
	"Miriel":[
		"Your tea’s gone cold. I can put the warmth back, but it’ll taste a little of the place I got it from.",
		"Where did you get it?",
		"A laundry on the far side of the snow. Clean linen, a little steam. Here. Try it.",
		"A warm glass bead", "Steam draws a little square of light on your palm."],
	"Theon":[
		"I’m taking orders for the next low tide. Someone’s asked me to bring back the sound of wooden floors.",
		"Why wooden floors?",
		"Her daughter learned to walk in a houseboat. She wants to hear those first three steps again.",
		"Three soft footsteps", "The last step is followed by a small, delighted gasp."],
	"Isolde":[
		"I saved you the seat that faces winter. It’s been summer on my side of the table for nine years.",
		"Can we trade seats?",
		"Gladly. I’ve been trying to remember what it feels like to breathe through a scarf.",
		"A snowflake at rest", "A different sky sits in each of its six branches."],
	"Silas":[
		"Keep your voice down. That great long thing overhead is asleep. Yes, with both eyes open.",
		"What do dragons dream about?",
		"This one? A very small fishing boat. Every so often he rolls over and all our cups slide to the left.",
		"A curl of shed nacre", "It weighs almost nothing. It moves to the rhythm of a sleeping animal."],
	"Lirien":[
		"Could you whistle the first few notes of something you know? I’m short of beginnings.",
		"What happened to the rest?",
		"Where I come from, you hear the echo first. It’s a lovely place to sing if someone’s there to start you off.",
		"The first note of a song", "You can feel a second voice waiting to come in."],
	"Edran":[
		"I sell maps for places that move. This one’s just crawled into my sleeve again.",
		"Where does it lead?",
		"Usually to my brother. He thinks I’ve got a marvelous sense of direction. I’d like to keep it that way.",
		"A restless map", "A thin line of ink follows the pulse in your wrist."],
	"Yvaine":[
		"See those trees above us? When the fruit falls, someone’s got to be there with a net.",
		"What does it taste like?",
		"Cold water after a long climb. Take a seed. If it starts to float, put your hand above it.",
		"A seed that falls up", "It presses gently against the roof of your closed hand."],
	"Rowan":[
		"Would you mind sitting here a moment? I need somebody to remember where I left this table.",
		"Does the table move?",
		"No. I do. Last time I went for a spoon, I came back with a different childhood.",
		"A tiny stone chair", "Its seat is still warm."],
	"Veyra":[
		"If somebody asks whether you’ve seen me, say I just left. Especially if it’s me asking.",
		"How many of you are here?",
		"Two, I think. We keep missing each other. One of us paid for breakfast, though, so there’s that.",
		"A coin with two mornings", "Both faces catch the light even when you turn it over."],
	"Berenice":[
		"You can always tell who’s new. They watch the sea stand on end and let the biscuits get wet.",
		"How long have you been here?",
		"Long enough to know when to lift the plate. Here it comes. Up a little. There you are.",
		"A dry biscuit", "A perfect spiral of sugar has survived the crossing."]
}

# A guest notices one friend's keepsake by sight. The object itself carries
# the encounter, even if it has passed through several other hands.
# Original owner, first sight, receipt, next visit.
const FRIENDS := {
	"Aveline":["Berenice",
		"Is that one of Berenice’s biscuits? Hold it over the water. Go on. Watch the little white shape below.",
		"You see that spiral in the sugar? That’s the route the whale takes home.",
		"He ate around the edges. I’ve still got the spiral. He’ll need it when the fog comes in."],
	"Berenice":["Aveline",
		"Careful with Aveline’s spoon. Last time I stirred my tea with it, I had to fish a sailor out.",
		"Oh, there he is again. Look at him waving his hat. Shall we give him a piece of biscuit?",
		"He’s put up a little house on the handle. On a clear evening you can see his kitchen light."],
	"Corven":["Rowan",
		"Rowan’s little chair. Could I borrow it? There’s a door on my bench that’s too small to knock on.",
		"Now if I set it on the step… There. Someone’s come out to sit in the sun.",
		"I went to bring the chair in last night. There was a tiny folded coat on it. I left it out."],
	"Rowan":["Corven",
		"Corven made that key for me. I know because one of its shadows still has my old front teeth.",
		"Listen to that. Somewhere I’ve just come home, and the dog knows my step.",
		"Every time I turn the key I get a different house. Same dog, though. Same silly ears."],
	"Miriel":["Isolde",
		"Isolde let you take that snowflake outside? Quick, come stand in my shadow.",
		"Look through the long branch. That’s my laundry. The blue shirt on the line is mine.",
		"They’ve taken the washing in. Someone’s left a lamp burning for me in the window."],
	"Isolde":["Miriel",
		"I know that bead. Miriel used to slip one into each of my mittens on the walk to school.",
		"Oh. There’s the smell of wet wool again. I’d forgotten how much I loved that walk.",
		"I held it up to the window. For a moment I could see our two sets of footprints going up the glass."],
	"Theon":["Lirien",
		"That note of Lirien’s. Could you let it ring a little longer? I think I know the tune.",
		"Yes. That was playing on the houseboat. The little girl was dancing before she could walk.",
		"I found the rest of the tune in the creak of the boards. Would you mind tapping a foot? Softly."],
	"Lirien":["Theon",
		"Wait. Those three steps from Theon. Do you hear how the last one comes a little early?",
		"That’s where I come in. I’ve had a song in my throat for years waiting for that little stumble.",
		"People keep humming it on the bridge. They all come in a beat early. It’s perfect."],
	"Silas":["Yvaine",
		"Keep a hand over Yvaine’s seed. The last one got into the dragon’s nose. We lost a whole afternoon.",
		"Easy now. I’ve tucked it under a scale. If he wakes up, tell him it’s a garden.",
		"There’s a leaf above his eye this morning. He’s been quite still, trying to see it."],
	"Yvaine":["Silas",
		"Did Silas give you that curl of nacre? The young trees lean toward it when the dragon breathes.",
		"I’ll hang it from this twig. Look. Even the roots are swaying.",
		"The whole orchard fell asleep at once. I’ve never heard this place so quiet."],
	"Edran":["Veyra",
		"That coin of Veyra’s might explain why my brother keeps asking me to breakfast twice.",
		"See the two suns on the rim? If I line them up, I can see him setting a third place.",
		"I took the coin to breakfast. For once we all got there at the same time."],
	"Veyra":["Edran",
		"Is that Edran’s map trying to get into your pocket? Let me see which way the ink runs.",
		"Two little dots. That one’s me. And that one… Oh, she’s just across the water.",
		"We met halfway across the bridge. She gave me the other half of a letter I wrote when I was eight."]
}

var hud
var guest: String
var hands: Dictionary
var line: Label
var held: Label
var ask: Button
var deal: Button
var close_table: Button

func setup(owner_hud, artwork: Texture2D = null) -> void:
	hud=owner_hud
	var traveler: Dictionary=hud.game.inspected
	guest=traveler.tag
	name="UsualTable"
	size_flags_vertical=SIZE_EXPAND_FILL
	size_flags_horizontal=SIZE_EXPAND_FILL
	hud.modal.offset_left=-542.
	hud.modal.offset_right=542.
	hud.modal.offset_top=-307.
	hud.modal.offset_bottom=307.
	if not hud.game.has_meta(HANDS):
		var initial: Dictionary={PLAYER:ORIGINAL}
		for person in TABLE:initial[person]=TABLE[person][3]
		hud.game.set_meta(HANDS,initial)
	hands=hud.game.get_meta(HANDS)
	if not hands.has(guest):hands[guest]="A folded reflection"
	var painting:=TextureRect.new()
	painting.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	painting.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	painting.texture=artwork if artwork!=null else load("res://art/the_usual_table.png")
	painting.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(painting)
	var wash:=Gradient.new()
	wash.offsets=PackedFloat32Array([0.,.39,.53,.63,1.])
	wash.colors=PackedColorArray([Color("#09152200"),Color("#0a162209"),Color("#0916257f"),Color("#081423eb"),Color("#081322fa")])
	var glass:=GradientTexture2D.new()
	glass.gradient=wash
	glass.fill_from=Vector2(0.,.5)
	glass.fill_to=Vector2(1.,.5)
	var shade:=TextureRect.new()
	shade.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	shade.texture=glass
	shade.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(shade)

	var inner:=MarginContainer.new()
	inner.add_theme_constant_override("margin_top",23)
	inner.add_theme_constant_override("margin_bottom",21)
	inner.add_theme_constant_override("margin_right",26)
	add_child(inner)
	var box:=VBoxContainer.new()
	box.size_flags_horizontal=SIZE_SHRINK_END
	box.custom_minimum_size.x=377.
	box.add_theme_constant_override("separation",7)
	inner.add_child(box)
	box.add_child(hud.label("LYSMER     /     THE USUAL TABLE",15,false,GLASS))
	box.add_child(hud.label(guest,34,true,PEARL))
	var mount: int=traveler.get("mount",-1)
	var travel: String=hud.game.MOUNTS[mount] if mount>=0 else "Traveling on foot"
	box.add_child(hud.label("Level 80 Wizard    ·    "+travel,16,false,DUSK))
	_rule(box)
	line=hud.label("",21,false,SALT)
	line.name="TableLine"
	line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	line.size_flags_vertical=SIZE_EXPAND_FILL
	line.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	box.add_child(line)
	ask=_choice(box,"TableAsk",_talk)
	_rule(box)
	held=hud.label("",17,false,COPPER)
	held.name="TableHand"
	box.add_child(held)
	deal=_choice(box,"TableTrade",_swap)
	deal.tooltip_text="Trade back at any time. The first swap with each guest earns 15 seasonal XP."
	box.add_child(hud.label("Keepsakes last until you quit the game.",15,false,DUSK))
	close_table=_choice(box,"TableLeave",hud.close)
	close_table.text="Leave the table     Esc"
	_greet()

func _rule(parent: Control) -> void:
	var rule:=ColorRect.new()
	rule.color=Color("#50636c9a")
	rule.custom_minimum_size.y=1
	rule.mouse_filter=MOUSE_FILTER_IGNORE
	parent.add_child(rule)

func _choice(parent: Control, id: String, action: Callable) -> Button:
	var button: Button=hud.button("",action)
	button.name=id
	button.mouse_default_cursor_shape=CURSOR_POINTING_HAND
	button.focus_mode=FOCUS_ALL
	button.add_theme_stylebox_override("normal",hud.style(Color("#112432d1"),Color("#465d69")))
	button.add_theme_stylebox_override("hover",hud.style(Color("#1b3946ec"),Color("#91c7c1")))
	button.add_theme_stylebox_override("focus",hud.style(Color("#173345ba"),GLASS))
	parent.add_child(button)
	return button

func _guest_lines() -> Array:
	return TABLE.get(guest,["You found us. Come sit down.","Where are we?","Pull up a chair. The view changes with every visitor.","A folded reflection","For a moment, you see two horizons."])

func _greet() -> void:
	var words:=_guest_lines()
	var greeting:String=words[0]
	if _recognizes(hands[PLAYER]):greeting=FRIENDS[guest][1]
	elif _recognizes(hands[guest]):greeting=FRIENDS[guest][3]
	line.text="“"+greeting+"”"
	ask.text=words[1] if greeting==words[0] else "Stay for a while"
	_offer()

func _recognizes(item:String) -> bool:
	return FRIENDS.has(guest) and item==TABLE[FRIENDS[guest][0]][3]

func _offer() -> void:
	held.text="Your keepsake    ·    "+hands[PLAYER]
	deal.text="Trade for "+str(hands[guest]).to_lower()

func _talk() -> void:
	var words:=_guest_lines()
	if ask.text=="Stay for a while":
		line.text="“"+words[0]+"”"
		ask.text=words[1]
	elif ask.text==words[1]:
		line.text="“"+words[2]+"”"
		ask.text="Ask about the keepsake"
	else:
		line.text=_detail(hands[guest])
		ask.text=words[1]

func _detail(item:String) -> String:
	if item==ORIGINAL:return "A shower falls on the table. The cups stay dry."
	for record in TABLE.values():
		if record[3]==item:return record[4]
	return _guest_lines()[4]

func _swap() -> void:
	var previous: String=hands[PLAYER]
	hands[PLAYER]=hands[guest]
	hands[guest]=previous
	line.text=_detail(hands[PLAYER])
	if _recognizes(previous):line.text="“"+FRIENDS[guest][2]+"”"
	ask.text="Stay for a while" if _recognizes(previous) else _guest_lines()[1]
	_offer()
	if TABLE.has(guest):
		var reward:String=hud.game.season.discover("swap/"+guest,15)
		if _recognizes(previous):reward+=hud.game.season.discover("gift/"+guest,30)
		held.text+=reward
