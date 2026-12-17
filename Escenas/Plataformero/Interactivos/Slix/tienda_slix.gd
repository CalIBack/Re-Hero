extends CanvasLayer

# Tienda de Slix: retrato y charla a la izquierda, mercadería a la derecha.
# ENTER compra uno. Cada compra suma confianza; con 3 y con 6 compras baja los
# precios (EstadoJuego.descuento_slix). Pausa el juego mientras está abierta.

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")
const OBJETOS := preload("res://Escenas/Objetos/objetos.gd")
const RETRATO_PROVISORIO := preload("res://Escenas/Combate/Duende/duende_combate_frames.tres")

const FRASES_COMPRA := [
	"¡Je! Trato hecho.",
	"Esquirlas contantes y sonantes. Me gusta.",
	"No hay devoluciones, ¿eh?",
	"Gran elección. Bueno, todas son grandes elecciones.",
]

var jugador: Node = null
var retrato: Texture2D = null

var _filas := {}
var _dialogo: Label
var _desc: Label
var _esquirlas: Label

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	EstadoJuego.pausar_musica(true)

	var v := E.tomo(self, 470)
	v.add_child(E.titulo("EL PUESTO DE SLIX"))
	_esquirlas = E.etiqueta("", 9, E.TINTA, E.FUENTE_NEGRITA)
	_esquirlas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_esquirlas)
	v.add_child(E.separador())

	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 10)
	v.add_child(cuerpo)

	# --- Slix: retrato y lo que dice ---
	var izq := VBoxContainer.new()
	izq.custom_minimum_size = Vector2(130, 0)
	izq.add_theme_constant_override("separation", 4)
	cuerpo.add_child(izq)
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", E.caja(Color("1b1424"), E.MARCO, 2))
	marco.custom_minimum_size = Vector2(130, 96)
	izq.add_child(marco)
	var cara := TextureRect.new()
	cara.texture = retrato if retrato else RETRATO_PROVISORIO.get_frame_texture("Idle", 0)
	cara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cara.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cara.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	marco.add_child(cara)
	var nombre := E.etiqueta("SLIX, EL ESTAFADOR", 8, E.ROJO, E.FUENTE_NEGRITA)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	izq.add_child(nombre)
	var globo := PanelContainer.new()
	globo.add_theme_stylebox_override("panel", E.caja(Color("f3e6c4"), E.MARCO, 1, 6, 4))
	globo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	izq.add_child(globo)
	_dialogo = E.etiqueta("", 8)
	_dialogo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogo.custom_minimum_size = Vector2(118, 0)
	globo.add_child(_dialogo)

	# --- Mercadería ---
	var der := VBoxContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	der.add_theme_constant_override("separation", 3)
	cuerpo.add_child(der)
	for grupo in [["POCIONES", OBJETOS.POCIONES], ["PERGAMINOS", OBJETOS.PERGAMINOS]]:
		der.add_child(E.etiqueta(grupo[0], 8, E.ROJO, E.FUENTE_NEGRITA))
		for id in grupo[1]:
			var b := E.fila_objeto(OBJETOS.icono(id), "", "")
			b.focus_entered.connect(_mostrar_desc.bind(id))
			b.mouse_entered.connect(_mostrar_desc.bind(id))
			b.pressed.connect(_comprar.bind(id))
			der.add_child(b)
			_filas[id] = b

	var caja_desc := PanelContainer.new()
	caja_desc.add_theme_stylebox_override("panel", E.caja(Color("e3cf9f"), E.BORDE_HOJA, 1, 6, 4))
	caja_desc.custom_minimum_size = Vector2(0, 24)
	v.add_child(caja_desc)
	_desc = E.etiqueta("", 8)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja_desc.add_child(_desc)
	var volver := E.boton("IRSE")
	volver.pressed.connect(_cerrar)
	v.add_child(volver)
	var ayuda := E.etiqueta("W / S: ELEGIR    ENTER: COMPRAR    ESC: IRSE", 8, E.TINTA_SUAVE)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ayuda)

	_decir(_saludo())
	_refrescar()
	_filas[OBJETOS.POCIONES[0]].grab_focus.call_deferred()

func _saludo() -> String:
	if EstadoJuego.confianza_slix >= 6:
		return "¡Socio! Para vos, precio de familia. Bueno... casi."
	if EstadoJuego.confianza_slix >= 3:
		return "Mmm, volviste. Te hago un precio, pero no le digas a nadie."
	return "¿Qué mirás, lata con patas? Acá se paga por adelantado. Y caro."

func _decir(texto: String) -> void:
	_dialogo.text = texto

func _refrescar() -> void:
	var esquirlas: int = jugador.esquirlas_alma if jugador else 0
	_esquirlas.text = "Tus esquirlas: %d" % esquirlas
	for id in _filas:
		var b: Button = _filas[id]
		var precio := EstadoJuego.precio_slix(id)
		(b.get_meta("nombre") as Label).text = "%s  (x%d)" % [OBJETOS.dato(id).nombre, EstadoJuego.cantidad_objeto(id)]
		(b.get_meta("derecha") as Label).text = "%d ESQ." % precio
		b.modulate.a = 1.0 if esquirlas >= precio else 0.6
		b.get_meta("pintar").call(b.has_focus())

func _mostrar_desc(id: String) -> void:
	var d := OBJETOS.dato(id)
	var texto: String = d.desc
	if EstadoJuego.precio_slix(id) < d.precio:
		texto += "  (Antes: %d)" % d.precio
	_desc.text = texto

func _comprar(id: String) -> void:
	var precio := EstadoJuego.precio_slix(id)
	if jugador == null or jugador.esquirlas_alma < precio:
		_decir("Sin esquirlas no hay trato. Volvé cuando tengas con qué pagar.")
		return
	if EstadoJuego.cantidad_objeto(id) >= OBJETOS.MAXIMO_POR_OBJETO:
		_decir("Ya cargás %d de esas. ¿Querés reventar?" % OBJETOS.MAXIMO_POR_OBJETO)
		return
	var descuento_antes := EstadoJuego.descuento_slix()
	jugador.esquirlas_alma -= precio
	jugador.notificar_inventario_hud()
	EstadoJuego.agregar_objeto(id)
	EstadoJuego.confianza_slix += 1
	if "sfx_esencia" in jugador and jugador.sfx_esencia:
		# El jugador está en pausa: el sonido lo toca la tienda.
		var sonido := AudioStreamPlayer.new()
		sonido.stream = jugador.sfx_esencia
		add_child(sonido)
		sonido.play()
		sonido.finished.connect(sonido.queue_free)
	if EstadoJuego.descuento_slix() < descuento_antes:
		_decir("Bueno, bueno... te estás ganando mi confianza. Te bajo los precios.")
	else:
		_decir(FRASES_COMPRA.pick_random())
	_refrescar()
	_mostrar_desc(id)

func _cerrar() -> void:
	get_tree().paused = false
	EstadoJuego.pausar_musica(false)
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		_cerrar()
	else:
		E.navegar_con_wasd(event, get_viewport())
