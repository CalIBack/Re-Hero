extends RefCounted

# Estilo compartido de los menús "de tomo" (pausa, opciones, ranuras de guardado).
# Mismos colores y fuentes que el menú principal y la pantalla de derrota.

const TINTA := Color("3b2a1c")
const TINTA_SUAVE := Color("6b5238")
const CUERO := Color("5e3020")
const CUERO_OSCURO := Color("1b0e08")
const PERGAMINO := Color("ebd9b0")
const PERGAMINO_BOTON := Color("ecdfc0")
const BORDE_HOJA := Color("b79a6a")
const SELLO := Color("8a6620")
const MARCO := Color("2a1d0c")
const ROJO := Color("8e1f1c")
const CREMA := Color("f7ecd2")

const FUENTE_TITULO := preload("res://Tipografias/Jacquard24-Regular.ttf")
const FUENTE_NEGRITA := preload("res://Tipografias/PixelifySans_Bold.tres")
const FUENTE_SEMI := preload("res://Tipografias/PixelifySans_SemiBold.tres")

static func caja(fondo: Color, borde: Color, ancho: int, mh := 0, mv := 0, abajo_extra := 0) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fondo
	c.border_color = borde
	c.set_border_width_all(ancho)
	c.border_width_bottom = ancho + abajo_extra
	c.content_margin_left = mh
	c.content_margin_right = mh
	c.content_margin_top = mv
	c.content_margin_bottom = mv
	return c

static func etiqueta(texto: String, tam := 10, color := TINTA, fuente: Font = FUENTE_SEMI) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l

static func titulo(texto: String, tam := 32) -> Label:
	var l := etiqueta(texto, tam, ROJO, FUENTE_TITULO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color("c9a969"))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l

# Botón pergamino que se pone dorado al tener el foco (o el mouse encima).
static func boton(texto: String, alto := 20, tam := 10) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, alto)
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_override("font", FUENTE_NEGRITA)
	b.add_theme_font_size_override("font_size", tam)
	b.add_theme_stylebox_override("normal", caja(PERGAMINO_BOTON, MARCO, 2, 8, 2, 2))
	var sel := caja(SELLO, MARCO, 2, 8, 2, 2)
	for e in ["hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(e, sel)
	b.add_theme_stylebox_override("disabled", caja(Color("d8cba8"), Color("8a7a5c"), 2, 8, 2, 2))
	b.add_theme_color_override("font_color", TINTA)
	b.add_theme_color_override("font_disabled_color", Color("8a7a5c"))
	for c in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, CREMA)
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	return b

# Barra de volumen con los colores del tomo.
static func barra(valor: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = valor
	s.custom_minimum_size = Vector2(120, 14)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.focus_mode = Control.FOCUS_ALL
	var riel := caja(Color("cbb68a"), MARCO, 1)
	riel.content_margin_top = 3
	riel.content_margin_bottom = 3
	s.add_theme_stylebox_override("slider", riel)
	s.add_theme_stylebox_override("grabber_area", caja(SELLO, MARCO, 1))
	s.add_theme_stylebox_override("grabber_area_highlight", caja(ROJO, MARCO, 1))
	var marca := Image.create(8, 12, false, Image.FORMAT_RGBA8)
	marca.fill(MARCO)
	marca.fill_rect(Rect2i(1, 1, 6, 10), CREMA)
	var tex := ImageTexture.create_from_image(marca)
	s.add_theme_icon_override("grabber", tex)
	s.add_theme_icon_override("grabber_highlight", tex)
	s.add_theme_stylebox_override("focus", caja(Color(0, 0, 0, 0), ROJO, 1))
	return s

# W/A/S/D hacen lo mismo que las flechas en los menús (mover el foco, ajustar
# barras): se reenvían como ui_up/ui_down/ui_left/ui_right. Devuelve true si usó el evento.
static func navegar_con_wasd(event: InputEvent, viewport: Viewport) -> bool:
	var equivalente := ""
	if event.is_action_pressed("abajo"): equivalente = "ui_down"
	elif event.is_action_pressed("arriba"): equivalente = "ui_up"
	elif event.is_action_pressed("izquierda"): equivalente = "ui_left"
	elif event.is_action_pressed("derecha"): equivalente = "ui_right"
	if equivalente == "" or viewport.gui_get_focus_owner() == null:
		return false
	var ev := InputEventAction.new()
	ev.action = equivalente
	ev.pressed = true
	viewport.set_input_as_handled()
	viewport.push_input(ev)
	return true

# Botón que cambia de valor con izquierda/derecha (resolución, sí/no...).
# "al_girar" recibe -1 o +1; también gira hacia adelante al apretarlo.
static func hacer_giratorio(b: Button, al_girar: Callable) -> void:
	b.pressed.connect(al_girar.bind(1))
	b.gui_input.connect(func(e: InputEvent):
		if e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right"):
			al_girar.call(1 if e.is_action_pressed("ui_right") else -1)
			b.accept_event())

# Arma el tomo (velo oscuro + tapa de cuero + hoja de pergamino) dentro de
# "capa" y devuelve la columna donde va el contenido.
static func tomo(capa: CanvasLayer, ancho := 340) -> VBoxContainer:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(raiz)
	var velo := ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.05, 0.6)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var tapa := PanelContainer.new()
	tapa.add_theme_stylebox_override("panel", caja(CUERO, CUERO_OSCURO, 3, 8, 8, 4))
	centro.add_child(tapa)
	var hoja := PanelContainer.new()
	hoja.add_theme_stylebox_override("panel", caja(PERGAMINO, BORDE_HOJA, 2, 14, 8))
	hoja.custom_minimum_size = Vector2(ancho, 0)
	tapa.add_child(hoja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	hoja.add_child(v)
	return v

static func separador() -> ColorRect:
	var linea := ColorRect.new()
	linea.color = Color(SELLO, 0.6)
	linea.custom_minimum_size = Vector2(0, 2)
	return linea

# Fila de un objeto: ícono, nombre y un texto a la derecha (cantidad, precio...).
# Los textos se pintan crema cuando la fila tiene el foco.
static func fila_objeto(icono: Texture2D, nombre: String, derecha: String) -> Button:
	var b := boton("", 22)
	var fila := HBoxContainer.new()
	fila.set_anchors_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 4
	fila.offset_right = -8
	fila.offset_bottom = -2
	fila.add_theme_constant_override("separation", 6)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fila)
	var ico := TextureRect.new()
	ico.texture = icono
	ico.custom_minimum_size = Vector2(16, 16)
	ico.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(ico)
	var l_nombre := etiqueta(nombre, 10, TINTA, FUENTE_NEGRITA)
	l_nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_nombre.size_flags_vertical = Control.SIZE_FILL
	fila.add_child(l_nombre)
	var l_der := etiqueta(derecha, 10, TINTA, FUENTE_NEGRITA)
	l_der.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_der.size_flags_vertical = Control.SIZE_FILL
	l_der.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(l_der)
	for l in [l_nombre, l_der]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("nombre", l_nombre)
	b.set_meta("derecha", l_der)
	var pintar := func(foco: bool):
		for l in [l_nombre, l_der]:
			l.add_theme_color_override("font_color", CREMA if foco else (Color("8a7a5c") if b.disabled else TINTA))
	b.focus_entered.connect(pintar.bind(true))
	b.focus_exited.connect(pintar.bind(false))
	b.set_meta("pintar", pintar)
	return b
