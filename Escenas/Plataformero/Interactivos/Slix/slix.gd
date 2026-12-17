@tool
extends Node2D

# Slix, el goblin estafador: vende pociones y pergaminos (tienda_slix.gd).
#
# Escena propia (slix.tscn), armada como el herrero: se arrastra a cualquier pantalla
# y se mueve con el nodo raíz. Todo se ajusta desde el Inspector o desde los hijos:
#   Sprite            AnimatedSprite2D con slix_frames.tres (los pies en el origen)
#   ZonaInteraccion   Area2D: si el jugador está adentro, aparece el cartel y la I abre la tienda
# Es @tool para verlo en el editor tal cual queda en el juego (pies y hacia dónde mira).
# Retrato de la tienda: Sprites/Slix_retrato.png (del dibujo Herramientas/fuentes/slix/slix_base.webp).

const TIENDA := preload("res://Escenas/Plataformero/Interactivos/Slix/tienda_slix.gd")

var tipo_interaccion: String = "slix"
var icono_banner: Texture2D = preload("res://Sprites/Banners/BannerSlix.png")

@export var retrato: Texture2D                       # cara de Slix en la tienda
@export var mira_a_la_derecha := false:
	set(valor):
		mira_a_la_derecha = valor
		if is_node_ready():
			sprite.flip_h = valor

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var zona: Area2D = $ZonaInteraccion

func _ready() -> void:
	sprite.offset.y = Enemigo.offset_pies(sprite.sprite_frames)
	sprite.flip_h = mira_a_la_derecha
	sprite.play("Idle")
	if Engine.is_editor_hint():
		return
	zona.body_entered.connect(_on_body_entered)
	zona.body_exited.connect(_on_body_exited)

func interactuar(jugador) -> void:
	if get_tree().root.has_node("TiendaSlix"):
		return
	var tienda: CanvasLayer = TIENDA.new()
	tienda.name = "TiendaSlix"
	tienda.jugador = jugador
	tienda.retrato = retrato
	get_tree().root.add_child(tienda)

func _on_body_entered(body: Node2D) -> void:
	if "interactivo_cercano" in body:
		body.interactivo_cercano = self

func _on_body_exited(body: Node2D) -> void:
	if "interactivo_cercano" in body and body.interactivo_cercano == self:
		body.interactivo_cercano = null
