extends Node2D

@onready var spawn_point = $NPCSpawnPoint
@onready var end_point = $NPCEndPoint
@onready var npc = $NPC
@onready var npc_speech = $NPCSpeech
@onready var code_sprite = $CodeSprite
@onready var npc_sprite = $NPC/NPCSprite

var speed = 160
var moving = false
var target_position: Vector2
var current_npc_data = null
var incorrect_answers = 0

var dialog_data = {}
var dialog_accept = {}
var dialog_deny = {}
var end_dialog = {}

var npc_queue = [
	{
		"id": "gdoc",
		"sprite": preload("res://sprites/gdocplease.png"),
		"code": preload("res://sprites/gdoccode.png"),
		"correct": true
	},
	{
		"id": "russell",
		"sprite": preload("res://sprites/russellplease.png"),
		"code": preload("res://sprites/russellcode.png"),
		"correct": false
	},
	{
		"id": "pao",
		"sprite": preload("res://sprites/paoplease.png"),
		"code": preload("res://sprites/paocode.png"),
		"correct": false
	},
	{
		"id": "mcdowell",
		"sprite": preload("res://sprites/mcdowellplease.png"),
		"code": preload("res://sprites/mcdowellcode.png"),
		"correct": true
	},
	{
		"id": "mcnulty",
		"sprite": preload("res://sprites/mcnultyplease.png"),
		"code": preload("res://sprites/mcnultycode.png"),
		"correct": true
	},
	{
		"id": "kouts",
		"sprite": preload("res://sprites/koutsplease.png"),
		"code": preload("res://sprites/koutscode.png"),
		"correct": false
	},
	{
		"id": "zach",
		"sprite": preload("res://sprites/zachplease.png"),
		"code": preload("res://sprites/whiddoncode.png"),
		"correct": false
	},
	{
		"id": "achee",
		"sprite": preload("res://sprites/acheeplease.png"),
		"code": preload("res://sprites/paocode.png"),
		"correct": true
	}
]

func _ready():
	load_dialog()
	change_npc()
	print("Moving NPC")
	move_npc_to(end_point.position)
	
func change_npc():
	if npc_queue.is_empty():
		print("All NPCs are done")
		return
	
	current_npc_data = npc_queue.pop_front()
	
	npc_sprite.texture = current_npc_data["sprite"]
	npc.position = spawn_point.position
	
	move_npc_to(end_point.position)
	
func load_dialog():
	dialog_data = load_json("res://dialog/dialog.json")
	dialog_accept = load_json("res://dialog/acceptdialog.json")
	dialog_deny = load_json("res://dialog/denydialog.json")
	end_dialog = load_json("res://dialog/enddialog.json")

func load_json(path: String):
	var file = FileAccess.open(path, FileAccess.READ)
	if file:
		var json_text = file.get_as_text()
		var parsed = JSON.parse_string(json_text)
		if typeof(parsed) == TYPE_DICTIONARY:
			return parsed
		push_warning("Dialog JSON invalid!")
	return {}

func show_dialog_for_npc():
	var id = current_npc_data["id"]
	var lines
	if id == "achee":
		if incorrect_answers == 0:
			lines = end_dialog.get("perfect", [])
		elif incorrect_answers > 0 and incorrect_answers < 4:
			lines = end_dialog.get("good", [])
		elif incorrect_answers > 3 and incorrect_answers < 7:
			lines = end_dialog.get("bad", [])
		elif incorrect_answers > 6:
			lines = end_dialog.get("horrible", [])
	else:
		lines = dialog_data.get(id, [])
	var container = $NPCDialogBox
	clear_children(container)
	
	#_show_dialog_sequence(["Projects, Please!"], container)
	await get_tree().create_timer(0.5).timeout
	_show_dialog_sequence(lines, container)

func _show_dialog_sequence(lines: Array, container: VBoxContainer):
	await get_tree().create_timer(0.2).timeout
	
	for line in lines:
		var bubble = Label.new()
		bubble.text = line
		bubble.add_theme_color_override("font_color", Color.WHITE)
		#bubble.add_theme_stylebox_override("normal", StyleBoxFlat.new())
		container.add_child(bubble)
		npc_speech.play()
		
		await get_tree().create_timer(1.2).timeout

func _show_exit_dialog_sequence(accepted: bool):
	var id = current_npc_data["id"]
	var container = $NPCDialogBox
	clear_children(container)
	
	var lines
	if accepted:
		lines = dialog_accept.get(id, [])
	else:
		lines = dialog_deny.get(id, [])
	
	_show_dialog_sequence(lines, container)
	await get_tree().create_timer(1.0 * max(lines.size(), 1)).timeout

func clear_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()

func _physics_process(delta):
	if moving:
		var direction = target_position - npc.position
		
		if direction.length() < 2:
			npc.position = target_position
			moving = false
			
			if target_position == spawn_point.position:
				on_npc_left_screen()
			else:
				show_dialog_for_npc()
				if current_npc_data["id"] != "achee":
					code_sprite.show()
				code_sprite.texture = current_npc_data["code"]
			return
		
		npc.velocity = direction.normalized() * speed
		npc.move_and_slide()
		
func on_npc_left_screen():
	print("NPC left")
	change_npc()
	move_npc_to(end_point.position)
	clear_children($NPCDialogBox)

func move_npc_to(pos: Vector2):
	target_position = pos
	moving = true

func send_npc_away():
	print("Moving NPC")
	code_sprite.hide()
	move_npc_to(spawn_point.position)

func _on_accept_button_pressed() -> void:
	await _show_exit_dialog_sequence(true)
	if current_npc_data["id"] == "achee":
		return
	send_npc_away()
	if current_npc_data["correct"] == false:
		incorrect_answers += 1
		print(incorrect_answers)

func _on_deny_button_pressed() -> void:
	await _show_exit_dialog_sequence(false)
	if current_npc_data["id"] == "achee":
		return
	send_npc_away()
	if current_npc_data["correct"] == true:
		incorrect_answers += 1
		print(incorrect_answers)
