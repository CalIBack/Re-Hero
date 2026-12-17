extends CanvasLayer

# Pantalla "HAS CAÍDO": aparece al perder un combate o al morir en el plataformero.
# Mismo estilo que el menú principal (cuero, pergamino y fuentes pixel).
# Se arma por código porque es chica; los textos y colores están acá arriba.

const TINTA := Color("3b2a1c")
const CUERO := Color("5e3020")
const CUERO_OSCURO := Color("1b0e08")
const PERGAMINO := Color("ebd9b0")
const SELLO := Color("8a6620")
const MARCO := Color("2a1d0c")
const ROJO := Color("8e1f1c")
const CREMA := Color("f7ecd2")

var _botones: Array[Button] = []

func _ready() -> void:
	layer = 50                      # debajo del fundido a negro (capa 100)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f_titulo: Font = load("res://Tipografias/Jacquard24-Regular.ttf")
	var f_negrita: Font = load("res://Tipografias/PixelifySans_Bold.tres")
	var f_semi: Font = load("res://Tipografias/PixelifySans_SemiBold.tres")

	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var velo := ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.05, 0.0)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(velo)

	var tapa := PanelContainer.new()
	tapa.add_theme_stylebox_override("panel", _caja(CUERO, CUERO_OSCURO, 3, 10, 10, 4))
	tapa.set_anchors_preset(Control.PRESET_CENTER)
	tapa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tapa.grow_vertical = Control.GROW_DIRECTION_BOTH
	tapa.custom_minimum_size = Vector2(250, 0)
	raiz.add_child(tapa)
	var hoja := PanelContainer.new()
	hoja.add_theme_stylebox_override("panel", _caja(PERGAMINO, Color("b79a6a"), 2, 14, 12))
	tapa.add_child(hoja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	hoja.add_child(v)

	var titulo := _label("HAS CAÍDO", f_titulo, 40, ROJO)
	titulo.add_theme_color_override("font_shadow_color", Color("c9a969"))
	titulo.add_theme_constant_override("shadow_offset_x", 2)
	titulo.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(titulo)
	var texto := _label("La llama todavía arde. Al revivir perdés la mitad de tus esquirlas.", f_semi, 10, TINTA)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(220, 0)
	v.add_child(texto)

	for opcion in [["REVIVIR EN LA ÚLTIMA LÁMPARA", EstadoJuego.revivir], ["VOLVER AL MENÚ", EstadoJuego.volver_al_menu]]:
		var b := Button.new()
		b.text = opcion[0]
		b.custom_minimum_size = Vector2(0, 22)
		b.add_theme_font_override("font", f_negrita)
		b.add_theme_font_size_override("font_size", 10)
		b.add_theme_stylebox_override("normal", _caja(Color("ecdfc0"), MARCO, 2, 10, 3, 2))
		var sel := _caja(SELLO, MARCO, 2, 10, 3, 2)
		for e in ["hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(e, sel)
		b.add_theme_color_override("font_color", TINTA)
		for c in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(c, CREMA)
		b.pressed.connect(_elegir.bind(opcion[1]))
		b.mouse_entered.connect(b.grab_focus)
		v.add_child(b)
		_botones.append(b)

	# Aparece de a poco, sobre el héroe caído.
	tapa.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(velo, "color:a", 0.55, 0.6)
	t.tween_property(tapa, "modulate:a", 1.0, 0.6)
	_botones[0].grab_focus()

func _elegir(accion: Callable) -> void:
	for b in _botones:
		b.disabled = true
	accion.call()

func _unhandled_input(event: InputEvent) -> void:
	# W / S además de las flechas.
	if event.is_action_pressed("abajo"):
		_botones[1].grab_focus()
	elif event.is_action_pressed("arriba"):
		_botones[0].grab_focus()

func _label(texto: String, fuente: Font, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l

func _caja(fondo: Color, borde: Color, ancho: int, mh := 0, mv := 0, abajo_extra := 0) -> StyleBoxFlat:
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
