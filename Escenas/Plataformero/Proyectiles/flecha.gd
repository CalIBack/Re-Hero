extends Area2D

# Proyectil del plataformero (flecha.tscn, telarana.tscn). Sirve para dos casos:
#  - de_jugador = false (lo dispara un enemigo: araña, arquero): daña al jugador,
#    el escudo levantado la bloquea y se frena contra las paredes. Misma lógica
#    que el dardo de las trampas.
#  - de_jugador = true (el jugador poseyendo una araña o un arquero): rompe cajas y urnas
#    como la espada, y si le pega a un enemigo arranca el combate con él.

const VELOCIDAD := 210.0
const VIDA_MAXIMA := 2.5          # segundos: si no choca con nada, desaparece

var direccion := -1.0             # -1 izquierda, 1 derecha (el sprite mira a la izquierda)
var de_jugador := false
var tirador: Node2D = null        # quién la disparó (el jugador, si de_jugador)

@onready var sprite: AnimatedSprite2D = $Sprite

var _vida := 0.0

func _ready() -> void:
	sprite.flip_h = direccion > 0.0
	sprite.play("Volar")
	if de_jugador:
		collision_layer = 0
		collision_mask = 1 | 16 | 128          # sólidos, destruibles, enemigos
	else:
		collision_layer = 4                    # "Daño": la detectan las hitboxes del jugador
		collision_mask = 1 | 32 | 64           # sólidos, jugador, escudo del jugador
	body_entered.connect(_al_chocar_cuerpo)
	area_entered.connect(_al_chocar_area)

func _physics_process(delta: float) -> void:
	position.x += direccion * VELOCIDAD * delta
	_vida += delta
	if _vida > VIDA_MAXIMA:
		queue_free()

func _al_chocar_area(area: Area2D) -> void:
	if is_queued_for_deletion() or de_jugador:
		return
	if area.is_in_group("arma_escudo"):
		var jugador = area.get_parent().get_parent()
		if jugador and jugador.has_method("esta_bloqueando") and jugador.esta_bloqueando():
			jugador.recibir_impacto_bloqueo("derecha" if direccion < 0 else "izquierda")
			queue_free()

func _al_chocar_cuerpo(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if de_jugador:
		if body is DestruibleBase:
			body._recibir_golpe()
		elif body is Enemigo and tirador != null:
			body.recibir_flecha_del_jugador(tirador)
		queue_free()
		return
	if body.name == "Jugador" or body.is_in_group("jugador"):
		# Un frame de ventaja para que el escudo la frene antes de hacer daño.
		call_deferred("_danar", body)
	else:
		queue_free()                           # pared

func _danar(body: Node2D) -> void:
	if is_queued_for_deletion():
		return
	if body.has_method("_recibir_danio"):
		body._recibir_danio(self, "derecha" if direccion < 0 else "izquierda")
	queue_free()
