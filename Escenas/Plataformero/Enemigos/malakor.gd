class_name Malakor
extends CharacterBody2D

# Malakor, el Lord Esqueleto, en su sala (Pantalla10).
# No es un enemigo que patrulla: espera quieto en el otro extremo de la sala.
# Cuando el jugador pasa la mitad (entra a la ZonaInicioCombate) arranca el
# combate (jefe_malakor.gd), así que no se lo puede esquivar.
#  - Si le ganás, queda muerto en la sala, justo donde estaba.
#  - Si perdés, sigue esperando en el mismo lugar.
#
# Armado como el jugador: nodos a la vista en la escena y referencias por el Inspector.
# La ZonaInicioCombate se ajusta en la sala (hijos editables) y no se mueve con él.

# Si se deja vacío se usa la ruta del nodo.
@export var id_enemigo: String = ""

@export_group("Nodos Principales")
@export var rotador: Node2D                  # escala x = 1 mira a la izquierda (como el héroe), -1 a la derecha
@export var anim: AnimatedSprite2D
@export var zona_inicio_combate: Area2D      # pasar por acá inicia el combate

@export_group("Combate")
@export var frames_combate: SpriteFrames     # sprites grandes de la escena de combate
@export var kit_combate: String = "malakor"  # ver kits_combate.gd (jefe, no poseíble)
var ataque_a_distancia := false              # lo lee EstadoJuego al iniciar el combate

@export_group("Sala")
@export var mira_a_la_derecha: bool = false  # hacia dónde mira mientras espera
# En la sala usa la MISMA hoja que en combate (frames_combate), achicada con esta
# escala. 0,5 = unas dos veces la altura del héroe. Los pies quedan en el piso solos.
@export_range(0.2, 1.5, 0.05) var escala_en_sala: float = 0.5
const PIES_Y := 15.0                         # borde de abajo del CollisionShape2D (16x30 centrado)

var derrotado := false
var en_combate := false
var _mod_gravedad := 0.5

func _ready() -> void:
	if id_enemigo == "":
		id_enemigo = str(get_path())
	_usar_hoja_de_combate()
	_mirar(mira_a_la_derecha)

	# La zona queda fija en la sala.
	var pos_zona := zona_inicio_combate.global_position
	zona_inicio_combate.top_level = true
	zona_inicio_combate.global_position = pos_zona

	if EstadoJuego.enemigo_esta_derrotado(id_enemigo):
		mostrar_derrotado()
		return
	anim.play("Idle")

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * _mod_gravedad * delta
	velocity.x = 0.0
	move_and_slide()
	if derrotado or en_combate:
		return
	# Se revisa cada frame (y no sólo con body_entered) por si el jugador ya
	# estaba adentro cuando terminó la gracia de volver de un combate.
	for body in zona_inicio_combate.get_overlapping_bodies():
		_iniciar_combate(body)

func _es_jugador(body: Node) -> bool:
	return body != null and (body.name == "Jugador" or body.is_in_group("jugador"))

func _iniciar_combate(body: Node2D) -> void:
	if not _es_jugador(body) or body.get("estado_muerto"):
		return
	if Trucos.modo_dios:          # truco de testeo (F10/F9)
		return
	if not EstadoJuego.puede_iniciar_combate():
		return
	en_combate = true
	EstadoJuego.iniciar_combate(id_enemigo, body, self)

# Sin hoja propia del mundo: los mismos sprites del combate, a escala_en_sala,
# con los pies apoyados en PIES_Y.
func _usar_hoja_de_combate() -> void:
	if frames_combate:
		anim.sprite_frames = frames_combate
	anim.scale = Vector2.ONE * escala_en_sala
	anim.offset = Vector2(0, Enemigo.offset_pies(anim.sprite_frames))
	anim.position = Vector2(0, PIES_Y - escala_en_sala)

func _mirar(derecha: bool) -> void:
	rotador.scale.x = -1.0 if derecha else 1.0

# ------------------------------------------------------------------ después del combate
# Te ganó: sigue esperando en su lugar.
func reiniciar() -> void:
	en_combate = false
	anim.play("Idle")

# Le ganaste: queda muerto donde estaba.
func mostrar_derrotado() -> void:
	derrotado = true
	en_combate = false
	zona_inicio_combate.set_deferred("monitoring", false)
	anim.play("Muerte")
	anim.frame = anim.sprite_frames.get_frame_count("Muerte") - 1
	anim.pause()
