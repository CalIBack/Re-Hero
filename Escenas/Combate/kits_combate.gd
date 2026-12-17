class_name KitsCombate

# Habilidades de cada cuerpo. Las usan el jugador (según el cuerpo que tenga:
# caballero o el enemigo que poseyó) y los enemigos (las elige un bot).
#
# Cada turno abre con la habilidad 0 (el BÁSICO) de forma automática; después,
# durante la ventana de tiempo, se puede usar cualquiera que no esté en enfriamiento.
#
# Tipos de habilidad:
#   "ataque"    multiplica el daño base. mult >= 1.5 cuenta como ataque fuerte
#               (se "carga" con un destello antes, para que se vea venir).
#   "curacion"  recupera "curacion" puntos de vida.
#   "guardia"   cubre con el escudo: los golpes recibidos hacen 40% del daño
#               hasta que termine el turno siguiente del rival.
#   "evasion"   esquiva por completo el próximo golpe recibido (en el turno
#               siguiente del rival).
# Opcional en un ataque: "aturde" = turnos que el rival queda aturdido (pierde su
# turno y el que atacó sigue: así se extiende el turno, como el shield bash).
# Opcional en un ataque: "robo_vida" = fracción del daño hecho que el atacante
# recupera como vida (el Mordisco del zombi); "anim" = animación propia en vez de
# "Ataque" (si la hoja la tiene), p. ej. "Ataque Fuerte".
#
# Opcional en un ataque: "veneno" = turnos de veneno que deja (daño por turno al
# empezar su turno, ver combate.gd DANIO_POR_TURNO); "impacto" = frame en que pega
# esta habilidad (si es distinto del de su kit).
#
# Opcional en un kit: "impacto" = frame de la animación de ataque en que pega el
# golpe (por defecto 4); "proyectil" = qué dispara si es a distancia (ver PROYECTILES);
# "inmune" = estados que no le hacen nada (los esqueletos: veneno y sangrado);
# "jefe" = script con la lógica propia del jefe (ver jefe_combate.gd);
# "poseible" = false si no se puede poseer al vencerlo (los jefes).

const ICONOS := "res://Sprites/Habilidades/"

# Proyectil de cada kit a distancia: escena del plataformero y sprites del combate.
const PROYECTILES := {
	"flecha":   ["res://Escenas/Plataformero/Proyectiles/flecha.tscn", "res://Escenas/Combate/Arquero/flecha_combate_frames.tres"],
	"telarana": ["res://Escenas/Plataformero/Proyectiles/telarana.tscn", "res://Escenas/Combate/Arana/telarana_combate_frames.tres"],
}

const KITS := {
	"caballero": {
		"nombre": "Caballero",
		"vida": 100,
		"danio_base": 10,
		"a_distancia": false,
		"habilidades": [
			{"nombre": "Golpe Rápido", "tipo": "ataque", "mult": 1.0, "cooldown": 1.0, "embestida": 45.0,
			 "icono": "HabilidadBasico.png", "desc": "Un tajo veloz con la espada."},
			{"nombre": "Golpe Fuerte", "tipo": "ataque", "mult": 2.0, "cooldown": 8.0, "embestida": 90.0, "aturde": 1,
			 "icono": "HabilidadFuerte.png", "desc": "Un golpe que hace el doble de daño y aturde: el rival pierde su turno."},
			{"nombre": "Curación", "tipo": "curacion", "curacion": 15, "cooldown": 10.0,
			 "icono": "HabilidadCuracion.png", "desc": "Bebe una poción y recupera 15 de vida."},
		],
	},
	"duende": {
		"nombre": "Duende Guerrero",
		"vida": 100,
		"danio_base": 10,
		"a_distancia": false,
		"habilidades": [
			{"nombre": "Tajo", "tipo": "ataque", "mult": 1.0, "cooldown": 1.0, "embestida": 45.0,
			 "icono": "HabilidadTajo.png", "desc": "Un tajo rápido con la espada dentada."},
			{"nombre": "Tajo Salvaje", "tipo": "ataque", "mult": 1.8, "cooldown": 6.0, "embestida": 90.0,
			 "icono": "HabilidadTajoSalvaje.png", "desc": "Se lanza con furia: casi el doble de daño."},
			{"nombre": "Muro de Escudo", "tipo": "guardia", "cooldown": 8.0,
			 "icono": "HabilidadMuroEscudo.png", "desc": "Levanta el escudo: el próximo turno rival hace 40% del daño."},
		],
	},
	# ---------------------------------------------------------- catacumbas
	"zombi": {
		"nombre": "Zombi",
		"vida": 110,
		"danio_base": 10,
		"a_distancia": false,
		"impacto": 3,
		"habilidades": [
			{"nombre": "Zarpazo", "tipo": "ataque", "mult": 1.0, "cooldown": 1.0, "embestida": 40.0,
			 "icono": "HabilidadZarpazo.png", "desc": "Rasguña con sus garras podridas."},
			{"nombre": "Embestida", "tipo": "ataque", "mult": 1.8, "cooldown": 6.0, "embestida": 95.0,
			 "icono": "HabilidadEmbestida.png", "desc": "Se abalanza con todo su peso: casi el doble de daño."},
			{"nombre": "Mordisco", "tipo": "ataque", "mult": 1.2, "cooldown": 8.0, "embestida": 70.0, "robo_vida": 0.5,
			 "anim": "Ataque Fuerte", "icono": "HabilidadMordisco.png", "desc": "Muerde y se cura con la mitad del daño que hace."},
		],
	},
	"esqueleto": {
		"nombre": "Esqueleto",
		"vida": 90,
		"danio_base": 11,
		"inmune": ["veneno", "sangrado"],
		"a_distancia": false,
		"impacto": 3,
		"habilidades": [
			{"nombre": "Doble Tajo", "tipo": "ataque", "mult": 1.0, "cooldown": 1.0, "embestida": 50.0,
			 "icono": "HabilidadTajo.png", "desc": "Dos cortes rápidos con sus espadas curvas."},
			{"nombre": "Danza de Huesos", "tipo": "ataque", "mult": 1.9, "cooldown": 6.0, "embestida": 100.0,
			 "icono": "HabilidadTajoSalvaje.png", "desc": "Gira con las dos espadas: casi el doble de daño."},
			{"nombre": "Espadas Cruzadas", "tipo": "guardia", "cooldown": 8.0,
			 "icono": "HabilidadMuroEscudo.png", "desc": "Cruza las espadas: el próximo turno rival hace 40% del daño."},
		],
	},
	"guerrero": {
		"nombre": "Guerrero Esqueleto",
		"vida": 130,
		"danio_base": 9,
		"inmune": ["veneno", "sangrado"],
		"a_distancia": false,
		"impacto": 3,
		"habilidades": [
			{"nombre": "Estocada", "tipo": "ataque", "mult": 1.0, "cooldown": 1.0, "embestida": 45.0,
			 "icono": "HabilidadBasico.png", "desc": "Asoma la espada por detrás del escudo y pincha."},
			{"nombre": "Escudazo", "tipo": "ataque", "mult": 1.7, "cooldown": 6.0, "embestida": 90.0, "aturde": 1,
			 "anim": "Ataque Fuerte", "icono": "HabilidadFuerte.png", "desc": "Embiste con el escudo: casi el doble de daño y aturde."},
			{"nombre": "Muro de Hierro", "tipo": "guardia", "cooldown": 7.0,
			 "icono": "HabilidadMuroEscudo.png", "desc": "Se cubre tras el escudo: el próximo turno rival hace 40% del daño."},
		],
	},
	"arana": {
		"nombre": "Araña de la Cripta",
		"vida": 85,
		"danio_base": 10,
		"a_distancia": true,
		"proyectil": "telarana",
		"impacto": 3,
		"habilidades": [
			{"nombre": "Telaraña", "tipo": "ataque", "mult": 0.9, "cooldown": 1.0,
			 "icono": "HabilidadBasico.png", "desc": "Escupe una bola de telaraña pegajosa."},
			{"nombre": "Red Venenosa", "tipo": "ataque", "mult": 1.8, "cooldown": 6.0, "robo_vida": 0.3, "veneno": 3,
			 "icono": "HabilidadFuerte.png", "desc": "Una red cargada de veneno: casi el doble de daño, se cura un poco y envenena 3 turnos."},
			{"nombre": "Trepar", "tipo": "evasion", "cooldown": 9.0,
			 "icono": "HabilidadPasoAtras.png", "desc": "Trepa por la pared: esquiva el próximo golpe."},
		],
	},
	# ------------------------------------------------------------ pantano
	"arquero": {
		"nombre": "Duende Arquero",
		"vida": 80,
		"danio_base": 10,
		"a_distancia": true,
		"proyectil": "flecha",
		"habilidades": [
			{"nombre": "Flecha", "tipo": "ataque", "mult": 0.9, "cooldown": 1.0,
			 "icono": "HabilidadFlecha.png", "desc": "Dispara una flecha desde lejos."},
			{"nombre": "Flecha Cargada", "tipo": "ataque", "mult": 2.0, "cooldown": 6.0,
			 "icono": "HabilidadFlechaCargada.png", "desc": "Tensa al máximo el arco: el doble de daño."},
			{"nombre": "Paso Atrás", "tipo": "evasion", "cooldown": 9.0,
			 "icono": "HabilidadPasoAtras.png", "desc": "Se aparta a tiempo: esquiva el próximo golpe."},
		],
	},
	# ------------------------------------------------------------ jefes
	# Malakor, el Lord Esqueleto (Necrópolis). Su lógica (escudo, furia, muro de
	# huesos y el evento de control) está en Malakor/jefe_malakor.gd. La habilidad 1 es
	# el Golpe de escudo que lanza cuando su FURIA llega a 0; la 2 es el hechizo del
	# evento de control. El bot común no las elige: las usa el script del jefe.
	"malakor": {
		"nombre": "Malakor",
		"vida": 400,
		"danio_base": 12,
		"a_distancia": false,
		"impacto": 3,
		"inmune": ["veneno", "sangrado"],
		"jefe": "res://Escenas/Combate/Malakor/jefe_malakor.gd",
		"poseible": false,
		# Tamaño en el combate (1 = el de la hoja). Subilo o bajalo acá para agrandarlo.
		"escala_combate": 1.6,
		# Música propia del combate (vuelve la del mapa al terminar).
		"musica": "res://Audio/MalakorBM.mp3",
		"volumen_musica_db": -6.0,          # más baja que las demás (0 = normal)
		# Fondo propio del combate (por defecto FondoCombate.png).
		"fondo": "res://Sprites/Combate/MalakorBG.png",
		"habilidades": [
			{"nombre": "Tajo Real", "tipo": "ataque", "mult": 1.0, "cooldown": 1.0, "embestida": 50.0,
			 "icono": "HabilidadTajo.png", "desc": "Un tajo horizontal con la espada del rey."},
			{"nombre": "Golpe de Escudo", "tipo": "ataque", "mult": 2.4, "cooldown": 999.0, "embestida": 70.0, "aturde": 1,
			 "anim": "Ataque 2", "impacto": 4, "icono": "HabilidadFuerte.png",
			 "desc": "Cuando su furia llega a 0: un golpe enorme que hace erupcionar el suelo y aturde."},
			{"nombre": "Orden de Muerte", "tipo": "hechizo", "cooldown": 999.0,
			 "icono": "HabilidadFuerte.png", "desc": "Intenta controlar el cuerpo muerto que poseés."},
		],
	},
}

static func kit(nombre: String) -> Dictionary:
	return KITS.get(nombre, KITS["caballero"])

# Cuánto cambia un cuerpo respecto del caballero en un campo numérico del kit
# ("vida" o "danio_base"). El guerrero tiene 130 de vida → +30; la araña 85 → -15.
# Así las mejoras de la lámpara y el herrero se suman encima del cuerpo poseído.
static func diferencia_con_caballero(nombre: String, campo: String) -> int:
	return int(kit(nombre)[campo]) - int(KITS["caballero"][campo])

# [escena del plataformero, SpriteFrames del combate] del proyectil de un kit.
static func proyectil(kit_o_nombre) -> Array:
	var k: Dictionary = kit_o_nombre if kit_o_nombre is Dictionary else kit(kit_o_nombre)
	var rutas: Array = PROYECTILES.get(k.get("proyectil", "flecha"), PROYECTILES["flecha"])
	return [load(rutas[0]), load(rutas[1])]

static func icono(habilidad: Dictionary) -> Texture2D:
	var ruta: String = ICONOS + habilidad.get("icono", "HabilidadBasico.png")
	if ResourceLoader.exists(ruta):
		return load(ruta)
	return load(ICONOS + "HabilidadBasico.png")
