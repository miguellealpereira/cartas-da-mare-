extends CanvasLayer

const INK = Color("#262c28")
const PLAQUE = preload("res://art/ink-plaque.svg")
const TICKET = preload("res://art/paper-ticket.svg")
const POSTMARK = preload("res://art/postal-lighthouse.svg")
const SPECIMEN_ART = {
	"whale": preload("res://art/journal-whale.svg"),
	"phoenix": preload("res://art/journal-phoenix.svg"),
	"manta": preload("res://art/journal-manta.svg"),
}
const RUST = Color("#8f4e41")
const DECK = Color("#313c35")
const PATINA = Color("#aebca0")
const BRASS = Color("#ae8b59")
const RIM = Color("#ae8b5980")
const GOLD = Color("#d7b486")
const CREAM = Color("#f5e8d0")
const PAPER = Color("#decba4")
const BROWN = Color("#3d2c24")
const CHART = preload("res://chart.gd")
const PAPER_SHADER = preload("res://art/old_paper.gdshader")
const TURN_SHADER = preload("res://art/page_turn.gdshader")
const ATLAS_GRAIN = preload("res://art/atlas-paper.png")
const MENU = ["Missões", "Fauna", "Rotas", "Porão", "Lendas"]
const PAGES = ["journal", "fauna", "routes", "cargo", "legends"]
const GUIDES = {
	"map": ["Carta náutica recebida", "Toque em uma ilha desenhada para marcar o rumo. A seta e a distância ficam no alto da tela."],
	"journal": ["Diário de bordo recebido", "Em Missões você acompanha as entregas. Novas abas aparecem quando alguém conta uma história ou quando você avança na rota."],
	"fauna": ["Páginas da fauna", "Cada pista indica horário e região. Mantenha a criatura no campo de visão para registrá-la. O ponto do encontro fica marcado no mapa."],
	"routes": ["Rotas de navegação", "Toque no nome de um porto descoberto para marcar o rumo até ele."],
	"cargo": ["Porão do barco", "Confira a madeira, os itens de missão e as melhorias já instaladas. O estaleiro usa madeira para melhorar seu barco."],
	"legends": ["Lendas do arquipélago", "As histórias registram pistas dos moradores. Marque a próxima pista no mapa e volte ao personagem para contar o que achou."],
	"errands": ["Pedidos dos moradores", "Os pedidos aparecem em Missões depois das conversas. Toque na tarefa para marcar o destino e volte ao morador com o que ele pediu."]
}

var game: Node3D
var helm := Vector2.ZERO
var looking := false
var touch := -1
var orbit_touch := -1
var layout: Control
var navigation: Control
var book_backdrop: ColorRect
var card: PanelContainer
var content: VBoxContainer
var harbor_overlay: Control
var harbor_content: VBoxContainer
var harbor_transcript: PanelContainer
var postal_art: TextureRect
var harbor_name: Label
var harbor_location: Label
var harbor_scroll: ScrollContainer
var book_scroll: ScrollContainer
var book_header: HBoxContainer
var book_inset: MarginContainer
var book_index: VBoxContainer
var book_paper: ColorRect
var turning_sheet: ColorRect
var turn_material: ShaderMaterial
var page_tween: Tween
var scroll_finger := -1
var scroll_grab := 0.0
var active_scroll: ScrollContainer
var film_card: PanelContainer
var film_matte: Control
var film_fade: ColorRect
var film_transition: Tween
var film_pause_button: Button
var boost_button: Button
var title_menu: VBoxContainer
var play_button: Button
var film_content: VBoxContainer
var clock_label: Label
var steam_button: Button
var steam_percent_label: Label
var notice_plate: Panel
var display_font: SystemFont
var steam_meter: Control
var hold_button: Button
var steam_label: Label
var anchor_button: Button
var clock_dial: TextureRect
var clock_hours := 0.0
var route_label: Label
var notice_label: Label
var dock_button: Button
var view_button: Button
var diary_button: Button
var map_button: Button
var wheel: Panel
var knob: Panel
var notice_token := 0
var page := 0
var species := 0

func _ready() -> void:
	display_font = SystemFont.new()
	display_font.font_names = PackedStringArray(["Noto Serif", "Liberation Serif", "DejaVu Serif", "serif"])
	layout = Control.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.theme = Theme.new()
	layout.theme.default_font_size = 20
	add_child(layout)
	navigation = Control.new()
	navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(navigation)
	navigation.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var toolbar := PanelContainer.new()
	toolbar.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	navigation.add_child(toolbar)
	place(toolbar, 1, 0, 1, 0, -250, 14, -16, 76)
	var tools := HBoxContainer.new()
	tools.alignment = BoxContainer.ALIGNMENT_END
	tools.add_theme_constant_override("separation", 6)
	toolbar.add_child(tools)
	view_button = icon_action(tools,preload("res://art/icon-camera.svg"),"Câmera panorâmica",game.toggle_panorama)
	diary_button = icon_action(tools,preload("res://art/icon-diary.svg"),"Diário de bordo",use_journal)
	map_button = icon_action(tools,preload("res://art/icon-chart.svg"),"Carta náutica",use_map)
	icon_action(tools,preload("res://art/icon-settings.svg"),"Opções",open_options)

	var route_plate := hud_plate(0.5, 0, -171, 13, 171, 59)
	route_label = heading_label("", 18, CREAM)
	route_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	route_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	route_plate.add_child(route_label)
	place(route_label, 0, 0, 1, 1, 12, 0, -12, 0)
	hud_plate(0, 0, 16, 13, 199, 73)
	clock_dial = TextureRect.new()
	clock_dial.texture = preload("res://art/icon-clock.svg")
	clock_dial.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clock_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.add_child(clock_dial)
	place(clock_dial, 0, 0, 0, 0, 25, 25, 59, 59)
	clock_dial.draw.connect(draw_clock_hands)
	clock_label = label("", 15, CREAM)
	navigation.add_child(clock_label)
	place(clock_label,0,0,0,0,67,20,195,70)

	wheel = Panel.new()
	wheel.add_theme_stylebox_override("panel", style(Color("#262c28ec"), 90, 0, RIM))
	wheel.draw.connect(draw_helm_ring)
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.add_child(wheel)
	place(wheel, 0, 1, 0, 1, 25, -139, 145, -19)
	knob = Panel.new()
	knob.add_theme_stylebox_override("panel", style(Color("#594a39"), 30, 0, BRASS))
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.add_child(knob)
	knob.size = Vector2(54, 54)
	var helm_icon := TextureRect.new()
	helm_icon.texture = preload("res://art/icon-helm.svg")
	helm_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	helm_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	helm_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knob.add_child(helm_icon)
	place(helm_icon, 0, 0, 1, 1, 3, 3, -3, -3)
	release_helm()

	steam_button = harbor_option(navigation, "", open_cargo_hold)
	steam_button.tooltip_text = "Combustível na fornalha"
	steam_button.add_theme_stylebox_override("normal", printed_skin(PLAQUE, 6))
	steam_button.add_theme_stylebox_override("hover", printed_skin(PLAQUE, 6, Color("#c3ccb9")))
	place(steam_button, 0, 0, 0, 0, 16, 80, 199, 149)
	steam_meter = preload("res://boiler_gauge.gd").new()
	steam_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	steam_button.add_child(steam_meter)
	place(steam_meter, 0, 0, 0, 0, 6, 5, 65, 64)
	steam_percent_label = label("", 22, CREAM)
	steam_button.add_child(steam_percent_label)
	place(steam_percent_label, 0, 0, 1, 0, 72, 4, -5, 36)
	steam_label = label("", 13, PATINA)
	steam_button.add_child(steam_label)
	place(steam_label, 0, 0, 1, 1, 72, 36, -5, -5)
	hold_button = harbor_option(navigation, "Porão", open_cargo_hold)
	hold_button.add_theme_stylebox_override("normal", printed_skin(PLAQUE, 8))
	hold_button.icon = preload("res://art/icon-hold.svg")
	hold_button.expand_icon = true
	hold_button.add_theme_constant_override("icon_max_width", 25)
	hold_button.add_theme_constant_override("h_separation", 10)
	place(hold_button, 0, 0, 0, 0, 16, 157, 138, 207)

	anchor_button = icon_action(navigation, preload("res://art/icon-anchor.svg"), "Baixar âncora", game.toggle_anchor)
	anchor_button.toggle_mode = true
	place(anchor_button, 0, 1, 0, 1, 158, -75, 214, -19)
	boost_button = harbor_option(navigation, "", game.boost_engine)
	boost_button.tooltip_text = "Forçar motor"
	place(boost_button, 1, 1, 1, 1, -218, -136, -20, -88)
	dock_button = action(navigation, "", game.interact)
	place(dock_button, 1, 1, 1, 1, -218, -77, -20, -20)
	notice_plate = hud_plate(0.5, 0, -224, 67, 224, 109)
	notice_plate.hide()
	notice_label = heading_label("", 17, CREAM)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notice_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice_plate.add_child(notice_label)
	place(notice_label, 0, 0, 1, 1, 8, 0, -8, 0)

	book_backdrop = ColorRect.new()
	book_backdrop.color = Color("#06151bd9")
	layout.add_child(book_backdrop)
	book_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card = PanelContainer.new()
	book_backdrop.add_child(card)
	place(card, 0.18, 0.07, 0.82, 0.93, 0, 0, 0, 0)
	book_paper = ColorRect.new()
	book_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper_material := ShaderMaterial.new()
	paper_material.shader = PAPER_SHADER
	paper_material.set_shader_parameter("grain", ATLAS_GRAIN)
	book_paper.material = paper_material
	card.add_child(book_paper)
	book_inset = MarginContainer.new()
	card.add_child(book_inset)
	var book_stack := VBoxContainer.new()
	book_stack.add_theme_constant_override("separation", 11)
	book_inset.add_child(book_stack)
	book_header = HBoxContainer.new()
	book_stack.add_child(book_header)
	var leaves := HBoxContainer.new()
	leaves.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leaves.add_theme_constant_override("separation", 26)
	book_stack.add_child(leaves)
	book_index = VBoxContainer.new()
	book_index.custom_minimum_size.x = 158
	book_index.add_theme_constant_override("separation", 12)
	leaves.add_child(book_index)
	book_scroll = ScrollContainer.new()
	var scroll := book_scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaves.add_child(scroll)
	style_scrollbar(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	turning_sheet = ColorRect.new()
	turn_material = ShaderMaterial.new()
	turn_material.shader = TURN_SHADER
	turning_sheet.material = turn_material
	turning_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(turning_sheet)
	turning_sheet.hide()
	book_backdrop.hide()

	harbor_overlay = Control.new()
	harbor_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(harbor_overlay)
	harbor_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	postal_art = TextureRect.new()
	postal_art.texture = preload("res://art/rotas-do-correio.webp")
	postal_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	postal_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	postal_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	harbor_overlay.add_child(postal_art)
	place(postal_art, 0.035, 0.22, 0.465, 0.88, 0, 0, 0, 0)
	postal_art.hide()
	var moored := action(harbor_overlay,"Voltar ao barco",close_modal)
	place(moored,1,0,1,0,-190,19,-20,65)
	moored.add_theme_stylebox_override("normal",style(Color("#0f2024df"),6,10,Color("#c2ac7c80")))
	moored.add_theme_color_override("font_color",CREAM)
	moored.add_theme_color_override("font_focus_color",CREAM)
	harbor_transcript = PanelContainer.new()
	harbor_transcript.add_theme_stylebox_override("panel", printed_skin(PLAQUE, 18))
	harbor_overlay.add_child(harbor_transcript)
	place(harbor_transcript,0.50,1,0.975,1,0,-276,0,-18)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation",5)
	harbor_transcript.add_child(stack)
	harbor_location = label("",12,GOLD)
	stack.add_child(harbor_location)
	harbor_name = heading_label("", 29, CREAM)
	stack.add_child(harbor_name)
	harbor_scroll = ScrollContainer.new()
	harbor_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	harbor_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(harbor_scroll)
	style_scrollbar(harbor_scroll)
	harbor_content = VBoxContainer.new()
	harbor_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	harbor_content.add_theme_constant_override("separation",8)
	harbor_scroll.add_child(harbor_content)
	harbor_overlay.hide()

	film_matte = Control.new()
	film_matte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(film_matte)
	film_matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paper_light := ColorRect.new()
	paper_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://art/stop_motion.gdshader")
	finish.set_shader_parameter("paper", ATLAS_GRAIN)
	paper_light.material = finish
	film_matte.add_child(paper_light)
	paper_light.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in [0.0, 1.0]:
		var ribbon := ColorRect.new()
		ribbon.color = Color("#080b0c")
		ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		film_matte.add_child(ribbon)
		place(ribbon, 0, edge, 1, edge, 0, -42 if edge == 1.0 else 0, 0, 42 if edge == 0.0 else 0)
	film_fade = ColorRect.new()
	film_fade.color = Color("#080b0c")
	film_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film_matte.add_child(film_fade)
	film_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	film_matte.hide()
	film_card = PanelContainer.new()
	var subtitle_fade := GradientTexture2D.new()
	subtitle_fade.width = 16
	subtitle_fade.height = 128
	subtitle_fade.fill_from = Vector2.ZERO
	subtitle_fade.fill_to = Vector2.DOWN
	subtitle_fade.gradient = Gradient.new()
	subtitle_fade.gradient.colors = PackedColorArray([Color("#080d1100"), Color("#080d11ed")])
	var subtitle_background := StyleBoxTexture.new()
	subtitle_background.texture = subtitle_fade
	subtitle_background.content_margin_left = 170
	subtitle_background.content_margin_right = 170
	subtitle_background.content_margin_top = 20
	subtitle_background.content_margin_bottom = 6
	film_card.add_theme_stylebox_override("panel", subtitle_background)
	layout.add_child(film_card)
	place(film_card, 0, 1, 1, 1, 0, -161, 0, -30)
	film_content = VBoxContainer.new()
	film_content.add_theme_constant_override("separation", 7)
	film_card.add_child(film_content)
	film_card.hide()
	title_menu = VBoxContainer.new()
	title_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_menu.add_theme_constant_override("separation", 20)
	layout.add_child(title_menu)
	place(title_menu, 0.55, 0.37, 0.55, 0.37, 0, 0, 425, 166)
	var wordmark := heading_label("Cartas da Maré", 57, CREAM)
	wordmark.add_theme_color_override("font_shadow_color", Color("#0a1122cf"))
	wordmark.add_theme_constant_override("shadow_offset_x", 2)
	wordmark.add_theme_constant_override("shadow_offset_y", 3)
	wordmark.add_theme_constant_override("shadow_outline_size", 9)
	title_menu.add_child(wordmark)
	var title_actions := HBoxContainer.new()
	title_actions.add_theme_constant_override("separation", 9)
	title_menu.add_child(title_actions)
	var continue_label := "Continuar" if game.state.intro or game.state.chapter > 0 else "Jogar"
	play_button = title_action(title_actions, continue_label, game.enter_game, 108)
	title_action(title_actions, "Novo jogo", confirm_new_game, 107)
	title_action(title_actions, "Opções", open_options, 88)
	title_action(title_actions, "Sair", game.quit_game, 66)
	if not game.save_message.is_empty():
		var recovery := label(game.save_message, 17, CREAM)
		recovery.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		shaded_label(recovery)
		title_menu.add_child(recovery)
	refresh()

func title_action(parent: Control, text: String, callback: Callable, width: float) -> Button:
	var button := action(parent, text, callback)
	button.custom_minimum_size = Vector2(width, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_stylebox_override("normal", printed_skin(TICKET if width >= 108 else PLAQUE, 11))
	button.add_theme_stylebox_override("hover", printed_skin(TICKET, 11, Color("#efc88d")))
	button.add_theme_stylebox_override("pressed", printed_skin(TICKET, 11, Color("#cbbfa3")))
	button.add_theme_color_override("font_color", BROWN if width >= 108 else CREAM)
	button.add_theme_color_override("font_focus_color", BROWN if width >= 108 else CREAM)
	button.add_theme_color_override("font_hover_color", BROWN)
	button.add_theme_color_override("font_pressed_color", Color("#0d1722"))
	return button

func place(control: Control, left: float, top: float, right: float, bottom: float, x1: float, y1: float, x2: float, y2: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = x1
	control.offset_top = y1
	control.offset_right = x2
	control.offset_bottom = y2

func style(fill: Color, corner: int, pad: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = fill
	skin.set_corner_radius_all(corner)
	skin.set_border_width_all(1)
	skin.border_color = border
	for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
		skin.set_content_margin(side, pad)
	return skin

func panel_skin(fill: Color, corner: int, pad: float, border: Color) -> StyleBoxFlat:
	var skin := style(fill, corner, pad, border)
	skin.shadow_color = Color("#030b106a")
	skin.shadow_size = 9
	skin.shadow_offset = Vector2(0, 4)
	return skin

func printed_skin(texture: Texture2D, padding: float, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var skin := StyleBoxTexture.new()
	skin.texture = texture
	skin.modulate_color = tint
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		skin.set_texture_margin(side, 15)
		skin.set_content_margin(side, padding)
	return skin

func hud_plate(anchor_x: float, anchor_y: float, x1: float, y1: float, x2: float, y2: float) -> Panel:
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", printed_skin(PLAQUE, 0))
	navigation.add_child(plate)
	place(plate, anchor_x, anchor_y, anchor_x, anchor_y, x1, y1, x2, y2)
	return plate

func draw_helm_ring() -> void:
	var center := wheel.size * 0.5
	var radius := center.x
	wheel.draw_arc(center, radius - 5, 0, TAU, 64, Color("#ac906a"), 2, true)
	wheel.draw_arc(center, radius - 14, 0, TAU, 64, RIM, 1.0, true)
	for i in 4:
		var axis := Vector2.UP.rotated(TAU * i / 4.0)
		var bolt := center + axis * (radius - 9)
		wheel.draw_circle(bolt, 2, Color("#d6b489"), true, -1, true)
	for i in 16:
		var direction := Vector2.UP.rotated(TAU * i / 16.0)
		var inner := radius - (17 if i % 4 == 0 else 13)
		wheel.draw_line(center + direction * inner, center + direction * (radius - 10), PATINA, 1.0, true)

func heading_label(text: String, size: int, color: Color) -> Label:
	var heading := label(text, size, color)
	heading.add_theme_font_override("font", display_font)
	return heading

func label(text: String, size: int, color: Color) -> Label:
	var entry := Label.new()
	entry.text = text
	entry.add_theme_font_size_override("font_size", size)
	entry.add_theme_color_override("font_color", color)
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return entry

func paragraph(parent: Container, text: String, color: Color = BROWN) -> void:
	var entry := label(text, 18, color)
	entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(entry)

func action(parent: Control, text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 42)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", BROWN)
	button.add_theme_color_override("font_hover_color", BROWN)
	button.add_theme_color_override("font_focus_color", BROWN)
	button.add_theme_color_override("font_pressed_color", BROWN)
	button.add_theme_color_override("font_disabled_color", CREAM)
	button.add_theme_stylebox_override("normal", printed_skin(TICKET, 10))
	button.add_theme_stylebox_override("hover", printed_skin(TICKET, 10, Color("#ffdf9d")))
	button.add_theme_stylebox_override("pressed", printed_skin(TICKET, 10, Color("#d3b58d")))
	button.add_theme_stylebox_override("disabled", style(Color("#263d42"), 10, 10))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func shaded_label(node: Label) -> void:
	node.add_theme_color_override("font_shadow_color",Color("#09191bee"))
	node.add_theme_constant_override("shadow_offset_x",1)
	node.add_theme_constant_override("shadow_offset_y",2)
	node.add_theme_constant_override("shadow_outline_size",6)

func icon_action(parent: Control, icon: Texture2D, description: String, callback: Callable) -> Button:
	var button := action(parent,"",callback)
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_color_override("icon_pressed_color", Color("#30231e"))
	button.tooltip_text = description
	button.custom_minimum_size = Vector2(52, 52)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 26)
	button.add_theme_stylebox_override("normal",printed_skin(PLAQUE, 8))
	button.add_theme_stylebox_override("hover",printed_skin(PLAQUE, 8, Color("#c5d8be")))
	button.add_theme_stylebox_override("pressed",printed_skin(TICKET, 8, Color("#a8846b")))
	return button

func clear_children(parent: Node) -> void:
	for node in parent.get_children():
		parent.remove_child(node)
		node.queue_free()

func refresh() -> void:
	map_button.visible = game.feature_available("map")
	diary_button.visible = game.feature_available("journal")
	var diary_hint := false
	for key in PAGES + ["errands"]:
		diary_hint = diary_hint or game.guide_pending(key)
	update_tool_hint(map_button, game.guide_pending("map"), "Carta náutica")
	update_tool_hint(diary_button, diary_hint, "Diário de bordo")
	var goal: Dictionary = game.waypoint()
	var suffix := "Mar aberto"
	if not goal.is_empty():
		var target: Vector3 = game.at(goal) - game.boat.position
		var bearing := atan2(target.z, target.x)
		var rotation := wrapf(bearing - game.camera_heading, -PI, PI)
		var pointers := ["↑","↗","→","↘","↓","↙","←","↖"]
		var index := posmod(roundi(rotation / (PI / 4.0)), 8)
		suffix = "%s  %s · %d m" % [pointers[index], goal.name, roundi(target.length())]
	route_label.text = ("ADM  ·  " if game.admin_active() else "") + suffix
	view_button.tooltip_text = "Vista próxima" if game.state.panorama else "Câmera panorâmica"
	clock_hours = game.state.clock
	clock_dial.queue_redraw()
	var hour := floori(clock_hours)
	var phase := "Noite" if hour < 6 or hour >= 20 else ("Entardecer" if hour >= 17 else "Dia")
	clock_label.text = "%s  %02d:%02d" % [phase, hour, floori(fposmod(clock_hours, 1.0) * 60.0)]
	if game.state.weather > 0.32:
		clock_label.text += "\nTempestade"
	elif game.approaching_front() > 0.32:
		clock_label.text += "\nFrente chegando"
	steam_button.visible = game.state.boarded
	anchor_button.visible = game.state.boarded
	hold_button.visible = game.state.boarded
	var percent := boiler_percent()
	steam_percent_label.text = "%d%%" % percent
	var duration: int = game.fuel_range_seconds()
	steam_label.text = "Vela auxiliar" if percent == 0 else "~%d min %02d s" % [duration / 60, duration % 60]
	steam_button.tooltip_text = "Tempo estimado com a fornalha atual e o acelerador no máximo"
	steam_label.modulate = Color("#ffa989") if percent <= 18 else Color.WHITE
	steam_meter.level = game.fuel_seconds() / preload("res://steam_boiler.gd").CAPACITY
	boost_button.visible = game.state.boarded and game.state.installed.has("boost")
	boost_button.disabled = not game.boost_ready()
	if game.boost_remaining > 0.0:
		boost_button.text = "Motor forçado · %ds" % ceili(game.boost_remaining)
	elif game.boost_cooldown > 0.0:
		boost_button.text = "Resfriando · %ds" % ceili(game.boost_cooldown)
	else:
		boost_button.text = "Forçar motor"
		boost_button.tooltip_text = "Exige pelo menos 12 de calor, 30% de casco e âncora recolhida."
	anchor_button.set_pressed_no_signal(game.state.anchored)
	anchor_button.tooltip_text = "Recolher âncora" if game.state.anchored else "Baixar âncora"
	var action_data: Dictionary = game.nearby()
	dock_button.visible = not action_data.is_empty()
	dock_button.text = action_data.get("label", "")

func draw_clock_hands() -> void:
	var center := clock_dial.size * 0.5
	var short_hand := Vector2.UP.rotated(TAU * clock_hours / 12.0)
	var long_hand := Vector2.UP.rotated(TAU * fposmod(clock_hours, 1.0))
	clock_dial.draw_line(center, center + short_hand * 5.5, GOLD, 2.1, true)
	clock_dial.draw_line(center, center + long_hand * 8.0, CREAM, 1.45, true)
	clock_dial.draw_circle(center, 1.55, CREAM, true, -1.0, true)

func notice(text: String) -> void:
	notice_label.text = text
	notice_plate.visible = not text.is_empty()
	notice_token += 1
	var token := notice_token
	get_tree().create_timer(3.4).timeout.connect(func():
		if notice_token == token:
			notice_plate.hide())

func modal_open() -> bool:
	return book_backdrop.visible or harbor_overlay.visible

func close_modal() -> void:
	if page_tween != null:
		page_tween.kill()
		page_tween = null
	turning_sheet.hide()
	scroll_finger = -1
	active_scroll = null
	book_backdrop.hide()
	if harbor_overlay.visible:
		harbor_overlay.hide()
		game.leave_dock()
	if game.title_open:
		show_title()
	else:
		navigation.show()

func release_helm() -> void:
	touch = -1
	helm = Vector2.ZERO
	knob.position = (wheel.size-knob.size)*0.5

func stop_controls() -> void:
	release_helm()
	orbit_touch = -1
	looking = false

func open_panel(kicker: String, title: String, wide: bool = false, journal: bool = false) -> void:
	if harbor_overlay.visible:
		close_modal()
	stop_controls()
	navigation.hide()
	book_paper.visible = journal or not wide
	book_index.visible = journal
	for edge in ["left", "top", "right", "bottom"]:
		book_inset.add_theme_constant_override("margin_" + edge, 14 if journal else 0)
	if journal:
		place(card, 0.105, 0.045, 0.895, 0.955, 0, 0, 0, 0)
	elif wide:
		place(card,0.045,0.055,0.955,0.945,0,0,0,0)
	else:
		place(card,0.18,0.07,0.82,0.93,0,0,0,0)
	clear_children(content)
	var backing := Color("#513627") if journal else (INK if wide else PAPER)
	card.add_theme_stylebox_override("panel", panel_skin(backing, 5, 22, BRASS) if journal else (printed_skin(PLAQUE, 22) if wide else printed_skin(TICKET, 22)))
	book_backdrop.show()
	var header := book_header
	clear_children(header)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(texts)
	texts.add_child(label(kicker, 12, PATINA if wide else Color("#795537")))
	texts.add_child(heading_label(title, 33, CREAM if wide else BROWN))
	if wide:
		harbor_option(header, "Voltar", close_modal)
	else:
		action(header, "Voltar", close_modal)
	(content.get_parent() as ScrollContainer).set_deferred("scroll_vertical",0)

func confirm_new_game() -> void:
	title_menu.hide()
	navigation.hide()
	open_panel("NOVO JOGO", "Começar outra viagem?")
	paragraph(content, "A campanha recomeça na Doca da Agulha. O progresso atual será guardado em uma cópia local.")
	action(content, "Começar do início", game.begin_new_game)
	action(content, "Cancelar", close_modal)

func open_options() -> void:
	title_menu.hide()
	navigation.hide()
	open_panel("MENU" if game.title_open else "JOGO PAUSADO", "Opções gráficas")
	graphics_row("Qualidade", "preset",
		["Automática", "Desempenho", "Equilibrada", "Alta"], [0, 1, 2, 3], game.graphics_mode)
	paragraph(content, "A qualidade ajusta a resolução 3D e o detalhe da água. Automática acompanha a fluidez.", BROWN)
	graphics_row("Limite de FPS", "fps", ["30 FPS", "60 FPS"], [30, 60], game.frame_limit)
	graphics_row("Suavizar bordas", "antialiasing", ["Desligado", "MSAA 2×"], [0, 1], int(game.smooth_edges))
	graphics_row("Sombras do sol", "shadows", ["Desligadas", "Ligadas"], [0, 1], int(game.cast_sun_shadows))
	action(content, "Créditos da trilha sonora", show_music_credits)
	if not game.title_open:
		action(content, "Painel ADM" if game.admin_unlocked() else "Ativar acesso de teste", open_admin)
		var exit_actions := HBoxContainer.new()
		exit_actions.alignment = BoxContainer.ALIGNMENT_END
		exit_actions.add_theme_constant_override("separation", 10)
		content.add_child(exit_actions)
		action(exit_actions, "Voltar ao menu", game.return_to_title)
		action(exit_actions, "Sair do jogo", game.quit_game)

func open_admin() -> void:
	navigation.hide()
	open_panel("FERRAMENTAS DE TESTE", "Painel ADM")
	if not game.admin_unlocked():
		var code := LineEdit.new()
		code.placeholder_text = "Código de acesso"
		code.secret = true
		code.custom_minimum_size.y = 46
		content.add_child(code)
		var feedback := label("", 16, RUST)
		content.add_child(feedback)
		var unlock := func():
			if game.unlock_admin(code.text):
				open_admin()
			else:
				feedback.text = "Código inválido ou acesso indisponível."
		action(content, "Ativar", unlock)
		code.text_submitted.connect(func(_value: String): unlock.call())
	elif not game.admin_active():
		paragraph(content, "As mudanças desta sessão são descartadas ao encerrar o teste.")
		action(content, "Iniciar sessão de teste", func():
			if game.begin_admin_test():
				open_admin()
		)
	else:
		var speed_label := label("Velocidade do barco · %.2f×" % game.test_speed, 18, BROWN)
		content.add_child(speed_label)
		var throttle := HSlider.new()
		throttle.min_value = 0.25
		throttle.max_value = 3.0
		throttle.step = 0.25
		throttle.value = game.test_speed
		throttle.custom_minimum_size.y = 42
		content.add_child(throttle)
		throttle.value_changed.connect(func(value: float):
			game.test_speed = value
			speed_label.text = "Velocidade do barco · %.2f×" % value
		)
		action(content, "Combustível infinito · " + ("Ligado" if game.test_infinite_fuel else "Desligado"), func():
			game.test_infinite_fuel = not game.test_infinite_fuel
			open_admin()
		)
		var weather := HBoxContainer.new()
		content.add_child(weather)
		for option in [["Clima natural", -1.0], ["Mar calmo", 0.0], ["Tempestade", 1.0]]:
			action(weather, option[0], set_admin_weather.bind(option[1])).disabled = game.test_weather == option[1]
		var shift := HBoxContainer.new()
		content.add_child(shift)
		action(shift, "Meio-dia", set_admin_clock.bind(12.0))
		action(shift, "Noite", set_admin_clock.bind(22.0))
		action(shift, "+10 moedas", func():
			game.state.coins += 10
			notice("Saldo de teste · %d moedas" % game.state.coins)
			close_modal()
		)
		var ports := OptionButton.new()
		ports.custom_minimum_size.y = 45
		for port: Dictionary in game.ports:
			ports.add_item(port.name)
		content.add_child(ports)
		action(content, "Ir para o cais selecionado", func():
			if game.admin_jump(ports.selected):
				close_modal()
		)
		action(content, "Encerrar teste e voltar à campanha", game.end_admin_test)
	action(content, "Voltar às opções", open_options)

func set_admin_weather(value: float) -> void:
	game.test_weather = value
	open_admin()

func set_admin_clock(value: float) -> void:
	game.state.clock = value
	close_modal()

func show_music_credits() -> void:
	open_panel("CRÉDITOS", "Trilha sonora")
	paragraph(content, "Floating Cities, Long Stroll e Dark Walk, de Kevin MacLeod (incompetech.com).")
	paragraph(content, "Licença CC BY 4.0. Formato e volume adaptados para o jogo.")
	action(content, "Catálogo Incompetech", OS.shell_open.bind("https://incompetech.com/music/royalty-free/"))
	action(content, "Licença Creative Commons", OS.shell_open.bind("https://creativecommons.org/licenses/by/4.0/"))
	action(content, "Voltar às opções", open_options)

func graphics_row(title: String, key: String, captions: Array, values: Array, selected: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	content.add_child(row)
	var heading := label(title, 16, BROWN)
	heading.custom_minimum_size.x = 140
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(heading)
	var choices := ButtonGroup.new()
	for i in captions.size():
		var choice := action(row, captions[i], game.change_graphics.bind(key, values[i]))
		choice.toggle_mode = true
		choice.button_group = choices
		choice.button_pressed = values[i] == selected

func message(kicker: String, title: String, text: String) -> void:
	open_panel(kicker,title)
	paragraph(content,text)

func show_title() -> void:
	stop_controls()
	navigation.hide()
	film_card.hide()
	title_menu.show()
	play_button.grab_focus()

func close_title() -> void:
	title_menu.hide()
	navigation.show()

func show_film() -> void:
	stop_controls()
	film_matte.show()
	if film_transition != null:
		film_transition.kill()
	film_fade.modulate.a = 1.0
	film_transition = create_tween()
	film_transition.tween_property(film_fade, "modulate:a", 0.0, 0.60).set_trans(Tween.TRANS_SINE)

	navigation.hide()
	film_card.show()
	clear_children(film_content)
	if game.film.line == 0:
		var title := heading_label(game.film.title, 25, CREAM)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		shaded_label(title)
		film_content.add_child(title)
	var captions := label(game.film.lines[game.film.line], 18, CREAM)
	captions.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	captions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shaded_label(captions)
	film_content.add_child(captions)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	film_content.add_child(row)
	var pause := harbor_option(row, "Reproduzir" if game.film.paused else "Pausar", func(): toggle_film_playback())
	film_pause_button = pause
	var skip := harbor_option(row, "Pular cena", game.advance_film.bind(true))
	skip.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var proceed := harbor_option(row, "Continuar →" if game.film.line + 1 < game.film.lines.size() else "Voltar ao mar →", game.advance_film)
	proceed.add_theme_stylebox_override("normal", style(Color("#252e29e8"), 4, 9, RIM))

func toggle_film_playback() -> void:
	if game.film.is_empty():
		return
	game.film.paused = not game.film.paused
	film_pause_button.text = "Reproduzir" if game.film.paused else "Pausar"

func close_film() -> void:
	if film_transition != null:
		film_transition.kill()
	film_matte.hide()
	film_card.hide()
	navigation.show()

func update_tool_hint(button: Button, pending: bool, title: String) -> void:
	button.tooltip_text = title + (" · Novo" if pending else "")
	button.modulate = Color("#ffcc80") if pending else Color.WHITE

func use_map() -> void:
	if game.feature_available("map"):
		open_with_guide("map", open_chart)

func use_journal() -> void:
	if not game.feature_available("journal"):
		return
	if game.guide_pending("journal"):
		open_with_guide("journal", open_journal)
	elif page == 0 and game.guide_pending("errands"):
		open_with_guide("errands", open_journal)
	else:
		open_journal()

func open_with_guide(key: String, destination: Callable) -> void:
	if not game.guide_pending(key):
		destination.call()
		return
	var lesson: Array = GUIDES[key]
	open_panel("COMO USAR", lesson[0])
	paragraph(content, lesson[1])
	action(content, "Entendi · Abrir", func():
		game.dismiss_guide(key)
		refresh()
		destination.call()
	)

func open_chart() -> void:
	open_panel("ARQUIPÉLAGO DO VIDRO","Carta náutica",true)
	var chart: Control = CHART.new()
	chart.game = game
	chart.custom_minimum_size.y = 327
	content.add_child(chart)
	var legend := HBoxContainer.new()
	legend.add_theme_constant_override("separation", 20)
	content.add_child(legend)
	legend.add_child(label("★  Avistamentos", 15, PATINA))
	legend.add_child(label("Toque em uma ilha para marcar o rumo.", 15, CREAM))

func open_journal() -> void:
	open_panel("CADERNO DE NAVEGAÇÃO", "Diário de bordo", false, true)
	clear_children(book_index)
	for i in MENU.size():
		var key: String = PAGES[i]
		if not game.feature_available(key):
			continue
		var pending: bool = game.guide_pending(key) or (i == 0 and game.guide_pending("errands"))
		var caption: String = MENU[i] + (" · Novo" if pending else "")
		var tab := action(book_index, caption, change_page.bind(i))
		tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
		tab.disabled = i == page
		tab.add_theme_stylebox_override("normal", printed_skin(TICKET, 10))
		tab.add_theme_stylebox_override("disabled", printed_skin(PLAQUE, 10))
	book_index.add_child(ink_illustration(POSTMARK, 79))
	var topic: String = PAGES[page]
	if page == 0 and game.guide_pending("errands"):
		topic = "errands"
	if game.guide_pending(topic):
		var lesson: Array = GUIDES[topic]
		section(lesson[0], lesson[1])
		action(content, "Entendi", func():
			game.dismiss_guide(topic)
			refresh()
			open_journal()
		)
	match page:
		0:
			section("Cartas da Maré · %d/4" % game.state.chapter, "O Farol do Vidro voltou a acender." if game.state.chapter >= 4 else "Próxima entrega em " + game.ports[game.state.chapter].name + ".")
			if game.state.chapter < 4:
				action(content,"Marcar próxima carta",game.mark.bind("mail"))
			else:
				var dispatch: Dictionary = game.current_dispatch()
				var total: int = game.data.dispatches.size()
				var summary := "O destino do Aurora foi registrado. As rotas de entrega continuam abertas."
				if not dispatch.is_empty():
					summary = dispatch.task
					if game.state.aurora_bag and game.state.dispatch == 3:
						summary = "A bolsa está a bordo. Siga pelo canal de luzes e entregue-a a Celina."
				section("Rota do Aurora · %d/%d" % [game.state.dispatch, total], summary)
				if not dispatch.is_empty():
					action(content, "Marcar tarefa do Aurora", game.mark.bind("mail"))
				for i in int(game.state.dispatch):
					var completed: Dictionary = game.data.dispatches[i]
					section(completed.title, "Entrega registrada · " + game.ports[completed.port].name)
			for letter: Dictionary in game.data.drift_letters:
				if game.state.returned_letters.has(letter.id):
					section(letter.name, letter.reply)
				elif game.state.collected.has(letter.id):
					section(letter.name, letter.note + "\nLeve o bilhete à Dona Iara.")
					action(content, "Marcar Porto da Linha", game.mark.bind("port0"))
				elif game.drift_visible(letter):
					action(content, "Marcar pista · " + letter.name, game.mark.bind(letter.id))
			if game.state.chapter >= 1:
				postal_journal()
			if game.state.known_errands.has("orchard"):
				var orchard: int = game.state.orchard
				section("Uma muda para Iara", ["Amália tem um pedido na Ilha do Pomar.","Leve a muda ao Porto da Linha.","Iara plantou a laranjeira."][orchard])
				if orchard < 2:
					action(content,"Marcar entrega da muda",game.mark.bind("port0" if orchard else "port5"))
			if game.state.known_errands.has("ceramics"):
				var ceramics: int = game.state.ceramics
				section("Barro de tempestade",["Converse com Mara na Ilha da Cerâmica.","Leve o barômetro de barro até Celina, na Estação do Sal.","Celina colocou o barômetro na janela da estação."][ceramics])
				if ceramics < 2:
					action(content,"Marcar caminho do barômetro",game.mark.bind("port7" if ceramics==0 else "port6"))
			if game.state.known_errands.has("bells"):
				var bells: int = game.state.bells
				section("O som que volta",["Converse com Nilo na Ponta dos Sinos.","Badalos recuperados: %d/2. Volte a Nilo com os dois." % game.state.found_relics.size(),"Os sinos voltaram a tocar na ponta."][bells])
				if bells<2:
					action(content,"Marcar etapa dos sinos",game.mark.bind("port8" if bells==0 else game.bell_destination()))
			for i in range(int(game.state.chapter)):
				section(game.ports[i].title,game.ports[i].text)
		1:
			var available: Array = game.data.wildlife.filter(func(creature): return game.state.known_fauna.has(creature.id))
			if available.is_empty():
				return
			species = clampi(species, 0, available.size() - 1)
			var creature: Dictionary = available[species]
			content.add_child(heading_label(creature.name, 29, BROWN))
			var drawing: Texture2D = SPECIMEN_ART.get(creature.id)
			if drawing != null:
				content.add_child(ink_illustration(drawing, 146))
			content.add_child(label("Página %d de %d · %d avistadas" % [species + 1, available.size(), game.state.sighted.size()], 15, RUST))
			paragraph(content,creature.hint)
			if game.state.sighted.has(creature.id):
				var hour: float = game.state.sighted[creature.id]
				section("Observada às %02d:%02d" % [floori(hour),floori(fmod(hour,1.0)*60)],creature.text)
			else:
				paragraph(content,"Mantenha a espécie no campo de visão para registrar o encontro.")
				action(content,"Marcar área no mapa",game.mark.bind(creature.id))
			var pages := HBoxContainer.new()
			content.add_child(pages)
			action(pages,"← Anterior",change_species.bind(-1)).disabled = species == 0
			action(pages,"Próxima →",change_species.bind(1)).disabled = species == available.size() - 1
			if creature.id == "whale":
				paragraph(content, "Jubarte, gaivota e peixe-papagaio: Animundo (animundo.app), CC BY 4.0. Escalas e movimentos adaptados ao jogo. Jubarte com material luminoso e sopro.")
		2:
			for i in game.ports.size():
				if game.revealed_port(i):
					action(content,game.ports[i].name,game.mark.bind("port%d" % i))
		3:
			section("Madeira",str(game.state.wood))
			for upgrade in game.data.upgrades:
				if game.state.installed.has(upgrade.id):
					section(upgrade.name,upgrade.text)
			if game.state.orchard == 1:
				section("Carga de missão","Uma muda de laranjeira.")
			if game.state.ceramics == 1:
				section("Carga de missão","Um barômetro de barro.")
			if game.state.bells == 1 and not game.state.found_relics.is_empty():
				section("Carga de missão","%d/2 badalos de bronze." % game.state.found_relics.size())
			var closest: Dictionary = {}
			for item in game.data.supplies:
				if not game.state.collected.has(item.id) and (closest.is_empty() or game.sea_dist(item)<game.sea_dist(closest)):
					closest = item
			if not closest.is_empty():
				action(content,"Marcar madeira mais próxima",game.mark.bind(closest.id))
		4:
			var legend: int = game.state.legend
			section("Triângulo das Bermudas", ["Fale com Celina na Estação do Sal.","Transmissões ouvidas: %d/3. Retorne à estação após a terceira gravação." % game.state.heard.size(),"O Aurora abrigou-se atrás de um recife durante a neblina."][legend])
			if legend < 2:
				var next := "port6"
				if legend == 1:
					for transmission in game.data.signals:
						if not game.state.heard.has(transmission.id):
							next = transmission.id
							break
				action(content,"Marcar etapa da investigação",game.mark.bind(next))
			for transmission in game.data.signals:
				if game.state.heard.has(transmission.id):
					section(transmission.name,transmission.clue)

func ink_illustration(texture: Texture2D, height: float) -> TextureRect:
	var image := TextureRect.new()
	image.texture = texture
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size.y = height
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func section(title: String, body: String) -> void:
	var rule := HSeparator.new()
	var line := StyleBoxLine.new()
	line.color = Color("#87504477")
	line.thickness = 1
	rule.add_theme_stylebox_override("separator", line)
	content.add_child(rule)
	var heading := heading_label(title, 23, RUST)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(heading)
	paragraph(content, body)

func change_page(index: int) -> void:
	if index == page or page_tween != null or not game.feature_available(PAGES[index]):
		return
	turn_page(index - page, func(): page = index)

func change_species(direction: int) -> void:
	if page_tween != null:
		return
	turn_page(direction, func(): species += direction)

func turn_page(direction: int, change: Callable) -> void:
	scroll_finger = -1
	active_scroll = null
	turn_material.set_shader_parameter("backward", direction < 0)
	turn_material.set_shader_parameter("amount", 0.0)
	turning_sheet.show()
	page_tween = create_tween()
	page_tween.tween_property(turn_material, "shader_parameter/amount", 0.5, 0.19).set_trans(Tween.TRANS_SINE)
	page_tween.tween_callback(func():
		change.call()
		open_journal()
	)
	page_tween.tween_property(turn_material, "shader_parameter/amount", 1.0, 0.22).set_trans(Tween.TRANS_SINE)
	page_tween.tween_callback(func():
		turning_sheet.hide()
		page_tween = null
	)

func stage_conversation(index: int, name: String, role: String, resident: String = "") -> void:
	stop_controls()
	book_backdrop.hide()
	navigation.hide()
	harbor_overlay.show()
	harbor_transcript.offset_top = -276.0
	postal_art.hide()
	clear_children(harbor_content)
	harbor_location.text = ("CAIS · " if role.is_empty() else role.to_upper()+" · ")+game.ports[index].name
	harbor_name.text = name
	harbor_scroll.set_deferred("scroll_vertical",0)
	game.view_dock(index,resident)

func harbor_line(parent: Container, text: String) -> void:
	paragraph(parent,text,CREAM)

func harbor_option(parent: Control, text: String, callback: Callable) -> Button:
	var choice := action(parent,text,callback)
	choice.add_theme_stylebox_override("normal",style(DECK, 4, 8, RIM))
	choice.add_theme_stylebox_override("hover",style(Color("#56614c"), 4, 8, PATINA))
	choice.add_theme_color_override("font_color",CREAM)
	choice.add_theme_color_override("font_hover_color",CREAM)
	choice.add_theme_color_override("font_focus_color", CREAM)
	choice.add_theme_color_override("font_pressed_color", CREAM)
	choice.add_theme_stylebox_override("pressed", style(Color("#684d3c"), 4, 8, GOLD))
	return choice

func postal_journal() -> void:
	var route: Dictionary = game.active_postal_route()
	var trips: int = game.state.postal_trips
	section("Rotas do Correio · %d viagens" % trips,
		"Escolha uma encomenda ao atracar." if route.is_empty() else route.title + " · " + game.ports[int(route.destination)].name)
	if not route.is_empty():
		paragraph(content, route.cargo)
		action(content, "Marcar porto de entrega", game.mark.bind("postal_port"))
		if not game.state.postal_observed and not game.state.postal_notes.has(route.id):
			action(content, "Marcar boia de observação", game.mark.bind("postal_stop"))
		action(content, "Cancelar encomenda", game.abandon_postal_route)
	for entry: Dictionary in game.postal_routes:
		if game.state.postal_notes.has(entry.id):
			section(entry.title, entry.observation)

func open_port(index: int) -> void:
	game.discover_from(index)
	var site: Dictionary = game.ports[index]
	var route: Dictionary = game.active_postal_route()
	stage_conversation(index,"Com quem quer conversar?","")
	if not route.is_empty() and int(route.destination) == index:
		harbor_option(harbor_content, "Entregar · " + route.title, game.finish_postal_route.bind(index))
	if not game.available_postal_routes(index).is_empty():
		harbor_option(harbor_content, "Escolher uma encomenda", show_postal_board.bind(index))
	if site.kind == "floating_yard":
		harbor_option(harbor_content, "Abrir oficina", open_yard.bind(index))
	harbor_option(harbor_content, "Depósito de combustível", open_fuel_store.bind(index))
	for i in site.people.size():
		var npc: Dictionary = site.people[i]
		harbor_option(harbor_content,npc.name+" · "+npc.role,talk_to.bind(index,i))
	harbor_option(harbor_content,"Descansar até amanhecer",game.rest)

func open_yard(index: int, tab: String = "Oficina") -> void:
	stage_conversation(index, "Oficina de Zita", "", "zita")
	harbor_transcript.offset_top = -420.0
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 7)
	harbor_content.add_child(tabs)
	for category in ["Oficina", "Pinturas"]:
		var button := harbor_option(tabs, category, open_yard.bind(index, category))
		button.disabled = category == tab
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_stylebox_override("disabled", printed_skin(TICKET, 9))
		button.add_theme_color_override("font_disabled_color", BROWN)
	var balance := label("%d moedas     /     Casco %d%%" % [game.state.coins, roundi(game.state.hull_condition)], 16, GOLD)
	harbor_content.add_child(balance)
	if tab == "Pinturas":
		for id: String in game.YARD.PAINTS:
			var item: Dictionary = game.YARD.PAINTS[id]
			var owned: bool = game.state.owned_paints.has(id)
			var worn: bool = game.state.hull_paint == id
			var caption: String = item.name + (" · Em uso" if worn else (" · Aplicar" if owned else " · %d moedas" % item.cost))
			var swatch := harbor_option(harbor_content, caption, use_yard_service.bind(index, tab, id))
			swatch.disabled = worn or (not owned and game.state.coins < item.cost)
			swatch.alignment = HORIZONTAL_ALIGNMENT_LEFT
			var icon := GradientTexture2D.new()
			icon.gradient = Gradient.new()
			icon.gradient.colors = PackedColorArray([item.color, item.color.darkened(0.28)])
			icon.width = 26
			icon.height = 20
			swatch.icon = icon
	else:
		var price: int = game.repair_price()
		harbor_option(harbor_content, "Casco íntegro" if price == 0 else "Reparar casco · %d moedas" % price,
			use_yard_service.bind(index, tab, "repair")).disabled = price == 0 or game.state.coins < price
		var installed: bool = game.state.installed.has("boost")
		harbor_option(harbor_content, "Reforço instalado" if installed else "Reforço do motor · %d moedas" % game.YARD.BOOST_PRICE,
			use_yard_service.bind(index, tab, "boost")).disabled = installed or game.state.coins < game.YARD.BOOST_PRICE
		harbor_line(harbor_content, "Força extra por 5 s. Gasta mais combustível e precisa esfriar.")
		if not game.state.yard_supplies:
			harbor_option(harbor_content, "Entregar 2 lenhas · Receber 6 moedas",
				use_yard_service.bind(index, tab, "supplies")).disabled = game.state.wood < 2
	harbor_option(harbor_content, "Voltar ao cais", open_port.bind(index))

func use_yard_service(index: int, tab: String, service: String) -> void:
	if game.yard_service(service):
		open_yard(index, tab)

func boiler_percent() -> int:
	return ceili(game.fuel_seconds() * 100.0 / preload("res://steam_boiler.gd").CAPACITY)

func open_cargo_hold() -> void:
	if not game.state.boarded:
		return
	open_panel("BARCO A VAPOR", "Porão e fornalha", true)
	navigation.hide()
	var hold := preload("res://cargo_hold.gd").new()
	hold.hud = self
	content.add_child(hold)
	hold.setup()
	var economy_button := harbor_option(content, "", func(): game.switch_steam_setting())
	var update_economy := func(): economy_button.text = "Modo econômico · " + ("Ligado" if game.state.steam_economy else "Desligado")
	economy_button.pressed.connect(update_economy)
	update_economy.call()

func open_fuel_store(index: int) -> void:
	stage_conversation(index, "Depósito de combustível", "Abastecimento")
	harbor_transcript.offset_top = -365.0
	harbor_line(harbor_content, "%d moedas · %d lenha · %d carvão" % [game.state.coins, game.state.wood, game.state.coal])
	harbor_option(harbor_content, "Comprar 2 lenhas · 3 moedas", pay_for_fuel.bind(index, true)).disabled = game.state.coins < 3
	harbor_option(harbor_content, "Comprar 1 carvão · 4 moedas", pay_for_fuel.bind(index, false)).disabled = game.state.coins < 4
	harbor_line(harbor_content, "Ganhe moedas com as entregas. A lenha à deriva e as caixas de carvão podem ser recolhidas no mar.")
	harbor_option(harbor_content, "Voltar ao cais", open_port.bind(index))

func pay_for_fuel(index: int, wood: bool) -> void:
	if game.buy_fuel(index, wood):
		open_fuel_store(index)

func show_postal_board(index: int) -> void:
	stage_conversation(index, "Rotas do Correio", "Quadro de encomendas")
	harbor_transcript.offset_top = -432.0
	postal_art.show()
	harbor_line(harbor_content, "Escolha uma encomenda. A primeira anotação na boia rende uma tábua extra.")
	for route: Dictionary in game.available_postal_routes(index):
		var destination: Dictionary = game.ports[int(route.destination)]
		var length_m := roundi(game.at(game.ports[index]).distance_to(game.at(destination)))
		var reward := 1 if game.state.postal_delivered.has(route.id) else 2
		harbor_line(harbor_content, route.title + "\n" + route.cargo)
		var label_text := "%s · %d m · %d madeira" % [destination.name, length_m, reward]
		harbor_option(harbor_content, label_text, game.accept_postal_route.bind(index, route.id))
	harbor_option(harbor_content, "Voltar ao cais", open_port.bind(index))

func postal_receipt(index: int, title: String, reward: int) -> void:
	var recipient: Dictionary = game.ports[index].people[0]
	stage_conversation(index, "Entrega registrada", recipient.role, recipient.id)
	harbor_line(harbor_content, "%s recebeu a encomenda «%s»." % [recipient.name, title])
	harbor_line(harbor_content, "+%d madeira e +3 moedas · %d viagens concluídas" % [reward, game.state.postal_trips])
	if not game.available_postal_routes(index).is_empty():
		harbor_option(harbor_content, "Escolher a próxima encomenda", show_postal_board.bind(index))
	harbor_option(harbor_content, "Voltar ao cais", open_port.bind(index))

func talk_to(index: int, person: int) -> void:
	var site: Dictionary = game.ports[index]
	var npc: Dictionary = site.people[person]
	var fauna_before: int = game.state.known_fauna.size()
	var errands_before: int = game.state.known_errands.size()
	game.discover_from(index, npc.id)
	stage_conversation(index,npc.name,npc.role,npc.id)
	harbor_line(harbor_content,npc.line)
	if game.state.known_fauna.size() > fauna_before:
		harbor_line(harbor_content, "Pista anotada. Abra o diário e toque em Fauna para ver onde procurar.")
	if game.state.known_errands.size() > errands_before:
		harbor_line(harbor_content, "Nova anotação no diário. O botão do diário ficou destacado.")
	if person == 0:
		if index == game.state.chapter and index < 4:
			var delivery_names := ["Entregar carta a Iara", "Entregar lente a Bento", "Entregar recado a Lídia", "Entregar lente no farol"]
			harbor_option(harbor_content, delivery_names[index], game.deliver_letter.bind(index))
		if index == 0 and game.state.chapter >= 1:
			if not game.state.collected.has("bilhete_vidro"):
				harbor_line(harbor_content, "“Na travessia para as Conchas, procure um vidro preso a uma boia. Se achar algum bilhete, traga para mim.”")
			for letter: Dictionary in game.data.drift_letters:
				if game.state.returned_letters.has(letter.id):
					harbor_line(harbor_content, letter.reply)
				elif game.state.collected.has(letter.id):
					harbor_option(harbor_content, "Mostrar · " + letter.name, return_drift_letter.bind(letter))
		var dispatch: Dictionary = game.current_dispatch()
		if not dispatch.is_empty() and dispatch.port == index:
			if game.awaiting_aurora_bag():
				harbor_line(harbor_content, "Celina · “A bolsa ainda está na boia ao sul. Traga-a para eu conferir o diário.”")
			else:
				harbor_option(harbor_content, dispatch.button, game.finish_dispatch.bind(index))
		port_services(index,harbor_content)
	harbor_option(harbor_content,"Outras conversas",open_port.bind(index))

func return_drift_letter(letter: Dictionary) -> void:
	if game.return_drift_letter(letter):
		talk_to(0, 0)
		harbor_line(harbor_content, "Iara deu 2 lenhas para a próxima travessia.")

func port_services(index: int, dialogue: VBoxContainer) -> void:
	var site: Dictionary = game.ports[index]
	match site.kind:
		"floating_yard":
			harbor_option(dialogue, "Abrir oficina", open_yard.bind(index))
		"workshop":
			harbor_line(dialogue,"Madeira no porão: %d."%game.state.wood)
			for item in game.data.upgrades:
				harbor_line(dialogue,item.name+" · "+item.text)
				var installed: bool = game.state.installed.has(item.id)
				harbor_option(dialogue,"Já instalado" if installed else "Instalar · %d madeira" % int(item.cost),install.bind(index,item)).disabled = installed or game.state.wood < item.cost
		"orchard":
			harbor_line(dialogue,["Amália guarda uma muda de laranjeira. “Leve-a à Iara? Ela ainda faz bolo todo domingo, mesmo depois que a árvore dela secou.”","A muda está a bordo. Iara espera no Porto da Linha.","Amália lê o bilhete de Iara. “Já fez planos para o primeiro bolo?”"][int(game.state.orchard)])
			if game.state.orchard == 0:
				harbor_option(dialogue,"Levar a muda",accept_mission.bind("orchard","port0"))
		"home":
			if game.state.orchard == 1:
				complete_errand("orchard",2)
				harbor_line(dialogue,"Iara puxa uma cadeira para perto da muda. “Dá tempo de aprender a regar.” Ela entrega duas tábuas do antigo canteiro.")
		"radio":
			if game.state.ceramics==1:
				harbor_option(dialogue,"Entregar o barômetro",complete_ceramics.bind(index))
			if game.state.legend == 0:
				harbor_line(dialogue,"Celina abre três cartas náuticas. “O Aurora sumiu do rádio por uma noite e virou nossa lenda do Triângulo das Bermudas. Três boias guardam as últimas transmissões.”")
				harbor_option(dialogue,"Investigar os sinais",accept_mission.bind("legend","signal0"))
			elif game.state.legend == 1 and game.state.heard.size() == game.data.signals.size():
				complete_errand("legend",3)
				harbor_line(dialogue,"O Aurora se abrigou atrás de um recife. Na fita final, alguém serve café. “Se disserem que o mar nos engoliu, peçam que devolva as canecas.” Celina oferece três tábuas de cedro.")
			elif game.state.legend == 1:
				harbor_line(dialogue,"%d/3 gravações guardadas. Volte quando ouvir as três."%game.state.heard.size())
			else:
				harbor_line(dialogue,"Celina deixou uma cópia das gravações no diário.")
		"ceramics":
			harbor_line(dialogue,["Mara modelou um barômetro com argila da ilha. “Se Celina pendurar isso perto do rádio, vai sentir quando o vento mudar.”","O barômetro está a bordo. Celina espera na Estação do Sal.","Mara separa um pouco de argila para fazer outro barômetro."][int(game.state.ceramics)])
			if game.state.ceramics==0:
				harbor_option(dialogue,"Levar o barômetro",accept_mission.bind("ceramics","port6"))
		"bells":
			if game.state.bells==0:
				harbor_line(dialogue,"Uma ressaca espalhou os dois badalos de bronze das boias. Nilo viu um a oeste e outro perto do baixio a leste.")
				harbor_option(dialogue,"Procurar os badalos",accept_mission.bind("bells",game.bell_destination()))
			elif game.state.bells==1 and game.state.found_relics.size()==2:
				harbor_option(dialogue,"Devolver os badalos",complete_bells.bind(index))
			elif game.state.bells==1:
				harbor_line(dialogue,"%d/2 badalos a bordo. Volte com os dois para que os sinos voltem a tocar."%game.state.found_relics.size())
			else:
				harbor_line(dialogue,"O primeiro toque sai grave e o segundo, quase alegre. Nilo escuta até o mar engolir o último eco.")

func complete_errand(key: String, reward: int) -> void:
	if game.state[key]!=1:
		return
	game.state[key]=2
	game.state.wood+=reward
	game.state.target="mail"
	game.save_game()

func complete_ceramics(index: int) -> void:
	complete_errand("ceramics",2)
	talk_to(index,0)
	notice("Barômetro entregue · +2 madeira")

func complete_bells(index: int) -> void:
	complete_errand("bells",3)
	talk_to(index,0)
	notice("Sinos recuperados · +3 madeira")

func install(index: int, upgrade: Dictionary) -> void:
	if game.state.installed.has(upgrade.id) or game.state.wood < upgrade.cost:
		return
	game.state.wood -= int(upgrade.cost)
	game.state.installed.append(upgrade.id)
	game.update_lamps()
	game.save_game()
	talk_to(index,0)

func accept_mission(key: String, target: String) -> void:
	game.state[key] = 1
	game.mark(target)

func steer_at(position: Vector2) -> void:
	var center := wheel.get_global_rect().get_center()
	helm = ((position-center) / 39.0).limit_length()
	knob.position = (wheel.size-knob.size)*0.5 + helm*30.0

func go_back() -> void:
	if not game.film.is_empty():
		game.advance_film(true)
	elif modal_open():
		close_modal()
	elif not game.title_open:
		open_options()

func style_scrollbar(scroll: ScrollContainer) -> void:
	scroll.scroll_deadzone = 12
	scroll.follow_focus = false
	var bar := scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 26
	bar.add_theme_stylebox_override("scroll", style(Color("#342d28aa"), 7, 0))
	bar.add_theme_stylebox_override("scroll_focus", style(Color("#342d28aa"), 7, 0))
	bar.add_theme_stylebox_override("grabber", style(Color("#bc9566"), 7, 0))
	bar.add_theme_stylebox_override("grabber_highlight", style(GOLD, 7, 0))
	bar.add_theme_stylebox_override("grabber_pressed", style(CREAM, 7, 0))

func drag_scrollbar(event: InputEvent) -> bool:
	if event is InputEventScreenTouch and event.index == scroll_finger and (not event.pressed or event.canceled):
		scroll_finger = -1
		active_scroll = null
		return true
	if event is InputEventScreenTouch and event.pressed and not event.canceled and scroll_finger == -1:
		var scroll := harbor_scroll if harbor_overlay.visible else book_scroll
		var bar := scroll.get_v_scroll_bar()
		var bounds := bar.get_global_rect()
		if not bar.is_visible_in_tree() or not bounds.has_point(event.position):
			return false
		var travel := scroll_travel(bar, bounds.size.y)
		var range_size := bar.max_value - bar.page - bar.min_value
		var thumb_top := bounds.position.y + travel * (bar.value - bar.min_value) / maxf(range_size, 1.0)
		var thumb_height := bounds.size.y - travel
		scroll_grab = event.position.y - thumb_top
		if scroll_grab < 0.0 or scroll_grab > thumb_height:
			scroll_grab = thumb_height * 0.5
		active_scroll = scroll
		scroll_finger = event.index
		move_scrollbar(event.position.y)
		return true
	if event is InputEventScreenDrag and event.index == scroll_finger:
		move_scrollbar(event.position.y)
		return true
	return false

func scroll_travel(bar: VScrollBar, height: float) -> float:
	var ratio := bar.page / maxf(bar.max_value - bar.min_value, 1.0)
	return maxf(0.0, height - maxf(1.0, height * ratio))

func move_scrollbar(screen_y: float) -> void:
	var bar := active_scroll.get_v_scroll_bar()
	var bounds := bar.get_global_rect()
	var travel := scroll_travel(bar, bounds.size.y)
	if travel > 0.0:
		var progress := clampf((screen_y - bounds.position.y - scroll_grab) / travel, 0.0, 1.0)
		bar.value = lerpf(bar.min_value, bar.max_value - bar.page, progress)

func over_boiler_controls(point: Vector2) -> bool:
	return (steam_button.visible and steam_button.get_global_rect().has_point(point)) \
		or (hold_button.visible and hold_button.get_global_rect().has_point(point)) \
		or (boost_button.visible and boost_button.get_global_rect().has_point(point))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		go_back()
		get_viewport().set_input_as_handled()
		return
	if modal_open():
		if page_tween != null:
			get_viewport().set_input_as_handled()
			return
		if drag_scrollbar(event):
			get_viewport().set_input_as_handled()
		return
	if game.title_open or not game.film.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_C,KEY_M]:
		if event.physical_keycode==KEY_C:
			game.toggle_panorama()
		else:
			use_map()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and touch == -1 and wheel.get_global_rect().has_point(event.position):
			touch = event.index
			steer_at(event.position)
			get_viewport().set_input_as_handled()
		elif (not event.pressed or event.canceled) and event.index == touch:
			release_helm()
			get_viewport().set_input_as_handled()
		elif event.pressed and event.position.y > 78 and event.position.y < layout.size.y - 86 \
				and orbit_touch == -1 and not over_boiler_controls(event.position):
			orbit_touch = event.index
			looking = true
		elif not event.pressed and event.index == orbit_touch:
			orbit_touch = -1
			looking = false
	elif event is InputEventScreenDrag:
		if event.index == touch:
			steer_at(event.position)
			get_viewport().set_input_as_handled()
		elif event.index == orbit_touch:
			game.orbit = wrapf(game.orbit + event.relative.x*0.008,-PI,PI)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
		if event.pressed and wheel.get_global_rect().has_point(event.position):
			touch = -2
			steer_at(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and touch == -2:
			release_helm()
	elif event is InputEventMouseMotion and not OS.has_feature("mobile"):
		if touch == -2:
			steer_at(event.position)
		elif event.button_mask == MOUSE_BUTTON_MASK_RIGHT:
			game.orbit = wrapf(game.orbit + event.relative.x*0.008,-PI,PI)
