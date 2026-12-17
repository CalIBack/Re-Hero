class_name HudCombate
extends Control

# Interfaz de la ventana de combate, con el mismo estilo que el menú principal
# (cuero, pergamino, fuentes Jacquard 24 y Pixelify Sans). Se arma por código.
# combate.gd sólo la usa a través de estas funciones:
#   configurar(kit_jugador, kit_enemigo, retrato_jugador, retrato_enemigo)
#   vida(es_jugador, hp, maximo)        defensa(es_jugador, icono_o_null)
#   mensaje(texto)                      cartel(texto)  /  ocultar_cartel()
#   turno(es_jugador)                   ventana(duracion)   (barra de tiempo)
#   habilidades(enfriamientos, maximos, habilitadas)
#   await preguntar_posesion(kit) -> bool   (pregunta + habilidades del cuerpo en un solo cartel)
#   ventana_fraccion(f)                 estados(es_jugador, texto)
#   mostrar_evento(texto, opciones) / tiempo_evento(f) / resaltar_opcion(dir) / ocultar_evento()
#   señal opcion_evento(dir) cuando se hace clic en una opción del rombo
#   consumible(tipo, i, icono, cantidad)  /  señal consumible_usado(tipo, i) al hacer clic
# Nada de esto pausa el combate: los eventos salen arriba (rombo) y la Inspiración
# es sólo un brillo en el personaje (lo maneja combate.gd con un shader).

signal _respuesta(valor)
signal opcion_evento(direccion)
signal consumible_usado(tipo, indice)     # clic en una poción o pergamino

const TIPOS_CONSUMIBLE := ["pocion", "pergamino"]
const COLOR_CONSUMIBLE := {"pocion": Color("8e1f1c"), "pergamino": Color("4a6fa5")}

const DIRECCIONES := ["arriba", "izquierda", "derecha", "abajo"]
const FLECHAS := {"arriba": "↑", "abajo": "↓", "izquierda": "←", "derecha": "→"}
# Colores del rombo (como el boceto del equipo): especial arriba, defensiva a la
# izquierda, ofensiva a la derecha, especial abajo.
const COLOR_ROMBO := {"arriba": Color("8e1f1c"), "izquierda": Color("e0b84a"), "derecha": Color("5f9a3a"), "abajo": Color("4aa3b5")}
const LADO_ROMBO := 22.0      # lado de cada rombito

const TINTA := Color("3b2a1c")
const CUERO := Color("5e3020")
const CUERO_OSCURO := Color("1b0e08")
const COSTURA := Color("a9673b")
const PERGAMINO := Color("ebd9b0")
const BORDE_PERGAMINO := Color("b79a6a")
const ORO := Color("e0b34a")
const SELLO := Color("8a6620")
const MARCO := Color("2a1d0c")
const ROJO := Color("8e1f1c")
const CREMA := Color("f2e4c2")
const VIDA_JUGADOR := Color("b8322b")
const VIDA_ENEMIGO := Color("6f8a2c")

var f_titulo: Font
var f_negrita: Font
var f_semi: Font

var _placas := {}            # es_jugador -> {barra, texto, estado}
var _texto_mensaje: Label
var _cartel: Label
var _turno_texto: Label
var _turno_barra: ProgressBar
var _tween_turno: Tween
var _ranuras: Array = []     # {boton, velo, numero}
var _velo_modal: ColorRect
var _caja_mensaje: PanelContainer
var _evento: Control           # rombo + opciones (arriba, centro)
var _evento_desc: PanelContainer
var _evento_barra: ProgressBar
var _evento_botones := {}     # dirección -> Button
var _evento_rombos := {}      # dirección -> ColorRect
var _consumibles := {}        # "pocion"/"pergamino" -> [{boton, cantidad}]

func _init() -> void:
	f_titulo = load("res://Tipografias/Jacquard24-Regular.ttf")
	f_negrita = load("res://Tipografias/PixelifySans_Bold.tres")
	f_semi = load("res://Tipografias/PixelifySans_SemiBold.tres")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

# ------------------------------------------------------------------ armado
func configurar(kit_jugador: Dictionary, kit_enemigo: Dictionary, retrato_jugador: Texture2D, retrato_enemigo: Texture2D, nombre_jugador: String) -> void:
	_placa(true, nombre_jugador, retrato_jugador)
	_placa(false, kit_enemigo["nombre"], retrato_enemigo)
	_armar_turno()
	_armar_mensaje()
	_armar_habilidades(kit_jugador)
	_cartel = _label("", f_titulo, 40, CREMA)
	_cartel.add_theme_color_override("font_shadow_color", CUERO_OSCURO)
	_cartel.add_theme_constant_override("shadow_offset_x", 3)
	_cartel.add_theme_constant_override("shadow_offset_y", 3)
	_cartel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cartel.offset_top = 110
	_cartel.offset_left = -200
	_cartel.offset_right = 200
	_cartel.hide()
	add_child(_cartel)

func _placa(es_jugador: bool, nombre: String, retrato: Texture2D) -> void:
	var placa := PanelContainer.new()
	placa.add_theme_stylebox_override("panel", _caja(CUERO, CUERO_OSCURO, 3, 5, 4, 3))
	if es_jugador:
		placa.position = Vector2(8, 8)
	else:
		placa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		placa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		placa.offset_left = -8
		placa.offset_right = -8
		placa.offset_top = 8
	add_child(placa)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	placa.add_child(fila)
	# Retrato en un marco de pergamino.
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", _caja(Color("241c2e"), ORO, 2, 1, 1))
	var foto := TextureRect.new()
	foto.texture = retrato
	foto.custom_minimum_size = Vector2(34, 34)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	foto.flip_h = es_jugador          # el jugador mira a la derecha
	marco.add_child(foto)
	var datos := VBoxContainer.new()
	datos.add_theme_constant_override("separation", 2)
	var nombre_l := _label(nombre.to_upper(), f_negrita, 10, CREMA)
	nombre_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if es_jugador else HORIZONTAL_ALIGNMENT_RIGHT
	datos.add_child(nombre_l)
	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(150, 10)
	barra.show_percentage = false
	barra.fill_mode = ProgressBar.FILL_BEGIN_TO_END if es_jugador else ProgressBar.FILL_END_TO_BEGIN
	barra.add_theme_stylebox_override("background", _caja(Color("2a1414"), MARCO, 2))
	var relleno := _caja(VIDA_JUGADOR if es_jugador else VIDA_ENEMIGO, Color(0, 0, 0, 0), 0)
	relleno.border_width_top = 2
	relleno.border_color = Color(1, 1, 1, 0.25)
	barra.add_theme_stylebox_override("fill", relleno)
	datos.add_child(barra)
	var abajo := HBoxContainer.new()
	abajo.alignment = BoxContainer.ALIGNMENT_BEGIN if es_jugador else BoxContainer.ALIGNMENT_END
	var texto := _label("", f_semi, 10, ORO)
	var estado := TextureRect.new()
	estado.custom_minimum_size = Vector2(14, 14)
	estado.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	estado.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if es_jugador:
		abajo.add_child(texto); abajo.add_child(estado)
	else:
		abajo.add_child(estado); abajo.add_child(texto)
	datos.add_child(abajo)
	if es_jugador:
		fila.add_child(marco); fila.add_child(datos)
	else:
		fila.add_child(datos); fila.add_child(marco)
	var estados_l := _label("", f_negrita, 10, Color("ffd27a"))
	estados_l.add_theme_color_override("font_outline_color", Color.BLACK)
	estados_l.add_theme_constant_override("outline_size", 3)
	estados_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if es_jugador else HORIZONTAL_ALIGNMENT_RIGHT
	datos.add_child(estados_l)
	_placas[es_jugador] = {"barra": barra, "texto": texto, "estado": estado, "estados": estados_l}

# Cronómetro de turnos: abajo, justo encima de la barra de habilidades.
func _armar_turno() -> void:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", _caja(PERGAMINO, MARCO, 3, 10, 3, 2))
	caja.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caja.offset_left = -80
	caja.offset_right = 80
	caja.offset_bottom = -82
	caja.offset_top = -82
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(caja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	caja.add_child(v)
	_turno_texto = _label("", f_titulo, 20, TINTA)
	v.add_child(_turno_texto)
	_turno_barra = ProgressBar.new()
	_turno_barra.custom_minimum_size = Vector2(130, 6)
	_turno_barra.show_percentage = false
	_turno_barra.max_value = 1.0
	_turno_barra.step = 0.0
	_turno_barra.value = 1.0
	_turno_barra.add_theme_stylebox_override("background", _caja(Color("c9a969"), MARCO, 1))
	v.add_child(_turno_barra)

func _armar_mensaje() -> void:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", _caja(Color("dcc393"), MARCO, 2, 8, 3))
	caja.set_anchors_preset(Control.PRESET_CENTER_TOP)
	caja.offset_left = -180
	caja.offset_right = 180
	caja.offset_top = 12
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	add_child(caja)
	_caja_mensaje = caja
	_texto_mensaje = _label("", f_semi, 10, TINTA)
	caja.add_child(_texto_mensaje)

func _armar_habilidades(kit: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _caja(CUERO, CUERO_OSCURO, 3, 10, 5, 3))
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -6
	panel.offset_top = -6
	add_child(panel)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	panel.add_child(fila)
	for i in kit["habilidades"].size():
		var h: Dictionary = kit["habilidades"][i]
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		fila.add_child(col)
		var boton := TextureButton.new()
		boton.texture_normal = KitsCombate.icono(h)
		boton.custom_minimum_size = Vector2(40, 40)
		boton.ignore_texture_size = true
		boton.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		boton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		boton.tooltip_text = "%s\n%s" % [h["nombre"], h["desc"]]
		if i == 0:
			boton.tooltip_text += "\n(Cierra tu turno. Sale solo cuando se termina la ventana.)"
		col.add_child(boton)
		# Enfriamiento: un velo oscuro que se va retirando de arriba hacia abajo.
		var velo := ColorRect.new()
		velo.color = Color(0.05, 0.03, 0.06, 0.72)
		velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boton.add_child(velo)
		var numero := _label("", f_negrita, 14, CREMA)
		numero.add_theme_color_override("font_outline_color", Color.BLACK)
		numero.add_theme_constant_override("outline_size", 4)
		numero.set_anchors_preset(Control.PRESET_FULL_RECT)
		numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		boton.add_child(numero)
		var nombre := _label(h["nombre"].to_upper(), f_negrita, 10, CREMA)
		nombre.custom_minimum_size = Vector2(84, 0)
		col.add_child(nombre)
		_ranuras.append({"boton": boton, "velo": velo, "numero": numero})
		boton.focus_mode = Control.FOCUS_NONE     # Espacio es el crítico: que no "apriete" el último botón clickeado
	_armar_consumibles(fila)

# Consumibles: pociones arriba y pergaminos abajo, a la derecha de
# las habilidades. Todavía no hay objetos en el juego: las ranuras quedan vacías y
# listas (ver consumible()). Se usan con clic.
func _armar_consumibles(fila: HBoxContainer) -> void:
	var linea := ColorRect.new()
	linea.color = CUERO_OSCURO
	linea.custom_minimum_size = Vector2(2, 0)
	fila.add_child(linea)
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.add_theme_constant_override("h_separation", 6)
	grilla.add_theme_constant_override("v_separation", 6)
	grilla.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(grilla)
	for tipo in TIPOS_CONSUMIBLE:
		_consumibles[tipo] = []
		for i in 3:
			var b := TextureButton.new()
			b.custom_minimum_size = Vector2(28, 28)
			b.ignore_texture_size = true
			b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			b.focus_mode = Control.FOCUS_NONE
			var fondo := Panel.new()
			fondo.add_theme_stylebox_override("panel", _caja(CUERO_OSCURO.lerp(CUERO, 0.35), MARCO, 1))
			fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
			fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fondo.show_behind_parent = true
			b.add_child(fondo)
			var cantidad := _label("", f_negrita, 9, CREMA)
			cantidad.add_theme_color_override("font_outline_color", Color.BLACK)
			cantidad.add_theme_constant_override("outline_size", 3)
			cantidad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			cantidad.position = Vector2(16, 16)
			b.add_child(cantidad)
			var velo := ColorRect.new()           # enfriamiento, como en las habilidades
			velo.color = Color(0.05, 0.03, 0.06, 0.72)
			velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			velo.size = Vector2(28, 0)
			b.add_child(velo)
			var numero := _label("", f_negrita, 11, CREMA)
			numero.add_theme_color_override("font_outline_color", Color.BLACK)
			numero.add_theme_constant_override("outline_size", 3)
			numero.size = Vector2(28, 28)
			numero.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			numero.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			b.add_child(numero)
			var marca := ColorRect.new()          # tira de color: rojo = poción, azul = pergamino
			marca.color = COLOR_CONSUMIBLE[tipo]
			marca.size = Vector2(28, 3)
			marca.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(marca)
			b.pressed.connect(func(): consumible_usado.emit(tipo, i))
			grilla.add_child(b)
			_consumibles[tipo].append({"boton": b, "cantidad": cantidad, "velo": velo, "numero": numero})
			consumible(tipo, i, null, 0)

# Muestra lo que hay en una ranura de consumible (icono null o cantidad 0 = vacía).
func consumible(tipo: String, i: int, icono: Texture2D, cantidad: int, nombre := "") -> void:
	var r: Dictionary = _consumibles[tipo][i]
	var b: TextureButton = r["boton"]
	var vacia := icono == null or cantidad <= 0
	b.texture_normal = null if vacia else icono
	b.modulate = Color(1, 1, 1, 0.75) if vacia else Color.WHITE
	r["cantidad"].text = "" if vacia or cantidad == 1 else str(cantidad)
	var que := "Poción" if tipo == "pocion" else "Pergamino"
	b.tooltip_text = "%s: vacío" % que if vacia else "%s x%d" % [nombre, cantidad]

# Enfriamiento de un tipo de consumible (todas sus ranuras): velo y segundos.
func enfriamiento_consumible(tipo: String, resto: float, maximo: float) -> void:
	var frac := clampf(resto / maxf(maximo, 0.01), 0.0, 1.0)
	for r in _consumibles[tipo]:
		r["velo"].size = Vector2(28, 28 * frac)
		r["numero"].text = str(ceili(resto)) if resto > 0.0 else ""
		r["boton"].disabled = resto > 0.0

# ------------------------------------------------------------------ actualizar
func vida(es_jugador: bool, hp: int, maximo: int) -> void:
	var p: Dictionary = _placas[es_jugador]
	p["barra"].max_value = maximo
	var t := create_tween()
	t.tween_property(p["barra"], "value", float(hp), 0.25)
	p["texto"].text = "%d / %d" % [hp, maximo]

func defensa(es_jugador: bool, icono: Texture2D) -> void:
	_placas[es_jugador]["estado"].texture = icono

func mensaje(texto: String) -> void:
	_texto_mensaje.text = texto

func cartel(texto: String) -> void:
	_cartel.text = texto
	_cartel.show()

func ocultar_cartel() -> void:
	_cartel.hide()

func turno(es_jugador: bool) -> void:
	if _tween_turno:
		_tween_turno.kill()
	_turno_texto.text = "Tu turno" if es_jugador else "Turno enemigo"
	_turno_texto.add_theme_color_override("font_color", TINTA if es_jugador else ROJO)
	_turno_barra.add_theme_stylebox_override("fill", _caja(SELLO if es_jugador else ROJO, Color(0, 0, 0, 0), 0))
	_turno_barra.value = 1.0

# Al terminar el combate el cartel de turno muestra el resultado.
func resultado(texto: String, gano: bool) -> void:
	if _tween_turno:
		_tween_turno.kill()
	_turno_texto.text = texto
	_turno_texto.add_theme_color_override("font_color", SELLO if gano else ROJO)
	_turno_barra.value = 0.0

func ventana(duracion: float) -> void:
	if _tween_turno:
		_tween_turno.kill()
	_turno_barra.value = 1.0
	_tween_turno = create_tween()
	_tween_turno.tween_property(_turno_barra, "value", 0.0, duracion)

# La barra del cartel de turno muestra cuánto queda de la ventana (la maneja
# combate.gd porque se congela durante las animaciones, los eventos y la Inspiración).
func ventana_fraccion(f: float) -> void:
	if _tween_turno:
		_tween_turno.kill()
	_turno_barra.value = clampf(f, 0.0, 1.0)

func turno_texto(texto: String) -> void:
	_turno_texto.text = texto

# Estados activos (aturdido, expuesto, furia...) debajo de la vida.
func estados(es_jugador: bool, texto: String) -> void:
	_placas[es_jugador]["estados"].text = texto

# ------------------------------------------------------------------ eventos
# Arriba al centro: el rombo con las opciones a sus lados (estilo rol). Más abajo,
# la descripción del evento con su barra de tiempo. El combate sigue mientras tanto.
# opciones: {"izquierda": {"texto"}, "derecha": {...}, "abajo": {...}, "arriba": {...}}
func mostrar_evento(texto: String, opciones: Dictionary) -> void:
	ocultar_evento()
	_caja_mensaje.hide()
	_evento = Control.new()
	_evento.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_evento.offset_top = 62
	_evento.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_evento)
	# Rombo de 4 rombitos (girados 45°) alrededor del centro.
	var d := LADO_ROMBO * 0.75
	var centros := {"arriba": Vector2(0, -d), "izquierda": Vector2(-d, 0), "derecha": Vector2(d, 0), "abajo": Vector2(0, d)}
	for dir in DIRECCIONES:
		var r := ColorRect.new()
		r.size = Vector2(LADO_ROMBO, LADO_ROMBO)
		r.pivot_offset = r.size / 2.0
		r.position = centros[dir] - r.size / 2.0
		r.rotation = PI / 4.0
		r.color = COLOR_ROMBO[dir] if opciones.has(dir) else Color(0.18, 0.14, 0.12, 0.85)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_evento.add_child(r)
		_evento_rombos[dir] = r
	# Opciones: cajas con el texto en mayúsculas al costado de su rombito.
	_evento_botones.clear()
	for dir in DIRECCIONES:
		if not opciones.has(dir):
			continue
		var b := _boton_libro(opciones[dir]["texto"])
		b.add_theme_font_size_override("font_size", 12)
		b.add_theme_stylebox_override("normal", _caja(COLOR_ROMBO[dir].lerp(PERGAMINO, 0.55), MARCO, 2, 8, 2, 2))
		b.tooltip_text = opciones[dir].get("desc", "")
		b.pressed.connect(func(): opcion_evento.emit(dir))
		b.focus_mode = Control.FOCUS_NONE
		_evento.add_child(b)
		b.reset_size()
		var tam := b.get_combined_minimum_size()
		match dir:
			"izquierda": b.position = Vector2(-d - LADO_ROMBO - tam.x, -tam.y / 2.0)
			"derecha": b.position = Vector2(d + LADO_ROMBO, -tam.y / 2.0)
			"abajo": b.position = Vector2(-tam.x / 2.0, d + LADO_ROMBO * 0.9)
			"arriba": b.position = Vector2(-tam.x / 2.0, -d - LADO_ROMBO * 0.9 - tam.y)
		_evento_botones[dir] = b
	# Descripción, más abajo, con la barra de tiempo.
	_evento_desc = PanelContainer.new()
	_evento_desc.add_theme_stylebox_override("panel", _caja(Color("f4ead2"), MARCO, 2, 14, 5))
	_evento_desc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_evento_desc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_evento_desc.offset_top = 150
	add_child(_evento_desc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_evento_desc.add_child(v)
	v.add_child(_label(texto, f_negrita, 16, TINTA))
	_evento_barra = _barra_tiempo(ROJO)
	v.add_child(_evento_barra)

func tiempo_evento(f: float) -> void:
	if _evento_barra:
		_evento_barra.value = clampf(f, 0.0, 1.0)

# La opción elegida se ilumina un momento.
func resaltar_opcion(dir: String) -> void:
	if _evento_botones.has(dir):
		_evento_botones[dir].add_theme_stylebox_override("normal", _caja(SELLO, MARCO, 2, 8, 2, 2))
		_evento_botones[dir].add_theme_color_override("font_color", Color("f7ecd2"))
	if _evento_rombos.has(dir):
		_evento_rombos[dir].color = Color.WHITE

func ocultar_evento() -> void:
	if _evento:
		_evento.queue_free()
		_evento = null
	if _evento_desc:
		_evento_desc.queue_free()
		_evento_desc = null
	_evento_barra = null
	_evento_botones.clear()
	_evento_rombos.clear()
	if _caja_mensaje:
		_caja_mensaje.show()

func _barra_tiempo(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.custom_minimum_size = Vector2(160, 6)
	b.show_percentage = false
	b.max_value = 1.0
	b.step = 0.0
	b.value = 1.0
	b.add_theme_stylebox_override("background", _caja(Color("c9a969"), MARCO, 1))
	b.add_theme_stylebox_override("fill", _caja(color, Color(0, 0, 0, 0), 0))
	return b

func habilidades(enfriamientos: Array, maximos: Array, habilitadas: bool) -> void:
	for i in _ranuras.size():
		var r: Dictionary = _ranuras[i]
		var resto: float = enfriamientos[i]
		var frac := clampf(resto / maxf(maximos[i], 0.01), 0.0, 1.0)
		var b: TextureButton = r["boton"]
		r["velo"].position = Vector2.ZERO
		r["velo"].size = Vector2(b.size.x, b.size.y * frac)
		r["numero"].text = str(ceili(resto)) if resto > 0.0 else ""
		b.disabled = resto > 0.0 or not habilitadas
		b.modulate = Color.WHITE if habilitadas else Color(0.6, 0.6, 0.6)

func boton(i: int) -> TextureButton:
	return _ranuras[i]["boton"]

# ------------------------------------------------------------------ posesión
# Un solo cartel: la pregunta y, debajo, las habilidades que ganás si lo poseés.
func preguntar_posesion(kit: Dictionary) -> bool:
	var v := _libro("¿Poseer el cuerpo?")
	var t := _label("El cuerpo de %s quedó sin alma. Podés tomarlo y pelear con sus habilidades; tu cuerpo actual quedará tirado." % kit["nombre"], f_semi, 10, TINTA)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(270, 0)
	v.add_child(t)
	var linea := ColorRect.new()
	linea.color = Color(SELLO, 0.6)
	linea.custom_minimum_size = Vector2(0, 2)
	v.add_child(linea)
	var sub := _label("SUS HABILIDADES", f_negrita, 10, SELLO)
	v.add_child(sub)
	_filas_habilidades(v, kit)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	v.add_child(botones)
	var si := _boton_libro("POSEER")
	var no := _boton_libro("DEJARLO")
	for b in [si, no]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		botones.add_child(b)
	si.pressed.connect(func(): _respuesta.emit(true))
	no.pressed.connect(func(): _respuesta.emit(false))
	si.focus_neighbor_right = si.get_path_to(no)
	no.focus_neighbor_left = no.get_path_to(si)
	si.grab_focus()
	var eleccion: bool = await _respuesta
	_cerrar_libro()
	return eleccion

# Ícono, nombre y descripción de cada habilidad del kit (cartel de posesión).
func _filas_habilidades(v: VBoxContainer, kit: Dictionary) -> void:
	for i in kit["habilidades"].size():
		var h: Dictionary = kit["habilidades"][i]
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 8)
		var icono := TextureRect.new()
		icono.texture = KitsCombate.icono(h)
		icono.custom_minimum_size = Vector2(26, 26)
		icono.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icono.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fila.add_child(icono)
		var textos := VBoxContainer.new()
		textos.add_theme_constant_override("separation", 0)
		var n := _label(h["nombre"].to_upper(), f_negrita, 10, ROJO)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		textos.add_child(n)
		var d := _label(h.get("desc", ""), f_semi, 9, TINTA)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(236, 0)
		textos.add_child(d)
		fila.add_child(textos)
		v.add_child(fila)

func _libro(titulo: String) -> VBoxContainer:
	_velo_modal = ColorRect.new()
	_velo_modal.color = Color(0.03, 0.02, 0.05, 0.55)
	_velo_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_velo_modal)
	var tapa := PanelContainer.new()
	tapa.add_theme_stylebox_override("panel", _caja(CUERO, CUERO_OSCURO, 3, 8, 8, 4))
	tapa.set_anchors_preset(Control.PRESET_CENTER)
	tapa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tapa.grow_vertical = Control.GROW_DIRECTION_BOTH
	_velo_modal.add_child(tapa)
	var hoja := PanelContainer.new()
	hoja.add_theme_stylebox_override("panel", _caja(PERGAMINO, BORDE_PERGAMINO, 2, 12, 10))
	tapa.add_child(hoja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	hoja.add_child(v)
	var t := _label(titulo, f_titulo, 30, TINTA)
	t.add_theme_color_override("font_shadow_color", Color("c9a969"))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 2)
	v.add_child(t)
	return v

func _cerrar_libro() -> void:
	if _velo_modal:
		_velo_modal.queue_free()
		_velo_modal = null

func _boton_libro(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 22)
	b.add_theme_font_override("font", f_negrita)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_stylebox_override("normal", _caja(Color("ecdfc0"), MARCO, 2, 10, 3, 2))
	var sel := _caja(SELLO, MARCO, 2, 10, 3, 2)
	for e in ["hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(e, sel)
	b.add_theme_color_override("font_color", TINTA)
	for c in ["font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color("f7ecd2"))
	b.mouse_entered.connect(b.grab_focus)
	return b

# ------------------------------------------------------------------ helpers
func _label(texto: String, fuente: Font, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
