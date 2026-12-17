class_name EventosCombate

# Eventos que pueden aparecer en mitad del combate (ver DISENO_COMBATE.md).
# Al empezar un turno del jugador puede salir uno. EL COMBATE NO SE PAUSA: arriba
# aparece el rombo de opciones (estilo rol) y abajo la descripción, y hay unos
# segundos para elegir con las flechas (o WASD, o clic) mientras seguís peleando.
# Si no se elige nada, se aplica "por_defecto" ("" = no pasa nada).
#
# Dónde va cada opción en el rombo:
#   1 opción  → "abajo"
#   2 opciones → "izquierda" y "derecha"
#   3 opciones → "izquierda", "derecha" y "abajo"
#   Ofensivas a la DERECHA, defensivas a la IZQUIERDA, especiales ABAJO / ARRIBA.
# Textos cortos y en MAYÚSCULAS: hay que leerlos peleando.
#
# Agregar un evento = agregar una entrada acá; combate.gd no se toca.
#
# "texto": %s se reemplaza por el nombre del enemigo (en mayúsculas).
# "peso": cuanto más alto, más seguido sale (entre los que cumplen requisitos).
# "desc" de cada opción: sólo para el equipo / tooltip, no se muestra en pantalla.
#
# "requisitos" (todos deben cumplirse):
#   "enemigo": [kits]            sólo contra estos enemigos
#   "enemigo_no": [kits]         nunca contra estos
#   "cuerpo": [kits]             sólo si el jugador tiene uno de estos cuerpos
#   "mismo_cuerpo": true         el jugador posee un cuerpo del mismo tipo que el enemigo
#   "vida_jugador_menor": 0.3    fracción de la vida máxima
#   "vida_enemigo_menor": 0.5
#   "turno_minimo": 4
#   "vencidos_min": 3            enemigos derrotados en la partida
#   "una_vez": true              una sola vez en toda la partida
# Fuera de "requisitos": "una_vez_por_combate": true.
#
# "efectos" (lista; cada efecto es un Array, el primer valor es el tipo). Son
# instantáneos (no esperan animaciones), así no frenan el ritmo:
#   ["golpe", mult, critico]                 golpe gratis del jugador al enemigo
#   ["golpe_enemigo", mult]                  golpe gratis del enemigo al jugador
#   ["curar_pct", fraccion]                  el jugador se cura (fracción de su vida máxima)
#   ["curar_enemigo", cantidad]
#   ["estado", "jugador"|"enemigo", nombre, turnos]   aturdido, expuesto, furia, anclado
#   ["guardia"]                              el jugador se cubre (40% del daño) hasta el próximo turno rival
#   ["defensa_perfecta"]                     el próximo golpe enemigo hace 0
#   ["reiniciar_enfriamientos"]
#   ["inspiracion_segura"]                   la Inspiración sale seguro en tu próximo turno
#   ["perder_ventana"]                       perdés tu ventana (la actual, o la próxima si no es tu turno)
#   ["esquirlas", cantidad]
#   ["quitar_guardia_enemigo"]               el enemigo no puede volver a cubrirse en este combate
#   ["debilitar_enemigo", factor]            el enemigo pega factor (0.8 = 20% menos) el resto del combate
#   ["flag", nombre, delta]                  variable de historia (nobleza → finales del GDD)
#   ["perdonar"]                             termina el combate: ganás pero sin poseer
#   ["azar", probabilidad, [efectos si], [efectos no]]

const EVENTOS := {
	# ---------------------------------------------------------- generales
	"resbalon": {
		"texto": "¡%s RESBALÓ!",
		"peso": 10,
		"requisitos": {"enemigo_no": ["arana"]},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "CURARTE", "desc": "+5% de vida y te cubrís",
				"efectos": [["curar_pct", 0.05], ["guardia"]]},
			"derecha": {"texto": "ATACAR", "desc": "Golpe crítico y lo aturdís",
				"efectos": [["golpe", 1.0, true], ["estado", "enemigo", "aturdido", 1]]},
			"abajo": {"texto": "ROBARLE", "desc": "+3 esquirlas",
				"efectos": [["esquirlas", 3]]},
		},
	},
	"hueco": {
		"texto": "¡UN HUECO EN SU GUARDIA!",
		"peso": 8,
		"requisitos": {},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "PREPARARTE", "desc": "Tus habilidades se recargan",
				"efectos": [["reiniciar_enfriamientos"]]},
			"derecha": {"texto": "ATACAR", "desc": "Golpe crítico",
				"efectos": [["golpe", 1.0, true]]},
		},
	},
	"pulso": {
		"texto": "TE TIEMBLA EL PULSO",
		"peso": 12,
		"requisitos": {"vida_jugador_menor": 0.3},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "RESPIRAR", "desc": "+15% de vida, pero perdés tu ventana",
				"efectos": [["curar_pct", 0.15], ["perder_ventana"]]},
			"derecha": {"texto": "APRETAR LOS DIENTES", "desc": "Furia: +25% de daño por 2 turnos",
				"efectos": [["estado", "jugador", "furia", 2]]},
		},
	},
	"suelo": {
		"texto": "¡EL SUELO CRUJE!",
		"peso": 7,
		"requisitos": {},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "RETROCEDER", "desc": "Te cubrís",
				"efectos": [["guardia"]]},
			"derecha": {"texto": "EMPUJARLO", "desc": "Golpe débil y queda expuesto",
				"efectos": [["golpe", 0.6, false], ["estado", "enemigo", "expuesto", 1]]},
		},
	},
	"polvo": {
		"texto": "¡POLVO EN LOS OJOS!",
		"peso": 7,
		"requisitos": {},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "CUBRIRTE", "desc": "Te cubrís",
				"efectos": [["guardia"]]},
			"derecha": {"texto": "ATACAR A CIEGAS", "desc": "50%: crítico fuerte. 50%: quedás expuesto",
				"efectos": [["azar", 0.5, [["golpe", 1.5, true]], [["estado", "jugador", "expuesto", 1]]]]},
		},
	},
	"grito": {
		"texto": "ES EL MOMENTO",
		"peso": 6,
		"requisitos": {"turno_minimo": 4},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "CONCENTRARTE", "desc": "Inspiración segura el próximo turno",
				"efectos": [["inspiracion_segura"]]},
			"derecha": {"texto": "GRITO DE GUERRA", "desc": "El enemigo queda aturdido",
				"efectos": [["estado", "enemigo", "aturdido", 1]]},
		},
	},
	"esquirlas": {
		"texto": "BRILLAN ESQUIRLAS EN EL PISO",
		"peso": 5,
		"requisitos": {},
		"por_defecto": "",
		"opciones": {
			"abajo": {"texto": "JUNTARLAS", "desc": "+5 esquirlas, pero te pega gratis",
				"efectos": [["esquirlas", 5], ["golpe_enemigo", 1.0]]},
		},
	},
	"duda": {
		"texto": "%s DUDA...",
		"peso": 14,
		"requisitos": {"vida_enemigo_menor": 0.25},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "PERDONARLO", "desc": "Ganás sin poseerlo (+1 nobleza)",
				"efectos": [["flag", "nobleza", 1], ["perdonar"]]},
			"derecha": {"texto": "REMATAR", "desc": "Golpe crítico",
				"efectos": [["golpe", 1.0, true]]},
		},
	},
	# ---------------------------------------------------------- especiales
	"tripas": {
		"texto": "¡%s TROPIEZA CON SUS TRIPAS!",
		"peso": 12,
		"requisitos": {"enemigo": ["zombi"]},
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "ALEJARTE", "desc": "Te cubrís",
				"efectos": [["guardia"]]},
			"derecha": {"texto": "PISARLO", "desc": "Aturdido 2 turnos",
				"efectos": [["estado", "enemigo", "aturdido", 2]]},
		},
	},
	"huesos": {
		"texto": "¡SUS HUESOS SE DESARMAN!",
		"peso": 15,
		"requisitos": {"enemigo": ["esqueleto"], "vida_enemigo_menor": 0.5},
		"una_vez_por_combate": true,
		"por_defecto": "izquierda",
		"opciones": {
			"izquierda": {"texto": "ESPERAR", "desc": "Se rearma y recupera 20 de vida",
				"efectos": [["curar_enemigo", 20]]},
			"derecha": {"texto": "PATEAR EL CRÁNEO", "desc": "Golpe crítico doble",
				"efectos": [["golpe", 2.0, true]]},
		},
	},
	"escudo_trabado": {
		"texto": "¡SE LE TRABA EL ESCUDO!",
		"peso": 12,
		"requisitos": {"enemigo": ["guerrero"]},
		"una_vez_por_combate": true,
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "RODEARLO", "desc": "Queda expuesto 1 turno",
				"efectos": [["estado", "enemigo", "expuesto", 1]]},
			"derecha": {"texto": "ROMPER EL ESCUDO", "desc": "No puede volver a cubrirse",
				"efectos": [["quitar_guardia_enemigo"]]},
		},
	},
	"telarana": {
		"texto": "¡LA TELARAÑA TE ENREDA!",
		"peso": 12,
		"requisitos": {"enemigo": ["arana"]},
		"por_defecto": "derecha",
		"opciones": {
			"izquierda": {"texto": "CORTARLA", "desc": "Perdés tu ventana",
				"efectos": [["perder_ventana"]]},
			"derecha": {"texto": "FORCEJEAR", "desc": "50%: te soltás. 50%: anclado 2 turnos (sin Inspiración)",
				"efectos": [["azar", 0.5, [], [["estado", "jugador", "anclado", 2]]]]},
		},
	},
	"reconoce": {
		"texto": "%s TE CREE UNO DE LOS SUYOS",
		"peso": 15,
		"requisitos": {"mismo_cuerpo": true},
		"una_vez_por_combate": true,
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "ENGAÑARLO", "desc": "Expuesto 2 turnos",
				"efectos": [["estado", "enemigo", "expuesto", 2]]},
			"derecha": {"texto": "TRAICIONARLO", "desc": "Golpe crítico (-1 nobleza)",
				"efectos": [["golpe", 1.0, true], ["flag", "nobleza", -1]]},
		},
	},
	"fama": {
		"texto": "TU FAMA TE PRECEDE",
		"peso": 8,
		"requisitos": {"vencidos_min": 3},
		"una_vez_por_combate": true,
		"por_defecto": "",
		"opciones": {
			"izquierda": {"texto": "INTIMIDARLO", "desc": "Pega 20% menos el resto del combate",
				"efectos": [["debilitar_enemigo", 0.8]]},
			"derecha": {"texto": "DESAFIARLO", "desc": "Furia para los dos (2 turnos)",
				"efectos": [["estado", "jugador", "furia", 2], ["estado", "enemigo", "furia", 2]]},
		},
	},
}

# contexto: {"enemigo", "cuerpo", "vida_jugador", "vida_enemigo" (fracciones),
#            "turno", "vencidos", "usados_en_combate": Array, "vistos": Array (en la partida)}
static func elegibles(contexto: Dictionary) -> Array:
	var lista: Array = []
	for id in EVENTOS:
		if _cumple(id, EVENTOS[id], contexto):
			lista.append(id)
	return lista

static func elegir(contexto: Dictionary) -> String:
	var lista := elegibles(contexto)
	var total := 0.0
	for id in lista:
		total += EVENTOS[id].get("peso", 5)
	if total <= 0.0:
		return ""
	var tirada := randf() * total
	for id in lista:
		tirada -= EVENTOS[id].get("peso", 5)
		if tirada <= 0.0:
			return id
	return lista[-1]

static func _cumple(id: String, e: Dictionary, c: Dictionary) -> bool:
	var r: Dictionary = e.get("requisitos", {})
	if e.get("una_vez_por_combate", false) and c["usados_en_combate"].has(id):
		return false
	if r.get("una_vez", false) and c.get("vistos", []).has(id):
		return false
	if r.has("enemigo") and not r["enemigo"].has(c["enemigo"]):
		return false
	if r.has("enemigo_no") and r["enemigo_no"].has(c["enemigo"]):
		return false
	if r.has("cuerpo") and not r["cuerpo"].has(c["cuerpo"]):
		return false
	if r.get("mismo_cuerpo", false) and c["cuerpo"] != c["enemigo"]:
		return false
	if r.has("vida_jugador_menor") and c["vida_jugador"] >= r["vida_jugador_menor"]:
		return false
	if r.has("vida_enemigo_menor") and c["vida_enemigo"] >= r["vida_enemigo_menor"]:
		return false
	if c["turno"] < r.get("turno_minimo", 0):
		return false
	if c["vencidos"] < r.get("vencidos_min", 0):
		return false
	return true
