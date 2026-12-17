extends SceneTree

# Construye Escenas/Menus/MenuPrincipal.tscn a partir del diseño HTML del menú
# (Herramientas/fuentes/Menú principal medieval/Menu Inicio Medieval.dc.html).
# Es más confiable armar los nodos y estilos por código que escribir el .tscn a mano.
# La escena que genera se puede editar normalmente en Godot.
#
# ¡Ojo! Volver a correrlo PISA los cambios hechos a mano en la escena.
# Uso (desde la raíz del proyecto, con el proyecto ya importado):
#   Godot_console.exe --headless --path . -s Herramientas/construir_menu.gd

const RUTA_ESCENA := "res://Escenas/Menus/MenuPrincipal.tscn"
const RUTA_SCRIPT := "res://Escenas/Menus/menu_principal.gd"

# Tamaño mínimo de texto: por debajo de 10 px, en Pixelify Sans la "C" se ve como "O".
# Paleta del diseño
const TINTA := Color("3b2a1c")
const CUERO := Color("5e3020")
const CUERO_OSCURO := Color("1b0e08")
const COSTURA_CUERO := Color("a9673b")
const PERGAMINO := Color("ebd9b0")
const BORDE_PERGAMINO := Color("b79a6a")
const ORO := Color("e0b34a")
const ORO_CLARO := Color("e7cd94")
const SELLO := Color("8a6620")
const SELLO_OSCURO := Color("5d4210")
const MARCO := Color("2a1d0c")
const CREMA := Color("f2e4c2")
const ROJO := Color("8e1f1c")

var f_titulo: Font
var f_pixel: Font
var f_negrita: Font
var f_semi: Font
var raiz: Control
var unicos: Array[Node] = []

func _initialize() -> void:
	f_titulo = load("res://Tipografias/Jacquard24-Regular.ttf")
	f_pixel = load("res://Tipografias/PixelifySans.ttf")
	f_negrita = _variacion(700, "res://Tipografias/PixelifySans_Bold.tres")
	f_semi = _variacion(600, "res://Tipografias/PixelifySans_SemiBold.tres")

	raiz = Control.new()
	raiz.name = "MenuPrincipal"
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.set_script(load(RUTA_SCRIPT))

	_fondo()
	_portada()
	_libro()
	_barra_ayuda()
	_vineta()

	_asignar_dueno(raiz)
	for n in unicos:
		n.unique_name_in_owner = true
	var escena := PackedScene.new()
	var err := escena.pack(raiz)
	assert(err == OK)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://Escenas/Menus"))
	err = ResourceSaver.save(escena, RUTA_ESCENA)
	print("Escena guardada: ", RUTA_ESCENA, " (", err, ")")
	raiz.free()
	quit()

# ------------------------------------------------------------------ helpers
func _variacion(peso: int, ruta: String) -> Font:
	var v := FontVariation.new()
	v.base_font = f_pixel
	v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
	ResourceSaver.save(v, ruta)
	return load(ruta)

func _agregar(padre: Node, nodo: Node, nombre: String, unico := false) -> Node:
	nodo.name = nombre
	padre.add_child(nodo)
	if unico:
		unicos.append(nodo)
	if nodo is Control and not (nodo is BaseButton or nodo is Range):
		(nodo as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return nodo

func _asignar_dueno(n: Node) -> void:
	for h in n.get_children():
		h.owner = raiz
		_asignar_dueno(h)

func _caja(fondo: Color, borde: Color, ancho_borde: int, margen_h := 0, margen_v := 0, abajo_extra := 0) -> StyleBoxFlat:
	var c := StyleBoxFlat.new()
	c.bg_color = fondo
	c.border_color = borde
	c.set_border_width_all(ancho_borde)
	c.border_width_bottom = ancho_borde + abajo_extra
	c.content_margin_left = margen_h
	c.content_margin_right = margen_h
	c.content_margin_top = margen_v
	c.content_margin_bottom = margen_v
	return c

func _solo_borde(borde: Color, ancho: int) -> StyleBoxFlat:
	var c := _caja(Color.TRANSPARENT, borde, ancho)
	c.draw_center = false
	return c

func _label(padre: Node, nombre: String, texto: String, fuente: Font, tam: int, color: Color, unico := false) -> Label:
	var l: Label = _agregar(padre, Label.new(), nombre, unico)
	l.text = texto
	l.add_theme_font_override("font", fuente)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l

func _sombra(l: Label, color: Color, desplazamiento := 2) -> void:
	l.add_theme_color_override("font_shadow_color", color)
	l.add_theme_constant_override("shadow_offset_x", desplazamiento)
	l.add_theme_constant_override("shadow_offset_y", desplazamiento)

func _degradado(colores: Array, offsets: Array, radial := false, desde := Vector2(0.5, 0.5), hasta := Vector2(1.0, 0.5)) -> GradientTexture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray(colores)
	g.offsets = PackedFloat32Array(offsets)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	if radial:
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = desde
		t.fill_to = hasta
	else:
		t.fill_from = Vector2(0, 0)
		t.fill_to = Vector2(0, 1)
	return t

func _textura(padre: Node, nombre: String, tex: Texture2D, unico := false) -> TextureRect:
	var r: TextureRect = _agregar(padre, TextureRect.new(), nombre, unico)
	r.texture = tex
	if tex is GradientTexture2D:
		r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # sin "escalones" en los degradados
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	return r

func _mosaico(padre: Node, nombre: String, ruta: String, minimo := Vector2.ZERO) -> TextureRect:
	var r := _textura(padre, nombre, load(ruta))
	r.stretch_mode = TextureRect.STRETCH_TILE
	r.custom_minimum_size = minimo
	return r

func _rombo(padre: Node, nombre: String, color: Color, lado: float, borde := MARCO) -> Control:
	var c: Control = _agregar(padre, Control.new(), nombre)
	c.custom_minimum_size = Vector2(lado * 1.5, lado * 1.5)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for capa in [[borde, lado + 2.0], [color, lado]]:
		var r: ColorRect = _agregar(c, ColorRect.new(), "Borde" if capa[0] == borde else "Centro")
		r.color = capa[0]
		r.size = Vector2(capa[1], capa[1])
		r.pivot_offset = r.size / 2.0
		r.position = c.custom_minimum_size / 2.0 - r.size / 2.0
		r.rotation_degrees = 45.0
	return c

func _anclar(c: Control, izq: float, arr: float, der: float, aba: float, offsets := Rect2()) -> void:
	c.anchor_left = izq; c.anchor_top = arr; c.anchor_right = der; c.anchor_bottom = aba
	c.offset_left = offsets.position.x; c.offset_top = offsets.position.y
	c.offset_right = offsets.size.x; c.offset_bottom = offsets.size.y

# ------------------------------------------------------------------ partes
func _fondo() -> void:
	var f := _textura(raiz, "Fondo", _degradado([Color("2b2338"), Color("241c2e"), Color("15101c")], [0.0, 0.48, 1.0]))
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := _mosaico(raiz, "Muro", "res://Sprites/Menu/muro.png")
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.modulate.a = 0.5

	# Antorchas: halo + llama + soporte, a cada lado.
	for lado in ["Izq", "Der"]:
		var ancla := 0.055 if lado == "Izq" else 0.945
		var halo := _textura(raiz, "Halo" + lado, _degradado([Color(1, 0.6, 0.18, 0.35), Color(1, 0.6, 0.18, 0.0)], [0.0, 1.0], true, Vector2(0.5, 0.18), Vector2(0.5, 0.85)), true)
		_anclar(halo, ancla, 0.14, ancla, 0.14, Rect2(-41, 0, 41, 133))
		var llama := _textura(raiz, "Llama" + lado, _degradado([Color("fff0c0"), Color("ff9a2e"), Color("b4461a")], [0.0, 0.55, 1.0]), true)
		_anclar(llama, ancla, 0.16, ancla, 0.16, Rect2(-4, 0, 5, 13))
		var soporte: ColorRect = _agregar(raiz, ColorRect.new(), "Soporte" + lado)
		soporte.color = TINTA
		_anclar(soporte, ancla, 0.16, ancla, 0.16, Rect2(-8, 13, 8, 19))

	var p: CPUParticles2D = _agregar(raiz, CPUParticles2D.new(), "Brasas", true)
	p.amount = 16
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(373, 2)
	p.position = Vector2(373, 424)
	p.direction = Vector2(0, -1)
	p.spread = 6.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 9.0
	p.initial_velocity_max = 15.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 2.0
	p.color = Color("ff9a3c")
	var rampa := Gradient.new()
	rampa.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	rampa.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = rampa

func _portada() -> void:
	var portada: Control = _agregar(raiz, Control.new(), "Portada", true)
	_anclar(portada, 0.5, 0.5, 0.5, 0.5, Rect2(-110, -96, 110, 104))

	var tapa: PanelContainer = _agregar(portada, PanelContainer.new(), "TapaPortada", true)
	tapa.add_theme_stylebox_override("panel", _caja(CUERO, CUERO_OSCURO, 3, 14, 16, 4))
	_anclar(tapa, 0, 0, 1, 0, Rect2(10, 0, -10, 150))
	var interior: PanelContainer = _agregar(tapa, PanelContainer.new(), "BordeInterior")
	interior.add_theme_stylebox_override("panel", _solo_borde(COSTURA_CUERO, 2))
	var v: VBoxContainer = _agregar(interior, VBoxContainer.new(), "Contenido")
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	var gema := _rombo(v, "Gema", ORO, 16)
	gema.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var t := _label(v, "Titulo", "RE-HERO", f_titulo, 40, CREMA)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sombra(t, CUERO_OSCURO, 2)
	var s := _label(v, "Subtitulo", "CRÓNICA DE LA LLAMA", f_negrita, 10, ORO_CLARO)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var linea := _mosaico(v, "Linea", "res://Sprites/Menu/punteado_oro.png", Vector2(120, 2))
	linea.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	var cartel: PanelContainer = _agregar(portada, PanelContainer.new(), "Cartel", true)
	cartel.add_theme_stylebox_override("panel", _caja(Color("140e1c"), ORO_CLARO, 3, 10, 4))
	_anclar(cartel, 0.5, 0, 0.5, 0, Rect2(-88, 170, 88, 198))
	var ct := _label(cartel, "Texto", "PULSA CUALQUIER TECLA", f_negrita, 10, CREMA)
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _pagina(padre: Node, nombre: String, margen: int) -> PanelContainer:
	var p: PanelContainer = _agregar(padre, PanelContainer.new(), nombre)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _caja(PERGAMINO, BORDE_PERGAMINO, 2, margen, margen))
	return p

func _libro() -> void:
	var libro: Control = _agregar(raiz, Control.new(), "Libro", true)
	_anclar(libro, 0.08, 0.17, 0.92, 0.91)

	var tapa: Panel = _agregar(libro, Panel.new(), "Tapa")
	tapa.set_anchors_preset(Control.PRESET_FULL_RECT)
	tapa.add_theme_stylebox_override("panel", _caja(CUERO, CUERO_OSCURO, 3))
	var borde: Panel = _agregar(libro, Panel.new(), "BordeInterior")
	_anclar(borde, 0, 0, 1, 1, Rect2(4, 4, -4, -4))
	borde.add_theme_stylebox_override("panel", _solo_borde(COSTURA_CUERO, 2))

	var hojas: HBoxContainer = _agregar(libro, HBoxContainer.new(), "Hojas")
	_anclar(hojas, 0, 0, 1, 1, Rect2(9, 9, -9, -9))
	hojas.add_theme_constant_override("separation", 0)

	# ---- página izquierda: la lámina
	var izq := _pagina(hojas, "PaginaIzquierda", 8)
	var vi: VBoxContainer = _agregar(izq, VBoxContainer.new(), "Contenido")
	vi.add_theme_constant_override("separation", 5)
	var enc: HBoxContainer = _agregar(vi, HBoxContainer.new(), "Encabezado")
	enc.add_theme_constant_override("separation", 6)
	_rombo(enc, "Rombo", ROJO, 6)
	_label(enc, "Titulo", "LÁMINA", f_negrita, 10, TINTA)
	var li := _mosaico(enc, "Linea", "res://Sprites/Menu/punteado_pergamino.png", Vector2(0, 2))
	li.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	li.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var marco: PanelContainer = _agregar(vi, PanelContainer.new(), "Marco")
	marco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	marco.add_theme_stylebox_override("panel", _caja(Color("f0e0bb"), TINTA, 2, 3, 3))
	var recorte: Panel = _agregar(marco, Panel.new(), "Recorte")
	recorte.clip_contents = true
	recorte.add_theme_stylebox_override("panel", _caja(Color("8a6a44"), Color("8a6a44"), 0))
	var lam := _textura(recorte, "Lamina", load("res://Sprites/Menu/lamina_caballero.png"))
	lam.set_anchors_preset(Control.PRESET_FULL_RECT)
	lam.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var sombra := _textura(recorte, "Sombra", _degradado([Color(0.06, 0.05, 0.08, 0.18), Color(0.06, 0.05, 0.08, 0), Color(0.06, 0.05, 0.08, 0.5)], [0.0, 0.4, 1.0]))
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sumar := CanvasItemMaterial.new()
	sumar.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var a1 := _textura(recorte, "Aura1", _degradado([Color(0.67, 0.96, 1, 0.55), Color(0.35, 0.78, 0.94, 0.15), Color(0, 0, 0, 0)], [0.0, 0.55, 1.0], true, Vector2(0.5, 0.7), Vector2(0.5, 0.0)), true)
	_anclar(a1, 0.44, 0.0, 0.62, 0.36)
	a1.material = sumar
	var a2 := _textura(recorte, "Aura2", _degradado([Color(0.47, 0.84, 0.96, 0.22), Color(0, 0, 0, 0)], [0.0, 1.0], true), true)
	_anclar(a2, 0.32, 0.12, 0.74, 0.62)
	a2.material = sumar

	var pie: HBoxContainer = _agregar(vi, HBoxContainer.new(), "Pie")
	var cap := _label(pie, "Capitulo", "El Caballero de la Llama", f_titulo, 20, TINTA)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lm := _label(pie, "Lamina", "LÁM. I", f_negrita, 10, ROJO)
	lm.size_flags_vertical = Control.SIZE_SHRINK_END

	# ---- lomo con costura
	var lomo: PanelContainer = _agregar(hojas, PanelContainer.new(), "Lomo")
	lomo.custom_minimum_size = Vector2(16, 0)
	lomo.add_theme_stylebox_override("panel", _caja(Color("4f2716"), Color("2a140a"), 2, 0, 8))
	var costura := _mosaico(lomo, "Costura", "res://Sprites/Menu/costura.png", Vector2(2, 0))
	costura.size_flags_horizontal = Control.SIZE_SHRINK_CENTER

	# ---- página derecha: título, opciones y diálogo
	var der := _pagina(hojas, "PaginaDerecha", 11)
	var vd: VBoxContainer = _agregar(der, VBoxContainer.new(), "Contenido")
	vd.add_theme_constant_override("separation", 5)
	var tit := _label(vd, "Titulo", "RE-HERO", f_titulo, 40, TINTA)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sombra(tit, Color("c9a969"), 2)
	var sep: HBoxContainer = _agregar(vd, HBoxContainer.new(), "Separador")
	sep.custom_minimum_size = Vector2(170, 0)
	sep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for i in 3:
		if i == 1:
			_rombo(sep, "Sello", SELLO, 6)
		else:
			var l := _mosaico(sep, "Linea%d" % i, "res://Sprites/Menu/punteado_tinta.png", Vector2(0, 2))
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sub := _label(vd, "Subtitulo", "CRÓNICA DE LA LLAMA", f_semi, 10, TINTA)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var lista: VBoxContainer = _agregar(vd, VBoxContainer.new(), "ListaOpciones", true)
	lista.add_theme_constant_override("separation", 6)
	for i in 4:
		_boton_opcion(lista, "Opcion%d" % i)

	_panel_opciones(vd)

	var espacio: Control = _agregar(vd, Control.new(), "Espacio")
	espacio.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var caja: PanelContainer = _agregar(vd, PanelContainer.new(), "CajaDialogo")
	caja.custom_minimum_size = Vector2(0, 44)
	caja.add_theme_stylebox_override("panel", _caja(Color("dcc393"), MARCO, 3, 8, 5))
	var d := _label(caja, "Dialogo", "", f_semi, 10, TINTA, true)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# ---- cintas marcador (se mecen colgando del borde de arriba)
	_cinta(libro, "CintaRoja", Vector2(-3, -9), Color("a52a2a"), 10.0, 82.0)
	var ancla: Control = _agregar(libro, Control.new(), "AnclaCinta")
	_anclar(ancla, 1, 0, 1, 0, Rect2(-26, 0, -26, 0))
	_cinta(ancla, "CintaDorada", Vector2(0, -9), ORO, 8.0, 62.0)

func _boton_opcion(lista: Node, nombre: String) -> void:
	var b: Button = _agregar(lista, Button.new(), nombre)
	b.custom_minimum_size = Vector2(0, 21)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", f_negrita)
	b.add_theme_font_size_override("font_size", 10)
	var normal := _caja(Color("ecdfc0"), MARCO, 2, 22, 3, 2)
	var sel := _caja(SELLO, MARCO, 2, 26, 3, 2)
	var deshab := _caja(Color("d8c49a"), Color(MARCO, 0.6), 2, 22, 3, 2)
	var deshab_sel := _caja(Color("b49a68"), MARCO, 2, 26, 3, 2)
	for e in [["normal", normal], ["hover", sel], ["pressed", sel], ["focus", StyleBoxEmpty.new()], ["disabled", deshab]]:
		b.add_theme_stylebox_override(e[0], e[1])
	b.set_meta("estilo_normal", normal)
	b.set_meta("estilo_sel", sel)
	b.set_meta("estilo_deshab", deshab)
	b.set_meta("estilo_deshab_sel", deshab_sel)
	b.add_theme_color_override("font_color", TINTA)
	b.add_theme_color_override("font_disabled_color", Color(TINTA, 0.45))
	var marca: ColorRect = _agregar(b, ColorRect.new(), "Marca")
	marca.size = Vector2(6, 6)
	marca.pivot_offset = Vector2(3, 3)
	marca.rotation_degrees = 45
	marca.position = Vector2(9, 7)
	marca.color = Color(TINTA, 0.35)
	var pista := _label(b, "Pista", "", f_semi, 10, ROJO)
	_anclar(pista, 1, 0, 1, 1, Rect2(-60, 0, -8, 0))
	pista.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pista.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _panel_opciones(padre: Node) -> void:
	var panel: VBoxContainer = _agregar(padre, VBoxContainer.new(), "PanelOpciones", true)
	panel.add_theme_constant_override("separation", 6)
	var grab: Texture2D = load("res://Sprites/Menu/deslizador.png")
	var grab_on: Texture2D = load("res://Sprites/Menu/deslizador_activo.png")
	for fila in [["VOLUMEN GENERAL", "SliderGeneral"], ["MÚSICA", "SliderMusica"]]:
		_label(panel, "Etiqueta" + fila[1], fila[0], f_negrita, 10, TINTA)
		var s: HSlider = _agregar(panel, HSlider.new(), fila[1], true)
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = 0.05
		s.custom_minimum_size = Vector2(0, 14)
		var riel := _caja(Color("c9a969"), MARCO, 2, 0, 3)
		s.add_theme_stylebox_override("slider", riel)
		s.add_theme_stylebox_override("grabber_area", _caja(SELLO, MARCO, 2, 0, 3))
		s.add_theme_stylebox_override("grabber_area_highlight", _caja(Color("b0832a"), MARCO, 2, 0, 3))
		s.add_theme_icon_override("grabber", grab)
		s.add_theme_icon_override("grabber_highlight", grab_on)
		s.add_theme_stylebox_override("focus", _solo_borde(ROJO, 1))
	var volver: Button = _agregar(panel, Button.new(), "BotonVolver", true)
	volver.text = "VOLVER"
	volver.custom_minimum_size = Vector2(0, 21)
	volver.add_theme_font_override("font", f_negrita)
	volver.add_theme_font_size_override("font_size", 10)
	var sel := _caja(SELLO, MARCO, 2, 12, 3, 2)
	for e in ["normal", "hover", "pressed"]:
		volver.add_theme_stylebox_override(e, sel)
	volver.add_theme_stylebox_override("focus", _solo_borde(Color("ffe6a8"), 1))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		volver.add_theme_color_override(c, Color("f7ecd2"))

func _cinta(padre: Node, nombre: String, pos: Vector2, color: Color, ancho: float, largo: float) -> void:
	var cinta: Node2D = _agregar(padre, Node2D.new(), nombre, true)
	cinta.position = pos
	var puntos := PackedVector2Array([Vector2(0, 0), Vector2(ancho, 0), Vector2(ancho, largo * 0.9), Vector2(ancho / 2.0, largo), Vector2(0, largo * 0.9)])
	var contorno: Polygon2D = _agregar(cinta, Polygon2D.new(), "Contorno")
	var gordo := PackedVector2Array()
	for p in puntos:
		gordo.append(p + (p - Vector2(ancho / 2.0, largo / 2.0)).sign() * 1.5)
	contorno.polygon = gordo
	contorno.color = CUERO_OSCURO
	var relleno: Polygon2D = _agregar(cinta, Polygon2D.new(), "Relleno")
	relleno.polygon = puntos
	relleno.color = color
	var brillo: Polygon2D = _agregar(cinta, Polygon2D.new(), "Sombra")
	brillo.polygon = PackedVector2Array([Vector2(ancho - 3, 0), Vector2(ancho, 0), Vector2(ancho, largo * 0.9), Vector2(ancho - 3, largo * 0.88)])
	brillo.color = Color(0, 0, 0, 0.22)

func _barra_ayuda() -> void:
	var barra: PanelContainer = _agregar(raiz, PanelContainer.new(), "BarraAyuda")
	_anclar(barra, 0.5, 1, 0.5, 1, Rect2(-190, -26, 190, -8))
	barra.add_theme_stylebox_override("panel", _caja(Color("140e1c"), Color(ORO_CLARO, 0.9), 2, 8, 2))
	var t := _label(barra, "TextoAyuda", "ENTER O CLIC: ABRIR EL TOMO", f_negrita, 10, CREMA, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _vineta() -> void:
	var v := _textura(raiz, "Vineta", _degradado([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.03, 0.02, 0.05, 0.7)], [0.0, 0.55, 1.0], true, Vector2(0.5, 0.48), Vector2(1.05, 0.48)))
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
