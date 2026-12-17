extends Node

var reproductor_musica: AudioStreamPlayer

# --- Enemigos ya derrotados (por id): si se recarga el mundo, reaparecen muertos ---
var enemigos_derrotados: Array[String] = []
# --- Cadáveres: se quedan donde cayeron (también al cargar la partida) ---
var posiciones_cadaveres := {}          # id_enemigo -> [x, y] (posición global del enemigo vencido)
var cuerpos_abandonados: Array = []     # cuerpos que el jugador dejó al poseer otro (ver _dejar_cuerpo_tirado)
var id_enemigo_en_combate: String = ""

# --- Tipo de enemigo con el que se pelea (lo carga el enemigo al tocar al jugador) ---
var frames_combate_enemigo: SpriteFrames = null   # sprites grandes para la escena de combate
var frames_mundo_enemigo: SpriteFrames = null     # sprites del plataformero (para la posesión)
var enemigo_ataca_a_distancia := false            # el arquero no embiste: dispara desde su lugar
var kit_enemigo := "zombi"                       # habilidades del enemigo en combate (kits_combate.gd)

# --- Historia: variables que cambian los eventos de combate (nobleza → finales del GDD) ---
var flags := {}
var eventos_vistos: Array[String] = []    # eventos de combate que ya salieron (para los "una_vez")

# --- Posesión: en qué cuerpo está el jugador ---
var poseido := false
var frames_poseido: SpriteFrames = null           # sprites del plataformero del cuerpo poseído
var frames_combate_poseido: SpriteFrames = null   # sprites de combate del cuerpo poseído
var poseido_a_distancia := false                  # el cuerpo poseído ataca con flechas
var kit_poseido := "caballero"                    # habilidades del cuerpo poseído en combate
# Tipos de cuerpo que el jugador poseyó alguna vez (sin repetir, en orden). Cuantos
# más, más se corrompe el alma del caballero: el Señor de las Tinieblas toma esas
# formas y el final depende de esto. Se guarda en la partida.
var cuerpos_poseidos: Array[String] = []

const ESCENA_COMBATE := "res://Escenas/Combate/Combate.tscn"
const ESCENA_JUEGO := "res://Escenas/Main.tscn"
const ESCENA_MENU := "res://Escenas/Menus/MenuPrincipal.tscn"
const ESCENA_DERROTA := "res://Escenas/Menus/PantallaDerrota.tscn"
const PERDIDA_ESQUIRLAS := 0.5      # al caer se pierde esta fracción de las esquirlas
const GRACIA_AL_VOLVER := 2.0       # segundos sin que otro enemigo pueda iniciar un combate al volver

# --- Dónde reaparece el jugador al caer: la última lámpara usada (o el inicio) ---
var reaparicion_pantalla := ""
var reaparicion_posicion := Vector2.ZERO
const RUTA_OPCIONES := "user://opciones.cfg"

# --- Opciones (se guardan en disco y se aplican al arrancar) ---
var volumen_general := 1.0     # 0..1
var volumen_musica := 1.0      # 0..1
var volumen_efectos := 1.0     # 0..1 (bus "Efectos": todo lo que no es música)
const RESOLUCIONES: Array[Vector2i] = [Vector2i(1224, 840), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)]
var resolucion := 1            # índice en RESOLUCIONES
var pantalla_completa := false
var vsync := true

# Acciones que se pueden reasignar desde Opciones > Controles: [acción, nombre].
const ACCIONES_REMAPEABLES := [
	["izquierda", "Izquierda"], ["derecha", "Derecha"], ["arriba", "Arriba / trepar"],
	["abajo", "Abajo"], ["saltar", "Saltar"], ["ataque", "Atacar"],
	["bloqueo", "Bloquear"], ["curarse", "Curarse"], ["interactuar", "Interactuar"],
	["critico", "Crítico (combate)"], ["defensa_perfecta", "Defensa perfecta (combate)"],
	["inventario", "Inventario"],
]
var _teclas_por_defecto := {}  # acción -> physical_keycode de project.godot

# --- Partidas guardadas (3 ranuras en user://, JSON + miniatura PNG) ---
const RANURAS := 3
const NOMBRE_REGION := "Necrópolis"   # se muestra en la pausa y en las ranuras
const MENU_PAUSA := preload("res://Escenas/Menus/menu_pausa.gd")
var tiempo_jugado := 0.0                 # segundos de la partida actual
var _partida_a_restaurar: Dictionary = {}
var _nodos_iniciales: Array[NodePath] = []   # lo que había en Region al cargar el mundo
var _menu_pausa: CanvasLayer = null

# --- Inventario del espíritu (consumibles) y el vendedor Slix ---

const DURACION_FUNDIDO := 0.35

var _capa_fundido: CanvasLayer
var _rect_fundido: ColorRect
var _cambiando_escena := false

# --- Lo que hay que restaurar al volver del combate ---
var _mundo: Node = null            # Main: queda pausado y oculto durante el combate
var _combate: Node = null
var _jugador: Node2D = null
var _enemigo: Node2D = null
var _capas_ocultas: Array[CanvasLayer] = []
var _fin_gracia_ms := 0            # hasta cuándo (Time.get_ticks_msec) no se puede arrancar otro combate

# --- Inventario del espíritu y Slix (traído del repo del compañero, 2026-12-16) ---
const OBJETOS := preload("res://Escenas/Objetos/objetos.gd")
const MENU_INVENTARIO := preload("res://Escenas/Menus/menu_inventario.gd")
var inventario := {}          # id del objeto -> cantidad (ver Escenas/Objetos/objetos.gd)
var confianza_slix := 0       # compras hechas a Slix: con más confianza, mejores precios

func _ready() -> void:
	reproductor_musica = AudioStreamPlayer.new()
	reproductor_musica.bus = &"Musica"
	add_child(reproductor_musica)
	# Todos los sonidos que no son música van al bus "Efectos" (volumen de efectos).
	get_tree().node_added.connect(_al_agregar_nodo)
	for par in ACCIONES_REMAPEABLES:
		_teclas_por_defecto[par[0]] = tecla_de(par[0])
	cargar_opciones()

	# Fundido a negro global para los cambios de escena (sobrevive al cambio).
	_capa_fundido = CanvasLayer.new()
	_capa_fundido.layer = 100
	add_child(_capa_fundido)
	_rect_fundido = ColorRect.new()
	_rect_fundido.color = Color(0, 0, 0, 0)
	_rect_fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect_fundido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_fundido.add_child(_rect_fundido)

# ------------------------------------------------------------------ combate
# Punto único de entrada al combate: lo llama el enemigo al tocar al jugador.
# El mundo NO se destruye: se pausa y se oculta, y el combate se monta encima.
# Así al volver todo sigue igual (cajas rotas, cofres, llaves, palancas, enemigos...).
func iniciar_combate(id_enemigo: String, jugador: Node2D, enemigo: Node2D = null) -> void:
	if not puede_iniciar_combate():
		return
	_cambiando_escena = true

	id_enemigo_en_combate = id_enemigo
	_jugador = jugador
	_enemigo = enemigo
	if enemigo != null:
		frames_combate_enemigo = enemigo.frames_combate
		frames_mundo_enemigo = enemigo.anim.sprite_frames
		enemigo_ataca_a_distancia = enemigo.ataque_a_distancia
		kit_enemigo = enemigo.kit_combate
	jugador.set_physics_process(false)

	await _fundido(1.0)
	_mundo = get_tree().current_scene
	_mundo.process_mode = Node.PROCESS_MODE_DISABLED
	_mundo.visible = false
	_capas_ocultas.clear()
	for capa in _mundo.find_children("*", "CanvasLayer", true, false):
		if capa.visible:
			capa.visible = false
			_capas_ocultas.append(capa)
	var camara := _mundo.get_node_or_null("Camera2D") as Camera2D
	if camara:
		camara.enabled = false        # si no, la cámara del mundo correría el dibujo del combate
	_poner_musica_de_combate(KitsCombate.kit(kit_enemigo))
	_combate = load(ESCENA_COMBATE).instantiate()
	get_tree().root.add_child(_combate)
	get_tree().current_scene = _combate
	await _fundido(0.0)
	_cambiando_escena = false

# El enemigo lo pregunta ANTES de pasar a EN_COMBATE: si no se puede (ya hay un
# combate, un fundido en curso o el jugador acaba de volver de uno), no hace nada
# y sigue en su estado. Así no quedan enemigos trabados "en combate" para siempre.
func puede_iniciar_combate() -> bool:
	return not _cambiando_escena and _combate == null and Time.get_ticks_msec() >= _fin_gracia_ms

# Jugador del plataformero que entró al combate (el combate lee y devuelve su vida
# y sus stats). null si el combate se abrió suelto para probarlo.
func jugador_en_combate() -> Node2D:
	return _jugador if is_instance_valid(_jugador) else null

# Vida extra (o de menos) del cuerpo poseído respecto del caballero.
func bonus_vida_cuerpo() -> int:
	return KitsCombate.diferencia_con_caballero(kit_poseido, "vida") if poseido else 0

# Un par de segundos de invulnerabilidad frente a nuevos combates (al volver de
# uno o al revivir), para que otro enemigo que te está tocando no arranque otro al instante.
func _dar_gracia() -> void:
	_fin_gracia_ms = Time.get_ticks_msec() + int(GRACIA_AL_VOLVER * 1000.0)
	if is_instance_valid(_jugador) and _jugador.has_method("iniciar_parpadeo_gracia"):
		_jugador.iniciar_parpadeo_gracia(GRACIA_AL_VOLVER)

# Lo llama el combate al terminar. resultado:
#  "vencer"  el enemigo queda tirado en el plataformero.
#  "poseer"  el jugador se queda con el cuerpo del enemigo y en el piso queda
#            tirado el cuerpo que tenía antes.
#  "derrota" el enemigo vuelve a su puesto y aparece la pantalla "HAS CAÍDO".
#  "perdonar" (evento "duda") el enemigo se va del mapa sin dejar cuerpo.
# vida_restante: la vida con la que terminó el jugador (vuelve al plataformero).
func terminar_combate(resultado: String, vida_restante: int = -1) -> void:
	if _mundo == null or not is_instance_valid(_mundo):
		# Combate abierto suelto (por ejemplo, para probarlo): no hay mundo al que volver.
		cambiar_escena_con_fundido(ESCENA_MENU if resultado == "derrota" else ESCENA_JUEGO)
		return
	_cambiando_escena = true
	await _fundido(1.0)
	var frames_combate_del_enemigo := frames_combate_enemigo
	_volver_a_musica_del_mapa()
	_combate.queue_free()
	_combate = null
	get_tree().current_scene = _mundo
	_mundo.process_mode = Node.PROCESS_MODE_INHERIT
	_mundo.visible = true
	for capa in _capas_ocultas:
		capa.visible = true
	_capas_ocultas.clear()
	var camara := _mundo.get_node_or_null("Camera2D") as Camera2D
	if camara:
		camara.enabled = true

	if vida_restante >= 0 and is_instance_valid(_jugador):
		_jugador.fijar_vida(vida_restante)
	if is_instance_valid(_enemigo):
		if resultado == "derrota":
			_enemigo.reiniciar()
		elif resultado == "perdonar":
			_enemigo.queue_free()          # lo dejaste ir: se va y no vuelve (quedó marcado)
		elif resultado == "poseer":
			_dejar_cuerpo_tirado(_jugador, _enemigo)
			poseido = true
			frames_poseido = frames_mundo_enemigo
			frames_combate_poseido = frames_combate_del_enemigo
			poseido_a_distancia = enemigo_ataca_a_distancia
			kit_poseido = kit_enemigo
			registrar_posesion(kit_enemigo)
			_jugador.global_position.x = _enemigo.global_position.x   # el jugador "entra" al cuerpo del enemigo
			_enemigo.queue_free()
			_jugador.aplicar_cuerpo()
		else:
			_enemigo.mostrar_derrotado()
	_jugador.set_physics_process(true)
	_enemigo = null
	if resultado == "derrota":
		_jugador.caer()
		mostrar_derrota()
	else:
		_dar_gracia()
	await _fundido(0.0)
	_cambiando_escena = false

# ------------------------------------------------------------------ derrota
func registrar_descanso(lugar: Node2D) -> void:
	reaparicion_pantalla = _pantalla_de(lugar)
	reaparicion_posicion = lugar.global_position

func registrar_inicio(pantalla: String, posicion: Vector2) -> void:
	if reaparicion_pantalla == "":
		reaparicion_pantalla = pantalla
		reaparicion_posicion = posicion

func mostrar_derrota() -> void:
	if get_tree().root.has_node("PantallaDerrota"):
		return
	var pantalla: Node = load(ESCENA_DERROTA).instantiate()
	pantalla.name = "PantallaDerrota"
	get_tree().root.add_child(pantalla)

# Revive en la última lámpara: vida llena y se pierde parte de las esquirlas.
# El mundo queda como estaba.
func revivir() -> void:
	_cambiando_escena = true
	await _fundido(1.0)
	var pantalla := get_tree().root.get_node_or_null("PantallaDerrota")
	if pantalla:
		pantalla.queue_free()
	var mundo := get_tree().current_scene
	var jugador := mundo.get_node_or_null("Jugador")
	if jugador:
		jugador.esquirlas_alma = int(jugador.esquirlas_alma * (1.0 - PERDIDA_ESQUIRLAS))
		jugador.revivir(reaparicion_posicion)
		_jugador = jugador as Node2D
		_dar_gracia()
	if mundo.has_method("mostrar_pantalla"):
		mundo.mostrar_pantalla(reaparicion_pantalla)
	await _fundido(0.0)
	_cambiando_escena = false

func volver_al_menu() -> void:
	var pantalla := get_tree().root.get_node_or_null("PantallaDerrota")
	if pantalla:
		pantalla.queue_free()
	_mundo = null
	await cambiar_escena_con_fundido(ESCENA_MENU)

# Nombre de la pantalla (hijo directo de Region) que contiene a "nodo".
func _pantalla_de(nodo: Node) -> String:
	while nodo.get_parent() != null and nodo.get_parent().name != "Region":
		nodo = nodo.get_parent()
	return nodo.name

# Deja en el piso el cuerpo que el jugador abandona (el caballero, o el último
# enemigo poseído), con su última imagen de "Muerte". Se anota en
# cuerpos_abandonados para que siga ahí al guardar y cargar la partida, y lleva
# un Cadaver (cartel de interacción) con lo necesario para reposeerlo más adelante.
func _dejar_cuerpo_tirado(jugador: Node2D, enemigo: Node2D) -> void:
	var anim_jugador: AnimatedSprite2D = jugador.anim
	var mundo := get_tree().current_scene
	var padre := enemigo.get_parent()     # la misma pantalla que el enemigo: se oculta con ella
	var x := anim_jugador.global_transform
	var datos := {
		"padre": String(mundo.get_path_to(padre)) if mundo else "",
		"pies": [jugador.global_position.x, jugador.global_position.y + 12.0],
		"xform": [x.x.x, x.x.y, x.y.x, x.y.y, x.origin.x, x.origin.y],
		"offset": [anim_jugador.offset.x, anim_jugador.offset.y],
		"flip_h": anim_jugador.flip_h,
		"frames": anim_jugador.sprite_frames.resource_path,
		"kit": kit_poseido if poseido else "caballero",
		"frames_combate": frames_combate_poseido.resource_path if (poseido and frames_combate_poseido) else "",
		"a_distancia": poseido_a_distancia if poseido else false,
	}
	cuerpos_abandonados.append(datos)
	_crear_cuerpo_tirado(padre, datos, anim_jugador.sprite_frames)

func _crear_cuerpo_tirado(padre: Node, datos: Dictionary, frames: SpriteFrames = null) -> void:
	if frames == null:
		frames = _cargar_frames(str(datos.get("frames", "")))
	if padre == null or frames == null or not frames.has_animation("Muerte"):
		return
	var cuerpo := Node2D.new()
	cuerpo.name = "CuerpoAbandonado"
	cuerpo.z_index = -1
	padre.add_child(cuerpo)
	cuerpo.global_position = _a_vector(datos.get("pies", [0, 0]))
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	sprite.animation = &"Muerte"
	sprite.frame = frames.get_frame_count("Muerte") - 1
	sprite.offset = _a_vector(datos.get("offset", [0, 0]))
	sprite.flip_h = bool(datos.get("flip_h", false))
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cuerpo.add_child(sprite)
	var f: Array = datos.get("xform", [])
	if f.size() == 6:
		# misma posición, tamaño y lado al que mira que el jugador al dejarlo
		sprite.global_transform = Transform2D(Vector2(f[0], f[1]), Vector2(f[2], f[3]), Vector2(f[4], f[5]))
	var cad := Cadaver.new()
	cad.name = "Cadaver"
	cad.kit = str(datos.get("kit", ""))
	cad.frames_mundo = frames
	cad.frames_combate = _cargar_frames(str(datos.get("frames_combate", "")))
	cad.a_distancia = bool(datos.get("a_distancia", false))
	cuerpo.add_child(cad)

func _fundido(alfa: float) -> void:
	var tween := create_tween()
	tween.tween_property(_rect_fundido, "color:a", alfa, DURACION_FUNDIDO)
	await tween.finished

func cambiar_escena_con_fundido(ruta: String) -> void:
	_cambiando_escena = true
	await _fundido(1.0)
	get_tree().change_scene_to_file(ruta)
	await get_tree().process_frame
	await get_tree().process_frame
	await _fundido(0.0)
	_cambiando_escena = false

# Vive en el Autoload, así que sobrevive a los cambios de escena.
func reproducir_musica(pista: AudioStream) -> void:
	if pista == null:
		return
	if reproductor_musica.stream == pista and reproductor_musica.playing:
		return
	reproductor_musica.stream = pista
	reproductor_musica.play()

# Música de combate: DungeonBG para todos, salvo los kits con "musica" propia
# (Malakor). "volumen_musica_db" en el kit la sube o la baja. Al terminar vuelve
# la del mapa donde había quedado (o silencio si el mapa no tiene).
const MUSICA_COMBATE := "res://Audio/DungeonBG.mp3"
var _musica_del_mapa: AudioStream = null
var _posicion_musica_mapa := 0.0
var _en_musica_de_combate := false

func _poner_musica_de_combate(kit: Dictionary) -> void:
	var ruta: String = kit.get("musica", MUSICA_COMBATE)
	if ruta == "" or not ResourceLoader.exists(ruta):
		return
	if not _en_musica_de_combate:
		_musica_del_mapa = reproductor_musica.stream if reproductor_musica.playing else null
		_posicion_musica_mapa = reproductor_musica.get_playback_position()
	_en_musica_de_combate = true
	reproductor_musica.stream = load(ruta)
	reproductor_musica.volume_db = float(kit.get("volumen_musica_db", 0.0))
	reproductor_musica.play()

func _volver_a_musica_del_mapa() -> void:
	if not _en_musica_de_combate:
		return
	_en_musica_de_combate = false
	reproductor_musica.volume_db = 0.0
	reproductor_musica.stop()
	reproductor_musica.stream = _musica_del_mapa
	if _musica_del_mapa:
		reproductor_musica.play(_posicion_musica_mapa)
	_musica_del_mapa = null

# Música del mapa (Main.musica_fondo). Sin pista, silencio (la de antes se corta).
func musica_del_mapa(pista: AudioStream) -> void:
	if pista == null:
		reproductor_musica.stop()
		reproductor_musica.stream = null
	else:
		reproducir_musica(pista)

# Los menús de Slix, la herrería y la lámpara pausan la música mientras están
# abiertos (pausar el árbol solo no la frena: el reproductor vive en el Autoload).
func pausar_musica(pausar: bool) -> void:
	if reproductor_musica:
		reproductor_musica.stream_paused = pausar

# --- Partida nueva: todo vuelve al estado inicial ---
func nueva_partida() -> void:
	poseido = false
	frames_poseido = null
	frames_combate_poseido = null
	poseido_a_distancia = false
	kit_poseido = "caballero"
	kit_enemigo = "zombi"
	enemigos_derrotados.clear()
	posiciones_cadaveres.clear()
	cuerpos_abandonados.clear()
	cuerpos_poseidos.clear()
	flags.clear()
	eventos_vistos.clear()
	id_enemigo_en_combate = ""
	frames_combate_enemigo = null
	frames_mundo_enemigo = null
	enemigo_ataca_a_distancia = false
	_mundo = null
	_combate = null
	_jugador = null
	_enemigo = null
	reaparicion_pantalla = ""
	reaparicion_posicion = Vector2.ZERO
	_fin_gracia_ms = 0
	inventario = {}
	confianza_slix = 0
	tiempo_jugado = 0.0
	_partida_a_restaurar = {}

# ------------------------------------------------------------------ opciones
func aplicar_opciones() -> void:
	aplicar_audio()
	aplicar_video()

func aplicar_audio() -> void:
	for par in [[&"Master", volumen_general], [&"Musica", volumen_musica], [&"Efectos", volumen_efectos]]:
		var bus := AudioServer.get_bus_index(par[0])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(par[1], 0.0001)))

func aplicar_video() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	if pantalla_completa:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var tam := RESOLUCIONES[clampi(resolucion, 0, RESOLUCIONES.size() - 1)]
	var pantalla := DisplayServer.window_get_current_screen()
	var area := DisplayServer.screen_get_usable_rect(pantalla)
	DisplayServer.window_set_size(tam)
	DisplayServer.window_set_position(area.position + (area.size - tam) / 2)

func cargar_opciones() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(RUTA_OPCIONES) == OK:
		volumen_general = cfg.get_value("audio", "general", 1.0)
		volumen_musica = cfg.get_value("audio", "musica", 1.0)
		volumen_efectos = cfg.get_value("audio", "efectos", 1.0)
		resolucion = cfg.get_value("video", "resolucion", resolucion)
		pantalla_completa = cfg.get_value("video", "pantalla_completa", false)
		vsync = cfg.get_value("video", "vsync", true)
		for par in ACCIONES_REMAPEABLES:
			var tecla: int = cfg.get_value("controles", par[0], 0)
			if tecla != 0:
				_asignar_tecla(par[0], tecla)
	aplicar_opciones()

func guardar_opciones() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "general", volumen_general)
	cfg.set_value("audio", "musica", volumen_musica)
	cfg.set_value("audio", "efectos", volumen_efectos)
	cfg.set_value("video", "resolucion", resolucion)
	cfg.set_value("video", "pantalla_completa", pantalla_completa)
	cfg.set_value("video", "vsync", vsync)
	for par in ACCIONES_REMAPEABLES:
		cfg.set_value("controles", par[0], tecla_de(par[0]))
	cfg.save(RUTA_OPCIONES)

func _al_agregar_nodo(nodo: Node) -> void:
	if (nodo is AudioStreamPlayer or nodo is AudioStreamPlayer2D) and nodo.bus == &"Master":
		nodo.bus = &"Efectos"

# --- Controles ---
func tecla_de(accion: String) -> int:
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey:
			return e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	return KEY_NONE

func nombre_tecla(tecla: int) -> String:
	if tecla == KEY_NONE:
		return "—"
	var nombres := {KEY_SPACE: "ESPACIO", KEY_ENTER: "ENTER", KEY_SHIFT: "SHIFT", KEY_CTRL: "CTRL",
		KEY_ALT: "ALT", KEY_TAB: "TAB", KEY_UP: "FLECHA ARRIBA", KEY_DOWN: "FLECHA ABAJO",
		KEY_LEFT: "FLECHA IZQ.", KEY_RIGHT: "FLECHA DER.", KEY_BACKSPACE: "BORRAR"}
	if nombres.has(tecla):
		return nombres[tecla]
	var visible := DisplayServer.keyboard_get_keycode_from_physical(tecla) if DisplayServer.get_name() != "headless" else tecla
	return OS.get_keycode_string(visible).to_upper()

# Asigna "tecla" a "accion". Si otra acción reasignable ya la usaba, intercambian teclas.
func cambiar_tecla(accion: String, tecla: int) -> void:
	var anterior := tecla_de(accion)
	for par in ACCIONES_REMAPEABLES:
		if par[0] != accion and tecla_de(par[0]) == tecla:
			_asignar_tecla(par[0], anterior)
	_asignar_tecla(accion, tecla)

func restablecer_controles() -> void:
	for accion in _teclas_por_defecto:
		_asignar_tecla(accion, _teclas_por_defecto[accion])

func _asignar_tecla(accion: String, tecla: int) -> void:
	if not InputMap.has_action(accion):
		return
	for e in InputMap.action_get_events(accion):
		if e is InputEventKey:
			InputMap.action_erase_event(accion, e)
	if tecla != KEY_NONE:
		var ev := InputEventKey.new()
		ev.physical_keycode = tecla
		InputMap.action_add_event(accion, ev)

# ------------------------------------------------------------------ pausa
func _process(delta: float) -> void:
	if not get_tree().paused and _en_partida():
		tiempo_jugado += delta

func _en_partida() -> bool:
	var escena := get_tree().current_scene
	return escena != null and (escena == _combate or escena.scene_file_path == ESCENA_JUEGO)

# Se puede pausar jugando (plataformero o combate), salvo en medio de un fundido,
# con otro menú abierto (herrero, lámpara: ya pausan el juego) o con el héroe caído.
func puede_pausar() -> bool:
	if _cambiando_escena or get_tree().paused or not _en_partida():
		return false
	if get_tree().root.has_node("PantallaDerrota"):
		return false
	var jugador := get_tree().current_scene.get_node_or_null("Jugador")
	return not (jugador and jugador.estado_muerto)

func en_combate() -> bool:
	return _combate != null and is_instance_valid(_combate)

const ESCALA_EN_PAUSA := 0.00001

func abrir_pausa() -> void:
	if _menu_pausa != null:
		return
	var miniatura := _capturar_miniatura()   # antes de que el menú tape la imagen
	get_tree().paused = true
	# El combate usa temporizadores que siguen corriendo en pausa: con el tiempo casi
	# en 0 se quedan quietos sin tener que tocar combate.gd. (Justo 0 hace que Godot
	# divida por cero en algunos nodos y llene la consola de avisos.)
	Engine.time_scale = ESCALA_EN_PAUSA
	_menu_pausa = MENU_PAUSA.new()
	_menu_pausa.miniatura = miniatura
	get_tree().root.add_child(_menu_pausa)

func cerrar_pausa() -> void:
	if _menu_pausa:
		_menu_pausa.queue_free()
		_menu_pausa = null
	Engine.time_scale = 1.0
	get_tree().paused = false

func salir_al_menu_desde_pausa() -> void:
	cerrar_pausa()
	_descartar_mundo_oculto()
	nueva_partida()
	await cambiar_escena_con_fundido(ESCENA_MENU)

# Si se sale en pleno combate, el mundo pausado sigue colgado de root: se libera.
func _descartar_mundo_oculto() -> void:
	_volver_a_musica_del_mapa()
	if _mundo and is_instance_valid(_mundo) and _mundo != get_tree().current_scene:
		_mundo.queue_free()
	_mundo = null
	_combate = null
	_jugador = null
	_enemigo = null
	_capas_ocultas.clear()

func _capturar_miniatura() -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return null
	img.resize(102, 70, Image.INTERPOLATE_BILINEAR)
	return img

# ------------------------------------------------------------------ partidas guardadas
const STATS_GUARDADOS := ["constitucion", "resistencia", "fuerza", "agilidad", "sabiduria",
	"inteligencia", "suerte", "carisma", "esquirlas_alma", "llaves", "bonus_arma",
	"bonus_armadura", "usos_escudo"]

func ruta_partida(ranura: int) -> String:
	return "user://partida_%d.json" % ranura

func ruta_miniatura(ranura: int) -> String:
	return "user://partida_%d.png" % ranura

# Datos de la ranura, o {} si está vacía (o el archivo está roto).
func info_partida(ranura: int) -> Dictionary:
	if not FileAccess.file_exists(ruta_partida(ranura)):
		return {}
	var datos = JSON.parse_string(FileAccess.get_file_as_string(ruta_partida(ranura)))
	return datos if datos is Dictionary else {}

func hay_partidas() -> bool:
	return ultima_ranura() >= 0

func ultima_ranura() -> int:
	var mejor := -1
	var mas_nueva := -1.0
	for r in range(1, RANURAS + 1):
		var d := info_partida(r)
		if not d.is_empty() and float(d.get("unix", 0)) > mas_nueva:
			mas_nueva = float(d.get("unix", 0))
			mejor = r
	return mejor

func puede_guardar() -> bool:
	return not en_combate() and _mundo_actual() != null

func _mundo_actual() -> Node:
	var escena := get_tree().current_scene
	if escena and escena.has_method("pantalla_actual"):
		return escena
	return null

func guardar_partida(ranura: int, miniatura: Image = null) -> bool:
	var mundo := _mundo_actual()
	if mundo == null or en_combate():
		return false
	var jugador := mundo.get_node_or_null("Jugador")
	if jugador == null:
		return false
	var fecha := Time.get_datetime_dict_from_system()
	var datos := {
		"version": 1,
		"unix": Time.get_unix_time_from_system(),
		"fecha": "%02d/%02d/%d %02d:%02d" % [fecha.day, fecha.month, fecha.year, fecha.hour, fecha.minute],
		"tiempo": tiempo_jugado,
		"region": NOMBRE_REGION,
		"pantalla": mundo.pantalla_actual(),
		"posicion": [jugador.global_position.x, jugador.global_position.y],
		"reaparicion_pantalla": reaparicion_pantalla,
		"reaparicion_posicion": [reaparicion_posicion.x, reaparicion_posicion.y],
		"hp_actual": jugador.hp_actual,
		"jugador": {},
		"poseido": poseido,
		"frames_poseido": frames_poseido.resource_path if frames_poseido else "",
		"frames_combate_poseido": frames_combate_poseido.resource_path if frames_combate_poseido else "",
		"poseido_a_distancia": poseido_a_distancia,
		"kit_poseido": kit_poseido,
		"cuerpos_poseidos": cuerpos_poseidos.duplicate(),
		"enemigos_derrotados": enemigos_derrotados.duplicate(),
		"posiciones_cadaveres": _posiciones_de_cadaveres(mundo),
		"cuerpos_abandonados": cuerpos_abandonados.duplicate(true),
		"inventario": inventario.duplicate(),
		"confianza_slix": confianza_slix,
		"flags": flags.duplicate(),
		"eventos_vistos": eventos_vistos.duplicate(),
		"mundo": _estado_del_mundo(mundo),
	}
	for stat in STATS_GUARDADOS:
		datos.jugador[stat] = jugador.get(stat)
	var archivo := FileAccess.open(ruta_partida(ranura), FileAccess.WRITE)
	if archivo == null:
		return false
	archivo.store_string(JSON.stringify(datos, "\t"))
	archivo.close()
	if miniatura:
		miniatura.save_png(ruta_miniatura(ranura))
	elif FileAccess.file_exists(ruta_miniatura(ranura)):
		DirAccess.remove_absolute(ruta_miniatura(ranura))
	return true

# Dónde quedó cada enemigo vencido (cae hasta el piso después del combate).
func _posiciones_de_cadaveres(mundo: Node) -> Dictionary:
	var region := mundo.get_node_or_null("Region")
	if region:
		for n in region.find_children("*", "CharacterBody2D", true, false):
			if n is Enemigo and n.estado == Enemigo.Estado.DERROTADO and n.id_enemigo != "":
				posiciones_cadaveres[n.id_enemigo] = [n.global_position.x, n.global_position.y]
	return posiciones_cadaveres.duplicate(true)

# Qué cambió en el mundo desde que se cargó: objetos que ya no están (llaves
# juntadas, cajas y paredes rotas...) y puertas, cofres y palancas abiertos.
func _estado_del_mundo(mundo: Node) -> Dictionary:
	var quitados: Array[String] = []
	for ruta in _nodos_iniciales:
		if not mundo.has_node(ruta):
			var padre := NodePath(String(ruta).get_base_dir())
			if mundo.has_node(padre) or String(padre) == "":
				quitados.append(String(ruta))
	var objetos := {}
	var region := mundo.get_node_or_null("Region")
	if region:
		for n in region.find_children("*", "", true, false):
			var ruta := String(mundo.get_path_to(n))
			if "esta_bloqueada" in n and not n.esta_bloqueada:
				objetos[ruta] = "abierta"
			elif "esta_bloqueado" in n and not n.esta_bloqueado:
				objetos[ruta] = "abierto"
			elif "esta_activada" in n and n.esta_activada:
				objetos[ruta] = "activada"
	return {"quitados": quitados, "objetos": objetos}

# Carga la ranura: deja el estado global listo y abre el mundo; al terminar de
# armarse, Main llama a mundo_listo() y ahí se acomodan el jugador y los objetos.
func cargar_partida(ranura: int) -> void:
	var d := info_partida(ranura)
	if d.is_empty():
		return
	if _menu_pausa:
		cerrar_pausa()
	_descartar_mundo_oculto()
	var pantalla_derrota := get_tree().root.get_node_or_null("PantallaDerrota")
	if pantalla_derrota:
		pantalla_derrota.queue_free()
	nueva_partida()
	tiempo_jugado = float(d.get("tiempo", 0.0))
	poseido = bool(d.get("poseido", false))
	frames_poseido = _cargar_frames(d.get("frames_poseido", ""))
	frames_combate_poseido = _cargar_frames(d.get("frames_combate_poseido", ""))
	poseido_a_distancia = bool(d.get("poseido_a_distancia", false))
	kit_poseido = str(d.get("kit_poseido", "caballero"))
	for k in d.get("cuerpos_poseidos", []):
		registrar_posesion(str(k))
	if poseido:
		registrar_posesion(kit_poseido)            # partidas de antes del registro
	for id in d.get("enemigos_derrotados", []):
		enemigos_derrotados.append(str(id))
	var pos: Dictionary = d.get("posiciones_cadaveres", {})
	for id in pos:
		posiciones_cadaveres[str(id)] = pos[id]
	for c in d.get("cuerpos_abandonados", []):
		if c is Dictionary:
			cuerpos_abandonados.append(c)
	var inv: Dictionary = d.get("inventario", {})
	for id in inv:
		inventario[str(id)] = int(inv[id])
	confianza_slix = int(d.get("confianza_slix", 0))
	var f: Dictionary = d.get("flags", {})
	for k in f:
		flags[str(k)] = int(f[k])
	for e in d.get("eventos_vistos", []):
		eventos_vistos.append(str(e))
	reaparicion_pantalla = str(d.get("reaparicion_pantalla", ""))
	reaparicion_posicion = _a_vector(d.get("reaparicion_posicion", [0, 0]))
	_partida_a_restaurar = d
	await cambiar_escena_con_fundido(ESCENA_JUEGO)

func _cargar_frames(ruta: String) -> SpriteFrames:
	if ruta != "" and ResourceLoader.exists(ruta):
		return load(ruta) as SpriteFrames
	return null

func _a_vector(valor) -> Vector2:
	if valor is Array and valor.size() >= 2:
		return Vector2(float(valor[0]), float(valor[1]))
	return Vector2.ZERO

# Lo llama Main al terminar su _ready().
func mundo_listo(mundo: Node) -> void:
	var d := _partida_a_restaurar
	_partida_a_restaurar = {}
	if not d.is_empty():
		_restaurar_jugador(mundo, d)
	# Las llaves, cajas, etc. que están pintadas como "escenas" en los TileMap
	# aparecen un par de cuadros después del _ready: recién ahí se anota el mundo.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(mundo):
		return
	_nodos_iniciales.clear()
	var region := mundo.get_node_or_null("Region")
	if region:
		for n in region.find_children("*", "", true, false):
			_nodos_iniciales.append(mundo.get_path_to(n))
	if not d.is_empty():
		_restaurar_objetos(mundo, d.get("mundo", {}))
	# Los cuerpos que el jugador fue dejando tirados vuelven a su lugar.
	for c in cuerpos_abandonados:
		_crear_cuerpo_tirado(mundo.get_node_or_null(NodePath(str(c.get("padre", "")))), c)

# Posición guardada del cadáver de un enemigo vencido (Vector2.INF si no hay).
func posicion_cadaver(id_enemigo: String) -> Vector2:
	if posiciones_cadaveres.has(id_enemigo):
		return _a_vector(posiciones_cadaveres[id_enemigo])
	return Vector2.INF

func _restaurar_objetos(mundo: Node, m: Dictionary) -> void:
	for ruta in m.get("quitados", []):
		var n := mundo.get_node_or_null(NodePath(ruta))
		if n:
			n.queue_free()
	var objetos: Dictionary = m.get("objetos", {})
	for ruta in objetos:
		var n := mundo.get_node_or_null(NodePath(ruta))
		if n == null:
			continue
		match objetos[ruta]:
			"abierta":
				n.esta_bloqueada = false
				n._actualizar_estado()
			"abierto":
				n.esta_bloqueado = false
				n._actualizar_visual()
			"activada":
				n.interactuar(null)

func _restaurar_jugador(mundo: Node, d: Dictionary) -> void:
	var jugador := mundo.get_node_or_null("Jugador")
	if jugador:
		var stats: Dictionary = d.get("jugador", {})
		if stats.has("percepcion") and not stats.has("sabiduria"):
			stats["sabiduria"] = stats["percepcion"]      # partidas de antes: Percepción pasó a ser Sabiduría
		for stat in stats:
			if stat in jugador:
				jugador.set(stat, int(stats[stat]))
		jugador.recalcular_stats()
		jugador.hp_actual = clampi(int(d.get("hp_actual", jugador.hp_maximo)), 1, jugador.hp_maximo)
		jugador.global_position = _a_vector(d.get("posicion", [0, 0]))
		jugador.velocity = Vector2.ZERO
		jugador.call_deferred("_notificar_estado_inicial")
	var pantalla := str(d.get("pantalla", ""))
	if pantalla != "" and mundo.has_method("mostrar_pantalla"):
		mundo.mostrar_pantalla(pantalla)

# ------------------------------------------------------------------ corrupción del alma
func registrar_posesion(kit: String) -> void:
	if kit != "" and kit != "caballero" and not cuerpos_poseidos.has(kit):
		cuerpos_poseidos.append(kit)

func poseyo(kit: String) -> bool:
	return cuerpos_poseidos.has(kit)

# Cuántos tipos de cuerpo distintos poseyó (0 = alma pura).
func corrupcion() -> int:
	return cuerpos_poseidos.size()

func marcar_enemigo_derrotado(id_enemigo: String) -> void:
	if id_enemigo != "" and not enemigos_derrotados.has(id_enemigo):
		enemigos_derrotados.append(id_enemigo)

func enemigo_esta_derrotado(id_enemigo: String) -> bool:
	return enemigos_derrotados.has(id_enemigo)

func sumar_flag(nombre: String, delta: int) -> void:
	flags[nombre] = int(flags.get(nombre, 0)) + delta

# ------------------------------------------------------------------ inventario y Slix
func cantidad_objeto(id: String) -> int:
	return inventario.get(id, 0)

# Suma "cantidad" del objeto (hasta el máximo). Devuelve cuántos entraron.
func agregar_objeto(id: String, cantidad := 1) -> int:
	var antes := cantidad_objeto(id)
	var despues := mini(antes + cantidad, OBJETOS.MAXIMO_POR_OBJETO)
	inventario[id] = despues
	return despues - antes

# Gasta uno del objeto y devuelve su efecto (ver objetos.gd), o {} si no hay.
func usar_objeto(id: String) -> Dictionary:
	if cantidad_objeto(id) <= 0:
		return {}
	inventario[id] -= 1
	return OBJETOS.dato(id).get("efecto", {}).duplicate()

# Precio de Slix según cuánto confía en el jugador.
func precio_slix(id: String) -> int:
	return roundi(OBJETOS.dato(id).get("precio", 0) * descuento_slix() * descuento_carisma())

func descuento_slix() -> float:
	if confianza_slix >= 6:
		return 0.6
	if confianza_slix >= 3:
		return 0.8
	return 1.0

# ------------------------------------------------------------------ efectos de las stats
# Todas suben de 1 a 10; los números para ajustar están acá.
const DESCUENTO_POR_CARISMA := 0.04     # -4% por punto sobre 1: herrero y Slix (hasta -36%)
const DESCUENTO_POR_SABIDURIA := 0.04   # -4% por punto sobre 1: subir de nivel en la lámpara
const INSPIRACION_POR_AGILIDAD := 0.02  # +2% de chance de Inspiración por punto sobre 1
const POTENCIA_POR_INTELIGENCIA := 0.08 # +8% al efecto de pociones y pergaminos por punto sobre 1
const AHORRO_POR_INTELIGENCIA := 0.05   # +5% de chance de no gastar el objeto por punto sobre 1

# Valor de una stat del jugador (1 si no hay jugador, p. ej. un combate de prueba).
func stat_jugador(nombre: String) -> int:
	var j: Node = jugador_en_combate()
	if j == null:
		var escena := get_tree().current_scene
		j = escena.get_node_or_null("Jugador") if escena else null
	return int(j.get(nombre)) if j and nombre in j else 1

func _puntos(nombre: String) -> int:
	return clampi(stat_jugador(nombre), 1, 10) - 1

# Carisma: el herrero y Slix te cobran menos.
func descuento_carisma() -> float:
	return 1.0 - DESCUENTO_POR_CARISMA * _puntos("carisma")

# Sabiduría: subir de nivel en la lámpara cuesta menos.
func descuento_sabiduria() -> float:
	return 1.0 - DESCUENTO_POR_SABIDURIA * _puntos("sabiduria")

# Agilidad: más chance de que salga la Inspiración en combate.
func bonus_inspiracion() -> float:
	return INSPIRACION_POR_AGILIDAD * _puntos("agilidad")

# Inteligencia: pociones y pergaminos rinden más y a veces no se gastan.
func potencia_consumibles() -> float:
	return 1.0 + POTENCIA_POR_INTELIGENCIA * _puntos("inteligencia")

func chance_no_gastar() -> float:
	return AHORRO_POR_INTELIGENCIA * _puntos("inteligencia")

# TAB en el plataformero abre el inventario (pausa el juego).
func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("pausa") and puede_pausar():
		get_viewport().set_input_as_handled()
		abrir_pausa()
	elif event.is_action_pressed("inventario") and puede_abrir_inventario():
		get_viewport().set_input_as_handled()
		abrir_inventario()

func puede_abrir_inventario() -> bool:
	if _cambiando_escena or get_tree().paused or _combate != null:
		return false
	var escena := get_tree().current_scene
	if escena == null or escena.scene_file_path != ESCENA_JUEGO:
		return false
	if get_tree().root.has_node("PantallaDerrota"):
		return false
	var jugador := escena.get_node_or_null("Jugador")
	return not (jugador and jugador.estado_muerto)

func abrir_inventario() -> void:
	get_tree().paused = true
	var menu: CanvasLayer = MENU_INVENTARIO.new()
	menu.cerrado.connect(func(): get_tree().paused = false)
	get_tree().root.add_child(menu)
