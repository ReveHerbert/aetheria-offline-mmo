extends RefCounted

# Imported once. The same five miniatures serve the dock, raid and arena.
const FACES:=[
	preload("res://art/nacre_1.webp"),preload("res://art/nacre_2.webp"),
	preload("res://art/nacre_3.webp"),preload("res://art/nacre_4.webp"),
	preload("res://art/nacre_5.webp")
]

static func icon(slot:int)->Texture2D:
	return FACES[slot-1] if slot in range(1,6) else null
