extends Control

# Menú principal "tomo medieval" (diseño: Herramientas/fuentes/Menú principal medieval).
#  1. Portada: tomo cerrado + "PULSA CUALQUIER TECLA".
#  2. Libro abierto: opciones a la derecha (con descripción tipo máquina de escribir)
#     y la lámina del caballero a la izquierda.
# Las animaciones van "a saltos" (como el diseño, que usa steps()): parpadeos y
# vaivenes con pocos cuadros, nada de movimientos suaves salvo el aura.

const MUSICA := preload("res://Audio/DungeonBG.mp3")
const VENTANA := preload("res://Escenas/Menus/menu_pausa.gd")   # opciones y carga de partidas (la misma ventana de la pausa)

const VELOCIDAD_ESCRITURA := 0.024     # segundos por letra
const COLOR_TINTA := Color("3b2a1c")
const COLOR_SELLO := Color("8a6620")
const COLOR_PERGAMINO_CLARO := Color("f7ecd2")
const COLOR_PISTA := Color("8e1f1c")
const COLOR_PISTA_SEL := Color("ffe6a8")

var opciones := [
	{"texto": "NUEVA PARTIDA", "pista": "CAP. I", "accion": "nueva",
	 "desc": "Abre una crónica nueva: el caballero despierta junto a la llama y la necrópolis aún duerme."},
	{"texto": "CONTINUAR", "pista": "—", "accion": "continuar",
	 "desc": "Todavía no hay ninguna crónica guardada."},
	{"texto": "OPCIONES", "pista": "CFG.", "accion": "opciones",
	 "desc": "Volumen, resolución, pantalla completa y las teclas de cada acción."},
	{"texto": "SALIR", "pista": "", "accion": "salir",
	 "desc": "Cierra el tomo y vuelve al escritorio."},
]

@onready var portada: Control = %Portada
@onready var tapa_portada: Control = %TapaPortada
@onready var cartel: Control = %Cartel
@onready var libro: Control = %Libro
@onready var lista_opciones: VBoxContainer = %ListaOpciones
@onready var dialogo: Label = %Dialogo
@onready var panel_opciones: Control = %PanelOpciones
@onready var slider_general: HSlider = %SliderGeneral
@onready var slider_musica: HSlider = %SliderMusica
@onready var boton_volver: Button = %BotonVolver
@onready var brasas: CPUParticles2D = %Brasas
@onready var llamas: Array[Control] = [%LlamaIzq, %LlamaDer, %HaloIzq, %HaloDer]
@onready var cintas: Array[Node2D] = [%CintaRoja, %CintaDorada]
@onready var auras: Array[Control] = [%Aura1, %Aura2]
@onready var ayuda: Label = %TextoAyuda

var botones: Array[Button] = []
var seleccion := 0
var abierto := false
var en_opciones := false
var _texto_completo := ""
var _letras := 0.0
var _cursor_visible := true
var _tiempo := 0.0

func _ready() -> void:
	EstadoJuego.reproducir_musica(MUSICA)
	for i in lista_opciones.get_child_count():
		var b: Button = lista_opciones.get_child(i)
		botones.append(b)
		b.text = opciones[i]["texto"]
		(b.get_node("Pista") as Label).text = opciones[i]["pista"]
		b.mouse_entered.connect(_seleccionar.bind(i))
		b.pressed.connect(_activar.bind(i))
	_actualizar_continuar()

	slider_general.value = EstadoJuego.volumen_general
	slider_musica.value = EstadoJuego.volumen_musica
	slider_general.value_changed.connect(_al_cambiar_volumen)
	slider_musica.value_changed.connect(_al_cambiar_volumen)
	boton_volver.pressed.connect(_cerrar_opciones)

	libro.hide()
	panel_opciones.hide()
	portada.show()
	resized.connect(_ajustar_brasas)
	_ajustar_brasas()
	_iniciar_animaciones()

# ---------------------------------------------------------------- entrada
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if not abierto:
		if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
			_abrir_libro()
			get_viewport().set_input_as_handled()
		return
	if en_opciones:
		return      # la ventana de opciones / partidas maneja su propia entrada
	if event.is_action_pressed("ui_down") or event.is_action_pressed("abajo"):
		_seleccionar((seleccion + 1) % botones.size())
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("arriba"):
		_seleccionar((seleccion - 1 + botones.size()) % botones.size())
	elif event.is_action_pressed("ui_accept"):
		_activar(seleccion)
	elif event.is_action_pressed("ui_cancel"):
		_cerrar_libro()
	else:
		return
	get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- portada / libro
func _abrir_libro() -> void:
	abierto = true
	portada.hide()
	libro.show()
	libro.pivot_offset = libro.size / 2.0
	# Se abre "a saltos", en 4 cuadros (como el bookOpen del diseño).
	for i in 4:
		libro.scale.x = 0.2 + 0.8 * float(i) / 3.0
		await get_tree().create_timer(0.06).timeout
	libro.scale.x = 1.0
	ayuda.text = "W / S: MOVER   ENTER: ACEPTAR   ESC: CERRAR EL TOMO"
	_seleccionar(seleccion)

func _cerrar_libro() -> void:
	abierto = false
	libro.hide()
	portada.show()
	ayuda.text = "ENTER O CLIC: ABRIR EL TOMO"

# ---------------------------------------------------------------- opciones del menú
func _seleccionar(i: int) -> void:
	if en_opciones or not abierto:
		return
	seleccion = i
	for j in botones.size():
		_pintar_boton(botones[j], j == i)
	_escribir(opciones[i]["desc"])

func _pintar_boton(b: Button, activo: bool) -> void:
	var estilo := "sel" if activo else "normal"
	var caja: StyleBox = b.get_meta("estilo_" + estilo)
	b.add_theme_stylebox_override("normal", caja)
	b.add_theme_stylebox_override("hover", caja)
	b.add_theme_stylebox_override("disabled", b.get_meta("estilo_deshab_sel") if activo else b.get_meta("estilo_deshab"))
	var color_texto := COLOR_PERGAMINO_CLARO if activo else COLOR_TINTA
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, color_texto)
	var marca: ColorRect = b.get_node("Marca")
	marca.color = COLOR_PISTA_SEL if activo else Color(COLOR_TINTA, 0.35)
	marca.position.x = 13.0 if activo else 9.0
	(b.get_node("Pista") as Label).add_theme_color_override("font_color", COLOR_PISTA_SEL if activo else COLOR_PISTA)

func _activar(i: int) -> void:
	if not abierto or en_opciones:
		return
	_seleccionar(i)
	if botones[i].disabled:
		return
	match opciones[i]["accion"]:
		"nueva":
			set_process_unhandled_input(false)
			EstadoJuego.nueva_partida()
			EstadoJuego.cambiar_escena_con_fundido(EstadoJuego.ESCENA_JUEGO)
		"continuar":
			_abrir_ventana("cargar")
		"opciones":
			_abrir_ventana("opciones")
		"salir":
			get_tree().quit()

# ---------------------------------------------------------------- opciones / partidas
# "Continuar" se habilita si hay alguna partida guardada.
func _actualizar_continuar() -> void:
	var hay := EstadoJuego.hay_partidas()
	botones[1].disabled = not hay
	opciones[1]["pista"] = "CAP. II" if hay else "—"
	(botones[1].get_node("Pista") as Label).text = opciones[1]["pista"]
	if hay:
		var d := EstadoJuego.info_partida(EstadoJuego.ultima_ranura())
		opciones[1]["desc"] = "Retoma una crónica guardada. La última: %s, %s." % [
			str(d.get("pantalla", "")).replace("Pantalla", "pantalla "), d.get("fecha", "")]

# Abre la ventana del menú de pausa, directo en opciones o en las ranuras.
# (El panel viejo de volumen de la escena, %PanelOpciones, queda sin usar.)
func _abrir_ventana(panel: String) -> void:
	en_opciones = true
	var ventana := VENTANA.new()
	ventana.solo = panel
	ventana.cerrado.connect(_cerrar_ventana)
	add_child(ventana)

func _cerrar_ventana() -> void:
	en_opciones = false
	get_viewport().gui_release_focus()
	_actualizar_continuar()
	_seleccionar(seleccion)

func _abrir_opciones() -> void:
	en_opciones = true
	lista_opciones.hide()
	panel_opciones.show()
	slider_general.grab_focus()
	_escribir("W / S o flechas para elegir, A / D para ajustar. ESC para volver.")

func _cerrar_opciones() -> void:
	EstadoJuego.guardar_opciones()
	en_opciones = false
	panel_opciones.hide()
	lista_opciones.show()
	get_viewport().gui_release_focus()
	_seleccionar(seleccion)

# En opciones las flechas ya funcionan (navegación de Godot); esto suma W/A/S/D.
func _entrada_opciones(event: InputEvent) -> void:
	var foco := get_viewport().gui_get_focus_owner()
	if event.is_action_pressed("ui_cancel"):
		_cerrar_opciones()
	elif event.is_action_pressed("abajo") and foco:
		var siguiente := foco.find_next_valid_focus()
		if siguiente: siguiente.grab_focus()
	elif event.is_action_pressed("arriba") and foco:
		var anterior := foco.find_prev_valid_focus()
		if anterior: anterior.grab_focus()
	elif foco is HSlider and (event.is_action_pressed("izquierda") or event.is_action_pressed("derecha")):
		var s := foco as HSlider
		s.value += s.step * (1.0 if event.is_action_pressed("derecha") else -1.0)
	else:
		return
	get_viewport().set_input_as_handled()

func _al_cambiar_volumen(_v: float) -> void:
	EstadoJuego.volumen_general = slider_general.value
	EstadoJuego.volumen_musica = slider_musica.value
	EstadoJuego.aplicar_opciones()

# ---------------------------------------------------------------- máquina de escribir
func _escribir(texto: String) -> void:
	_texto_completo = texto
	_letras = 0.0

func _process(delta: float) -> void:
	_tiempo += delta
	if _letras < _texto_completo.length():
		_letras = minf(_letras + delta / VELOCIDAD_ESCRITURA, _texto_completo.length())
	_cursor_visible = fmod(_tiempo, 0.9) < 0.45
	dialogo.text = _texto_completo.substr(0, int(_letras)) + ("_" if _cursor_visible else " ")

# ---------------------------------------------------------------- ambientación
func _ajustar_brasas() -> void:
	brasas.position = Vector2(size.x / 2.0, size.y + 4.0)
	brasas.emission_rect_extents = Vector2(size.x / 2.0, 2.0)

func _iniciar_animaciones() -> void:
	# Antorchas: parpadeo en 3 pasos, cada una a su ritmo.
	for i in llamas.size():
		_parpadear(llamas[i], [0.95, 0.62, 1.0], 0.55 + 0.17 * i)
	# Portada flotando y cartel titilando.
	_vaiven(tapa_portada, "position:y", [0.0, -3.0], 1.2)
	_vaiven(cartel, "modulate:a", [1.0, 0.0], 0.55)
	# Cintas marcador que se mecen.
	for i in cintas.size():
		_vaiven(cintas[i], "rotation_degrees", [-1.0, 0.0, 1.0, 0.0], 1.3 + 0.4 * i)
	# Aura azul sobre el caballero (esta sí, suave).
	for i in auras.size():
		var t := create_tween().set_loops()
		t.tween_property(auras[i], "modulate:a", 0.95, 1.1 + 0.6 * i).set_trans(Tween.TRANS_SINE)
		t.tween_property(auras[i], "modulate:a", 0.45, 1.3 + 0.6 * i).set_trans(Tween.TRANS_SINE)

func _parpadear(nodo: CanvasItem, alfas: Array, paso: float) -> void:
	var t := create_tween().set_loops()
	for a in alfas:
		t.tween_callback(func(): nodo.modulate.a = a)
		t.tween_interval(paso)

# Alterna una propiedad entre valores fijos (sin interpolar), relativo al valor inicial.
func _vaiven(nodo: Object, propiedad: String, valores: Array, paso: float) -> void:
	var base = nodo.get_indexed(propiedad)
	var es_relativo := propiedad != "modulate:a"
	var t := create_tween().set_loops()
	for v in valores:
		t.tween_callback(func(): nodo.set_indexed(propiedad, base + v if es_relativo else v))
		t.tween_interval(paso)
