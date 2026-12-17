extends CanvasLayer

# Menú de pausa (ESC jugando, en el plataformero o en combate): un tomo con
# CONTINUAR, GUARDAR, CARGAR, OPCIONES y SALIR AL MENÚ.
# Lo abre EstadoJuego.abrir_pausa(), que también congela el juego.
#
# El menú principal reusa esta misma ventana para OPCIONES y CARGAR PARTIDA:
# con "solo" = "opciones" o "cargar" se abre directo en ese panel, no pausa
# nada y al volver emite "cerrado".

signal cerrado

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")
const PANEL_OPCIONES := preload("res://Escenas/Menus/Comun/panel_opciones.gd")
const PANEL_RANURAS := preload("res://Escenas/Menus/Comun/panel_ranuras.gd")

var solo := ""
var miniatura: Image = null      # captura del juego al pausar (para la ranura)

var _titulo: Label
var _subtitulo: Label
var _contenido: Control
var _ayuda: Label
var _panel: Control = null
var _botones: Array[Button] = []
var _confirmar_salida := false
var _boton_salir: Button

func _ready() -> void:
	layer = 60                      # sobre el HUD y el combate, debajo del fundido (100)
	process_mode = Node.PROCESS_MODE_ALWAYS

	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(raiz)
	var velo := ColorRect.new()
	velo.color = Color(0.03, 0.02, 0.05, 0.6)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(velo)

	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	var tapa := PanelContainer.new()
	tapa.add_theme_stylebox_override("panel", E.caja(E.CUERO, E.CUERO_OSCURO, 3, 8, 8, 4))
	centro.add_child(tapa)
	var hoja := PanelContainer.new()
	hoja.add_theme_stylebox_override("panel", E.caja(E.PERGAMINO, E.BORDE_HOJA, 2, 14, 8))
	hoja.custom_minimum_size = Vector2(340, 0)
	tapa.add_child(hoja)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	hoja.add_child(v)

	_titulo = E.titulo("PAUSA")
	v.add_child(_titulo)
	_subtitulo = E.etiqueta("", 8, E.TINTA_SUAVE)
	_subtitulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_subtitulo)
	var linea := ColorRect.new()
	linea.color = Color(E.SELLO, 0.6)
	linea.custom_minimum_size = Vector2(0, 2)
	v.add_child(linea)
	_contenido = VBoxContainer.new()
	v.add_child(_contenido)
	_ayuda = E.etiqueta("W / S: MOVER    ENTER: ELEGIR    ESC: VOLVER", 8, E.TINTA_SUAVE)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_ayuda)

	match solo:
		"opciones": _abrir_opciones()
		"cargar": _abrir_ranuras("cargar")
		_: _mostrar_principal()

# ---------------------------------------------------------------- páginas
func _limpiar() -> void:
	for hijo in _contenido.get_children():
		hijo.queue_free()
	_panel = null
	_botones.clear()

func _mostrar_principal() -> void:
	_limpiar()
	_titulo.text = "PAUSA"
	_subtitulo.text = "%s  ·  Tiempo %s%s" % [EstadoJuego.NOMBRE_REGION, PANEL_RANURAS._formato_tiempo(EstadoJuego.tiempo_jugado),
		"  ·  En combate" if EstadoJuego.en_combate() else ""]
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 5)
	_contenido.add_child(lista)
	var opciones := [
		["CONTINUAR", EstadoJuego.cerrar_pausa, true],
		["GUARDAR PARTIDA", _abrir_ranuras.bind("guardar"), EstadoJuego.puede_guardar()],
		["CARGAR PARTIDA", _abrir_ranuras.bind("cargar"), EstadoJuego.hay_partidas()],
		["OPCIONES", _abrir_opciones, true],
		["SALIR AL MENÚ", _salir, true],
	]
	for o in opciones:
		var b := E.boton(o[0], 22)
		b.pressed.connect(o[1])
		b.disabled = not o[2]
		lista.add_child(b)
		_botones.append(b)
	_boton_salir = _botones[-1]
	_confirmar_salida = false
	if EstadoJuego.en_combate():
		_ayuda.text = "En combate no se puede guardar.   ESC: CONTINUAR"
	else:
		_ayuda.text = "W / S: MOVER    ENTER: ELEGIR    ESC: CONTINUAR"
	_botones[0].grab_focus.call_deferred()

func _abrir_opciones() -> void:
	_limpiar()
	_titulo.text = "OPCIONES"
	_subtitulo.text = "Se guardan solas al volver."
	_ayuda.text = "W / S: MOVER    ESC: VOLVER"
	_panel = PANEL_OPCIONES.new()
	_panel.cerrado.connect(_volver)
	_contenido.add_child(_panel)
	_panel.enfocar.call_deferred()

func _abrir_ranuras(modo: String) -> void:
	_limpiar()
	_titulo.text = "GUARDAR PARTIDA" if modo == "guardar" else "CARGAR PARTIDA"
	_subtitulo.text = "Elegí una de las tres ranuras." if modo == "guardar" else "Lo que no guardaste se pierde."
	_ayuda.text = "W / S: MOVER    ENTER: ELEGIR    ESC: VOLVER"
	_panel = PANEL_RANURAS.new()
	_panel.modo = modo
	_panel.miniatura = miniatura
	_panel.cerrado.connect(_volver)
	_contenido.add_child(_panel)
	_panel.enfocar.call_deferred()

func _volver() -> void:
	if solo != "":
		cerrado.emit()
		queue_free()
	else:
		_mostrar_principal()

func _salir() -> void:
	if not _confirmar_salida:
		_confirmar_salida = true
		_boton_salir.text = "¿SALIR? LO NO GUARDADO SE PIERDE"
		return
	for b in _botones:
		b.disabled = true
	EstadoJuego.salir_al_menu_desde_pausa()

# ---------------------------------------------------------------- entrada
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		if _panel and _panel.has_method("atras"):
			_panel.atras()
		elif solo == "":
			EstadoJuego.cerrar_pausa()
		else:
			_volver()
	elif E.navegar_con_wasd(event, get_viewport()):
		pass
