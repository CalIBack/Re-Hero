extends RefCounted

# Piezas compartidas por los menús del herrero y de la lámpara: filas con
# niveles en puntos, animación de apertura/cierre, chispas al comprar y la
# decoración animada (brasas de la fragua, llama de la lámpara).

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")

const PUNTO_VACIO := Color("cbb68a")
const PUNTO_BORDE := Color("2a1d0c")

# Fila con nombre, puntos de nivel (uno por punto, hasta "maximo") y precio.
static func fila_mejora(icono: Texture2D, nombre: String, maximo: int, color: Color) -> Button:
	var b := E.boton("", 24)
	var fila := HBoxContainer.new()
	fila.set_anchors_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 4
	fila.offset_right = -8
	fila.offset_bottom = -2
	fila.add_theme_constant_override("separation", 6)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fila)
	if icono:
		var ico := TextureRect.new()
		ico.texture = icono
		ico.custom_minimum_size = Vector2(18, 18)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(ico)
	var l_nombre := E.etiqueta(nombre, 10, E.TINTA, E.FUENTE_NEGRITA)
	l_nombre.custom_minimum_size = Vector2(78, 0)
	l_nombre.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_nombre.size_flags_vertical = Control.SIZE_FILL
	fila.add_child(l_nombre)
	var puntos := HBoxContainer.new()
	puntos.add_theme_constant_override("separation", 2)
	puntos.alignment = BoxContainer.ALIGNMENT_CENTER
	puntos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	puntos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in maximo:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(6, 8)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.pivot_offset = Vector2(3, 4)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_theme_stylebox_override("panel", E.caja(PUNTO_VACIO, PUNTO_BORDE, 1))
		puntos.add_child(p)
	fila.add_child(puntos)
	var l_precio := E.etiqueta("", 10, E.TINTA, E.FUENTE_NEGRITA)
	l_precio.custom_minimum_size = Vector2(54, 0)
	l_precio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l_precio.size_flags_vertical = Control.SIZE_FILL
	l_precio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(l_precio)
	for l in [l_nombre, l_precio]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("puntos", puntos)
	b.set_meta("precio", l_precio)
	b.set_meta("color", color)
	b.set_meta("apagada", false)
	var pintar := func(foco: bool):
		var apagada: bool = b.get_meta("apagada")
		for l in [l_nombre, l_precio]:
			l.add_theme_color_override("font_color", E.CREMA if foco else (Color("8a7a5c") if apagada else E.TINTA))
	b.focus_entered.connect(pintar.bind(true))
	b.focus_exited.connect(pintar.bind(false))
	b.set_meta("pintar", pintar)
	return b

# Pinta los puntos llenos hasta "nivel" y el precio (o "MÁX.").
static func actualizar_fila(b: Button, nivel: int, precio: int, alcanza: bool, al_maximo: bool) -> void:
	var color: Color = b.get_meta("color")
	var puntos: HBoxContainer = b.get_meta("puntos")
	for i in puntos.get_child_count():
		var lleno := i < nivel
		(puntos.get_child(i) as Panel).add_theme_stylebox_override("panel",
			E.caja(color if lleno else PUNTO_VACIO, PUNTO_BORDE, 1))
	(b.get_meta("precio") as Label).text = "MÁX." if al_maximo else "%d ESQ." % precio
	b.set_meta("apagada", al_maximo or not alcanza)
	b.modulate.a = 1.0 if (alcanza and not al_maximo) else 0.65
	b.get_meta("pintar").call(b.has_focus())

# El punto recién ganado salta.
static func rebote_punto(b: Button, nivel: int) -> void:
	var puntos: HBoxContainer = b.get_meta("puntos")
	if nivel < 1 or nivel > puntos.get_child_count():
		return
	var p: Control = puntos.get_child(nivel - 1)
	p.scale = Vector2(1.9, 1.9)
	var t := p.create_tween()
	t.tween_property(p, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

# Apertura: el velo aparece y el tomo sube un poco mientras se aclara.
static func animar_apertura(capa: CanvasLayer) -> void:
	var raiz: Control = capa.get_child(0)
	raiz.modulate.a = 0.0
	var centro: Control = raiz.get_child(1)
	centro.position.y = 14
	var t := capa.create_tween().set_parallel()
	t.tween_property(raiz, "modulate:a", 1.0, 0.18)
	t.tween_property(centro, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

static func animar_cierre(capa: CanvasLayer, al_terminar: Callable) -> void:
	var raiz: Control = capa.get_child(0)
	var centro: Control = raiz.get_child(1)
	var t := capa.create_tween().set_parallel()
	t.tween_property(raiz, "modulate:a", 0.0, 0.14)
	t.tween_property(centro, "position:y", 10.0, 0.14)
	t.chain().tween_callback(al_terminar)

# Chispas que saltan desde "origen" (en coordenadas de "padre").
static func chispas(padre: Control, origen: Vector2, colores: Array, cantidad := 14) -> void:
	for i in cantidad:
		var c := ColorRect.new()
		c.color = colores.pick_random()
		c.size = Vector2(2, 2) if randf() < 0.7 else Vector2(3, 3)
		c.position = origen + Vector2(randf_range(-6, 6), randf_range(-3, 3))
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		padre.add_child(c)
		var destino := c.position + Vector2(randf_range(-40, 40), randf_range(-34, -6))
		var dur := randf_range(0.35, 0.65)
		var t := c.create_tween().set_parallel()
		t.tween_property(c, "position:x", destino.x, dur)
		t.tween_property(c, "position:y", destino.y, dur * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.chain().tween_property(c, "position:y", destino.y + 16, dur * 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(c, "modulate:a", 0.0, dur * 0.5)
		t.chain().tween_callback(c.queue_free)

# Destello que cubre la hoja un instante.
static func destello(sobre: Control, color: Color) -> void:
	var d := ColorRect.new()
	d.color = color
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sobre.add_child(d)
	var t := d.create_tween()
	t.tween_property(d, "modulate:a", 0.0, 0.4)
	t.tween_callback(d.queue_free)

static func sonar(capa: Node, sonido: AudioStream, tono := 1.0) -> void:
	if sonido == null:
		return
	var s := AudioStreamPlayer.new()
	s.stream = sonido
	s.pitch_scale = tono
	capa.add_child(s)
	s.play()
	s.finished.connect(s.queue_free)

# Brasas de la fragua: puntitos naranjas que suben titilando desde abajo.
class Brasas extends Control:
	var _brasas: Array = []
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
	func _nueva(al_azar: bool) -> Dictionary:
		return {"x": randf_range(0, maxf(size.x, 1)), "y": randf_range(0, size.y) if al_azar else size.y,
			"v": randf_range(8, 20), "vida": randf_range(0.6, 1.0), "fase": randf() * TAU}
	func _process(delta: float) -> void:
		if _brasas.is_empty() and size.x > 0:
			for i in 10:
				_brasas.append(_nueva(true))
		for b in _brasas:
			b.y -= b.v * delta
			b.vida -= delta * 0.5
			b.fase += delta * 9.0
			if b.y < 0 or b.vida <= 0:
				b.merge(_nueva(false), true)
				b.vida = randf_range(0.6, 1.0)
		queue_redraw()
	func _draw() -> void:
		for b in _brasas:
			var brillo := 0.6 + 0.4 * sin(b.fase)
			var c := Color("f28a2e").lerp(Color("ffd36b"), brillo * 0.6)
			c.a = clampf(b.vida, 0, 1) * (0.5 + 0.5 * brillo)
			draw_rect(Rect2(Vector2(roundf(b.x), roundf(b.y)), Vector2(2, 2)), c)

# Llama de la lámpara: forma de gota que se estira y titila.
class Llama extends Control:
	var _t := 0.0
	var avivar := 0.0     # sube al comprar y se apaga sola
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		process_mode = Node.PROCESS_MODE_ALWAYS
		custom_minimum_size = Vector2(16, 26)
	func _process(delta: float) -> void:
		_t += delta
		avivar = maxf(0.0, avivar - delta * 1.5)
		queue_redraw()
	func _draw() -> void:
		var base := Vector2(size.x / 2.0, size.y - 3)
		var alto := 13.0 + 2.0 * sin(_t * 7.0) + sin(_t * 13.0) + avivar * 6.0
		var ancho := 5.0 + 0.6 * sin(_t * 9.0) + avivar * 1.5
		var halo := Color("ffd36b")
		halo.a = 0.18 + 0.06 * sin(_t * 5.0) + avivar * 0.25
		draw_circle(base + Vector2(0, -alto * 0.4), ancho + 5.0 + avivar * 4.0, halo)
		var capas := [[Color("c2421d"), 1.0], [Color("f28a2e"), 0.75], [Color("ffe9a8"), 0.45]]
		for capa in capas:
			var h: float = alto * capa[1]
			var w: float = ancho * capa[1]
			var punta := base + Vector2(sin(_t * 6.0) * 1.5 * capa[1], -h)
			var puntos := PackedVector2Array([punta,
				base + Vector2(w, -h * 0.35), base + Vector2(w * 0.8, 0),
				base + Vector2(-w * 0.8, 0), base + Vector2(-w, -h * 0.35)])
			draw_colored_polygon(puntos, capa[0])
		draw_rect(Rect2(base + Vector2(-5, 0), Vector2(10, 3)), Color("2a1d0c"))
