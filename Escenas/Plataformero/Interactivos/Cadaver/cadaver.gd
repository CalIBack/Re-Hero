class_name Cadaver
extends Area2D

# Zona de interacción de un cuerpo muerto en el mapa: un enemigo vencido o el
# cuerpo que el jugador dejó tirado al poseer otro. Al acercarse aparece el
# cartel de poseer (BannerPoseer.png).
#
# Guarda lo necesario para REPOSEER el cuerpo más adelante (kit, sprites del
# mundo y del combate, si ataca a distancia). interactuar() todavía no hace nada:
# cuando se diseñe la reposesión, va acá.
#
# El origen va en los pies del cuerpo; la zona se arma por código.

const ICONO := preload("res://Sprites/Banners/BannerPoseer.png")
const TAMANO_ZONA := Vector2(30, 26)
const CAPA_JUGADOR := 32          # el jugador está en la capa 6 (valor 32)

var tipo_interaccion := "cadaver"
var icono_banner: Texture2D = ICONO

var kit := ""
var frames_mundo: SpriteFrames = null
var frames_combate: SpriteFrames = null
var a_distancia := false

func _ready() -> void:
	collision_layer = 0
	collision_mask = CAPA_JUGADOR
	monitorable = false
	var forma := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = TAMANO_ZONA
	forma.shape = rect
	forma.position = Vector2(0, -TAMANO_ZONA.y / 2.0)
	add_child(forma)
	body_entered.connect(_al_entrar)
	body_exited.connect(_al_salir)

func interactuar(_jugador) -> void:
	pass          # Próximamente: reposeer este cuerpo.

func _al_entrar(body: Node2D) -> void:
	if "interactivo_cercano" in body:
		body.interactivo_cercano = self

func _al_salir(body: Node2D) -> void:
	if "interactivo_cercano" in body and body.interactivo_cercano == self:
		body.interactivo_cercano = null
