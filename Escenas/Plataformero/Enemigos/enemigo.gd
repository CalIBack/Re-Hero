@tool
class_name Enemigo
extends CharacterBody2D

# Enemigo del plataformero. Dos comportamientos según "ataque_a_distancia":
#
# Cuerpo a cuerpo (zombi, esqueleto, guerrero): cuida un territorio. La ZonaDeteccion (área
# invisible) queda FIJA alrededor de su posición inicial.
#  - Si el jugador entra al territorio, el enemigo lo persigue.
#  - Si el jugador sale, se queda quieto unos segundos y vuelve a su lugar.
#
# A distancia (araña, arquero): no se mueve de su puesto (pensado para custodiar cofres).
#  - Apenas ve al jugador (dentro del rango y sin paredes en el medio) le dispara
#    el proyectil de su kit (telaraña, flecha: ver KitsCombate.PROYECTILES).
#  - Entre disparo y disparo espera "tiempo_entre_disparos".
#
# En los dos casos, si el jugador lo toca (ZonaContacto) arranca el combate.
#
# Es @tool solo para la vista previa: en el editor se ve con los pies y la
# orientación del juego (así se puede apoyar a ojo sobre una tabla). La lógica
# corre únicamente al jugar.

enum Estado { QUIETO, ALERTA, PERSIGUIENDO, ESPERANDO, VOLVIENDO, EN_COMBATE, DERROTADO }


# Si se deja vacío se usa la ruta del nodo, así cada instancia se recuerda
# por separado sin tener que tocar el Inspector.
@export var id_enemigo: String = ""

@export_group("Tipo de enemigo")
@export var frames_combate: SpriteFrames          # sprites grandes que se ven en la escena de combate
@export var ataque_a_distancia: bool = false      # en combate dispara desde su lugar en vez de embestir
# Habilidades que usa en combate (y que gana el jugador si lo posee): ver kits_combate.gd.
@export_enum("zombi", "esqueleto", "guerrero", "arana", "duende", "arquero", "malakor") var kit_combate: String = "zombi"
# Hacia dónde mira mientras espera (y al volver a su lugar). Conviene que mire
# hacia donde va a aparecer el héroe.
@export var mira_a_la_derecha: bool = false:
	set(valor):
		mira_a_la_derecha = valor
		if is_node_ready():
			_mirar_hacia(_direccion_reposo())

@export_group("Persecución")
@export var velocidad_persecucion: float = 60.0
@export var velocidad_vuelta: float = 35.0
@export var tiempo_alerta: float = 0.35          # pausa de "¡te vi!" antes de correr
@export var tiempo_espera: float = 2.0           # cuánto se queda quieto al perderte
@export var no_caerse_de_plataformas: bool = true

@export_group("Tirador (solo a distancia)")
# Hasta dónde ve: distancia horizontal hacia cada lado y diferencia de altura máxima.
@export var alcance_vision: float = 160.0
@export var tolerancia_altura: float = 30.0
@export var tiempo_entre_disparos: float = 1.8
# De dónde sale el proyectil: desde el centro del cuerpo, mirando a la derecha.
@export var origen_disparo: Vector2 = Vector2(10, -3)

@export_group("Territorio")
# Tamaño del área invisible (ancho x alto) centrada en la posición inicial.
@export var tamano_zona_deteccion: Vector2 = Vector2(112, 40)

@onready var anim: AnimatedSprite2D = $Sprite2D
@onready var zona_deteccion: Area2D = $ZonaDeteccion
@onready var zona_contacto: Area2D = $ZonaContacto
@onready var detector_borde: RayCast2D = $DetectorBorde

var estado: Estado = Estado.QUIETO
var objetivo: Node2D = null
var posicion_inicial: Vector2
var _tiempo_alerta_restante := 0.0
var _tiempo_espera_restante := 0.0
var _mod_gravedad := 0.5
var _disparando := false
var _flecha_lanzada := false
var _espera_disparo := 0.0
var _tiempo_sin_ver := 0.0

# Las hojas de enemigos tienen los pies en el centro-abajo de cada celda:
# este offset pone el origen del AnimatedSprite2D en los pies.
static func offset_pies(frames: SpriteFrames) -> float:
	if frames == null or not frames.has_animation("Idle"):
		return 0.0
	return -(frames.get_frame_texture("Idle", 0).get_height() / 2.0 - 1.0)

func _ready() -> void:
	anim.offset.y = offset_pies(anim.sprite_frames)
	if Engine.is_editor_hint():
		_mirar_hacia(_direccion_reposo())
		return
	if id_enemigo == "":
		id_enemigo = str(get_path())
	posicion_inicial = global_position
	# La hoja del duende está dibujada al tamaño final: escala 1 real para que
	# los píxeles se vean nítidos aunque la instancia esté escalada en la pantalla.
	anim.global_scale = Vector2.ONE

	if EstadoJuego.enemigo_esta_derrotado(id_enemigo):
		# El cadáver queda donde cayó (posición guardada en la partida).
		var donde := EstadoJuego.posicion_cadaver(id_enemigo)
		if donde != Vector2.INF:
			global_position = donde
		mostrar_derrotado()
		return

	if ataque_a_distancia:
		zona_deteccion.monitoring = false          # el arquero no persigue: usa su vista
		anim.frame_changed.connect(_al_cambiar_frame_disparo)
		anim.animation_finished.connect(_al_terminar_disparo)
	else:
		_fijar_territorio()
		zona_deteccion.body_entered.connect(_al_detectar)
		zona_deteccion.body_exited.connect(_al_salir)
	zona_contacto.body_entered.connect(_al_tocar)
	_mirar_hacia(_direccion_reposo())
	anim.play("Idle")

# La zona deja de seguir al enemigo y queda donde arrancó; cada instancia
# usa su propia forma para poder tener un tamaño distinto.
func _fijar_territorio() -> void:
	zona_deteccion.top_level = true
	zona_deteccion.scale = Vector2.ONE
	zona_deteccion.global_position = posicion_inicial
	var forma: CollisionShape2D = zona_deteccion.get_child(0)
	forma.shape = forma.shape.duplicate()
	forma.shape.size = tamano_zona_deteccion

func _es_jugador(body: Node2D) -> bool:
	return body.name == "Jugador" or body.is_in_group("jugador")

func _al_detectar(body: Node2D) -> void:
	if not _es_jugador(body) or estado in [Estado.EN_COMBATE, Estado.DERROTADO] or body.get("estado_muerto"):
		return
	objetivo = body
	match estado:
		Estado.QUIETO:
			estado = Estado.ALERTA
			_tiempo_alerta_restante = tiempo_alerta
		Estado.ESPERANDO, Estado.VOLVIENDO:
			estado = Estado.PERSIGUIENDO      # ya estaba alerta: sale corriendo directo

func _al_salir(body: Node2D) -> void:
	if not _es_jugador(body):
		return
	if estado in [Estado.ALERTA, Estado.PERSIGUIENDO]:
		estado = Estado.ESPERANDO
		_tiempo_espera_restante = tiempo_espera

func _al_tocar(body: Node2D) -> void:
	if not _es_jugador(body) or estado in [Estado.EN_COMBATE, Estado.DERROTADO] or body.get("estado_muerto"):
		return
	if Trucos.modo_dios:          # truco de testeo (F10/F9): los enemigos no te frenan
		return
	# Recién volviste de un combate (o hay otro en curso): todavía no.
	if not EstadoJuego.puede_iniciar_combate():
		return
	estado = Estado.EN_COMBATE
	velocity = Vector2.ZERO
	_disparando = false
	anim.play("Ataque")
	EstadoJuego.iniciar_combate(id_enemigo, body, self)

# Una flecha del jugador (poseyendo un arquero) también arranca el combate.
func recibir_flecha_del_jugador(jugador: Node2D) -> void:
	_al_tocar(jugador)

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if not is_on_floor():
		velocity += get_gravity() * _mod_gravedad * delta
	if estado == Estado.DERROTADO:
		# Solo cae hasta apoyarse en el piso (sin perseguir ni animarse).
		velocity.x = 0.0
		move_and_slide()
		return

	_revisar_contacto()

	if ataque_a_distancia:
		if estado != Estado.EN_COMBATE:
			_vigilar(delta)
		velocity.x = 0.0
		move_and_slide()
		return

	match estado:
		Estado.QUIETO, Estado.EN_COMBATE:
			velocity.x = 0.0
		Estado.ALERTA:
			velocity.x = 0.0
			_mirar_hacia(objetivo.global_position.x - global_position.x)
			_tiempo_alerta_restante -= delta
			if _tiempo_alerta_restante <= 0.0:
				estado = Estado.PERSIGUIENDO
		Estado.PERSIGUIENDO:
			_perseguir()
		Estado.ESPERANDO:
			velocity.x = 0.0
			if objetivo != null:
				_mirar_hacia(objetivo.global_position.x - global_position.x)
			_tiempo_espera_restante -= delta
			if _tiempo_espera_restante <= 0.0:
				estado = Estado.VOLVIENDO
		Estado.VOLVIENDO:
			_volver()

	move_and_slide()
	_actualizar_animacion()

# Si el jugador ya estaba encima cuando terminó la gracia, la señal body_entered
# no vuelve a dispararse: lo revisamos a mano.
func _revisar_contacto() -> void:
	if estado == Estado.EN_COMBATE or not zona_contacto.has_overlapping_bodies():
		return
	for body in zona_contacto.get_overlapping_bodies():
		_al_tocar(body)

func _perseguir() -> void:
	if objetivo == null:
		estado = Estado.ESPERANDO
		_tiempo_espera_restante = tiempo_espera
		return
	var dx := objetivo.global_position.x - global_position.x
	_mirar_hacia(dx)
	if absf(dx) < 2.0 or _hay_borde_adelante():
		velocity.x = 0.0
	else:
		velocity.x = signf(dx) * velocidad_persecucion

func _volver() -> void:
	var dx := posicion_inicial.x - global_position.x
	if absf(dx) < 2.0:
		velocity.x = 0.0
		global_position.x = posicion_inicial.x   # exacto, para que no se corra con cada vuelta
		estado = Estado.QUIETO
		_mirar_hacia(_direccion_reposo())
		return
	_mirar_hacia(dx)
	velocity.x = signf(dx) * velocidad_vuelta

# ---------------------------------------------------------------- arquero
func _vigilar(delta: float) -> void:
	if _disparando:
		return
	_espera_disparo -= delta
	if _ve_al_jugador():
		_tiempo_sin_ver = 0.0
		_mirar_hacia(objetivo.global_position.x - global_position.x)
		if _espera_disparo <= 0.0:
			_disparar()
	else:
		_tiempo_sin_ver += delta
		if _tiempo_sin_ver > tiempo_espera:
			_mirar_hacia(_direccion_reposo())

func _ve_al_jugador() -> bool:
	if objetivo == null:
		objetivo = get_tree().get_first_node_in_group("jugador")
		if objetivo == null and get_tree().current_scene:
			objetivo = get_tree().current_scene.get_node_or_null("Jugador")
	if objetivo == null or objetivo.get("estado_muerto"):
		return false
	var d := objetivo.global_position - global_position
	if absf(d.x) > alcance_vision or absf(d.y) > tolerancia_altura:
		return false
	# Línea de visión: que no haya paredes (capa "Solidos") en el medio.
	var consulta := PhysicsRayQueryParameters2D.create(global_position, objetivo.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(consulta).is_empty()

func _disparar() -> void:
	_disparando = true
	_flecha_lanzada = false
	anim.play("Ataque")

func _al_cambiar_frame_disparo() -> void:
	var frame_suelta: int = KitsCombate.kit(kit_combate).get("impacto", 4)
	if not _disparando or _flecha_lanzada or anim.animation != "Ataque" or anim.frame < frame_suelta:
		return
	_flecha_lanzada = true
	var lado := 1.0 if anim.flip_h else -1.0
	var flecha: Node2D = KitsCombate.proyectil(kit_combate)[0].instantiate()
	flecha.direccion = lado
	flecha.de_jugador = false
	get_parent().add_child(flecha)          # en la misma pantalla: se oculta con ella
	flecha.global_position = global_position + Vector2(origen_disparo.x * lado, origen_disparo.y)

func _al_terminar_disparo() -> void:
	if anim.animation == "Ataque" and _disparando:
		_disparando = false
		_espera_disparo = tiempo_entre_disparos
		anim.play("Idle")

func _direccion_reposo() -> float:
	return 1.0 if mira_a_la_derecha else -1.0

func _hay_borde_adelante() -> bool:
	return no_caerse_de_plataformas and is_on_floor() and not detector_borde.is_colliding()

# Los sprites miran a la izquierda (igual que el héroe): se espeja al ir a la derecha.
func _mirar_hacia(dx: float) -> void:
	if dx == 0.0:
		return
	anim.flip_h = dx > 0.0
	detector_borde.position.x = absf(detector_borde.position.x) * signf(dx)

func _actualizar_animacion() -> void:
	if estado == Estado.EN_COMBATE or _disparando:
		return
	if absf(velocity.x) > 1.0:
		if anim.animation != "Correr": anim.play("Correr")
	elif anim.animation != "Idle":
		anim.play("Idle")

# Después de ganarle al jugador: vuelve a su puesto, listo para el próximo intento.
func reiniciar() -> void:
	estado = Estado.QUIETO
	objetivo = null
	_disparando = false
	_espera_disparo = 0.0
	velocity = Vector2.ZERO
	global_position = posicion_inicial
	_mirar_hacia(_direccion_reposo())
	anim.play("Idle")

func mostrar_derrotado() -> void:
	estado = Estado.DERROTADO
	_disparando = false
	collision_layer = 0
	zona_deteccion.monitoring = false
	zona_contacto.monitoring = false
	anim.play("Muerte")
	anim.frame = anim.sprite_frames.get_frame_count("Muerte") - 1
	_agregar_cadaver()

# El cuerpo queda en el mapa con su cartel de interacción (para reposeerlo más adelante).
func _agregar_cadaver() -> void:
	if has_node("Cadaver") or not KitsCombate.kit(kit_combate).get("poseible", true):
		return
	var cad := Cadaver.new()
	cad.name = "Cadaver"
	cad.kit = kit_combate
	cad.frames_mundo = anim.sprite_frames
	cad.frames_combate = frames_combate
	cad.a_distancia = ataque_a_distancia
	add_child(cad)
	cad.position = anim.position        # en los pies
