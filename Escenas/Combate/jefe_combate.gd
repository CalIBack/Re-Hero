class_name JefeCombate
extends Node

# Base de los jefes. Un kit con "jefe": "res://.../jefe_x.gd" hace que combate.gd
# cree este nodo y lo llame en momentos clave ("ganchos"). Cada jefe sobrescribe
# sólo lo que necesita; lo que no toca se comporta como un enemigo común.
#
# Ganchos (los llama combate.gd):
#   al_iniciar()                       async, después del cartel "¡Inicia la pelea!"
#   al_empezar_turno_jugador()         al abrir tu ventana (sin await: no frena el turno)
#   turno_enemigo()                    async, reemplaza el turno del bot común
#   ajustar_habilidad(indice, h)       -> la habilidad que usa (p. ej. otra animación por fase)
#   bloquea(h)                         -> true si el golpe del jugador no le hace nada
#   mult_danio_al_jugador()            -> multiplicador del daño que te hace
#   al_impactar(atacante_es_jugador, h) cuando pega un golpe (efectos visuales)
#   despues_de_danio()                 cada vez que cambia su vida (fases, umbrales)
#   texto_estados()                    -> lo que se muestra bajo su vida (FURIA 2 · MURO 4)
#   anim_idle()                        -> "Idle" o la de su fase
#   permite_eventos()                  -> false: no salen los eventos comunes
#   efecto(nombre)                     async, efectos ["jefe", nombre] de sus eventos
#   al_morir()

var c          # el combate (combate.gd)

func al_iniciar() -> void:
	pass

func al_empezar_turno_jugador() -> void:
	pass

func turno_enemigo() -> void:
	await c._turno_enemigo()

func ajustar_habilidad(_indice: int, h: Dictionary) -> Dictionary:
	return h

func bloquea(_h: Dictionary) -> bool:
	return false

func mult_danio_al_jugador() -> float:
	return 1.0

func al_impactar(_atacante_es_jugador: bool, _h: Dictionary) -> void:
	pass

func despues_de_danio() -> void:
	pass

func texto_estados() -> String:
	return ""

func anim_idle() -> String:
	return "Idle"

func permite_eventos() -> bool:
	return false

func efecto(_nombre: String) -> void:
	pass

func al_morir() -> void:
	pass

# ---- ayudas
func vida_frac() -> float:
	return float(c.enemigo_hp) / maxf(c.enemigo_hp_max, 1)

func sprite() -> AnimatedSprite2D:
	return c.anim_enemigo
