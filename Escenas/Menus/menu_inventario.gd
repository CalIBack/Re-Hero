extends CanvasLayer

# Inventario del espíritu (TAB en el plataformero): pociones y pergaminos con
# su cantidad y descripción. Las pociones de vida se pueden beber acá; el resto
# se usa en combate. Lo abre EstadoJuego.abrir_inventario(), que pausa el juego.

signal cerrado

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")
const OBJETOS := preload("res://Escenas/Objetos/objetos.gd")

var _filas := {}            # id -> Button
var _desc: Label
var _aviso: Label
var _resumen: Label
var _jugador: Node = null

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	var escena := get_tree().current_scene
	_jugador = escena.get_node_or_null("Jugador") if escena else null

	var v := E.tomo(self, 330)
	v.add_child(E.titulo("INVENTARIO"))
	_resumen = E.etiqueta("", 8, E.TINTA_SUAVE)
	_resumen.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_resumen)
	v.add_child(E.separador())

	for grupo in [["POCIONES", OBJETOS.POCIONES], ["PERGAMINOS", OBJETOS.PERGAMINOS]]:
		v.add_child(E.etiqueta(grupo[0], 8, E.ROJO, E.FUENTE_NEGRITA))
		for id in grupo[1]:
			var b := E.fila_objeto(OBJETOS.icono(id), OBJETOS.dato(id).nombre, "")
			b.focus_entered.connect(_mostrar_desc.bind(id))
			b.mouse_entered.connect(_mostrar_desc.bind(id))
			b.pressed.connect(_usar.bind(id))
			v.add_child(b)
			_filas[id] = b

	var caja_desc := PanelContainer.new()
	caja_desc.add_theme_stylebox_override("panel", E.caja(Color("e3cf9f"), E.BORDE_HOJA, 1, 6, 4))
	caja_desc.custom_minimum_size = Vector2(0, 34)
	v.add_child(caja_desc)
	_desc = E.etiqueta("", 8)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja_desc.add_child(_desc)
	_aviso = E.etiqueta("", 8, E.ROJO, E.FUENTE_NEGRITA)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_aviso)
	var volver := E.boton("VOLVER")
	volver.pressed.connect(_cerrar)
	v.add_child(volver)
	var ayuda := E.etiqueta("ENTER: BEBER POCIÓN DE VIDA    TAB / ESC: CERRAR", 8, E.TINTA_SUAVE)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ayuda)

	_refrescar()
	_filas[OBJETOS.POCIONES[0]].grab_focus.call_deferred()

func _refrescar() -> void:
	for id in _filas:
		var n := EstadoJuego.cantidad_objeto(id)
		var b: Button = _filas[id]
		(b.get_meta("derecha") as Label).text = "x %d" % n
		b.modulate.a = 1.0 if n > 0 else 0.6
		b.get_meta("pintar").call(b.has_focus())
	if _jugador:
		_resumen.text = "Vida %d / %d    ·    %d esquirlas    ·    %d llaves" % [
			_jugador.hp_actual, _jugador.hp_maximo, _jugador.esquirlas_alma, _jugador.llaves]

func _mostrar_desc(id: String) -> void:
	_desc.text = OBJETOS.dato(id).desc
	_aviso.text = ""

func _usar(id: String) -> void:
	var cura: int = OBJETOS.dato(id).get("efecto", {}).get("cura", 0)
	if cura <= 0:
		_aviso.text = "Eso solo sirve en combate."
	elif EstadoJuego.cantidad_objeto(id) <= 0:
		_aviso.text = "No te queda ninguna. Slix vende."
	elif _jugador == null or _jugador.hp_actual >= _jugador.hp_maximo:
		_aviso.text = "Ya tenés la vida llena."
	else:
		EstadoJuego.usar_objeto(id)
		_jugador.hp_actual = mini(_jugador.hp_actual + cura, _jugador.hp_maximo)
		_jugador.vida_cambiada.emit(_jugador.hp_actual, _jugador.hp_maximo)
		_aviso.text = "+%d de vida." % cura
	_refrescar()

func _cerrar() -> void:
	cerrado.emit()
	queue_free()

# TAB también mueve el foco en la GUI: se lee acá, antes que ella.
func _input(event: InputEvent) -> void:
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa") or event.is_action_pressed("inventario"):
		get_viewport().set_input_as_handled()
		_cerrar()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		E.navegar_con_wasd(event, get_viewport())
