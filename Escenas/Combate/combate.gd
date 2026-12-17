extends Node2D

# Combate por turnos con ritmo (inspirado en Swords and Souls, ver DISENO_COMBATE.md):
#  - Tu turno es una VENTANA CORTA en la que encadenás habilidades (teclas 2 y 3).
#    Las animaciones no gastan la ventana; lo que apretás mientras hay una animación
#    queda EN ESPERA y sale apenas se pueda (también si lo apretás en el turno rival).
#  - El ataque BÁSICO (habilidad 0, tecla 1) CIERRA el turno: sale solo cuando se
#    termina la ventana, o antes si apretás 1.
#  - Extender el turno: cada habilidad encadenada suma tiempo a la ventana y daño
#    (COMBO), y si el rival queda ATURDIDO pierde su turno y seguís vos.
#  - Turno del enemigo: a veces una habilidad (la elige un bot) y siempre su básico.
#  - INSPIRACIÓN (a veces, al empezar un turno): tu personaje brilla y parpadea en
#    blanco unos segundos. Mientras brilla, Espacio = atacar, Shift = defender:
#      En tu turno:   Espacio → tu próximo golpe es crítico.   Shift → defensa perfecta, pero perdés la ventana.
#      Turno rival:   Shift → defensa perfecta (0 de daño).  Espacio → error: te pega crítico y quedás aturdido.
#    (En el código las respuestas se llaman "x" = ataque y "c" = defensa.)
#    Si no apretás nada, no pasa nada.
#  - EVENTOS (eventos_combate.gd): al empezar tu turno puede salir uno arriba, con
#    su rombo; elegís con ↑ ↓ ← → mientras seguís peleando.
#  - NADA PAUSA EL COMBATE: se premia hacer varias cosas a la vez. Entre una
#    Inspiración y un evento siempre pasan al menos "separacion_estimulos" segundos.
# Cada cuerpo (caballero, zombi, esqueleto...) tiene su kit de habilidades
# (kits_combate.gd). Si el jugador posee un cuerpo, pelea con el kit de ese cuerpo.

@export_group("Configuración de Combate")
@export var jugador_hp_max: int = 100          # solo si el combate se abre suelto (sin jugador del mundo)

@export_group("Audio")
@export var sfx_ataque: AudioStream
@export var sfx_danio: AudioStream

@onready var fondo: Sprite2D = $Fondo
@onready var anim_jugador: AnimatedSprite2D = $Escenario/Jugador
@onready var anim_enemigo: AnimatedSprite2D = $Escenario/Enemigo
var hud: HudCombate                          # interfaz (hud_combate.gd)
var jefe: JefeCombate = null                 # lógica propia si el enemigo es un jefe (kit "jefe")

# Controles de combate (versión de testing, después se definen unos universales):
# habilidades, pociones y pergaminos con clic; Espacio = crítico de ataque,
# Shift izq. = defensa perfecta; rombo de eventos con WASD (o clic en la opción).
const ROMBO_WASD := {"arriba": "arriba", "abajo": "abajo", "izquierda": "izquierda", "derecha": "derecha"}

# Todo esto se puede ajustar en el Inspector de Combate.tscn para probar el ritmo.
@export_group("Ritmo")
@export var duracion_ventana := 2.5            # segundos para encadenar habilidades antes del básico
@export var extension_combo := 0.75            # cada habilidad encadenada suma este tiempo a la ventana
@export var bono_combo := 0.10                 # +10% de daño por cada habilidad ya encadenada en el turno
@export var prob_habilidad_bot := 0.6          # chance de que el enemigo use una habilidad antes de su básico
@export_group("Inspiración")
@export var prob_inspiracion := 0.2            # chance por turno (más adelante la puede subir la Agilidad)
@export var duracion_inspiracion := 1.5        # segundos que brilla el personaje (para apretar Espacio o Shift)
@export_group("Eventos")
@export var prob_evento := 0.15                # chance al empezar cada turno tuyo (desde el turno 3)
@export var duracion_evento := 4.0             # segundos para leer y elegir (el combate sigue)
@export var max_eventos := 2                   # por combate
@export var turnos_entre_eventos := 3
@export var separacion_estimulos := 2.0        # segundos mínimos entre una Inspiración y un evento

const DURACION_BANNER := 1.8
const PAUSA_BOT := Vector2(0.8, 1.3)             # el bot "piensa" antes de actuar (mín, máx)
const MULT_CRITICO := 1.5
const MULT_FURIA := 1.25
const DURACION_CURACION := 1.2
const DURACION_EMBESTIDA := 0.15
const DURACION_CARGA := 0.45                     # aviso antes de un ataque fuerte
const FRAME_IMPACTO := 4                         # frame del ataque en que pega el golpe / sale la flecha (si el kit no dice "impacto")
const REDUCCION_GUARDIA := 0.4                   # con guardia, el golpe hace 40% del daño
# Estados que hacen daño al empezar el turno del que los tiene (fracción de su vida máxima).
const DANIO_POR_TURNO := {"veneno": 0.05, "sangrado": 0.04, "quemadura": 0.04}   # quemadura: pergamino de fuego

# Las hojas de enemigos ya vienen al tamaño de combate (63 px de alto, ver
# armar_enemigos.py ALTO_COMBATE): escala 1, más definidas que el caballero.
const ESCALA_SPRITES := 1.0

# --- Proyectiles (flecha, telaraña) ---
const ORIGEN_FLECHA := Vector2(-21, -45)         # centro del proyectil respecto de los pies del tirador (px de la hoja)
const ORIGEN_BAJO := Vector2(-33, -18)           # para tiradores bajos (la araña escupe a ras del piso)
const VELOCIDAD_FLECHA := 520.0

const DESPLAZAMIENTO_JUGADOR_X := -156.0
const DESPLAZAMIENTO_ENEMIGO_X := 153.0

var kit_jugador: Dictionary
var kit_enemigo: Dictionary
var enfriamiento := {true: [0.0, 0.0, 0.0], false: [0.0, 0.0, 0.0]}   # clave: es_jugador
var defensa := {true: "", false: ""}            # "guardia" / "evasion" activa en cada lado

var icono_defensa := {true: null, false: null}   # ícono de la habilidad que puso la defensa
var _vida_mostrada := {true: -1, false: -1}

var posicion_inicial := {}
var jugador_hp: int
var enemigo_hp: int
var enemigo_hp_max: int
var combate_terminado := false
var ocupado := false
var puede_actuar := false                        # la ventana de tu turno está abierta

# --- Ritmo del turno ---
var turno_n := 0                                 # turnos del jugador jugados
var _combo := 0                                  # habilidades encadenadas en este turno
var _ventana := 0.0                              # lo que queda de la ventana
var _ventana_total := 1.0
var _cerrar_turno := false                       # cerrar ya con el básico (tecla 1, evento, Inspiración)
var _en_cola := -1                               # habilidad en espera (-1 = ninguna)
var _sin_ventana_proxima := false                # un evento te sacó la ventana del próximo turno
var _ultimo_estimulo_ms := -100000               # cuándo terminó la última Inspiración o evento

# --- Estados con duración en turnos: aturdido, expuesto, furia, anclado ---
var estados := {true: {}, false: {}}

# --- Inspiración ---
var _inspiracion_restante := 0.0                 # > 0: el personaje brilla y se puede apretar Espacio / Shift
var _inspiracion_propia := false                 # salió en tu turno (true) o en el del rival
var _material_inspiracion: ShaderMaterial
var _tween_brillo: Tween
var _critico_listo := false                      # tu próximo golpe es crítico
var _defensa_perfecta := false                   # el próximo golpe enemigo hace 0
var _error_critico := false                      # el próximo golpe enemigo es crítico y te aturde
var _inspiracion_segura := false
var _forzar_inspiracion := false                 # lo fuerza el menú de trucos (F10)

# --- Eventos ---
var _eventos_en_combate: Array = []
var _ultimo_evento := -99
var _eleccion_evento := ""
var _evento_activo := false
var _forzar_evento := false                      # lo fuerza el menú de trucos (F10)
var _mult_danio_enemigo := 1.0
var _sin_guardia_enemigo := false

# Stats del jugador: se leen del jugador del plataformero en _cargar_jugador()
# (lámpara: fuerza y resistencia; herrero: arma y armadura). Estos son los de por defecto.
var bonus_arma: int = 10
var fuerza_jugador: int = 1
var bonus_armadura: int = 0
var resistencia_jugador: int = 1

func _ready() -> void:
	kit_enemigo = KitsCombate.kit(EstadoJuego.kit_enemigo)
	kit_jugador = KitsCombate.kit(_nombre_kit_jugador())
	_cargar_jugador()
	enemigo_hp_max = kit_enemigo["vida"]
	enemigo_hp = enemigo_hp_max

	# Sprites del enemigo que nos tocó, con el origen en los pies.
	if EstadoJuego.frames_combate_enemigo:
		anim_enemigo.sprite_frames = EstadoJuego.frames_combate_enemigo
	# Los jefes pueden verse más grandes ("escala_combate" en su kit, p. ej. Malakor).
	var escala_enemigo: float = ESCALA_SPRITES * float(kit_enemigo.get("escala_combate", 1.0))
	anim_enemigo.scale = Vector2(escala_enemigo, escala_enemigo)
	anim_enemigo.offset.y = Enemigo.offset_pies(anim_enemigo.sprite_frames)
	# Si el jugador posee un cuerpo, pelea con ese cuerpo.
	if EstadoJuego.poseido and EstadoJuego.frames_combate_poseido:
		anim_jugador.sprite_frames = EstadoJuego.frames_combate_poseido
		anim_jugador.scale = Vector2(-ESCALA_SPRITES, ESCALA_SPRITES)   # las hojas miran a la izquierda: lo damos vuelta
		anim_jugador.offset.y = Enemigo.offset_pies(anim_jugador.sprite_frames)
		anim_jugador.position.y = anim_enemigo.position.y

	_poner_fondo(kit_enemigo.get("fondo", ""))
	_centrar_segun_pantalla_real()
	posicion_inicial = {true: anim_jugador.position, false: anim_enemigo.position}

	_material_inspiracion = ShaderMaterial.new()
	_material_inspiracion.shader = load("res://Escenas/Combate/inspiracion.gdshader")
	_material_inspiracion.set_shader_parameter("brillo", 0.0)
	anim_jugador.material = _material_inspiracion

	hud = HudCombate.new()
	$HUD.add_child(hud)
	var nombre_jugador: String = "Caballero" if not EstadoJuego.poseido else kit_jugador["nombre"]
	hud.configurar(kit_jugador, kit_enemigo, _retrato(anim_jugador.sprite_frames), _retrato(anim_enemigo.sprite_frames), nombre_jugador)
	for i in 3:
		hud.boton(i).pressed.connect(_usar_habilidad.bind(i))
	hud.consumible_usado.connect(_usar_consumible)
	_actualizar_consumibles()
	if kit_enemigo.has("jefe"):
		jefe = load(kit_enemigo["jefe"]).new()
		jefe.c = self
		jefe.name = "Jefe"
		add_child(jefe)

	anim_jugador.play("Idle")
	anim_enemigo.play("Idle")
	anim_jugador.frame_changed.connect(_al_cambiar_frame.bind(true))
	anim_enemigo.frame_changed.connect(_al_cambiar_frame.bind(false))
	anim_enemigo.animation_finished.connect(_al_terminar_animacion.bind(anim_enemigo))
	anim_jugador.set_meta("kit", kit_jugador)
	anim_enemigo.set_meta("kit", kit_enemigo)
	anim_jugador.animation_finished.connect(_al_terminar_animacion.bind(anim_jugador))
	_actualizar_hud()
	_iniciar_combate()

# La vida es compartida con el plataformero: el combate arranca con la vida que
# traías (si te pegó una trampa, entrás debilitado) y con tus mejoras y stats.
func _cargar_jugador() -> void:
	var jugador := EstadoJuego.jugador_en_combate()
	if jugador == null:
		jugador_hp = jugador_hp_max           # combate abierto suelto para probarlo
		return
	jugador_hp_max = jugador.hp_maximo
	jugador_hp = clampi(jugador.hp_actual, 1, jugador_hp_max)
	bonus_arma = jugador.bonus_arma
	fuerza_jugador = jugador.fuerza
	bonus_armadura = jugador.bonus_armadura
	resistencia_jugador = jugador.resistencia

# Fondo propio del enemigo (Malakor): se escala para tapar lo mismo que el de siempre.
func _poner_fondo(ruta: String) -> void:
	if ruta == "" or not ResourceLoader.exists(ruta) or fondo.texture == null:
		return
	var tam_antes: Vector2 = fondo.texture.get_size() * fondo.scale
	var tex: Texture2D = load(ruta)
	var esc := maxf(tam_antes.x / tex.get_width(), tam_antes.y / tex.get_height())
	fondo.texture = tex
	fondo.scale = Vector2(esc, esc)

func _centrar_segun_pantalla_real() -> void:
	var centro_real_x = get_viewport_rect().size.x / 2.0
	fondo.position.x = centro_real_x
	anim_jugador.position.x = centro_real_x + DESPLAZAMIENTO_JUGADOR_X
	anim_enemigo.position.x = centro_real_x + DESPLAZAMIENTO_ENEMIGO_X

func reproducir_sfx(pista: AudioStream) -> void:
	if pista == null:
		return
	var sfx_player = AudioStreamPlayer.new()
	sfx_player.stream = pista
	add_child(sfx_player)
	sfx_player.play()
	sfx_player.finished.connect(sfx_player.queue_free)

func _al_cambiar_frame(es_jugador: bool) -> void:
	var anim := _sprite(es_jugador)
	if anim.animation.begins_with("Ataque") and anim.frame == _frame_impacto(es_jugador):
		reproducir_sfx(sfx_ataque if es_jugador else sfx_danio)

func _frame_impacto(es_jugador: bool, h: Dictionary = {}) -> int:
	return h.get("impacto", (kit_jugador if es_jugador else kit_enemigo).get("impacto", FRAME_IMPACTO))

func _al_terminar_animacion(anim: AnimatedSprite2D) -> void:
	if anim.animation in ["Bloqueo", "Herido", "Hechizo"] and not combate_terminado:
		anim.play(_idle(anim == anim_jugador))

# Animación de reposo: la del jefe puede cambiar con la fase ("Idle 2").
func _idle(es_jugador: bool) -> String:
	return jefe.anim_idle() if (jefe and not es_jugador) else "Idle"

func _process(delta: float) -> void:
	for lado in enfriamiento:
		for i in 3:
			enfriamiento[lado][i] = maxf(enfriamiento[lado][i] - delta, 0.0)
	for tipo in enfriamiento_consumible:
		enfriamiento_consumible[tipo] = maxf(enfriamiento_consumible[tipo] - delta, 0.0)
	if Trucos.sin_enfriamientos:
		enfriamiento[true] = [0.0, 0.0, 0.0]
		for tipo in enfriamiento_consumible:
			enfriamiento_consumible[tipo] = 0.0
	for tipo in enfriamiento_consumible:
		hud.enfriamiento_consumible(tipo, enfriamiento_consumible[tipo], OBJETOS.ENFRIAMIENTO[tipo])
	if puede_actuar and not ocupado and not Trucos.turno_sin_limite:
		_ventana = maxf(_ventana - delta, 0.0)         # las animaciones no gastan la ventana
	if puede_actuar:
		hud.ventana_fraccion(_ventana / maxf(_ventana_total, 0.01))
	_actualizar_hud()
	if combate_terminado:
		return
	if _inspiracion_restante > 0.0:
		_inspiracion_restante -= delta
		if _inspiracion_restante <= 0.0:
			_resolver_inspiracion("")

# Espacio / Shift durante la Inspiración y WASD durante un evento. Va en _input
# para que nada más (botones, foco) se lleve esas teclas.
func _input(event: InputEvent) -> void:
	if combate_terminado or event.is_echo() or not event.is_pressed():
		return
	if _inspiracion_restante > 0.0:
		if event.is_action_pressed("critico"):
			_resolver_inspiracion("x")
			get_viewport().set_input_as_handled()
			return
		elif event.is_action_pressed("defensa_perfecta"):
			_resolver_inspiracion("c")
			get_viewport().set_input_as_handled()
			return
	if _evento_activo:
		for dir in ROMBO_WASD:
			if event.is_action_pressed(ROMBO_WASD[dir]):
				if _eleccion_evento == "":
					_eleccion_evento = dir
				get_viewport().set_input_as_handled()
				return

# ------------------------------------------------------------------ turnos
func _iniciar_combate() -> void:
	hud.cartel("¡Inicia la pelea!")
	await get_tree().create_timer(DURACION_BANNER).timeout
	hud.ocultar_cartel()
	if jefe:
		await jefe.al_iniciar()

	while not combate_terminado:
		await _danio_por_turno(true)
		if combate_terminado:
			break
		await _turno_jugador()
		defensa[false] = ""        # la defensa del enemigo duraba hasta el fin de este turno
		_bajar_estados(true)
		if combate_terminado:
			break
		if _tiene(false, "aturdido"):
			# El rival pierde su turno: tu turno se extiende.
			_consumir(false, "aturdido")
			_bajar_estados(false)
			hud.mensaje("%s está aturdido: ¡seguís vos!" % kit_enemigo["nombre"])
			_numero_flotante(anim_enemigo, "ATURDIDO", Color(0.7, 0.8, 1.0))
			await _pausa(0.5)
			continue
		await _danio_por_turno(false)
		if combate_terminado:
			break
		if jefe:
			await jefe.turno_enemigo()
		else:
			await _turno_enemigo()
		defensa[true] = ""         # y la del jugador, hasta el fin del turno enemigo
		_bajar_estados(false)

func _turno_jugador() -> void:
	turno_n += 1
	_combo = 0
	_cerrar_turno = false
	hud.turno(true)
	var con_ventana := true
	if _tiene(true, "aturdido") or _sin_ventana_proxima:
		if _tiene(true, "aturdido"):
			_consumir(true, "aturdido")
			hud.mensaje("Estás aturdido: perdés tu ventana.")
			_numero_flotante(anim_jugador, "ATURDIDO", Color(0.7, 0.8, 1.0))
		else:
			hud.mensaje("Perdés tu ventana.")
		_sin_ventana_proxima = false
		await _pausa(0.8)
		con_ventana = false
	else:
		# Ni el evento ni la Inspiración frenan el turno: corren en paralelo.
		if jefe:
			jefe.al_empezar_turno_jugador()        # p. ej. la Orden de muerte de Malakor
			if jefe.permite_eventos():
				_tal_vez_evento()
		else:
			_tal_vez_evento()
		_tal_vez_inspiracion(true)
	if con_ventana and not combate_terminado:
		_ventana_total = duracion_ventana
		_ventana = duracion_ventana
		puede_actuar = true
		while not combate_terminado and not _cerrar_turno and (_ventana > 0.0 or ocupado):
			if not ocupado and _en_cola >= 0:
				var en_espera := _en_cola
				_en_cola = -1
				_ejecutar(true, en_espera)
			await get_tree().process_frame
		puede_actuar = false
		while ocupado:                                 # que termine la acción en curso
			await get_tree().process_frame
	hud.ventana_fraccion(0.0)
	if combate_terminado:
		return
	await _ejecutar(true, 0, true)                 # el básico cierra el turno

func _turno_enemigo() -> void:
	hud.turno(false)
	hud.ventana_fraccion(1.0)
	_tal_vez_inspiracion(false)                    # tenés hasta que llegue el golpe para leerlo
	await _pausa(randf_range(PAUSA_BOT.x, PAUSA_BOT.y))
	if combate_terminado:
		return
	if randf() < prob_habilidad_bot:
		var i := _elegir_accion_bot()
		if i > 0:
			await _ejecutar(false, i)
			if combate_terminado:
				return
			await _pausa(0.4)
	await _ejecutar(false, 0, true)                # su básico cierra su turno

func _elegir_accion_bot() -> int:
	var opciones: Array = []
	var total := 0.0
	for i in range(1, 3):
		if enfriamiento[false][i] > 0.0:
			continue
		var h: Dictionary = kit_enemigo["habilidades"][i]
		var peso := 0.0
		match h["tipo"]:
			"ataque":
				peso = 3.0 if h["mult"] >= 1.5 else 2.0
				if h.has("robo_vida") and enemigo_hp < enemigo_hp_max * 0.6:
					peso = 3.5                 # herido, prefiere morder para curarse
			"guardia", "evasion":
				if defensa[false] == "" and not (_sin_guardia_enemigo and h["tipo"] == "guardia"):
					peso = 3.5 if enemigo_hp < enemigo_hp_max * 0.45 else 1.2
			"curacion":
				if enemigo_hp < enemigo_hp_max * 0.6:
					peso = 2.5
		if peso > 0.0:
			opciones.append([i, peso])
			total += peso
	if opciones.is_empty():
		return -1
	var tirada := randf() * total
	for o in opciones:
		tirada -= o[1]
		if tirada <= 0.0:
			return o[0]
	return opciones[-1][0]

func _pausa(segundos: float) -> void:
	await get_tree().create_timer(segundos).timeout

# ------------------------------------------------------------------ estados
func _tiene(es_jugador: bool, estado: String) -> bool:
	return estados[es_jugador].get(estado, 0) > 0

func _poner_estado(es_jugador: bool, estado: String, turnos: int) -> void:
	var kit := kit_jugador if es_jugador else kit_enemigo
	if estado in kit.get("inmune", []):
		_numero_flotante(_sprite(es_jugador), "INMUNE", Color(0.75, 0.75, 0.85))
		hud.mensaje("%s es inmune al %s." % ["Tu cuerpo" if es_jugador else kit_enemigo["nombre"], estado])
		return
	estados[es_jugador][estado] = maxi(estados[es_jugador].get(estado, 0), turnos)
	var nombre: String = "Quedás" if es_jugador else kit_enemigo["nombre"] + " queda"
	hud.mensaje("%s %s." % [nombre, estado])

func _consumir(es_jugador: bool, estado: String) -> void:
	estados[es_jugador][estado] = estados[es_jugador].get(estado, 1) - 1
	if estados[es_jugador][estado] <= 0:
		estados[es_jugador].erase(estado)

# Al final de su turno bajan los estados que duran turnos (el aturdimiento se
# gasta cuando hace perder un turno).
func _bajar_estados(es_jugador: bool) -> void:
	for e in estados[es_jugador].keys():
		if e != "aturdido":
			_consumir(es_jugador, e)

func _texto_estados(es_jugador: bool) -> String:
	var partes: Array = []
	if jefe and not es_jugador:
		var del_jefe := jefe.texto_estados()
		if del_jefe != "":
			partes.append(del_jefe)
	for e in estados[es_jugador]:
		partes.append("%s %d" % [e.to_upper(), estados[es_jugador][e]])
	if es_jugador:
		if _critico_listo:
			partes.append("CRÍTICO LISTO")
		if _defensa_perfecta:
			partes.append("DEFENSA PERFECTA")
		if _en_cola >= 0:
			partes.append("EN ESPERA: " + kit_jugador["habilidades"][_en_cola]["nombre"].to_upper())
	return " · ".join(partes)

# Veneno y sangrado: hacen daño al empezar el turno del que los tiene.
func _danio_por_turno(es_jugador: bool) -> void:
	for e in DANIO_POR_TURNO:
		if _tiene(es_jugador, e) and not combate_terminado:
			var maximo: int = jugador_hp_max if es_jugador else enemigo_hp_max
			var d := maxi(1, int(maximo * DANIO_POR_TURNO[e]))
			var quien: String = "Sufrís" if es_jugador else kit_enemigo["nombre"] + " sufre"
			danio_directo(es_jugador, d, "%s %d de daño por %s." % [quien, d, e], Color(0.6, 1.0, 0.4))
			await _pausa(0.4)

# Daño que no es un golpe (veneno, efectos de jefe): sin defensa ni animación.
func danio_directo(a_jugador: bool, cantidad: int, texto := "", color := Color(1.0, 0.85, 0.4)) -> void:
	if combate_terminado:
		return
	if a_jugador and Trucos.invencible:
		cantidad = 0
	if a_jugador:
		jugador_hp = maxi(jugador_hp - cantidad, 0)
	else:
		enemigo_hp = maxi(enemigo_hp - cantidad, 0)
		if jefe:
			jefe.despues_de_danio()
	_destello(_sprite(a_jugador), Color(1.6, 0.6, 0.6), 0.2)
	_numero_flotante(_sprite(a_jugador), str(cantidad), color)
	if texto != "":
		hud.mensaje(texto)
	_actualizar_hud()
	_revisar_fin_combate()

# ------------------------------------------------------------------ Inspiración
# Inspiración o evento: nunca los dos a la vez, y con un respiro entre uno y otro.
func _puede_estimular() -> bool:
	return _inspiracion_restante <= 0.0 and not _evento_activo \
		and Time.get_ticks_msec() - _ultimo_estimulo_ms >= int(separacion_estimulos * 1000.0)

# Puede empezar una Inspiración: el personaje brilla y parpadea en blanco. No
# frena nada; mientras brilla, Espacio o Shift (ver _process y _resolver_inspiracion).
func _tal_vez_inspiracion(turno_propio: bool) -> void:
	if _tiene(true, "anclado") or not _puede_estimular():
		return
	var sale := _forzar_inspiracion or (turno_propio and _inspiracion_segura) or randf() < prob_inspiracion + EstadoJuego.bonus_inspiracion()
	if not sale:
		return
	_forzar_inspiracion = false
	if turno_propio:
		_inspiracion_segura = false
	_inspiracion_propia = turno_propio
	_inspiracion_restante = duracion_inspiracion
	if _tween_brillo:
		_tween_brillo.kill()
	_tween_brillo = create_tween().set_loops()
	_tween_brillo.tween_method(_fijar_brillo, 0.2, 0.75, 0.18)
	_tween_brillo.tween_method(_fijar_brillo, 0.75, 0.2, 0.18)

func _fijar_brillo(valor: float) -> void:
	_material_inspiracion.set_shader_parameter("brillo", valor)

func _resolver_inspiracion(eleccion: String) -> void:
	_inspiracion_restante = 0.0
	_ultimo_estimulo_ms = Time.get_ticks_msec()
	if _tween_brillo:
		_tween_brillo.kill()
	_tween_brillo = create_tween()
	_tween_brillo.tween_method(_fijar_brillo, float(_material_inspiracion.get_shader_parameter("brillo")), 0.0, 0.15)
	match [_inspiracion_propia, eleccion]:
		[true, "x"]:
			_critico_listo = true
			_numero_flotante(anim_jugador, "¡INSPIRADO!", Color(1.0, 0.95, 0.6))
		[true, "c"]:
			_defensa_perfecta = true
			if puede_actuar:
				_cerrar_turno = true                       # la defensa te cuesta la ventana
			else:
				_sin_ventana_proxima = true
			_numero_flotante(anim_jugador, "EN GUARDIA", Color(0.7, 0.9, 1.0))
		[false, "c"]:
			_defensa_perfecta = true
			_numero_flotante(anim_jugador, "EN GUARDIA", Color(0.7, 0.9, 1.0))
		[false, "x"]:
			_error_critico = true
			_numero_flotante(anim_jugador, "¡A DESTIEMPO!", Color(1.0, 0.5, 0.4))

# ------------------------------------------------------------------ eventos
func _tal_vez_evento() -> void:
	if not _puede_estimular():
		return                                     # si estaba forzado (trucos), queda para otro turno
	if not _forzar_evento:
		if turno_n < 3 or _eventos_en_combate.size() >= max_eventos:
			return
		if turno_n - _ultimo_evento < turnos_entre_eventos or randf() >= prob_evento:
			return
	_forzar_evento = false
	var id := EventosCombate.elegir(_contexto_evento())
	if id != "":
		_correr_evento(id)                         # sin await: el combate sigue

func _contexto_evento() -> Dictionary:
	return {
		"enemigo": EstadoJuego.kit_enemigo,
		"cuerpo": _nombre_kit_jugador(),
		"vida_jugador": float(jugador_hp) / maxf(jugador_hp_max, 1),
		"vida_enemigo": float(enemigo_hp) / maxf(enemigo_hp_max, 1),
		"turno": turno_n,
		"vencidos": EstadoJuego.enemigos_derrotados.size(),
		"usados_en_combate": _eventos_en_combate,
		"vistos": EstadoJuego.eventos_vistos,
	}

func _correr_evento(id: String) -> void:
	_eventos_en_combate.append(id)
	_ultimo_evento = turno_n
	if not EstadoJuego.eventos_vistos.has(id):
		EstadoJuego.eventos_vistos.append(id)
	await _mostrar_evento(EventosCombate.EVENTOS[id], duracion_evento)

# Muestra un evento (de la lista o armado por un jefe) en el rombo y aplica la
# opción elegida. No pausa el combate.
func _mostrar_evento(e: Dictionary, duracion: float) -> void:
	_evento_activo = true
	var texto: String = e["texto"]
	if texto.contains("%s"):
		texto = texto % kit_enemigo["nombre"].to_upper()
	_eleccion_evento = ""
	hud.mostrar_evento(texto, e["opciones"])
	hud.opcion_evento.connect(_al_elegir_evento)
	var t := 0.0
	while t < duracion and _eleccion_evento == "" and not combate_terminado:
		await get_tree().process_frame
		t += get_process_delta_time()
		hud.tiempo_evento(1.0 - t / duracion)
		if _eleccion_evento != "" and not e["opciones"].has(_eleccion_evento):
			_eleccion_evento = ""                  # esa dirección no tiene opción
	hud.opcion_evento.disconnect(_al_elegir_evento)
	var eleccion: String = _eleccion_evento if _eleccion_evento != "" else e.get("por_defecto", "")
	if eleccion != "" and e["opciones"].has(eleccion) and not combate_terminado:
		hud.resaltar_opcion(eleccion)
		await _aplicar_efectos(e["opciones"][eleccion]["efectos"])
		await _pausa(0.4)
	hud.ocultar_evento()
	_evento_activo = false
	_ultimo_estimulo_ms = Time.get_ticks_msec()
	_revisar_fin_combate()

func _al_elegir_evento(dir: String) -> void:
	_eleccion_evento = dir

func _aplicar_efectos(lista: Array) -> void:
	for ef in lista:
		if combate_terminado:
			return
		match ef[0]:
			"golpe":
				_golpe_libre(true, ef[1], ef[2])
			"golpe_enemigo":
				_golpe_libre(false, ef[1], false)
			"curar_pct":
				_curar(true, maxi(1, int(jugador_hp_max * ef[1])))
			"curar_enemigo":
				_curar(false, ef[1])
			"estado":
				_poner_estado(ef[1] == "jugador", ef[2], ef[3])
			"guardia":
				defensa[true] = "guardia"
				icono_defensa[true] = KitsCombate.icono({"icono": "HabilidadMuroEscudo.png"})
			"defensa_perfecta":
				_defensa_perfecta = true
			"reiniciar_enfriamientos":
				enfriamiento[true] = [0.0, 0.0, 0.0]
			"inspiracion_segura":
				_inspiracion_segura = true
			"perder_ventana":
				if puede_actuar:
					_cerrar_turno = true
				else:
					_sin_ventana_proxima = true
			"esquirlas":
				var jugador := EstadoJuego.jugador_en_combate()
				if jugador:
					jugador.esquirlas_alma = maxi(jugador.esquirlas_alma + ef[1], 0)
					jugador.notificar_inventario_hud()
				_numero_flotante(anim_jugador, "+%d esquirlas" % ef[1], Color(0.6, 0.9, 1.0))
			"quitar_guardia_enemigo":
				_sin_guardia_enemigo = true
				if defensa[false] == "guardia":
					defensa[false] = ""
			"debilitar_enemigo":
				_mult_danio_enemigo *= ef[1]
			"flag":
				EstadoJuego.sumar_flag(ef[1], ef[2])
			"perdonar":
				await _perdonar()
			"azar":
				await _aplicar_efectos(ef[2] if randf() < ef[1] else ef[3])
			"jefe":
				if jefe:
					await jefe.efecto(ef[1])
	_actualizar_hud()

# Golpe que regala un evento: instantáneo (destello y número), sin animación, para
# no pisar lo que esté haciendo cada uno.
func _golpe_libre(de_jugador: bool, mult: float, critico: bool) -> void:
	var h := {"nombre": "Golpe", "tipo": "ataque", "mult": mult, "critico": critico}
	_destello(_sprite(de_jugador), Color(1.8, 1.6, 0.9), 0.3)
	_impacto(de_jugador, h)
	_revisar_fin_combate()

func _perdonar() -> void:
	combate_terminado = true
	puede_actuar = false
	EstadoJuego.marcar_enemigo_derrotado(EstadoJuego.id_enemigo_en_combate)
	hud.resultado("Victoria", true)
	hud.cartel("Lo dejás ir")
	var t := create_tween()
	t.tween_property(anim_enemigo, "modulate:a", 0.0, 1.0)
	await _pausa(1.6)
	EstadoJuego.terminar_combate("perdonar", jugador_hp)

# ------------------------------------------------------------------ habilidades
# Tecla o botón 1-2-3. El básico (1) cierra el turno ya. Las otras, si hay una
# animación en curso o no es tu ventana, quedan en espera (una sola a la vez).
# Pociones y pergaminos (los vende Slix; inventario en EstadoJuego, catálogo en
# Escenas/Objetos/objetos.gd): un clic en la ranura gasta uno y aplica su efecto.
# Se pueden usar en cualquier momento (no gastan la ventana).
# Ranura i = OBJETOS.POCIONES[i] / OBJETOS.PERGAMINOS[i].
const OBJETOS := preload("res://Escenas/Objetos/objetos.gd")
const ESTADOS_NEGATIVOS := ["aturdido", "expuesto", "anclado", "veneno", "sangrado", "quemadura"]
var enfriamiento_consumible := {"pocion": 0.0, "pergamino": 0.0}   # segundos (OBJETOS.ENFRIAMIENTO)

func _id_consumible(tipo: String, indice: int) -> String:
	var lista: Array = OBJETOS.POCIONES if tipo == "pocion" else OBJETOS.PERGAMINOS
	return lista[indice] if indice < lista.size() else ""

func _actualizar_consumibles() -> void:
	for tipo in ["pocion", "pergamino"]:
		for i in 3:
			var id := _id_consumible(tipo, i)
			if id != "":
				hud.consumible(tipo, i, OBJETOS.icono(id), EstadoJuego.cantidad_objeto(id), OBJETOS.dato(id).get("nombre", id))

func _usar_consumible(tipo: String, indice: int) -> void:
	if combate_terminado:
		return
	if enfriamiento_consumible.get(tipo, 0.0) > 0.0:
		hud.mensaje("Esperá %d s para usar %s." % [ceili(enfriamiento_consumible[tipo]), "otro pergamino" if tipo == "pergamino" else "otra poción"])
		return
	var id := _id_consumible(tipo, indice)
	var efecto: Dictionary = EstadoJuego.usar_objeto(id) if id != "" else {}
	if efecto.is_empty():
		hud.mensaje("No te quedan de esos. Slix vende.")
		return
	enfriamiento_consumible[tipo] = OBJETOS.ENFRIAMIENTO[tipo]
	# Inteligencia: rinde más y a veces no se gasta.
	var potencia := EstadoJuego.potencia_consumibles()
	for clave in ["cura", "danio"]:
		if efecto.has(clave):
			efecto[clave] = roundi(efecto[clave] * potencia)
	_aplicar_objeto(efecto)
	if randf() < EstadoJuego.chance_no_gastar():
		EstadoJuego.agregar_objeto(id, 1)
		_numero_flotante(anim_jugador, "¡NO SE GASTÓ!", Color(0.6, 0.85, 1.0), 11)
	_actualizar_consumibles()
	_actualizar_hud()
	_revisar_fin_combate()

func _aplicar_objeto(efecto: Dictionary) -> void:
	if efecto.has("cura"):
		_curar(true, efecto["cura"])
	if efecto.get("limpia_estados", false):
		for e in ESTADOS_NEGATIVOS:
			estados[true].erase(e)
		hud.mensaje("Te sentís limpio: se fueron los efectos.")
	if efecto.has("reduccion_danio"):
		# Acá no existe el estado "protegido" del repo del compañero: se usa la guardia
		# de siempre (el próximo golpe hace REDUCCION_GUARDIA del daño).
		defensa[true] = "guardia"
		icono_defensa[true] = KitsCombate.icono({"icono": "HabilidadMuroEscudo.png"})
		hud.mensaje("El pergamino te envuelve: el próximo golpe te hace menos daño.")
	if efecto.has("danio"):
		danio_directo(false, efecto["danio"], "El pergamino estalla: %d de daño." % efecto["danio"], Color(1.0, 0.55, 0.3))
		if efecto.has("estado") and not combate_terminado:
			_poner_estado(false, efecto["estado"], efecto.get("turnos", 1))

func _usar_habilidad(indice: int) -> void:
	if combate_terminado:
		return
	if indice == 0:
		if puede_actuar:
			_cerrar_turno = true
		return
	if enfriamiento[true][indice] > 0.0:
		return
	if not puede_actuar or ocupado:
		if _en_cola < 0:
			_en_cola = indice
		return
	_ejecutar(true, indice)

func _ejecutar(es_jugador: bool, indice: int, forzar := false) -> void:
	if combate_terminado or (enfriamiento[es_jugador][indice] > 0.0 and not forzar):
		return
	var kit := kit_jugador if es_jugador else kit_enemigo
	var h: Dictionary = kit["habilidades"][indice]
	if jefe and not es_jugador:
		h = jefe.ajustar_habilidad(indice, h)
	enfriamiento[es_jugador][indice] = h["cooldown"]
	var en_ventana := es_jugador and puede_actuar and indice > 0
	ocupado = true
	var actor := _sprite(es_jugador)
	match h["tipo"]:
		"ataque":
			await _atacar(es_jugador, h, kit["a_distancia"])
		"curacion":
			_curar(es_jugador, h["curacion"])
			actor.play("Descanso")
			await get_tree().create_timer(DURACION_CURACION).timeout
		"guardia":
			defensa[es_jugador] = "guardia"
			icono_defensa[es_jugador] = KitsCombate.icono(h)
			hud.mensaje(("%s: te cubrís con el escudo." if es_jugador else "%s: " + kit_enemigo["nombre"] + " se cubre con el escudo.") % h["nombre"])
			actor.play("Bloqueo")
			await actor.animation_finished
		"evasion":
			defensa[es_jugador] = "evasion"
			icono_defensa[es_jugador] = KitsCombate.icono(h)
			hud.mensaje(("%s: vas a esquivar el próximo golpe." if es_jugador else "%s: " + kit_enemigo["nombre"] + " esquivará el próximo golpe.") % h["nombre"])
			await get_tree().create_timer(0.4).timeout
	if not combate_terminado:
		actor.play(_idle(es_jugador))
	# Combo: cada habilidad encadenada en tu ventana la extiende y suma daño.
	if en_ventana and not combate_terminado:
		_combo += 1
		_ventana += extension_combo
		_ventana_total = maxf(_ventana_total, _ventana)
		hud.turno_texto("Tu turno · Combo x%d" % _combo)
	ocupado = false
	_actualizar_hud()
	_revisar_fin_combate()

func _atacar(es_jugador: bool, h: Dictionary, a_distancia: bool) -> void:
	var actor := _sprite(es_jugador)
	var rival := _sprite(not es_jugador)
	var hacia := 1.0 if es_jugador else -1.0
	var fuerte: bool = h["mult"] >= 1.5
	if fuerte:
		hud.mensaje(("Cargás %s..." % h["nombre"]) if es_jugador else ("%s carga %s..." % [kit_enemigo["nombre"], h["nombre"]]))
		await _destello(actor, Color(1.8, 0.7, 0.5), DURACION_CARGA)
	var animacion: String = h.get("anim", "Ataque")
	actor.play(animacion if actor.sprite_frames.has_animation(animacion) else "Ataque")
	if a_distancia:
		await _esperar_frame(actor, _frame_impacto(es_jugador, h))
		await _disparar_flecha(actor, rival.position.x - 10.0 * hacia, fuerte)
		_impacto(es_jugador, h)
		if actor.is_playing():
			await actor.animation_finished
	else:
		var ida := create_tween()
		ida.tween_property(actor, "position:x", posicion_inicial[es_jugador].x + h.get("embestida", 45.0) * hacia, DURACION_EMBESTIDA)
		await _esperar_frame(actor, _frame_impacto(es_jugador, h))
		_impacto(es_jugador, h)
		if actor.is_playing():
			await actor.animation_finished
		var vuelta := create_tween()
		vuelta.tween_property(actor, "position:x", posicion_inicial[es_jugador].x, DURACION_EMBESTIDA)
		await vuelta.finished

# El golpe llega: se aplica la defensa del que lo recibe.
func _impacto(atacante_es_jugador: bool, h: Dictionary) -> void:
	if combate_terminado:
		return
	var recibe := not atacante_es_jugador
	var sprite_recibe := _sprite(recibe)
	var danio := _calcular_danio(atacante_es_jugador, h["mult"])
	var texto := ""
	var esquivo := false
	# Crítico: regalado por un evento, por la Inspiración (Espacio en tu turno), porque el
	# que recibe está expuesto, o por un error crítico (Espacio en el turno rival).
	var critico: bool = h.get("critico", false) or _tiene(recibe, "expuesto")
	if atacante_es_jugador and _critico_listo:
		critico = true
		_critico_listo = false
	if recibe and _error_critico:
		critico = true
		_error_critico = false
		_poner_estado(true, "aturdido", 1)
	if critico:
		danio = int(danio * MULT_CRITICO)
	var defensa_recibe: String = defensa[recibe]
	if recibe and _defensa_perfecta:
		defensa_recibe = "perfecta"
	if atacante_es_jugador and jefe and jefe.bloquea(h):
		defensa_recibe = "escudo_jefe"
	match defensa_recibe:
		"perfecta":
			danio = 0
			esquivo = true
			_defensa_perfecta = false
			texto = "¡Defensa perfecta!"
			if sprite_recibe.sprite_frames.has_animation("Bloqueo"):
				sprite_recibe.play("Bloqueo")
		"evasion":
			danio = 0
			esquivo = true
			defensa[recibe] = ""                    # la evasión sirve para un solo golpe
			texto = "¡Esquivaste el golpe!" if recibe else "¡%s esquivó el golpe!" % kit_enemigo["nombre"]
			_paso_atras(recibe)
		"escudo_jefe":
			danio = 0
			esquivo = true
			texto = "¡%s lo bloquea con el escudo! Los básicos no le hacen nada." % kit_enemigo["nombre"]
			if sprite_recibe.sprite_frames.has_animation("Bloqueo"):
				sprite_recibe.play("Bloqueo")
		"guardia":
			danio = int(danio * REDUCCION_GUARDIA)
			texto = ("Bloqueaste: %d de daño" % danio) if recibe else ("%s bloqueó: %d de daño" % [kit_enemigo["nombre"], danio])
			if sprite_recibe.sprite_frames.has_animation("Bloqueo"):
				sprite_recibe.play("Bloqueo")
		_:
			texto = ("Usaste %s: %d de daño" % [h["nombre"], danio]) if atacante_es_jugador else ("%s usó %s: %d de daño" % [kit_enemigo["nombre"], h["nombre"], danio])
			_destello(sprite_recibe, Color(2.0, 0.45, 0.45), 0.22)
			if danio > 0 and sprite_recibe.sprite_frames.has_animation("Herido") and not sprite_recibe.animation.begins_with("Ataque"):
				sprite_recibe.play("Herido")
	if recibe and Trucos.invencible:
		danio = 0
	if recibe:
		jugador_hp = maxi(jugador_hp - danio, 0)
	else:
		enemigo_hp = maxi(enemigo_hp - danio, 0)
	if jefe:
		jefe.al_impactar(atacante_es_jugador, h)
		if not recibe and danio > 0:
			jefe.despues_de_danio()
	if critico and not esquivo:
		texto = "¡CRÍTICO! " + texto
	# Habilidades que aturden (Escudazo, Golpe Fuerte): el rival pierde su próximo turno.
	if h.has("aturde") and not esquivo and danio > 0:
		_poner_estado(recibe, "aturdido", h["aturde"])
	hud.mensaje(texto)
	if h.has("veneno") and not esquivo and danio > 0:
		_poner_estado(recibe, "veneno", h["veneno"])
	if esquivo:
		var aviso := {"perfecta": "PERFECTA", "escudo_jefe": "¡BLOQUEADO!"}
		_numero_flotante(sprite_recibe, aviso.get(defensa_recibe, "ESQUIVA"))
	elif critico:
		_numero_flotante(sprite_recibe, "¡%d!" % danio, Color(1.0, 0.55, 0.2), 20)
	else:
		_numero_flotante(sprite_recibe, str(danio))
	# Robo de vida (Mordisco): el atacante se cura con parte del daño que hizo.
	if h.has("robo_vida") and danio > 0:
		var cura := maxi(1, int(danio * h["robo_vida"]))
		if atacante_es_jugador:
			jugador_hp = mini(jugador_hp + cura, jugador_hp_max)
		else:
			enemigo_hp = mini(enemigo_hp + cura, enemigo_hp_max)
		_numero_flotante(_sprite(atacante_es_jugador), "+%d" % cura, Color(0.5, 1.0, 0.5))
	_actualizar_hud()

func _calcular_danio(atacante_es_jugador: bool, mult: float) -> int:
	if atacante_es_jugador:
		var bono_fuerza := 1.0 + fuerza_jugador * 0.10
		# El cuerpo poseído pega con su propio daño base (el esqueleto 11, el guerrero 9...)
		# y las mejoras del herrero se suman encima.
		var arma := bonus_arma + KitsCombate.diferencia_con_caballero(_nombre_kit_jugador(), "danio_base")
		var extra := (1.0 + bono_combo * _combo) * (MULT_FURIA if _tiene(true, "furia") else 1.0)
		return int(arma * bono_fuerza * mult * extra)
	var extra_enemigo := _mult_danio_enemigo * (MULT_FURIA if _tiene(false, "furia") else 1.0)
	if jefe:
		extra_enemigo *= jefe.mult_danio_al_jugador()
	var base := int(kit_enemigo["danio_base"] * mult * extra_enemigo)
	var reduccion := (bonus_armadura * (1.0 + resistencia_jugador * 0.10)) / 100.0
	return maxi(0, int(base * (1.0 - reduccion)))

func _nombre_kit_jugador() -> String:
	return EstadoJuego.kit_poseido if EstadoJuego.poseido else "caballero"

func _curar(es_jugador: bool, cantidad: int) -> void:
	if es_jugador:
		jugador_hp = mini(jugador_hp + cantidad, jugador_hp_max)
	else:
		enemigo_hp = mini(enemigo_hp + cantidad, enemigo_hp_max)
	hud.mensaje(("Te curás: +%d de vida" % cantidad) if es_jugador else ("%s se cura: +%d de vida" % [kit_enemigo["nombre"], cantidad]))
	_numero_flotante(_sprite(es_jugador), "+%d" % cantidad, Color(0.5, 1.0, 0.5))

# ------------------------------------------------------------------ efectos
func _sprite(es_jugador: bool) -> AnimatedSprite2D:
	return anim_jugador if es_jugador else anim_enemigo

func _esperar_frame(anim: AnimatedSprite2D, frame: int) -> void:
	while anim.animation.begins_with("Ataque") and anim.frame < frame and anim.is_playing():
		await anim.frame_changed

func _destello(nodo: CanvasItem, color: Color, duracion: float) -> void:
	var t := create_tween()
	t.tween_property(nodo, "modulate", color, duracion * 0.4)
	t.tween_property(nodo, "modulate", Color.WHITE, duracion * 0.6)
	await t.finished

func _paso_atras(es_jugador: bool) -> void:
	var sprite := _sprite(es_jugador)
	var atras := -1.0 if es_jugador else 1.0
	var t := create_tween()
	t.tween_property(sprite, "position:x", posicion_inicial[es_jugador].x + 26.0 * atras, 0.1)
	t.tween_interval(0.25)
	t.tween_property(sprite, "position:x", posicion_inicial[es_jugador].x, 0.18)

func _numero_flotante(sobre: Node2D, texto: String, color := Color(1.0, 0.85, 0.4), tam := 14) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 5)
	sobre.get_parent().add_child(l)
	# Sobre la cabeza: más arriba si el sprite está agrandado (Malakor).
	l.position = sobre.position + Vector2(-14, -90.0 * maxf(absf(sobre.scale.y), 1.0))
	var t := create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - 28.0, 0.8)
	t.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	t.chain().tween_callback(l.queue_free)

# Proyectil (flecha o telaraña, según el kit del tirador) que sale de "tirador"
# y vuela en línea recta hasta destino_x.
func _disparar_flecha(tirador: AnimatedSprite2D, destino_x: float, cargada := false) -> void:
	var kit: Dictionary = tirador.get_meta("kit", kit_enemigo)
	var flecha := AnimatedSprite2D.new()
	flecha.sprite_frames = KitsCombate.proyectil(kit)[1]
	flecha.play("Volar")
	tirador.get_parent().add_child(flecha)
	var origen := ORIGEN_BAJO if kit.get("proyectil") == "telarana" else ORIGEN_FLECHA
	flecha.position = tirador.position + origen * tirador.scale
	flecha.flip_h = destino_x > flecha.position.x     # el sprite apunta a la izquierda
	flecha.scale = Vector2(ESCALA_SPRITES, ESCALA_SPRITES)
	if cargada:
		flecha.modulate = Color(1.8, 1.3, 0.6)          # brilla: es la flecha cargada
		flecha.scale *= 1.3
	var duracion := absf(flecha.position.x - destino_x) / (VELOCIDAD_FLECHA * (1.4 if cargada else 1.0))
	var tween := create_tween()
	tween.tween_property(flecha, "position:x", destino_x, duracion)
	await tween.finished
	flecha.queue_free()

# ------------------------------------------------------------------ HUD y final
func _actualizar_hud() -> void:
	for lado in [true, false]:
		var hp: int = jugador_hp if lado else enemigo_hp
		if hp != _vida_mostrada[lado]:
			_vida_mostrada[lado] = hp
			hud.vida(lado, hp, jugador_hp_max if lado else enemigo_hp_max)
		hud.defensa(lado, icono_defensa[lado] if defensa[lado] != "" else null)
		hud.estados(lado, _texto_estados(lado))
	var maximos: Array = kit_jugador["habilidades"].map(func(h): return h["cooldown"])
	hud.habilidades(enfriamiento[true], maximos, puede_actuar and not ocupado and not combate_terminado)

# Retrato para la placa: la cabeza del primer frame de "Idle".
func _retrato(frames: SpriteFrames) -> Texture2D:
	var img: Image = frames.get_frame_texture("Idle", 0).get_image()
	var usado := img.get_used_rect()
	var lado := int(usado.size.y * 0.42)
	var arriba := img.get_region(Rect2i(usado.position.x, usado.position.y, usado.size.x, maxi(lado / 3, 1))).get_used_rect()
	var cx := usado.position.x + arriba.position.x + arriba.size.x / 2
	var caja := Rect2i(cx - lado / 2, usado.position.y - 2, lado, lado).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	return ImageTexture.create_from_image(img.get_region(caja))

func _revisar_fin_combate() -> void:
	if jugador_hp <= 0 and not combate_terminado:
		combate_terminado = true
		puede_actuar = false
		anim_jugador.modulate = Color.WHITE
		anim_jugador.play("Muerte")
		hud.mensaje("Has caído...")
		hud.resultado("Derrota", false)
		hud.cartel("Has caído")
		await get_tree().create_timer(2.0).timeout
		EstadoJuego.terminar_combate("derrota")
		return
	if enemigo_hp <= 0 and not combate_terminado:
		combate_terminado = true
		EstadoJuego.marcar_enemigo_derrotado(EstadoJuego.id_enemigo_en_combate)
		anim_enemigo.modulate = Color.WHITE
		anim_enemigo.play("Muerte")
		if jefe:
			jefe.al_morir()
		hud.mensaje("¡Victoria!")
		hud.resultado("Victoria", true)
		hud.cartel("¡Victoria!")
		await get_tree().create_timer(1.5).timeout
		hud.ocultar_cartel()
		if not kit_enemigo.get("poseible", true):
			EstadoJuego.terminar_combate("vencer", jugador_hp)     # los jefes no se poseen (por ahora)
		elif await hud.preguntar_posesion(kit_enemigo):
			await poseer()
		else:
			EstadoJuego.terminar_combate("vencer", jugador_hp)

# El cuerpo actual "muere" y el jugador pasa al del enemigo. EstadoJuego deja
# el cuerpo abandonado tirado en el plataformero.
func poseer() -> void:
	anim_jugador.play("Muerte")
	await anim_jugador.animation_finished
	EstadoJuego.terminar_combate("poseer", jugador_hp)
