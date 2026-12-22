extends VBoxContainer

const BOILER = preload("res://steam_boiler.gd")

const PIECES := {"wood": "Lenha", "coal": "Carvão"}
const WOOD = preload("res://art/cargo-wood.svg")
const COAL = preload("res://art/cargo-coal.svg")
const FIRE = preload("res://art/cargo-fire.svg")

var hud: CanvasLayer
var slots: Dictionary
var fire: Button
var status: Label
var ghost: TextureRect
var fuel := ""
var pointer := -1
var origin := Vector2.ZERO
var dragging := false

func setup() -> void:
	add_theme_constant_override("separation", 14)
	var bench := HBoxContainer.new()
	bench.add_theme_constant_override("separation", 16)
	add_child(bench)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	bench.add_child(grid)
	for key: String in ["wood", "coal", "coins", "mail"]:
		var tile: Button = hud.harbor_option(grid, "", select_fuel.bind(key))
		tile.custom_minimum_size = Vector2(130, 76)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.expand_icon = true
		tile.icon = WOOD if key == "wood" else (COAL if key == "coal" else null)
		tile.add_theme_constant_override("icon_max_width", 42)
		tile.add_theme_constant_override("h_separation", 13)
		tile.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tile.add_theme_stylebox_override("normal", hud.printed_skin(hud.PLAQUE, 12))
		tile.add_theme_stylebox_override("hover", hud.printed_skin(hud.PLAQUE, 12, Color("#aab698")))
		tile.add_theme_stylebox_override("disabled", hud.printed_skin(hud.PLAQUE, 12, Color("#a8a498")))
		slots[key] = tile
	fire = hud.harbor_option(bench, "Fornalha", stoke)
	fire.custom_minimum_size = Vector2(196, 160)
	fire.add_theme_font_size_override("font_size", 20)
	fire.add_theme_stylebox_override("normal", hud.printed_skin(hud.PLAQUE, 14, Color("#dba488")))
	fire.add_theme_stylebox_override("hover", hud.style(Color("#59382a"), 13, 14, Color("#f0aa66")))
	fire.icon = FIRE
	fire.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fire.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	fire.expand_icon = true
	fire.add_theme_constant_override("icon_max_width", 52)
	status = hud.label("", 16, hud.CREAM)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status)
	ghost = TextureRect.new()
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ghost.size = Vector2(44, 44)
	ghost.z_index = 10
	add_child(ghost, false, Node.INTERNAL_MODE_BACK)
	ghost.top_level = true
	ghost.hide()
	refresh()

func refresh(message: String = "") -> void:
	var state: Dictionary = hud.game.state
	for key: String in PIECES:
		slots[key].text = "%s ×%d · +%d" % [PIECES[key], state[key], int(BOILER.heat_for(key))]
		slots[key].disabled = state[key] == 0
	slots.coins.text = "Moedas  ×%d" % state.coins
	slots.mail.text = "Encomenda a bordo" if not hud.game.active_postal_route().is_empty() else "Sem encomenda"
	slots.coins.disabled = true
	slots.mail.disabled = true
	fire.text = "Fornalha\n%d%% · Cabe %d" % [hud.boiler_percent(), floori(BOILER.heat_room(state))]
	status.text = message if not message.is_empty() else "Arraste combustível até a fornalha ou toque no item e depois no fogo."

func select_fuel(key: String) -> void:
	if PIECES.has(key) and hud.game.state[key] > 0:
		fuel = key
		refresh("%s selecionado · toque na fornalha." % ("Combustível" if key == "wood" else "Carvão"))

func stoke() -> void:
	if fuel.is_empty():
		refresh("Escolha lenha ou carvão para abastecer.")
		return
	var room := BOILER.heat_room(hud.game.state)
	var heat := BOILER.heat_for(fuel)
	if room < heat:
		refresh("Cabem %d de calor e esta peça fornece %d. Use um pouco da carga primeiro." % [floori(room), int(heat)])
		return
	var added: bool = hud.game.stoke_boiler(fuel)
	fuel = ""
	refresh("Fornalha abastecida." if added else "Combustível indisponível.")
	hud.refresh()

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion() or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		move_pointer(event.index, event.position, event.pressed and not event.canceled, event.canceled)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		move_pointer(-2, event.position, event.pressed, false)
	elif event is InputEventScreenDrag and event.index == pointer:
		drag_to(event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and pointer == -2:
		drag_to(event.position)

func move_pointer(id: int, point: Vector2, pressed: bool, canceled: bool) -> void:
	if pressed and pointer == -1:
		for key: String in PIECES:
			if not slots[key].disabled and slots[key].get_global_rect().has_point(point):
				pointer = id
				origin = point
				fuel = key
				get_viewport().set_input_as_handled()
				return
	elif not pressed and pointer == id:
		pointer = -1
		ghost.hide()
		if not canceled and fire.get_global_rect().has_point(point):
			stoke()
		elif not canceled and not dragging:
			select_fuel(fuel)
		else:
			fuel = ""
			refresh()
		dragging = false
		get_viewport().set_input_as_handled()

func drag_to(point: Vector2) -> void:
	dragging = dragging or origin.distance_to(point) > 8.0
	if dragging:
		ghost.texture = WOOD if fuel == "wood" else COAL
		ghost.global_position = point - ghost.size * 0.5 - Vector2(0, 26)
		ghost.show()
	get_viewport().set_input_as_handled()
