extends VBoxContainer

# Las 3 ranuras de partida, para guardar (desde la pausa) o cargar (pausa y
# menú principal). Cada una muestra miniatura, pantalla, tiempo jugado y fecha.

signal cerrado

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")

var modo := "cargar"            # "guardar" o "cargar"
var miniatura: Image = null     # captura del juego para la ranura que se guarde

var _filas: Array[Button] = []
var _aviso: Label
var _confirmar := -1            # ranura ocupada que espera la segunda pulsación

func _ready() -> void:
	add_theme_constant_override("separation", 5)
	for r in range(1, EstadoJuego.RANURAS + 1):
		var b := E.boton("", 56)
		b.pressed.connect(_elegir.bind(r))
		b.focus_entered.connect(_pintar_foco.bind(b, true))
		b.focus_exited.connect(_pintar_foco.bind(b, false))
		add_child(b)
		_filas.append(b)
	_aviso = E.etiqueta("", 8, E.ROJO, E.FUENTE_NEGRITA)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_aviso)
	var volver := E.boton("VOLVER")
	volver.pressed.connect(func(): cerrado.emit())
	add_child(volver)
	_refrescar()

func enfocar() -> void:
	var r := EstadoJuego.ultima_ranura()
	for b in _filas:
		if not b.disabled and (r < 0 or _filas.find(b) == r - 1):
			b.grab_focus()
			return
	get_child(get_child_count() - 1).grab_focus()

func atras() -> bool:
	cerrado.emit()
	return true

func _refrescar() -> void:
	for i in _filas.size():
		_armar_fila(_filas[i], i + 1)

func _armar_fila(b: Button, r: int) -> void:
	for hijo in b.get_children():
		hijo.queue_free()
	var d := EstadoJuego.info_partida(r)
	b.disabled = modo == "cargar" and d.is_empty()

	var fila := HBoxContainer.new()
	fila.set_anchors_preset(Control.PRESET_FULL_RECT)
	fila.offset_left = 6
	fila.offset_right = -6
	fila.offset_top = 4
	fila.offset_bottom = -6
	fila.add_theme_constant_override("separation", 8)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(fila)

	# Miniatura (o un recuadro oscuro si no hay).
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", E.caja(Color("1b1424"), E.MARCO, 1))
	marco.custom_minimum_size = Vector2(66, 44)
	marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(marco)
	if not d.is_empty() and FileAccess.file_exists(EstadoJuego.ruta_miniatura(r)):
		var img := Image.load_from_file(ProjectSettings.globalize_path(EstadoJuego.ruta_miniatura(r)))
		if img:
			var tex := TextureRect.new()
			tex.texture = ImageTexture.create_from_image(img)
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			marco.add_child(tex)

	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	textos.alignment = BoxContainer.ALIGNMENT_CENTER
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(textos)
	if d.is_empty():
		textos.add_child(E.etiqueta("RANURA %d" % r, 10, E.TINTA, E.FUENTE_NEGRITA))
		textos.add_child(E.etiqueta("— vacía —", 8, E.TINTA_SUAVE))
	else:
		var pantalla := str(d.get("pantalla", "")).replace("Pantalla", "Pantalla ")
		textos.add_child(E.etiqueta("RANURA %d  ·  %s" % [r, str(d.get("region", "")).to_upper()], 10, E.TINTA, E.FUENTE_NEGRITA))
		textos.add_child(E.etiqueta("%s  ·  Tiempo %s" % [pantalla, _formato_tiempo(float(d.get("tiempo", 0)))], 8))
		var cuerpo := "Caballero" if not d.get("poseido", false) else "Cuerpo de " + str(d.get("kit_poseido", "")).replace("arana", "araña")
		var esquirlas := int(d.get("jugador", {}).get("esquirlas_alma", 0))
		textos.add_child(E.etiqueta("%s  ·  %d esquirlas  ·  %s" % [cuerpo, esquirlas, d.get("fecha", "")], 8, E.TINTA_SUAVE))
	for l in textos.get_children():
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.set_meta("textos", textos)
	_pintar_foco(b, b.has_focus())

# Con el fondo dorado del foco, el texto pasa a crema para que se lea.
func _pintar_foco(b: Button, con_foco: bool) -> void:
	if not b.has_meta("textos"):
		return
	var i := 0
	for l in (b.get_meta("textos") as Control).get_children():
		var color := E.CREMA if con_foco else (E.TINTA if i < 2 else E.TINTA_SUAVE)
		(l as Label).add_theme_color_override("font_color", color)
		i += 1

func _elegir(r: int) -> void:
	if modo == "cargar":
		for b in _filas:
			b.disabled = true
		EstadoJuego.cargar_partida(r)
		return
	if not EstadoJuego.info_partida(r).is_empty() and _confirmar != r:
		_confirmar = r
		_aviso.text = "La ranura %d ya tiene una partida. Pulsá otra vez para sobrescribirla." % r
		return
	_confirmar = -1
	if EstadoJuego.guardar_partida(r, miniatura):
		_aviso.text = "Partida guardada en la ranura %d." % r
	else:
		_aviso.text = "No se pudo guardar la partida."
	_refrescar()
	_filas[r - 1].grab_focus()

static func _formato_tiempo(segundos: float) -> String:
	var s := int(segundos)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]
