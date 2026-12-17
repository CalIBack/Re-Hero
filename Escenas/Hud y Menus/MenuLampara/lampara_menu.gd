extends CanvasLayer

# Menú de la lámpara: subir de nivel las 8 estadísticas con esquirlas.
# Mismo estilo que la fragua del herrero y el puesto de Slix (tomo de cuero y
# pergamino, filas con puntos de nivel, chispas al comprar), con la llama de la
# lámpara a los costados del título. Se arma al abrir (abrir(jugador), lo llama
# lampara.gd) y se borra al cerrar. Pausa el juego y la música mientras está abierto.
#
# El precio sale del valor actual de la estadística (8 x 1,35 por cada punto
# ya comprado, menos el descuento de la Sabiduría), así no se pierde al cargar la partida.

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")
const C := preload("res://Escenas/Hud y Menus/mejora_comun.gd")
const SONIDO_ALMA := preload("res://Audio/Esencia.wav")
const H := "res://Sprites/Habilidades/"

@export var control_hud: Control

const VALOR_MAXIMO := 10
const PRECIO_INICIAL := 8
const SUBA_PRECIO := 1.35          # cada punto cuesta esto más que el anterior
const STATS := ["constitucion", "resistencia", "fuerza", "agilidad", "sabiduria", "inteligencia", "suerte", "carisma"]
# stat -> [nombre, ícono, color de los puntos]
const DATOS := {
	"constitucion": ["Constitución", "HabilidadCuracion.png", Color("b8322b")],
	"resistencia": ["Resistencia", "HabilidadMuroEscudo.png", Color("8a6a3a")],
	"fuerza": ["Fuerza", "HabilidadFuerte.png", Color("d0702a")],
	"agilidad": ["Agilidad", "HabilidadPasoAtras.png", Color("5f9a3a")],
	"sabiduria": ["Sabiduría", "HabilidadFuegoVerde.png", Color("4aa3b5")],
	"inteligencia": ["Inteligencia", "HabilidadOrbeMaldito.png", Color("7a5ab5")],
	"suerte": ["Suerte", "HabilidadDanzaHuesos.png", Color("e0b34a")],
	"carisma": ["Carisma", "HabilidadMaldicion.png", Color("c2558a")],
}
const FRASES := [
	"La llama crece. Algo despierta en tu alma.",
	"Las esquirlas se funden con tu espíritu.",
	"Sentís el calor de la lámpara en los huesos.",
	"Un poco más fuerte que ayer.",
]

var jugador_actual: CharacterBody2D = null
var _filas := {}
var _esquirlas: Label
var _vida: Label
var _desc: Label
var _dicho: Label
var _llamas: Array = []
var _abierto := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	add_to_group("menu_subida_nivel")

func abrir(jugador: CharacterBody2D) -> void:
	if _abierto:
		return
	_abierto = true
	jugador_actual = jugador
	get_tree().paused = true
	EstadoJuego.pausar_musica(true)
	if control_hud:
		control_hud.visible = false
	_construir()
	C.animar_apertura(self)

func cerrar() -> void:
	if not _abierto:
		return
	_abierto = false
	C.animar_cierre(self, func():
		for hijo in get_children():
			hijo.queue_free()
		_filas.clear()
		_llamas.clear()
		get_tree().paused = false
		EstadoJuego.pausar_musica(false)
		jugador_actual = null
		if control_hud:
			control_hud.visible = true)

func _construir() -> void:
	var v := E.tomo(self, 540)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 10)
	cabeza.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(cabeza)
	for i in 3:
		if i == 1:
			cabeza.add_child(E.titulo("SUBIR DE NIVEL"))
		else:
			var llama := C.Llama.new()
			llama.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			cabeza.add_child(llama)
			_llamas.append(llama)
	_dicho = E.etiqueta("Descansás junto a la lámpara. Tu alma pide esquirlas.", 8, E.TINTA_SUAVE)
	_dicho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_dicho)

	var datos := HBoxContainer.new()
	datos.alignment = BoxContainer.ALIGNMENT_CENTER
	datos.add_theme_constant_override("separation", 24)
	v.add_child(datos)
	_esquirlas = E.etiqueta("", 9, E.TINTA, E.FUENTE_NEGRITA)
	_vida = E.etiqueta("", 9, E.TINTA, E.FUENTE_NEGRITA)
	datos.add_child(_esquirlas)
	datos.add_child(_vida)
	v.add_child(E.separador())

	# Dos columnas de 4 estadísticas.
	var grilla := GridContainer.new()
	grilla.columns = 2
	grilla.add_theme_constant_override("h_separation", 8)
	grilla.add_theme_constant_override("v_separation", 4)
	v.add_child(grilla)
	for stat in STATS:
		var d: Array = DATOS[stat]
		var b := C.fila_mejora(load(H + d[1]), d[0], VALOR_MAXIMO, d[2])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_entered.connect(_mostrar_desc.bind(stat))
		b.mouse_entered.connect(_mostrar_desc.bind(stat))
		b.pressed.connect(_subir.bind(stat))
		grilla.add_child(b)
		_filas[stat] = b

	var caja_desc := PanelContainer.new()
	caja_desc.add_theme_stylebox_override("panel", E.caja(Color("e3cf9f"), E.BORDE_HOJA, 1, 6, 4))
	caja_desc.custom_minimum_size = Vector2(0, 30)
	v.add_child(caja_desc)
	_desc = E.etiqueta("", 8)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja_desc.add_child(_desc)
	var volver := E.boton("CERRAR")
	volver.pressed.connect(cerrar)
	v.add_child(volver)
	var ayuda := E.etiqueta("WASD: ELEGIR    ENTER: SUBIR    ESC: SALIR", 8, E.TINTA_SUAVE)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ayuda)

	_refrescar()
	_filas[STATS[0]].grab_focus.call_deferred()

func valor(stat: String) -> int:
	return int(jugador_actual.get(stat))

func precio(stat: String) -> int:
	return maxi(1, roundi(PRECIO_INICIAL * pow(SUBA_PRECIO, valor(stat) - 1) * EstadoJuego.descuento_sabiduria()))

func _refrescar() -> void:
	if jugador_actual == null:
		return
	_esquirlas.text = "Tus esquirlas: %d" % jugador_actual.esquirlas_alma
	_vida.text = "Vida: %d / %d" % [jugador_actual.hp_actual, jugador_actual.hp_maximo]
	for stat in _filas:
		var n := valor(stat)
		C.actualizar_fila(_filas[stat], n, precio(stat),
			jugador_actual.esquirlas_alma >= precio(stat), n >= VALOR_MAXIMO)

func _mostrar_desc(stat: String) -> void:
	if jugador_actual == null:
		return
	var n := valor(stat)
	var texto := ""
	match stat:
		"constitucion":
			texto = "Vida máxima +10 por punto (en el mapa y en combate)."
		"resistencia":
			texto = "Potencia tu armadura: recibís menos daño."
		"fuerza":
			texto = "Tus golpes en combate pegan +10% por punto."
		"suerte":
			texto = "Las esquirlas que juntás valen un poco más (+2,5% por punto)."
		"agilidad":
			texto = "Más chance de Inspiración en combate (+2% por punto)."
		"sabiduria":
			texto = "Subir de nivel en la lámpara cuesta menos (-4% por punto)."
		"inteligencia":
			texto = "Pociones y pergaminos rinden +8% por punto y pueden no gastarse (+5% por punto)."
		"carisma":
			texto = "El herrero y Slix te cobran menos (-4% por punto)."
		_:
			texto = ""
	texto = "%s %d/%d — %s" % [DATOS[stat][0], n, VALOR_MAXIMO, texto]
	if n >= VALOR_MAXIMO:
		texto += "  Ya está al máximo."
	_desc.text = texto

func _subir(stat: String) -> void:
	if jugador_actual == null:
		return
	var b: Button = _filas[stat]
	if valor(stat) >= VALOR_MAXIMO:
		_dicho.text = "Esa parte de tu alma ya no puede crecer más."
		return
	var costo := precio(stat)
	if jugador_actual.esquirlas_alma < costo:
		_dicho.text = "La llama titila... te faltan esquirlas."
		_sacudir(b)
		return
	jugador_actual.esquirlas_alma -= costo
	jugador_actual.set(stat, valor(stat) + 1)
	jugador_actual.recalcular_stats()
	jugador_actual.notificar_inventario_hud()
	_dicho.text = FRASES.pick_random()
	_refrescar()
	_mostrar_desc(stat)
	# Chispas de fuego desde la fila, la llama se aviva y el punto nuevo salta.
	var raiz: Control = get_child(0)
	var origen := b.global_position - raiz.global_position + Vector2(b.size.x * 0.55, b.size.y * 0.5)
	C.chispas(raiz, origen, [Color("ffe9a8"), Color("f28a2e"), Color("8fe3ff")], 18)
	C.destello(b, Color(1, 0.9, 0.55, 0.55))
	C.rebote_punto(b, valor(stat))
	for llama in _llamas:
		llama.avivar = 1.0
	C.sonar(self, SONIDO_ALMA, randf_range(0.95, 1.1))

func _sacudir(b: Control) -> void:
	var x := b.position.x
	var t := b.create_tween()
	for d in [4, -4, 3, -2, 0]:
		t.tween_property(b, "position:x", x + d, 0.04)

func _unhandled_input(event: InputEvent) -> void:
	if not _abierto or not event.is_pressed() or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pausa") or event.is_action_pressed("interactuar"):
		get_viewport().set_input_as_handled()
		cerrar()
	else:
		E.navegar_con_wasd(event, get_viewport())
