extends CanvasLayer

# Menú de trucos para testear (autoload "Trucos"). Sólo funciona al correr desde el
# editor (build de depuración): F10 lo abre y lo cierra, y mientras está abierto
# el juego queda en pausa.
#
#   Invencible         no perdés vida (plataformero y combate)
#   Modo dios (F9)     en el mapa: volás con WASD/Espacio, x3 de velocidad, sin hitbox
#                      de daño y los enemigos no arrancan combates. Activa también
#                      Invencible (así sirve en combate). "Atravesar paredes" = sin colisión.
#   Sin enfriamientos  tus habilidades siempre listas en combate
#   Turno sin límite   tu ventana no se gasta: el turno lo cerrás vos con el básico
#   Vida al máximo, +100 / +1000 esquirlas, +3 de cada objeto de Slix, vaciar inventario
#   En combate: ganar ya, enemigo al 50%, forzar evento, forzar Inspiración
#   Enemigos: "Aparecer" lo pone al lado tuyo en el mapa; "Pelear" arranca el combate ya
#
# Los demás scripts sólo leen las banderas de abajo.

var invencible := false
var sin_enfriamientos := false
var turno_sin_limite := false
var modo_dios := false
var atravesar_paredes := true
const MULT_VELOCIDAD_DIOS := 3.0

const ENEMIGOS := {
	"Zombi": "res://Escenas/Plataformero/Enemigos/zombi.tscn",
	"Esqueleto": "res://Escenas/Plataformero/Enemigos/esqueleto.tscn",
	"Guerrero Esqueleto": "res://Escenas/Plataformero/Enemigos/guerrero.tscn",
	"Araña": "res://Escenas/Plataformero/Enemigos/arana.tscn",
	"Duende Guerrero": "res://Escenas/Plataformero/Enemigos/enemigo.tscn",
	"Duende Arquero": "res://Escenas/Plataformero/Enemigos/arquero.tscn",
	"Malakor (jefe)": "res://Escenas/Plataformero/Enemigos/malakor.tscn",
}

var _panel: PanelContainer
var _aviso: Label
var _botones_combate: Array = []
var _botones_mapa: Array = []
var _pausado_por_mi := false
var _casillas := {}          # bandera -> CheckBox (para reflejar cambios hechos por F9)

func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.is_debug_build():
		return
	_armar()
	_panel.hide()

func _input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F10:
		_alternar()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_F9:
		_fijar_modo_dios(not modo_dios)
		get_viewport().set_input_as_handled()

func _fijar_modo_dios(activo: bool) -> void:
	modo_dios = activo
	if activo:
		invencible = true
	for bandera in _casillas:
		_casillas[bandera].set_pressed_no_signal(get(bandera))

# Con "atravesar paredes" podés salir de la pantalla sin pasar por una Salida:
# si el jugador queda fuera de la pantalla actual, la cámara pasa a la que lo contiene.
func _physics_process(_delta: float) -> void:
	if not modo_dios or get_tree().paused:
		return
	var m := _mundo()
	if m == null or _combate() != null:
		return
	var j: Node2D = m.get_node("Jugador")
	if j.estado_transicionando:
		return
	var camara: Camera2D = m.get_node("Camera2D")
	var medio: Vector2 = (m as Node2D).get_viewport_rect().size / camara.zoom / 2.0
	var actual: Node = m.get("_pantalla_actual_nodo")
	if actual and _contiene(actual, j.global_position, medio):
		return
	for pantalla in m.get_node("Region").get_children():
		if pantalla != actual and _contiene(pantalla, j.global_position, medio):
			m.cambiar_camara_a_pantalla(pantalla.name)
			return

func _contiene(pantalla: Node, punto: Vector2, medio: Vector2) -> bool:
	var centro := pantalla.find_child("Camara", true, false) as Node2D
	return centro != null and Rect2(centro.global_position - medio, medio * 2.0).has_point(punto)

func _alternar() -> void:
	if _panel.visible:
		_cerrar()
	else:
		_actualizar()
		_panel.show()
		if not get_tree().paused:
			get_tree().paused = true
			_pausado_por_mi = true

func _cerrar() -> void:
	_panel.hide()
	if _pausado_por_mi:
		get_tree().paused = false
		_pausado_por_mi = false

# ------------------------------------------------------------------ dónde estamos
func _combate() -> Node:
	var c = EstadoJuego.get("_combate")
	return c if is_instance_valid(c) and c.get("combate_terminado") == false else null

func _mundo() -> Node:
	var actual := get_tree().current_scene
	return actual if actual and actual.has_node("Jugador") and actual.has_node("Region") else null

func _jugador() -> Node:
	var m := _mundo()
	if m:
		return m.get_node("Jugador")
	return EstadoJuego.jugador_en_combate()

func _actualizar() -> void:
	var en_combate := _combate() != null
	var en_mapa := _mundo() != null and not en_combate
	for b in _botones_combate:
		b.disabled = not en_combate
	for b in _botones_mapa:
		b.disabled = not en_mapa
	_aviso.text = "En combate" if en_combate else ("En el mapa" if en_mapa else "Abrilo en el mapa o en un combate")

# ------------------------------------------------------------------ acciones
func _vida_al_maximo() -> void:
	var c := _combate()
	if c:
		c.jugador_hp = c.jugador_hp_max
		c._actualizar_hud()
	var j := _jugador()
	if j and j.has_method("fijar_vida"):
		j.fijar_vida(j.hp_maximo)
		j.vida_cambiada.emit(j.hp_actual, j.hp_maximo)

func _sumar_esquirlas(cantidad := 100) -> void:
	var j := _jugador()
	if j:
		j.esquirlas_alma += cantidad
		j.notificar_inventario_hud()
		_aviso.text = "Esquirlas: %d" % j.esquirlas_alma

func _sumar_objetos() -> void:
	for id in EstadoJuego.OBJETOS.todos():
		EstadoJuego.agregar_objeto(id, 3)
	var c := _combate()
	if c and c.has_method("_actualizar_consumibles"):
		c._actualizar_consumibles()
	_aviso.text = "+3 de cada poción y pergamino"

func _vaciar_inventario() -> void:
	EstadoJuego.inventario.clear()
	var c := _combate()
	if c and c.has_method("_actualizar_consumibles"):
		c._actualizar_consumibles()
	_aviso.text = "Inventario vacío"

func _ganar() -> void:
	var c := _combate()
	if c:
		_cerrar()
		c.danio_directo(false, c.enemigo_hp, "[Truco] Ganaste el combate.")

func _enemigo_a_la_mitad() -> void:
	var c := _combate()
	if c:
		c.enemigo_hp = mini(c.enemigo_hp, int(c.enemigo_hp_max * 0.5))
		if c.jefe:
			c.jefe.despues_de_danio()
		c._actualizar_hud()

func _forzar(cual: String) -> void:
	var c := _combate()
	if c:
		if cual == "evento":
			c._forzar_evento = true
			c._ultimo_estimulo_ms = -100000
		else:
			c._forzar_inspiracion = true
		c.hud.mensaje("[Truco] %s en tu próximo turno." % ("Evento" if cual == "evento" else "Inspiración"))

# Devuelve un Enemigo o a Malakor (que tiene su propia escena y script).
func _crear_enemigo(ruta: String) -> CharacterBody2D:
	var e = load(ruta).instantiate()
	e.id_enemigo = "truco_%s_%d" % [ruta.get_file().get_basename(), Time.get_ticks_msec()]
	return e

func _aparecer(ruta: String) -> void:
	var m := _mundo()
	if not m:
		return
	var j := m.get_node("Jugador")
	var pantalla: Node = m.get("_pantalla_actual_nodo")
	var e = _crear_enemigo(ruta)
	(pantalla if pantalla else m).add_child(e)
	var mira_izq: bool = j.get_node("Rotador").scale.x > 0 if j.has_node("Rotador") else false
	e.global_position = j.global_position + Vector2(-80.0 if mira_izq else 80.0, -6.0)
	e.mira_a_la_derecha = mira_izq          # que te mire
	_cerrar()

func _pelear(ruta: String) -> void:
	var m := _mundo()
	if not m or not EstadoJuego.puede_iniciar_combate():
		return
	_cerrar()
	var e = _crear_enemigo(ruta)
	e.visible = false
	e.process_mode = Node.PROCESS_MODE_DISABLED
	m.add_child(e)
	var j := m.get_node("Jugador")
	e.global_position = j.global_position
	EstadoJuego.iniciar_combate(e.id_enemigo, j, e)

# ------------------------------------------------------------------ interfaz
func _armar() -> void:
	_panel = PanelContainer.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.08, 0.05, 0.04, 0.94)
	fondo.border_color = Color("e0b34a")
	fondo.set_border_width_all(2)
	fondo.set_content_margin_all(6)
	_panel.add_theme_stylebox_override("panel", fondo)
	_panel.position = Vector2(8, 22)
	add_child(_panel)
	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 2)
	_panel.add_child(raiz)
	_titulo(raiz, "TRUCOS (F10)")
	_aviso = _texto(raiz, "", Color(0.7, 0.7, 0.7))
	var columnas := HBoxContainer.new()
	columnas.add_theme_constant_override("separation", 12)
	raiz.add_child(columnas)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	columnas.add_child(v)

	_titulo(v, "Jugador")
	_casilla(v, "Invencible", "invencible")
	_casilla(v, "Sin enfriamientos", "sin_enfriamientos")
	_casilla(v, "Turno sin límite", "turno_sin_limite")
	_casilla(v, "Modo dios en el mapa (F9)", "modo_dios")
	_casilla(v, "  Atravesar paredes", "atravesar_paredes")
	var fila := _fila(v)
	_boton(fila, "Vida al máximo", _vida_al_maximo)

	_titulo(v, "Mercaderes")
	fila = _fila(v)
	_boton(fila, "+100 esquirlas", _sumar_esquirlas.bind(100))
	_boton(fila, "+1000 esquirlas", _sumar_esquirlas.bind(1000))
	fila = _fila(v)
	_boton(fila, "+3 de cada objeto", _sumar_objetos)
	_boton(fila, "Vaciar inventario", _vaciar_inventario)

	_titulo(v, "Combate")
	fila = _fila(v)
	_botones_combate.append(_boton(fila, "Ganar ya", _ganar))
	_botones_combate.append(_boton(fila, "Enemigo al 50%", _enemigo_a_la_mitad))
	fila = _fila(v)
	_botones_combate.append(_boton(fila, "Forzar evento", _forzar.bind("evento")))
	_botones_combate.append(_boton(fila, "Forzar Inspiración", _forzar.bind("inspiracion")))

	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 2)
	columnas.add_child(v2)
	_titulo(v2, "Enemigos")
	var grilla := GridContainer.new()
	grilla.columns = 3
	grilla.add_theme_constant_override("h_separation", 4)
	grilla.add_theme_constant_override("v_separation", 2)
	v2.add_child(grilla)
	for nombre in ENEMIGOS:
		_texto(grilla, nombre, Color.WHITE)
		_botones_mapa.append(_boton(grilla, "Aparecer", _aparecer.bind(ENEMIGOS[nombre])))
		_botones_mapa.append(_boton(grilla, "Pelear", _pelear.bind(ENEMIGOS[nombre])))

func _titulo(padre: Control, texto: String) -> void:
	var l := _texto(padre, texto, Color("e0b34a"))
	l.add_theme_font_size_override("font_size", 9)

func _texto(padre: Control, texto: String, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", color)
	padre.add_child(l)
	return l

func _fila(padre: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	padre.add_child(h)
	return h

func _boton(padre: Control, texto: String, accion: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 7)
	b.add_theme_constant_override("h_separation", 2)
	var caja := StyleBoxFlat.new()
	caja.bg_color = Color(0.25, 0.17, 0.1)
	caja.set_content_margin_all(2)
	caja.content_margin_left = 4
	caja.content_margin_right = 4
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var c := caja.duplicate()
		if estado == "hover": c.bg_color = Color(0.45, 0.3, 0.12)
		if estado == "disabled": c.bg_color = Color(0.15, 0.12, 0.1)
		b.add_theme_stylebox_override(estado, c)
	b.pressed.connect(accion)
	padre.add_child(b)
	return b

func _casilla(padre: Control, texto: String, bandera: String) -> void:
	var c := CheckBox.new()
	c.text = texto
	c.focus_mode = Control.FOCUS_NONE
	c.add_theme_font_size_override("font_size", 7)
	c.button_pressed = get(bandera)
	if bandera == "modo_dios":
		c.toggled.connect(_fijar_modo_dios)
	else:
		c.toggled.connect(func(activo): set(bandera, activo))
	_casillas[bandera] = c
	padre.add_child(c)
