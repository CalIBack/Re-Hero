extends JefeCombate

# Malakor, el Lord Esqueleto (jefe de la Necrópolis). Diseño acordado con el equipo:
#
# - Inmune a veneno y sangrado (como todos los esqueletos, ver "inmune" en el kit).
# - FURIA: una cuenta de 3 bajo su vida que baja en cada turno suyo. Cuando está
#   en 1, su próximo turno es el GOLPE DE ESCUDO (fuerte, aturde, el suelo
#   erupciona). El jugador elige cómo prepararse: guardia, esquiva, aturdirlo
#   (si está aturdido no ataca y la cuenta no baja), defensa perfecta con la
#   Inspiración o aguantarlo con vida. Después del golpe queda VULNERABLE 1 turno.
# - FASE 1 (100% a 60%): ESCUDO. Tus básicos no le hacen daño; sólo las
#   habilidades (y más adelante pociones y pergaminos). Vulnerable: los básicos pegan.
# - FASE 2 (menos de 60%): rompe el escudo y levanta un MURO de 5 esqueletos.
#   Cada esqueleto vivo es un ataque extra (débil) en su turno. Muere uno cada 10%
#   de vida que pierde Malakor (al 50, 40, 30, 20 y 10%). Después del Golpe de
#   escudo queda EXPUESTO 1 turno (tus golpes son críticos).
# - ORDEN DE MUERTE (cada 2 turnos tuyos): todos los cuerpos que poseés están
#   muertos y Malakor es el amo de la muerte. Rombo rápido con las 4 direcciones,
#   la correcta al azar:
#     · Si sos un esqueleto: RESISTIRSE. Si fallás, una calavera te pega fuerte y
#       perdés la ventana. Además Malakor te pega más (+25%).
#     · Con cualquier otro cuerpo (caballero incluido): OPONERSE. Si acertás, le
#       quitás un poco de vida; si fallás, una calavera chica.

const ESQUELETOS := ["esqueleto", "guerrero"]
const FURIA_MAX := 3
const UMBRAL_FASE_2 := 0.6
const MURO_MAX := 5
const MULT_GOLPE_MURO := 0.3          # cada esqueleto del muro pega poco
const MURO_ADELANTO_X := 2.0          # cuánto se adelanta el primer esqueleto hacia el jugador (antes 10)
const MURO_SEPARACION_X := 14.0       # distancia entre esqueletos del muro
const MURO_ADELANTO_Y := 3.0          # un poco más abajo = más cerca de cámara
const DANIO_EXTRA_ESQUELETO := 1.25   # si venís con un esqueleto
const DANIO_OPONERSE := 0.015         # 1,5% de su vida máxima al oponerte
const DURACION_ORDEN := 2.2           # segundos del rombo rápido
const CADA_TURNOS_ORDEN := 2

var furia := FURIA_MAX
var fase := 1
var _cambiar_fase := false
var _vulnerable := false               # fase 1: después del Golpe de escudo
var _muro: Array = []                  # AnimatedSprite2D de los esqueletos vivos
var _frames_esqueleto: SpriteFrames
var _frames_calavera: SpriteFrames
var _frames_erupcion: SpriteFrames

func _ready() -> void:
	_frames_esqueleto = load("res://Escenas/Combate/Esqueleto/esqueleto_combate_frames.tres")
	_frames_calavera = load("res://Escenas/Combate/Malakor/calavera_combate_frames.tres")
	_frames_erupcion = load("res://Escenas/Combate/Malakor/erupcion_combate_frames.tres")

func es_esqueleto() -> bool:
	return c._nombre_kit_jugador() in ESQUELETOS

# ------------------------------------------------------------------ ganchos
func al_iniciar() -> void:
	c.hud.cartel("MALAKOR")
	if es_esqueleto():
		c.hud.mensaje("El amo de la muerte reconoce a uno de los suyos... ese cuerpo le obedece.")
	else:
		c.hud.mensaje("El amo de la muerte siente el cuerpo muerto que poseés.")
	await c._pausa(1.8)
	c.hud.ocultar_cartel()

func al_empezar_turno_jugador() -> void:
	if c.turno_n % CADA_TURNOS_ORDEN == 0:
		_orden_de_muerte()               # sin await: el turno sigue

func turno_enemigo() -> void:
	c.hud.turno(false)
	c.hud.ventana_fraccion(1.0)
	_vulnerable = false
	if _cambiar_fase:
		await _pasar_a_fase_2()
		if c.combate_terminado:
			return
	c._tal_vez_inspiracion(false)
	await c._pausa(randf_range(c.PAUSA_BOT.x, c.PAUSA_BOT.y))
	if c.combate_terminado:
		return
	if furia <= 1:
		await _golpe_de_escudo()
	else:
		furia -= 1
		await c._ejecutar(false, 0, true)
	if fase == 2 and not c.combate_terminado:
		await _ataques_del_muro()

func ajustar_habilidad(indice: int, h: Dictionary) -> Dictionary:
	if indice == 0 and fase == 2:
		var h2 := h.duplicate()
		h2["anim"] = "Ataque 2"           # en la fase 2 pega de arriba
		h2["impacto"] = 4
		return h2
	return h

# Fase 1: el escudo anula tus básicos (salvo que esté vulnerable).
func bloquea(h: Dictionary) -> bool:
	if fase != 1 or _vulnerable:
		return false
	return h == c.kit_jugador["habilidades"][0]

func mult_danio_al_jugador() -> float:
	return DANIO_EXTRA_ESQUELETO if es_esqueleto() else 1.0

func al_impactar(atacante_es_jugador: bool, h: Dictionary) -> void:
	if not atacante_es_jugador and h.get("nombre") == "Golpe de Escudo":
		_erupcion(c.anim_jugador.position)

func despues_de_danio() -> void:
	if fase == 1 and vida_frac() <= UMBRAL_FASE_2:
		_cambiar_fase = true
	elif fase == 2:
		_actualizar_muro()

func texto_estados() -> String:
	var partes: Array = []
	partes.append(("¡FURIA %d!" if furia <= 1 else "FURIA %d") % furia)
	if fase == 1:
		partes.append("VULNERABLE" if _vulnerable else "ESCUDO")
	elif not _muro.is_empty():
		partes.append("MURO %d" % _muro.size())
	return " · ".join(partes)

func anim_idle() -> String:
	return "Idle 2" if fase == 2 else "Idle"

func efecto(nombre: String) -> void:
	match nombre:
		"oponerse":
			var d := maxi(1, int(c.enemigo_hp_max * DANIO_OPONERSE))
			c._numero_flotante(sprite(), "¡TE OPONÉS!", Color(0.7, 0.9, 1.0))
			c.danio_directo(false, d, "Te oponés a su orden: Malakor pierde %d de vida." % d)
		"resistirse":
			c._numero_flotante(c.anim_jugador, "¡RESISTÍS!", Color(0.7, 0.9, 1.0))
			c.hud.mensaje("Resistís la orden de Malakor.")
		"rendirse":
			# Calavera del hechizo: fuerte si sos un esqueleto (y perdés la ventana).
			c.hud.mensaje("Tu cuerpo obedece a Malakor...")
			await _lanzar_calavera()
			var fuerte := es_esqueleto()
			c._golpe_libre(false, 1.3 if fuerte else 0.5, false)
			if fuerte and not c.combate_terminado:
				await c._aplicar_efectos([["perder_ventana"]])

func al_morir() -> void:
	for e in _muro:
		_matar_esqueleto(e)
	_muro.clear()

# ------------------------------------------------------------------ Golpe de escudo
func _golpe_de_escudo() -> void:
	c.hud.mensaje("¡Malakor descarga su furia!")
	var s := sprite()
	s.play("Cargar")
	var t := create_tween()
	t.tween_property(s, "modulate", Color(1.8, 0.6, 1.6), 0.5)
	t.tween_property(s, "modulate", Color.WHITE, 0.4)
	await t.finished
	if c.combate_terminado:
		return
	await c._ejecutar(false, 1, true)
	furia = FURIA_MAX
	if c.combate_terminado:
		return
	if fase == 1:
		_vulnerable = true
		c.hud.mensaje("Malakor bajó el escudo: ¡vulnerable a tus básicos!")
		c._numero_flotante(s, "VULNERABLE", Color(1.0, 0.85, 0.4))
	else:
		c._poner_estado(false, "expuesto", 1)

func _erupcion(pos: Vector2) -> void:
	var e := AnimatedSprite2D.new()
	e.sprite_frames = _frames_erupcion
	e.centered = true
	var tex := _frames_erupcion.get_frame_texture("Volar", 0)
	e.offset.y = -tex.get_height() / 2.0      # apoyada en el piso, bajo los pies
	c.anim_jugador.get_parent().add_child(e)
	e.position = pos + Vector2(0, 2)
	e.sprite_frames.set_animation_loop("Volar", false)
	e.play("Volar")
	e.animation_finished.connect(e.queue_free)

# ------------------------------------------------------------------ Orden de muerte
func _orden_de_muerte() -> void:
	# Respeta la separación con la Inspiración (máximo 2 s de espera).
	var espera := 0.0
	while not c._puede_estimular() and espera < 2.0 and not c.combate_terminado:
		await get_tree().process_frame
		espera += get_process_delta_time()
	if c.combate_terminado or not c._puede_estimular():
		return
	var dirs: Array = ["arriba", "izquierda", "derecha", "abajo"]
	var correcta: String = dirs.pick_random()
	var bien := "RESISTIRSE" if es_esqueleto() else "OPONERSE"
	var opciones := {}
	for d in dirs:
		if d == correcta:
			opciones[d] = {"texto": bien, "efectos": [["jefe", bien.to_lower()]]}
		else:
			opciones[d] = {"texto": "RENDIRSE", "efectos": [["jefe", "rendirse"]]}
	var por_defecto: String = dirs.filter(func(d): return d != correcta)[0]
	var evento := {"texto": "¡MALAKOR TE ORDENA OBEDECER!", "opciones": opciones, "por_defecto": por_defecto}
	var s := sprite()
	if not c.ocupado:
		s.play("Hechizo")
	await c._mostrar_evento(evento, DURACION_ORDEN)

func _lanzar_calavera() -> void:
	var cal := AnimatedSprite2D.new()
	cal.sprite_frames = _frames_calavera
	cal.play("Volar")
	sprite().get_parent().add_child(cal)
	cal.position = sprite().position + Vector2(-30, -55) * absf(sprite().scale.y)
	var destino: Vector2 = c.anim_jugador.position + Vector2(10, -30)
	var t := create_tween()
	t.tween_property(cal, "position", destino, 0.45)
	await t.finished
	cal.queue_free()

# ------------------------------------------------------------------ fase 2 y muro
func _pasar_a_fase_2() -> void:
	_cambiar_fase = false
	fase = 2
	var s := sprite()
	c.hud.cartel("¡MURO DE HUESOS!")
	c.hud.mensaje("¡Malakor destruye su escudo e invoca una muralla de huesos!")
	s.play("Transformacion")
	await s.animation_finished
	s.play("Idle 2")
	_levantar_muro()
	await c._pausa(1.0)
	c.hud.ocultar_cartel()
	_actualizar_muro()                       # si ya bajó del 50%, caen los que sobran

func _vivos_segun_vida() -> int:
	# 5 al 60%, y muere uno al 50, 40, 30, 20 y 10%.
	return clampi(ceili(vida_frac() * 10.0 - 0.0001) - 1, 0, MURO_MAX)

func _levantar_muro() -> void:
	var base := sprite().position
	for i in MURO_MAX:
		var e := AnimatedSprite2D.new()
		e.sprite_frames = _frames_esqueleto
		e.offset.y = Enemigo.offset_pies(_frames_esqueleto)
		e.scale = Vector2(0.72, 0.72)
		e.modulate = Color(0.55, 0.5, 0.7, 0.0)
		# El muro protege a Malakor: va DELANTE de él (se dibuja encima) y un poco
		# adelantado hacia el jugador. Cada esqueleto nuevo queda más adelante y encima
		# del anterior, así la fila se lee de atrás hacia adelante.
		sprite().get_parent().add_child(e)
		e.z_index = sprite().z_index + 1
		e.position = base + Vector2(-(MURO_ADELANTO_X + i * MURO_SEPARACION_X), MURO_ADELANTO_Y + (i % 2) * 3)
		e.play("Levantarse" if _frames_esqueleto.has_animation("Levantarse") else "Idle")
		e.animation_finished.connect(func(): if is_instance_valid(e) and e.animation != "Muerte": e.play("Idle"))
		create_tween().tween_property(e, "modulate:a", 1.0, 0.4).set_delay(i * 0.12)
		_muro.append(e)

func _actualizar_muro() -> void:
	var vivos := _vivos_segun_vida()
	while _muro.size() > vivos:
		var e = _muro.pop_back()
		_matar_esqueleto(e)
		c._numero_flotante(e, "¡CAE UNO!", Color(0.8, 0.8, 1.0), 11)

func _matar_esqueleto(e: AnimatedSprite2D) -> void:
	if not is_instance_valid(e):
		return
	e.play("Muerte")
	var t := create_tween()
	t.tween_interval(0.9)
	t.tween_property(e, "modulate:a", 0.0, 0.5)
	t.tween_callback(e.queue_free)

func _ataques_del_muro() -> void:
	for e in _muro.duplicate():
		if c.combate_terminado or not is_instance_valid(e):
			return
		await c._pausa(0.25)
		e.play("Ataque")
		var ida := create_tween()
		ida.tween_property(e, "position:x", e.position.x - 12.0, 0.12)
		await c._pausa(0.22)
		c._impacto(false, {"nombre": "Muro de huesos", "tipo": "ataque", "mult": MULT_GOLPE_MURO})
		c._revisar_fin_combate()
		var vuelta := create_tween()
		vuelta.tween_property(e, "position:x", e.position.x + 12.0, 0.15)
