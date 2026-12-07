extends SceneTree

const SAVE = preload("res://save_system.gd")
const PATH := "user://cartas.json"

func _initialize() -> void:
	call_deferred("run_checks")

func check(condition: bool, context: String) -> bool:
	if not condition:
		push_error("Save test failed: " + context)
		quit(1)
	return condition

func write_text(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func open_game() -> Node3D:
	var game: Node3D = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	return game

func run_checks() -> void:
	# Use a fresh XDG_DATA_HOME when running this script.
	if not check(not FileAccess.file_exists(PATH) and not FileAccess.file_exists(PATH + ".bak")
			and not FileAccess.file_exists(PATH + ".next") and not FileAccess.file_exists(PATH + ".corrupt"),
			"test requires an isolated user directory"):
		return
	write_text(PATH, '{"state":{"chapter":2,"wood":17},"boat":[12,-14],"heading":1.4}')
	var game := open_game()
	if not check(game.state.chapter == 2 and game.state.boarded and game.state.wood == 17, "legacy migration"):
		return
	game.enter_game()
	game.state.wood = 21
	game.save_game()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not check(saved.version == SAVE.VERSION and saved.state.wood == 21, "versioned write"):
		return
	game.free()
	var broken := '{"state":'
	write_text(PATH, broken)
	game = open_game()
	if not check(game.state.wood == 17 and not game.save_message.is_empty()
			and FileAccess.get_file_as_string(PATH + ".corrupt") == broken, "backup recovery and preservation"):
		return
	game.free()
	write_text(PATH, '{"state":{"installed":null,"target":"port999"},"boat":["a","b"]}')
	game = open_game()
	if not check(game.state.wood == 17 and FileAccess.file_exists(PATH + ".corrupt.1"), "invalid types"):
		return
	game.free()
	write_text(PATH, '{"state":{"sighting_places":{"whale":[0,"bad"]}}}')
	game = open_game()
	if not check(game.state.wood == 17 and FileAccess.file_exists(PATH + ".corrupt.2"), "invalid nested data"):
		return
	game.free()
	write_text(PATH + ".next", '{"version":1,"state":{"wood":25}}')
	game = open_game()
	if not check(game.state.wood == 25 and FileAccess.file_exists(PATH)
			and not FileAccess.file_exists(PATH + ".next"), "interrupted save recovery"):
		return
	game.free()
	var future := '{"version":99,"state":{"wood":70}}'
	write_text(PATH, future)
	game = open_game()
	game.enter_game()
	game.save_game()
	if not check(game.save_blocked and FileAccess.get_file_as_string(PATH) == future, "newer save protected"):
		return
	game.free()
	print("Save migration, backups, invalid data, interrupted writes and future format passed.")
	quit()
