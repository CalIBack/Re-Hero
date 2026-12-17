extends Area2D

var tipo_interaccion: String = "herrero"

# Sonido del martillo: suena en el cuadro del golpe, más fuerte cuanto más cerca está
# el jugador (no se oye desde la otra punta de la pantalla).
const SONIDO_YUNQUE := preload("res://Audio/Escudo.wav")
const CUADRO_GOLPE := 4             # cuadro de "Martillar" en que el martillo pega en el yunque
const DISTANCIA_MAXIMA := 220.0     # px: más lejos no se oye
const VOLUMEN_CERCA := -9.0         # dB con el jugador al lado (bajito: es ambiente)

@onready var _animacion: AnimatedSprite2D = $Sprite2D/Herrero
var _sonido: AudioStreamPlayer

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_sonido = AudioStreamPlayer.new()
	_sonido.stream = SONIDO_YUNQUE
	add_child(_sonido)
	_animacion.frame_changed.connect(_al_cambiar_cuadro)

func _al_cambiar_cuadro() -> void:
	if _animacion.frame != CUADRO_GOLPE or not is_visible_in_tree():
		return
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null:
		return
	var cerca := 1.0 - jugador.global_position.distance_to(global_position) / DISTANCIA_MAXIMA
	if cerca <= 0.0:
		return
	_sonido.volume_db = VOLUMEN_CERCA + linear_to_db(cerca)
	_sonido.pitch_scale = randf_range(0.93, 1.07)   # que no suene siempre idéntico
	_sonido.play()

func interactuar(jugador) -> void:
	var menu = get_tree().get_first_node_in_group("menu_mejora")
	if menu:
		menu.abrir(jugador)

func _on_body_entered(body: Node2D) -> void:
	if "interactivo_cercano" in body:
		body.interactivo_cercano = self

func _on_body_exited(body: Node2D) -> void:
	if "interactivo_cercano" in body and body.interactivo_cercano == self:
		body.interactivo_cercano = null
