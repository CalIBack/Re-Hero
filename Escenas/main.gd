extends Node2D

@export_group("Audio")
@export var musica_fondo: AudioStream # Arrastra tu música aquí

@export_group("Configuración de Inicio")
@export var pantalla_inicial: String = "Pantalla1"

@export_group("Escalera y abismo (Pantallas 11, 12 y 13)")
# En estas salas la cámara sigue al jugador en vez de quedar fija en el Marker "Camara".
@export var salas_camara_sigue: PackedStringArray = ["Pantalla11", "Pantalla12", "Pantalla13"]
# En estas salas la gravedad del jugador se multiplica (se pega a los escalones).
@export var salas_gravedad_doble: PackedStringArray = ["Pantalla11", "Pantalla12"]
@export var mult_gravedad := 5.0
# Con tanta gravedad se cae muy rápido: este tope evita que atraviese los escalones.
@export var caida_maxima := 260.0
# Escalera infinita: al pasar el Marker "Mitad" de la segunda sala, jugador y cámara
# vuelven al mismo punto de la primera (las dos salas tienen la misma escalera).
@export var sala_bucle_a := "Pantalla11"
@export var sala_bucle_b := "Pantalla12"
@export var vueltas_escalera := 3          # vueltas antes de dejarlo seguir; 0 = sin bucle
# Abismo: la sala se va oscureciendo a medida que el jugador avanza a la derecha.
@export var sala_abismo := "Pantalla13"
@export_range(0.0, 1.0) var oscuridad_min_jugador := 0.3   # el jugador no desaparece del todo
@export var margen_abismo := Vector2(24, 64)              # px desde el borde izq. donde empieza / antes del der. donde es negro total

const TAM_TILE := 16.0
const FLAG_ESCALERA := "escalera_infinita_vueltas"

@onready var region: Node2D = $Region
@onready var camara: Camera2D = $Camera2D
@onready var jugador: CharacterBody2D = $Jugador
@onready var hud: CanvasLayer = $Hud 

var _pantalla_actual_nodo: Node2D = null
var _gravedad_base := 0.5
var _tween_camara: Tween = null

func _ready() -> void:
	_gravedad_base = jugador.mod_gravedad
	# --- REPRODUCTOR BGM GLOBAL (vive en el Autoload, no se corta al cambiar de escena) ---
	EstadoJuego.musica_del_mapa(musica_fondo)     # vacía por ahora: falta la música ambiental


	# 1. CONEXIÓN DE LA HUD Y EL JUGADOR
	jugador.vida_cambiada.connect(hud.actualizar_vida)
	jugador.escudo_cambiado.connect(hud.actualizar_escudos)
	jugador.inventario_cambiado.connect(hud.actualizar_inventario)
	
	# =========================================================
	# 2. OPTIMIZACIÓN Y CONFIGURACIÓN DEL MUNDO
	# =========================================================
	for pantalla in region.get_children():
		if pantalla is Node2D:
			pantalla.visible = false
			pantalla.process_mode = Node.PROCESS_MODE_DISABLED

	# El combate ya no recarga esta escena (EstadoJuego la pausa y la vuelve a
	# mostrar), así que siempre arrancamos desde la pantalla inicial.
	if region.has_node(pantalla_inicial):
		_pantalla_actual_nodo = region.get_node(pantalla_inicial)
		_pantalla_actual_nodo.visible = true
		_pantalla_actual_nodo.process_mode = Node.PROCESS_MODE_INHERIT

		var centro = _pantalla_actual_nodo.find_child("Camara", true, false)
		if centro:
			camara.global_position = centro.global_position
		EstadoJuego.registrar_inicio(pantalla_inicial, jugador.global_position)
	else:
		print("[MAIN] Error: La pantalla '", pantalla_inicial, "' no está dentro del nodo Region.")

	# Si se está cargando una partida guardada, acá se acomodan el jugador y el mundo.
	EstadoJuego.mundo_listo(self)

# Nombre de la pantalla en la que está el jugador (para guardar la partida).
func pantalla_actual() -> String:
	return String(_pantalla_actual_nodo.name) if _pantalla_actual_nodo else pantalla_inicial

# Cambia de pantalla al instante (sin el viaje de cámara). La usa EstadoJuego
# al revivir en la última lámpara.
func mostrar_pantalla(nombre: String) -> void:
	if not region.has_node(nombre):
		return
	for pantalla in region.get_children():
		if pantalla is Node2D:
			var activa: bool = pantalla.name == nombre
			pantalla.visible = activa
			pantalla.process_mode = Node.PROCESS_MODE_INHERIT if activa else Node.PROCESS_MODE_DISABLED
	_pantalla_actual_nodo = region.get_node(nombre)
	var centro = _pantalla_actual_nodo.find_child("Camara", true, false)
	if centro:
		camara.global_position = centro.global_position
	jugador.estado_transicionando = false
	_al_cambiar_sala()
	if _sigue_camara(nombre):
		camara.global_position = jugador.global_position

# Función llamada por las Salidas (Area2D)
func cambiar_camara_a_pantalla(nombre_destino: String) -> void:
	if not region.has_node(nombre_destino):
		print("[MAIN] Error: No se encontró la pantalla destino en Region: ", nombre_destino)
		return
		
	var nivel_nuevo = region.get_node(nombre_destino)
	
	if nivel_nuevo == _pantalla_actual_nodo:
		return

	# Dentro de las salas con cámara que sigue (11, 12, 13) las Salidas entre ellas no
	# hacen falta: están todas visibles y la sala actual sale de dónde está el jugador
	# (ver _sala_del_jugador). Para irse del grupo, el jugador tiene que estar de verdad
	# dentro de la sala destino (así una Salida mal apuntada no lo saca de la escalera).
	if _pantalla_actual_nodo and _sigue_camara(_pantalla_actual_nodo.name):
		if _sigue_camara(nombre_destino) or not _rect_sala(nivel_nuevo).has_point(jugador.global_position):
			return
		
	var centro = nivel_nuevo.find_child("Camara", true, false)
	
	if centro:
		_transicion_suave_camara(_pantalla_actual_nodo, nivel_nuevo, centro)
	else:
		print("[MAIN] Error: La pantalla ", nombre_destino, " no tiene un Marker2D llamado 'Camara'.")

func _transicion_suave_camara(nivel_viejo: Node2D, nivel_nuevo: Node2D, centro: Marker2D) -> void:
	jugador.estado_transicionando = true
	var sigue := _sigue_camara(nivel_nuevo.name)
	
	# VITAL: Hacemos visible Y activamos las físicas del nuevo nivel ANTES de que la cámara viaje
	# (en las salas con cámara que sigue, todas las del grupo juntas).
	for n in (_salas_del_grupo() if sigue else [nivel_nuevo]):
		_activar(n, true)
	
	var destino: Vector2 = jugador.global_position if sigue else centro.global_position
	_tween_camara = create_tween()
	_tween_camara.tween_property(camara, "global_position", destino, 0.6).set_trans(Tween.TRANS_SINE)
	
	_tween_camara.finished.connect(func():
		_tween_camara = null
		# VITAL: Ocultamos Y apagamos las físicas del nivel viejo DESPUÉS de que la cámara llega
		var viejos: Array = [nivel_viejo]
		if nivel_viejo and _sigue_camara(nivel_viejo.name) and not sigue:
			viejos = _salas_del_grupo()
		for n in viejos:
			if n and n != nivel_nuevo and not (sigue and _sigue_camara(n.name)):
				_activar(n, false)
			
		_pantalla_actual_nodo = nivel_nuevo
		jugador.estado_transicionando = false
		_al_cambiar_sala()
	)

# ------------------------------------------------------------------ escalera y abismo
func _sigue_camara(nombre: String) -> bool:
	return salas_camara_sigue.has(nombre)

func _salas_del_grupo() -> Array:
	var salas: Array = []
	for n in salas_camara_sigue:
		if region.has_node(n):
			salas.append(region.get_node(n))
	return salas

func _activar(sala: Node2D, activa: bool) -> void:
	if sala == null:
		return
	sala.visible = activa
	sala.process_mode = Node.PROCESS_MODE_INHERIT if activa else Node.PROCESS_MODE_DISABLED

# Al entrar a una sala: gravedad, y si se sale del abismo, se devuelve la luz.
func _al_cambiar_sala() -> void:
	var nombre := String(_pantalla_actual_nodo.name) if _pantalla_actual_nodo else ""
	var doble := salas_gravedad_doble.has(nombre)
	jugador.mod_gravedad = _gravedad_base * (mult_gravedad if doble else 1.0)
	jugador.velocidad_caida_max = caida_maxima if doble else 0.0
	if nombre != sala_abismo:
		_fijar_oscuridad(0.0)
	if _sigue_camara(nombre):
		for n in _salas_del_grupo():
			_activar(n, true)

func _physics_process(_delta: float) -> void:
	if _pantalla_actual_nodo == null or jugador.estado_transicionando:
		return
	var nombre := String(_pantalla_actual_nodo.name)
	if not _sigue_camara(nombre):
		return
	var sala := _sala_del_jugador()
	if sala and sala != _pantalla_actual_nodo:
		_pantalla_actual_nodo = sala
		_al_cambiar_sala()
		nombre = String(sala.name)
	_revisar_bucle()
	camara.global_position = jugador.global_position
	if nombre == sala_abismo:
		_actualizar_abismo()

# Rectángulo (global) que ocupan las paredes de una sala, un poco agrandado.
func _rect_sala(sala: Node) -> Rect2:
	var bordes := sala.get_node_or_null("Bordes") as TileMapLayer
	if bordes == null:
		return Rect2()
	var r := bordes.get_used_rect()
	var a := bordes.to_global(bordes.map_to_local(r.position)) - Vector2(TAM_TILE, TAM_TILE) / 2.0
	var b := bordes.to_global(bordes.map_to_local(r.end)) - Vector2(TAM_TILE, TAM_TILE) / 2.0
	return Rect2(a, b - a).grow(8.0)

# Sala del grupo que contiene al jugador (si está en dos a la vez, se queda en la actual).
func _sala_del_jugador() -> Node2D:
	if _rect_sala(_pantalla_actual_nodo).has_point(jugador.global_position):
		return _pantalla_actual_nodo
	for sala in _salas_del_grupo():
		if _rect_sala(sala).has_point(jugador.global_position):
			return sala
	return null

# Escalera infinita. Las dos salas tienen la misma escalera en diagonal: el salto
# es la distancia entre sus Marker "Mitad" redondeada a la grilla de 16 px, así
# los escalones calzan justo y no se nota. Después de "vueltas_escalera" vueltas
# (se guarda en la partida) deja de repetirse y se puede bajar a la sala 13.
func _revisar_bucle() -> void:
	if vueltas_escalera <= 0 or int(EstadoJuego.flags.get(FLAG_ESCALERA, 0)) >= vueltas_escalera:
		return
	if String(_pantalla_actual_nodo.name) != sala_bucle_b:
		return
	var mitad_a := region.get_node_or_null(sala_bucle_a + "/Mitad") as Node2D
	var mitad_b := region.get_node_or_null(sala_bucle_b + "/Mitad") as Node2D
	if mitad_a == null or mitad_b == null or jugador.global_position.x < mitad_b.global_position.x:
		return
	var d := mitad_b.global_position - mitad_a.global_position
	var salto := Vector2(roundf(d.x / TAM_TILE) * TAM_TILE, roundf(d.y / TAM_TILE) * TAM_TILE)
	jugador.global_position -= salto
	camara.global_position -= salto
	camara.reset_smoothing()
	EstadoJuego.sumar_flag(FLAG_ESCALERA, 1)
	_pantalla_actual_nodo = region.get_node(sala_bucle_a)
	_al_cambiar_sala()

# Abismo: cuanto más a la derecha, más oscuro (y al volver a la izquierda, más claro).
func _actualizar_abismo() -> void:
	var bordes := _pantalla_actual_nodo.get_node_or_null("Bordes") as TileMapLayer
	if bordes == null:
		return
	var r := bordes.get_used_rect()
	var izq := bordes.to_global(bordes.map_to_local(r.position)).x + margen_abismo.x
	var der := bordes.to_global(bordes.map_to_local(r.end)).x - margen_abismo.y
	_fijar_oscuridad(clampf(inverse_lerp(izq, der, jugador.global_position.x), 0.0, 1.0))

func _fijar_oscuridad(t: float) -> void:
	if region.has_node(sala_abismo):
		var v := 1.0 - t
		region.get_node(sala_abismo).modulate = Color(v, v, v, v)   # se oscurece y se vuelve transparente
	var vj := lerpf(1.0, oscuridad_min_jugador, t)
	jugador.rotador.modulate = Color(vj, vj, vj)
