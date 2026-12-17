extends RefCounted

# Catálogo de consumibles (pociones y pergaminos).
# Las cantidades que tiene el jugador viven en EstadoJuego.inventario (no se
# pierden al morir ni al cambiar de cuerpo: son "del espíritu", como dice el GDD).
#
# En combate (lo programa Tomás): ranuras fijas, en este orden.
#   Pociones   -> POCIONES[0..2]   (Shift + 1/2/3 o las teclas que elija)
#   Pergaminos -> PERGAMINOS[0..2]
# Cada objeto se puede usar hasta 3 veces por combate (USOS_POR_COMBATE).
# Para usarlo: EstadoJuego.usar_objeto(id) gasta uno y devuelve su "efecto":
#   "cura": int                 vida que recupera
#   "limpia_estados": true      quita veneno, sangrado y quemadura
#   "danio": int                daño al enemigo
#   "estado": String, "turnos": int   efecto de estado que aplica al enemigo
#   "reduccion_danio": float, "turnos": int   el jugador recibe menos daño

const USOS_POR_COMBATE := 3
# Enfriamiento en combate (segundos), compartido por tipo: después de usar una
# poción, todas las pociones esperan; lo mismo con los pergaminos.
const ENFRIAMIENTO := {"pocion": 10.0, "pergamino": 14.0}
const MAXIMO_POR_OBJETO := 9

const POCIONES := ["pocion_vida", "pocion_vida_mayor", "antidoto"]
const PERGAMINOS := ["pergamino_fuego", "pergamino_trueno", "pergamino_proteccion"]

const DATOS := {
	"pocion_vida": {
		"nombre": "Poción de vida", "tipo": "pocion", "precio": 25,
		"desc": "Recupera 30 de vida. Se puede beber fuera de combate.",
		"efecto": {"cura": 30}, "color": Color("d0383a"),
	},
	"pocion_vida_mayor": {
		"nombre": "Poción de vida mayor", "tipo": "pocion", "precio": 45,
		"desc": "Recupera 60 de vida. Se puede beber fuera de combate.",
		"efecto": {"cura": 60}, "color": Color("8e1f6c"),
	},
	"antidoto": {
		"nombre": "Antídoto", "tipo": "pocion", "precio": 30,
		"desc": "Cura el veneno, el sangrado y la quemadura. Solo en combate.",
		"efecto": {"limpia_estados": true}, "color": Color("4fa83a"),
	},
	"pergamino_fuego": {
		"nombre": "Pergamino de fuego", "tipo": "pergamino", "precio": 50,
		"desc": "20 de daño y deja al enemigo en llamas 3 turnos (no puede curarse).",
		"efecto": {"danio": 20, "estado": "quemadura", "turnos": 3}, "color": Color("e8702a"),
	},
	"pergamino_trueno": {
		"nombre": "Pergamino de trueno", "tipo": "pergamino", "precio": 60,
		"desc": "15 de daño y aturde al enemigo: pierde su próximo turno.",
		"efecto": {"danio": 15, "estado": "aturdido", "turnos": 1}, "color": Color("e8d23a"),
	},
	"pergamino_proteccion": {
		"nombre": "Pergamino de protección", "tipo": "pergamino", "precio": 40,
		"desc": "El próximo golpe que recibas hace la mitad de daño.",
		"efecto": {"reduccion_danio": 0.5, "turnos": 1}, "color": Color("7fb4e0"),
	},
}

static func todos() -> Array:
	return POCIONES + PERGAMINOS

static func dato(id: String) -> Dictionary:
	return DATOS.get(id, {})

# Ícono del objeto: usa Sprites/Objetos/<id>.png si existe; si no, dibuja uno
# provisorio (frasco o pergamino del color del objeto).
static var _iconos := {}

static func icono(id: String) -> Texture2D:
	if _iconos.has(id):
		return _iconos[id]
	var ruta := "res://Sprites/Objetos/%s.png" % id
	var tex: Texture2D
	if ResourceLoader.exists(ruta):
		tex = load(ruta)
	else:
		tex = _icono_provisorio(dato(id))
	_iconos[id] = tex
	return tex

static func _icono_provisorio(d: Dictionary) -> Texture2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var c: Color = d.get("color", Color.WHITE)
	var borde := Color("1b0e08")
	var dibujo: Array
	if d.get("tipo", "") == "pocion":
		dibujo = [
			"......OOOO......",
			"......OCCO......",
			".......OO.......",
			"......OGGO......",
			".....OGGGGO.....",
			"....OGLLLLGO....",
			"...OLLLLLLLLO...",
			"...OLWLLLLLLO...",
			"...OLWLLLLLLO...",
			"...OLLLLLLLLO...",
			"...OLLLLLLLDO...",
			"....OLLLLLDO....",
			".....OOOOOO.....",
		]
	else:
		dibujo = [
			"..OOOOOOOOOOO...",
			".OPPPPPPPPPPPO..",
			".OPOOOOOOOOOPO..",
			"..OPPPPPPPPPO...",
			"..OPLLLLLLLPO...",
			"..OPPPPPPPPPO...",
			"..OPLLLLLLPPO...",
			"..OPPPPPPPPPO...",
			"..OPLLLLLLLPO...",
			"..OPPPPPPPPPO...",
			".OPOOOOOOOOOPO..",
			".OPPPPPPPPPPPO..",
			"..OOOOOOOOOOO...",
		]
	var colores := {
		"O": borde, "C": Color("8a5a2b"), "G": Color("c9d6e0"), "W": Color(1, 1, 1, 0.85),
		"L": c, "D": c.darkened(0.4), "P": Color("ebd9b0"),
	}
	for y in dibujo.size():
		var fila: String = dibujo[y]
		for x in fila.length():
			if colores.has(fila[x]):
				img.set_pixel(x, y + 2, colores[fila[x]])
	return ImageTexture.create_from_image(img)
