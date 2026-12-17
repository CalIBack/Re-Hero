extends CanvasLayer

# Menú del herrero: mejora el arma y la defensa con esquirlas.
# Si el jugador posee un cuerpo, las dos mejoras se llaman y se ven como las de ese
# cuerpo (CUERPOS), pero suben las mismas variables (bonus_arma / bonus_armadura):
# lo que se mejora vale también para el caballero.
# Se arma al abrir (abrir(jugador), lo llama herrero.gd) y se borra al cerrar.
# El precio sale del nivel actual (así no se pierde al cargar partida) y
# baja con el Carisma (EstadoJuego.descuento_carisma).

const E := preload("res://Escenas/Menus/Comun/estilo_menu.gd")
const C := preload("res://Escenas/Hud y Menus/mejora_comun.gd")
const SONIDO_YUNQUE := preload("res://Audio/Escudo.wav")

@export var control_hud: Control

const NIVEL_MAXIMO := 10
const PRECIO_BASE := 8
const SUBA_PRECIO := 1.35          # cada nivel cuesta esto más que el anterior
const ARTICULOS := {
	"arma": {
		"nombre": "Espada", "variable": "bonus_arma", "base": 10,
		"icono": preload("res://Sprites/Habilidades/HabilidadTajo.png"), "color": Color("aab4bf"),
	},
	"armadura": {
		"nombre": "Armadura", "variable": "bonus_armadura", "base": 0,
		"icono": preload("res://Sprites/Habilidades/HabilidadMuroHierro.png"), "color": Color("b07a2a"),
	},
}
const H := "res://Sprites/Habilidades/"
# kit -> [nombre del arma, ícono, nombre de la defensa, ícono, saludo, frases al forjar]
const CUERPOS := {
	"duende": ["Espada dentada", "HabilidadTajo.png", "Escudo de madera", "HabilidadMuroEscudo.png",
		"\"Un duende en mi fragua... bueno, el acero no pregunta.\"",
		["Ahora esa espada dentada muerde de verdad.", "Tablas nuevas y clavos firmes."]],
	"arquero": ["Arco", "HabilidadFlecha.png", "Jubón de cuero", "HabilidadPasoAtras.png",
		"\"¿Un arquero? Te tenso la cuerda y te refuerzo el cuero.\"",
		["Cuerda nueva: la flecha va a volar más lejos.", "Cuero doble. Aguanta un buen golpe."]],
	"zombi": ["Garras", "HabilidadZarpazo.png", "Carne curtida", "HabilidadEmbestida.png",
		"\"Puaj. Bueno, unas garras también se afilan.\"",
		["Garras afiladas... y que no se te caigan.", "Te cosí la carne con alambre. De nada."]],
	"esqueleto": ["Espadas curvas", "HabilidadDobleTajo.png", "Huesos reforzados", "HabilidadEspadasCruzadas.png",
		"\"Huesos con espadas. Ya vi cosas peores en esta cripta.\"",
		["Las dos espadas, con filo nuevo.", "Te até los huesos con hierro. Ni se mueven."]],
	"guerrero": ["Espada oxidada", "HabilidadEstocada.png", "Escudo de hierro", "HabilidadMuroHierro.png",
		"\"Ese escudo pide a gritos un martillo.\"",
		["Le saqué el óxido: ahora corta.", "Escudo enderezado. Como de fábrica."]],
	"arana": ["Colmillos", "HabilidadMordisco.png", "Caparazón", "HabilidadTelarana.png",
		"\"¡Una araña en mi herrería! ...Te afilo los colmillos, pero quieta.\"",
		["Colmillos afilados. No me muerdas a mí.", "Caparazón con placas de hierro. Brilla."]],
}
const FRASES := [
	"¡Clang! Quedó como nueva.",
	"El acero canta cuando se lo trata bien.",
	"Otro golpe más y ni un dragón la abolla.",
	"Esto aguanta. Palabra de herrero.",
]

var jugador_actual: CharacterBody2D = null
var _filas := {}
var _esquirlas: Label
var _desc: Label
var _dicho: Label
var _abierto := false
var _frases: Array = FRASES

# Nombre e ícono de cada mejora según el cuerpo que se esté usando.
func _articulo(item: String) -> Dictionary:
	var d: Dictionary = ARTICULOS[item].duplicate()
	var c: Array = CUERPOS.get(EstadoJuego.kit_poseido, []) if EstadoJuego.poseido else []
	if not c.is_empty():
		var i := 0 if item == "arma" else 2
		d.nombre = c[i]
		d.icono = load(H + c[i + 1])
	return d

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 60
	add_to_group("menu_mejora")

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
		get_tree().paused = false
		EstadoJuego.pausar_musica(false)
		jugador_actual = null
		if control_hud:
			control_hud.visible = true)

func _construir() -> void:
	var v := E.tomo(self, 360)
	var cabeza := HBoxContainer.new()
	cabeza.add_theme_constant_override("separation", 4)
	v.add_child(cabeza)
	var titulo := E.titulo("LA FRAGUA")
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in 3:
		if i == 1:
			cabeza.add_child(titulo)
		else:
			var brasas := C.Brasas.new()
			brasas.custom_minimum_size = Vector2(56, 36)
			cabeza.add_child(brasas)
	_dicho = E.etiqueta("", 8, E.TINTA_SUAVE)
	_dicho.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_dicho)
	_esquirlas = E.etiqueta("", 9, E.TINTA, E.FUENTE_NEGRITA)
	_esquirlas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_esquirlas)
	v.add_child(E.separador())

	for item in ARTICULOS:
		var d := _articulo(item)
		var b := C.fila_mejora(d.icono, d.nombre, NIVEL_MAXIMO, d.color)
		b.focus_entered.connect(_mostrar_desc.bind(item))
		b.mouse_entered.connect(_mostrar_desc.bind(item))
		b.pressed.connect(_mejorar.bind(item))
		v.add_child(b)
		_filas[item] = b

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
	var ayuda := E.etiqueta("W / S: ELEGIR    ENTER: FORJAR    ESC: SALIR", 8, E.TINTA_SUAVE)
	ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(ayuda)

	_dicho.text = "El herrero aviva el fuego. \"¿Qué forjamos hoy?\""
	_frases = FRASES
	if EstadoJuego.poseido and CUERPOS.has(EstadoJuego.kit_poseido):
		_dicho.text = CUERPOS[EstadoJuego.kit_poseido][4]
		_frases = CUERPOS[EstadoJuego.kit_poseido][5]
	_refrescar()
	_filas["arma"].grab_focus.call_deferred()

func nivel(item: String) -> int:
	var d: Dictionary = ARTICULOS[item]
	return int(jugador_actual.get(d.variable)) - int(d.base)

func precio(item: String) -> int:
	return maxi(1, roundi(PRECIO_BASE * pow(SUBA_PRECIO, nivel(item)) * EstadoJuego.descuento_carisma()))

func _refrescar() -> void:
	if jugador_actual == null:
		return
	_esquirlas.text = "Tus esquirlas: %d" % jugador_actual.esquirlas_alma
	for item in _filas:
		var n := nivel(item)
		C.actualizar_fila(_filas[item], n, precio(item),
			jugador_actual.esquirlas_alma >= precio(item), n >= NIVEL_MAXIMO)

func _reduccion(armadura: int) -> int:
	return roundi(armadura * (1.0 + jugador_actual.resistencia * 0.10))

func _mostrar_desc(item: String) -> void:
	if jugador_actual == null:
		return
	var valor: int = jugador_actual.get(ARTICULOS[item].variable)
	var al_maximo := nivel(item) >= NIVEL_MAXIMO
	var texto := ""
	if item == "arma":
		texto = "%s — daño base de tus golpes en combate: %d" % [_articulo(item).nombre, valor]
		if not al_maximo:
			texto += "  →  %d" % (valor + 1)
	else:
		texto = "%s — reduce el daño que recibís: %d%%" % [_articulo(item).nombre, _reduccion(valor)]
		if not al_maximo:
			texto += "  →  %d%%" % _reduccion(valor + 1)
		texto += "  (la Resistencia la potencia)"
	if al_maximo:
		texto += ".  Ya no se puede mejorar más."
	_desc.text = texto

func _mejorar(item: String) -> void:
	if jugador_actual == null:
		return
	var b: Button = _filas[item]
	if nivel(item) >= NIVEL_MAXIMO:
		_dicho.text = "\"Más no se puede. El metal tiene su límite.\""
		return
	var costo := precio(item)
	if jugador_actual.esquirlas_alma < costo:
		_dicho.text = "\"Sin esquirlas no prendo la fragua, amigo.\""
		_sacudir(b)
		return
	var variable: String = ARTICULOS[item].variable
	jugador_actual.esquirlas_alma -= costo
	jugador_actual.set(variable, int(jugador_actual.get(variable)) + 1)
	jugador_actual.notificar_inventario_hud()
	_dicho.text = "\"%s\"" % _frases.pick_random()
	_refrescar()
	_mostrar_desc(item)
	# ¡Clang!: chispas desde la fila, destello y el punto nuevo salta.
	var raiz: Control = get_child(0)
	var origen := b.global_position - raiz.global_position + Vector2(b.size.x * 0.55, b.size.y * 0.5)
	C.chispas(raiz, origen, [Color("ffd36b"), Color("f28a2e"), Color("fff3c4")], 18)
	C.destello(b, Color(1, 0.85, 0.45, 0.55))
	C.rebote_punto(b, nivel(item))
	C.sonar(self, SONIDO_YUNQUE, randf_range(0.9, 1.1))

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
