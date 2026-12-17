"""Arma las hojas de sprites de los enemigos a partir de tiras generadas con IA
(una tira horizontal por animación, fondo magenta plano) y escribe sus
SpriteFrames (.tres) para Godot.

Pasos:
  1. Fondo magenta -> transparencia con "unmixing" (sin borde rosa).
  2. Separa los frames de cada tira por los huecos entre columnas.
  3. Normaliza el tamaño: cada tira tiene su propia escala (la IA no respeta
     el tamaño entre tiras), así que se usa una altura de referencia por tira.
  4. Reduce con promedio (BOX) al tamaño final, alfa binario, paleta común.
  5. Ubica cada frame con los PIES en el centro-abajo de la celda, así
     flip_h no hace saltar al sprite.

Las animaciones que todavía no tienen tira usan una provisoria (ver ENEMIGOS).
Cuando tengas la tira, agregala a "tiras" y sacala de "provisorias".

Uso (desde la raíz del proyecto):
  python Herramientas/armar_enemigos.py            (todos, incluidos los proyectiles)
  python Herramientas/armar_enemigos.py arquero    (uno solo)
  python Herramientas/armar_enemigos.py flecha     (un proyectil)
"""
from pathlib import Path
import numpy as np
from PIL import Image

RAIZ = Path(__file__).resolve().parent.parent
FUENTES = RAIZ / "Herramientas" / "fuentes"

# -------------------------------------------------------------- enemigos
# Por cada enemigo:
#   tiras:       nombre de animación -> (archivo, fps, loop, altura de referencia[, opciones])
#                opciones: {"espejar": True} si la tira mira a la DERECHA (se da vuelta cada
#                frame), {"frames": [índices]} para elegir qué frames usar y en qué orden,
#                {"cantidad": N} si los frames se tocan entre sí (se cortan en N),
#                {"anclaje": "cuerpo"} para alinear por el torso en vez de por los pies.
#                Las tiras pueden venir en varias filas: se leen en orden de lectura.
#                "altura de referencia" = qué frames representan al personaje parado
#                normal, para igualar la escala entre tiras ("mediana" o índices).
#   provisorias: animaciones sin tira propia todavía:
#                "copia:<animación>[:índices]" reusa frames,
#                "caida:<animación>" lo tira de espaldas rotando su primer frame.
#   salidas:     (png, tres, alto del personaje parado en px, uid, colores de paleta[, "chico"])
#                "chico" aplica LIMPIEZA_CHICO (para sprites muy chicos).
# Todas usan los mismos nombres de animación que el héroe (así funciona la posesión).
# Las hojas de combate se dibujan al tamaño final (63 px, 1,5 veces el héroe del
# mundo) y el juego las muestra a escala 1 (combate.gd, ESCALA_SPRITES): menos
# pixeladas que el caballero. Si se cambia, ajustar ESCALA_SPRITES para que
# ALTO_COMBATE * ESCALA_SPRITES siga dando 63.
ALTO_COMBATE = 63

ENEMIGOS = {
    "duende": {
        "tiras": {
            "Idle":    ("pantano/duende guerrero/tira_idle.png",    6, True,  "mediana"),
            "Correr":  ("pantano/duende guerrero/tira_correr.png", 10, True,  "mediana"),
            "Ataque":  ("pantano/duende guerrero/tira_ataque.png",  8, False, [0, 4]),
            "Muerte":  ("pantano/duende guerrero/tira_muerte.png",  8, False, [0, 1, 2]),
            "Bloqueo": ("pantano/duende guerrero/tira_bloqueo.png", 10, False, "mediana"),
        },
        "provisorias": {
            "Escudo":        ("copia:Idle",           6, True),
            "Escudo Correr": ("copia:Correr",         10, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Correr:0,2,4,6", 6, False),
            "Ataque Correr": ("copia:Ataque",         10, False),
        },
        "salidas": [
            ("Sprites/Enemigos/Duende/Duende_mundo.png",   "Escenas/Combate/Duende/enemigo_sprite_frames.tres", 23, "uid://bodclpoot12vw", 32),
            ("Sprites/Enemigos/Duende/Duende_combate.png", "Escenas/Combate/Duende/duende_combate_frames.tres", ALTO_COMBATE, None, 40),
        ],
    },
    "arquero": {
        "tiras": {
            "Idle":    ("pantano/duende arquero/arquero_idle.png",     6, True,  "mediana"),
            "Correr":  ("pantano/duende arquero/arquero_correr.png",  10, True,  "mediana"),
            "Ataque":  ("pantano/duende arquero/arquero_disparo.png",  8, False, [0, 1, 5]),   # los del medio tienen el arco levantado
            "Muerte":  ("pantano/duende arquero/arquero_muerte.png",   8, False, [0, 1]),
            "Bloqueo": ("pantano/duende arquero/arquero_herido.png",   8, False, [0, 2, 3]),   # el arquero no tiene escudo: reacción al golpe
        },
        "provisorias": {
            "Escudo":        ("copia:Idle",           6, True),
            "Escudo Correr": ("copia:Correr",         10, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Correr:0,2,4,6", 6, False),
            "Ataque Correr": ("copia:Ataque",         10, False),
        },
        "salidas": [
            # Misma estatura que el héroe y el guerrero (23 px mundo / 66 px combate).
            # A 23 px el arquero (flaco, sin escudo) se volvía una mancha: se limpia
            # (ver LIMPIEZA_CHICO). Al guerrero no le hace falta.
            ("Sprites/Enemigos/Arquero/Arquero_mundo.png",   "Escenas/Combate/Arquero/arquero_sprite_frames.tres", 23, None, 20, "chico"),
            ("Sprites/Enemigos/Arquero/Arquero_combate.png", "Escenas/Combate/Arquero/arquero_combate_frames.tres", ALTO_COMBATE, None, 40),
        ],
    },
    # ---------------------------------------------------------- catacumbas
    # Todas las tiras miran a la izquierda. Misma estatura que el héroe (23 px en el
    # mundo, 42 px en combate mostrados x1,5) y menos colores que el dibujo original,
    # así el píxel y el nivel de detalle se parecen a los del caballero.
    # "Ataque Fuerte", "Herido" y "Levantarse" son animaciones extra: el combate usa
    # las dos primeras si existen (ver kits_combate.gd), "Levantarse" queda para después.
    "zombi": {
        "tiras": {
            "Idle":          ("catacumbas/zombie/Zombie_idle.jpeg",          6, True,  "mediana", {"anclaje": "cuerpo"}),
            "Correr":        ("catacumbas/zombie/Zombie_run.jpeg",           8, True,  "mediana"),
            "Ataque":        ("catacumbas/zombie/Zombie_atack.jpeg",         9, False, [0, 5]),
            "Ataque Fuerte": ("catacumbas/zombie/Zombie_second_attack.jpeg", 9, False, [0, 5]),   # mordisco
            "Herido":        ("catacumbas/zombie/Zombie_hit.jpeg",           9, False, [0, 3]),
            "Muerte":        ("catacumbas/zombie/Zombie_death.jpeg",         8, False, [0]),
            "Levantarse":    ("catacumbas/zombie/Zombie_floor.jpeg",         7, False, [5]),
        },
        "provisorias": {
            "Bloqueo":       ("copia:Herido",         9, False),      # no tiene escudo: reacción al golpe
            "Escudo":        ("copia:Idle",           6, True),
            "Escudo Correr": ("copia:Correr",         8, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Correr:0,2,4,6", 6, False),
            "Ataque Correr": ("copia:Ataque",         10, False),
        },
        "salidas": [
            ("Sprites/Enemigos/Zombi/Zombi_mundo.png",   "Escenas/Combate/Zombi/zombi_sprite_frames.tres", 23, None, 16, "chico"),
            ("Sprites/Enemigos/Zombi/Zombi_combate.png", "Escenas/Combate/Zombi/zombi_combate_frames.tres", ALTO_COMBATE, None, 32, "simple"),
        ],
    },
    "esqueleto": {
        "tiras": {
            "Idle":       ("catacumbas/esqueleto/Esqueleto_idle.jpeg",    6, True,  "mediana", {"anclaje": "cuerpo"}),
            "Correr":     ("catacumbas/esqueleto/Esqueleto_run.jpeg",    10, True,  "mediana"),
            "Ataque":     ("catacumbas/esqueleto/Esqueleto_attack.jpeg", 10, False, [0, 5]),
            "Bloqueo":    ("catacumbas/esqueleto/Esqueleto_hit_two.jpeg", 9, False, [0]),       # cruza las espadas
            "Herido":     ("catacumbas/esqueleto/Esqueleto_hit.jpeg",     9, False, [0, 3]),
            # En la muerte las espadas de dos frames se tocan: se separa por manchas.
            "Muerte":     ("catacumbas/esqueleto/Esqueleto_death.jpeg",   8, False, [0, 1], {"cantidad": 8}),
            "Levantarse": ("catacumbas/esqueleto/Esqueleto_floor.jpeg",   7, False, [5]),
        },
        "provisorias": {
            "Escudo":        ("copia:Bloqueo:3",      6, True),       # guardia = espadas cruzadas
            "Escudo Correr": ("copia:Correr",         10, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Correr:0,2,4,6", 6, False),
            "Ataque Correr": ("copia:Ataque",         12, False),
        },
        "salidas": [
            ("Sprites/Enemigos/Esqueleto/Esqueleto_mundo.png",   "Escenas/Combate/Esqueleto/esqueleto_sprite_frames.tres", 23, None, 16, "chico"),
            ("Sprites/Enemigos/Esqueleto/Esqueleto_combate.png", "Escenas/Combate/Esqueleto/esqueleto_combate_frames.tres", ALTO_COMBATE, None, 32, "simple"),
        ],
    },
    "guerrero": {
        "tiras": {
            "Idle":          ("catacumbas/guerrero/Guerrero_idle.jpeg",     6, True,  "mediana", {"anclaje": "cuerpo"}),
            "Correr":        ("catacumbas/guerrero/Guerrero_run.jpeg",      9, True,  "mediana"),
            # La espada estirada toca el frame de al lado: se separa por manchas.
            "Ataque":        ("catacumbas/guerrero/Guerrero_attack.jpeg",   9, False, [0, 5], {"cantidad": 6}),   # estocada
            "Ataque Fuerte": ("catacumbas/guerrero/Guerrero_hit_two.jpeg",  9, False, [0, 5]),                    # escudazo
            "Bloqueo":       ("catacumbas/guerrero/Guerrero_hit.jpeg",      9, False, [0]),                       # se cubre
            "Herido":        ("catacumbas/guerrero/Guerrero_hit_tree.jpeg", 9, False, [0, 3]),
            "Muerte":        ("catacumbas/guerrero/Guerrero_death.jpeg",    8, False, [0]),
        },
        "provisorias": {
            "Escudo":        ("copia:Bloqueo:3",      6, True),
            "Escudo Correr": ("copia:Correr",         9, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Correr:0,2,4,6", 6, False),
            "Ataque Correr": ("copia:Ataque",         10, False),
        },
        "salidas": [
            ("Sprites/Enemigos/Guerrero/Guerrero_mundo.png",   "Escenas/Combate/Guerrero/guerrero_sprite_frames.tres", 23, None, 16, "chico"),
            ("Sprites/Enemigos/Guerrero/Guerrero_combate.png", "Escenas/Combate/Guerrero/guerrero_combate_frames.tres", ALTO_COMBATE, None, 32, "simple"),
        ],
    },
    "arana": {
        "tiras": {
            "Idle":    ("catacumbas/araña/Araña_idle.jpeg",   6, True,  "mediana", {"anclaje": "cuerpo"}),
            "Correr":  ("catacumbas/araña/Araña_run.jpeg",   12, True,  "mediana"),
            "Ataque":  ("catacumbas/araña/Araña_attack.jpeg", 9, False, [0, 5]),     # se lanza: escupe la telaraña
            "Herido":  ("catacumbas/araña/Araña_hit.jpeg",    9, False, [0, 3]),
            "Muerte":  ("catacumbas/araña/Araña_death.jpeg",  8, False, [0]),
            # Araña_down (bajar del techo) queda afuera: el hilo es muy alto y agrandaría toda la hoja.
        },
        "provisorias": {
            "Bloqueo":       ("copia:Herido",         9, False),
            "Escudo":        ("copia:Idle",           6, True),
            "Escudo Correr": ("copia:Correr",         12, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Correr:0,2,4,6", 6, False),
            "Ataque Correr": ("copia:Ataque",         10, False),
        },
        "salidas": [
            # Más baja que el héroe (2/3) pero más ancha: una araña gigante.
            ("Sprites/Enemigos/Arana/Arana_mundo.png",   "Escenas/Combate/Arana/arana_sprite_frames.tres", 15, None, 16, "chico"),
            ("Sprites/Enemigos/Arana/Arana_combate.png", "Escenas/Combate/Arana/arana_combate_frames.tres", 42, None, 32, "simple"),
        ],
    },
    # ---------------------------------------------------------- jefes
    # Malakor, el Lord Esqueleto (jefe de la Necrópolis). Más alto que el resto
    # (84 px en combate, 30 en el mundo). Animaciones propias del jefe que usa
    # jefe_malakor.gd: "Idle 2" / "Ataque 2" (fase 2), "Transformacion" (al 60%),
    # "Hechizo" (evento de control), "Cargar" (aviso del Golpe de escudo).
    "malakor": {
        "tiras": {
            "Idle":           ("catacumbas/malakor/Malakor_idle.jpeg",          6, True,  "mediana", {"anclaje": "cuerpo"}),
            "Idle 2":         ("catacumbas/malakor/Malakor_idle_fase2.jpeg",    6, True,  "mediana", {"anclaje": "cuerpo"}),
            "Ataque":         ("catacumbas/malakor/Malakor_ataque.jpeg",       10, False, [0, 5], {"cantidad": 6}),     # tajo horizontal (el tajo toca los frames vecinos)
            "Ataque 2":       ("catacumbas/malakor/Malakor_ataque_fase2.jpeg", 10, False, [0, 7]),     # golpe de arriba (fase 2 y Golpe de escudo)
            "Herido":         ("catacumbas/malakor/Malakor_herido.jpeg",        9, False, [0, 3]),
            "Bloqueo":        ("catacumbas/malakor/Malakor_escudo.jpeg",        8, False, [0]),        # escudo contra básicos
            "Transformacion": ("catacumbas/malakor/Malakor_segunda_fase.jpeg",  7, False, [0, 1, 2], {"cantidad": 8}),
            "Hechizo":        ("catacumbas/malakor/Malakor_hechizo.jpeg",       8, False, [0, 5]),     # sin proyectil: evento de control
            "Cargar":         ("catacumbas/malakor/Malakor_curacion.jpeg",      8, False, [0]),        # era "curación": ahora carga el golpe
            "Muerte":         ("catacumbas/malakor/Malakor_muerte.jpeg",        8, False, [0]),
        },
        "provisorias": {
            "Ataque Fuerte": ("copia:Ataque 2",       10, False),
            "Escudo":        ("copia:Bloqueo:0",      6, True),
            "Correr":        ("copia:Idle",           8, True),
            "Escudo Correr": ("copia:Idle",           8, True),
            "Descanso":      ("copia:Idle",           4, True),
            "Salto":         ("copia:Idle:0",         6, False),
            "Ataque Correr": ("copia:Ataque",         10, False),
        },
        "salidas": [
            # Sin hoja de mundo: en la sala usa la de combate achicada (malakor.gd, escala_en_sala).
            ("Sprites/Enemigos/Malakor/Malakor_combate.png", "Escenas/Combate/Malakor/malakor_combate_frames.tres", 84, None, 40, "simple"),
        ],
    },
}

# Limpieza para sprites muy chicos: suavizado leve del original (menos ruido),
# se quitan los restos rosados del fondo magenta, algo más de contraste y un
# contorno oscuro de 1 px para que la silueta se lea sobre el fondo oscuro.
LIMPIEZA_CHICO = {"suavizado": 3, "sin_rosa": True, "contraste": 1.18, "contorno": (20, 15, 13)}
# Sólo quitar los restos rosados del magenta (tiras en JPG, que ensucian los bordes).
LIMPIEZA_SIN_ROSA = {"sin_rosa": True}
# Simplificar dibujos con demasiado detalle para el estilo del juego.
LIMPIEZA_SIMPLE = {"suavizado": 3, "sin_rosa": True}

# ------------------------------------------------------------- proyectiles
# Sin pies: cada frame se centra en su celda y se escala por el LARGO.
# nombre: (tira, fps, [(png, tres, largo en px)])
PROYECTILES = {
    "flecha": ("pantano/duende arquero/arquero_flecha.png", 12, [
        ("Sprites/Enemigos/Arquero/Flecha_mundo.png",   "Escenas/Combate/Arquero/flecha_mundo_frames.tres", 14),
        ("Sprites/Enemigos/Arquero/Flecha_combate.png", "Escenas/Combate/Arquero/flecha_combate_frames.tres", 37),
    ]),
    "telarana": ("catacumbas/araña/Telaraña.jpeg", 10, [
        ("Sprites/Enemigos/Arana/Telarana_mundo.png",   "Escenas/Combate/Arana/telarana_mundo_frames.tres", 9),
        ("Sprites/Enemigos/Arana/Telarana_combate.png", "Escenas/Combate/Arana/telarana_combate_frames.tres", 24),
    ]),
    # Malakor: calavera del hechizo (castigo del evento de control) y la erupción
    # del suelo bajo el jugador cuando pega el Golpe de escudo ("abajo" = apoyada en el piso).
    "calavera": ("catacumbas/malakor/Malakor_calavera.jpeg", 12, [
        ("Sprites/Enemigos/Malakor/Calavera_combate.png", "Escenas/Combate/Malakor/calavera_combate_frames.tres", 26),
    ]),
    "erupcion": ("catacumbas/malakor/Malakor_efecto_ataque.jpeg", 12, [
        ("Sprites/Enemigos/Malakor/Erupcion_combate.png", "Escenas/Combate/Malakor/erupcion_combate_frames.tres", 70),
    ], {"alinear": "abajo", "largo": "max", "cantidad": 6}),
}

# ------------------------------------------------------------ fondo magenta
def quitar_magenta(P):
    """P: RGB float. Devuelve RGBA float NO premultiplicado, alfa 0..1."""
    borde = np.concatenate([P[0], P[-1], P[:, 0], P[:, -1]])
    K = np.median(borde, axis=0)
    magenta = np.minimum(P[..., 0], P[..., 2]) - P[..., 1]
    m_fondo = min(K[0], K[2]) - K[1]
    a = np.clip((m_fondo - magenta) / (m_fondo - 40.0), 0, 1)
    rgb = (P - (1 - a)[..., None] * K) / np.maximum(a, 1e-3)[..., None]
    return np.dstack([np.clip(rgb, 0, 255), a])

def separar_frames(R, min_ancho=3, cantidad=None):
    """Separa los frames de una tira. Si la tira viene en varias filas, las
    lee en orden de lectura (izquierda a derecha, de arriba hacia abajo).
    Si se sabe "cantidad" y los frames se tocan entre sí (no hay columnas
    vacías), se corta por las columnas con menos píxeles."""
    if cantidad:
        return _separar_por_cantidad(R, cantidad)
    fila = (R[..., 3] > 0.5).any(1)
    bandas, s = [], None
    for i, v in enumerate(list(fila) + [False]):
        if v and s is None: s = i
        if not v and s is not None:
            bandas.append([s, i]); s = None
    # Una banda muy baja (una chispa o un pedacito suelto) se une a la más cercana.
    alta = max(b - a for a, b in bandas)
    i = 0
    while i < len(bandas) and len(bandas) > 1:
        a, b = bandas[i]
        if b - a < alta * 0.25:
            j = i - 1 if i > 0 else i + 1
            bandas[j] = [min(bandas[j][0], a), max(bandas[j][1], b)]
            bandas.pop(i)
        else:
            i += 1
    out = []
    for a, b in bandas:
        out += _separar_fila(R[a:b], min_ancho)
    return out

def _separar_por_cantidad(R, n):
    """Para frames que se tocan o se superponen en columnas: cada personaje es una
    mancha conectada de píxeles. Las n manchas más grandes son los frames; los
    pedacitos sueltos (chispas, gotas) se pegan a la mancha más cercana."""
    from scipy import ndimage
    op = R[..., 3] > 0.5
    etiquetas, total = ndimage.label(op, structure=np.ones((3, 3)))
    areas = ndimage.sum(op, etiquetas, range(1, total + 1))
    orden = np.argsort(areas)[::-1]
    grandes = [int(i) + 1 for i in orden[:n]]
    cajas = ndimage.find_objects(etiquetas)
    centro = {e: ((cajas[e - 1][1].start + cajas[e - 1][1].stop) / 2, (cajas[e - 1][0].start + cajas[e - 1][0].stop) / 2) for e in range(1, total + 1)}
    dueno = {e: e for e in grandes}
    for e in range(1, total + 1):
        if e not in dueno:
            dueno[e] = min(grandes, key=lambda g: (centro[g][0] - centro[e][0]) ** 2 + (centro[g][1] - centro[e][1]) ** 2)
    out = []
    for g in sorted(grandes, key=lambda g: centro[g][0]):          # de izquierda a derecha
        mascara = np.isin(etiquetas, [e for e, d in dueno.items() if d == g])
        ys, xs = np.nonzero(mascara)
        m = 4
        sub = np.zeros((ys.max() - ys.min() + 1 + 2 * m, xs.max() - xs.min() + 1 + 2 * m, 4))
        trozo = R[ys.min():ys.max() + 1, xs.min():xs.max() + 1].copy()
        trozo[..., 3] *= mascara[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        sub[m:-m, m:-m] = trozo
        out.append(sub)
    return out

def _separar_fila(R, min_ancho=3):
    col = (R[..., 3] > 0.5).any(0)
    frames, s = [], None
    for i, v in enumerate(list(col) + [False]):
        if v and s is None: s = i
        if not v and s is not None:
            if i - s > min_ancho: frames.append((s, i))
            s = None
    # Pedacitos sueltos (líneas de movimiento, chispas) se pegan al frame más cercano.
    tipico = max(b - a for a, b in frames)       # el frame más ancho (puede haber muchos pedacitos)
    i = 0
    while i < len(frames) and len(frames) > 1:
        a, b = frames[i]
        if b - a < tipico * 0.4:
            izq = a - frames[i - 1][1] if i > 0 else 1 << 30
            der = frames[i + 1][0] - b if i + 1 < len(frames) else 1 << 30
            j = i - 1 if izq <= der else i + 1
            frames[j] = (min(frames[j][0], a), max(frames[j][1], b))
            frames.pop(i)
        else:
            i += 1
    out = []
    for x0, x1 in frames:
        filas = np.nonzero((R[:, x0:x1, 3] > 0.5).any(1))[0]
        y0, y1 = filas[0], filas[-1] + 1
        m = 4
        out.append(R[max(0, y0 - m):y1 + m, max(0, x0 - m):x1 + m].copy())
    return out

def alto(R):
    return int((R[..., 3] > 0.5).any(1).sum())

def ancla_pies(R):
    """x de los pies (mediana de las últimas filas opacas)."""
    a = R[..., 3] > 0.5
    filas = np.nonzero(a.any(1))[0]
    abajo = a[max(0, filas[-1] - int(len(filas) * 0.06)):filas[-1] + 1]
    return float(np.median(np.nonzero(abajo)[1]))

# ------------------------------------------------------- utilidades
def _a_imagen(R):
    premul = R[..., :3] * R[..., 3:4]
    return [Image.fromarray(np.ascontiguousarray(premul[..., i]).astype(np.float32), 'F') for i in range(3)] + \
           [Image.fromarray(np.ascontiguousarray(R[..., 3]).astype(np.float32), 'F')]

def _de_imagen(canales):
    arr = np.dstack([np.array(c) for c in canales])
    a = arr[..., 3]
    rgb = arr[..., :3] / np.maximum(a, 1e-3)[..., None]
    return np.dstack([np.clip(rgb, 0, 255), np.clip(a, 0, 1)])

def caida(base, ancla):
    """Provisoria de Muerte: el personaje cae de espaldas (hacia la derecha,
    porque mira a la izquierda) rotando alrededor del talón de atrás."""
    h, w = base.shape[:2]
    pad = max(h, w)
    lienzo = np.zeros((h + 2 * pad, w + 2 * pad, 4))
    lienzo[pad:pad + h, pad:pad + w] = base
    pivote = (pad + ancla + w * 0.15, pad + h - 1)
    frames = []
    for angulo, oscurecer in [(0, 0), (-20, 0), (-45, 0.05), (-75, 0.15), (-90, 0.25)]:
        R = _de_imagen([c.rotate(angulo, resample=Image.BICUBIC, center=pivote) for c in _a_imagen(lienzo)])
        R[..., :3] *= (1 - oscurecer)
        ys, xs = np.nonzero(R[..., 3] > 0.5)
        frames.append((R[ys.min():ys.max() + 1, xs.min():xs.max() + 1], pivote[0] - xs.min()))
    return frames

def _suavizar(R, tam):
    if tam <= 1:
        return R
    from PIL import ImageFilter
    rgb = Image.fromarray(np.clip(R[..., :3], 0, 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(tam))
    R = R.copy()
    R[..., :3] = np.array(rgb).astype(float)
    return R

def _limpiar(rgb, op, lim):
    f = rgb.astype(float)
    if lim.get("sin_rosa"):
        # Sólo el rosa fuerte del fondo: un color violeta oscuro (la araña) no se toca.
        rosa = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]
        op = op & ~((f[..., 0] > f[..., 1] * 1.35) & (f[..., 2] > f[..., 1] * 1.2) & (rosa > 45))
    if lim.get("contraste"):
        f = np.clip(((f / 255.0 - 0.45) * lim["contraste"] + 0.47) * 255.0, 0, 255)
    return f.astype(np.uint8), op

def _con_contorno(rgba, color):
    rgba = np.pad(rgba, ((1, 1), (1, 1), (0, 0)))
    op = rgba[..., 3] > 0
    p = np.pad(op, 1)
    borde = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~op
    rgba[borde, :3] = color
    rgba[borde, 3] = 255
    return rgba

# ------------------------------------------------------------- reducción
def reducir(R, escala):
    h, w = R.shape[:2]
    nw, nh = max(1, round(w * escala)), max(1, round(h * escala))
    canales = [c.resize((nw, nh), Image.BOX) for c in _a_imagen(R)]
    out = _de_imagen(canales)
    opaco = out[..., 3] >= 0.5
    p = np.pad(opaco, 1)
    vecinos = p[:-2, 1:-1].astype(int) + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]
    opaco &= vecinos > 0                                # sin píxeles sueltos
    return out[..., :3].astype(np.uint8), opaco

def armar(enemigo):
    cfg = ENEMIGOS[enemigo]
    print(f"== {enemigo}")
    # 1. frames limpios a resolución original, con su escala normalizada
    anims = {}       # nombre -> (lista de (R, ancla_x), fps, loop, factor de escala)
    for nombre, tira in cfg["tiras"].items():
        archivo, fps, loop, ref = tira[:4]
        opciones = tira[4] if len(tira) > 4 else {}
        P = np.array(Image.open(FUENTES / archivo).convert('RGB')).astype(float)
        frames = separar_frames(quitar_magenta(P), cantidad=opciones.get("cantidad"))
        if "frames" in opciones:
            frames = [frames[i] for i in opciones["frames"]]
        if opciones.get("espejar"):
            frames = [R[:, ::-1].copy() for R in frames]
        altos = [alto(R) for R in frames]
        h_ref = float(np.median(altos)) if ref == "mediana" else float(np.mean([altos[i] for i in ref]))
        anclas = [ancla_pies(R) for R in frames]
        if opciones.get("anclaje") == "cuerpo":
            # Alinear por el torso: el cuerpo queda quieto y las piernas se mueven en el lugar.
            cuerpos = [float(np.median(np.nonzero(R[..., 3] > 0.5)[1])) for R in frames]
            dif = float(np.mean([c - a for c, a in zip(cuerpos, anclas)]))
            anclas = [c - dif for c in cuerpos]
        anims[nombre] = (list(zip(frames, anclas)), fps, loop, 1.0 / h_ref)
        print(f"{nombre}: {len(frames)} frames, alto de referencia {h_ref:.0f}px")

    for nombre, (gen, fps, loop) in cfg["provisorias"].items():
        partes = gen.split(":")
        origen, _, _, f = anims[partes[1]]
        if partes[0] == "caida":
            sel = caida(*origen[0])
        else:
            sel = origen if len(partes) < 3 else [origen[int(i)] for i in partes[2].split(",")]
        anims[nombre] = (sel, fps, loop, f)

    orden = list(cfg["tiras"]) + list(cfg["provisorias"])
    for salida in cfg["salidas"]:
        png, tres, alto_final, uid, n_colores = salida[:5]
        modo = salida[5] if len(salida) > 5 else ""
        lim = {"chico": LIMPIEZA_CHICO, "sin_rosa": LIMPIEZA_SIN_ROSA, "simple": LIMPIEZA_SIMPLE}.get(modo, {})
        reducidos = {}
        for nombre in orden:
            frames, _, _, f = anims[nombre]
            escala = alto_final * f
            lista = []
            for R, ancla in frames:
                rgb, op = reducir(_suavizar(R, lim.get("suavizado", 1)), escala)
                if lim:
                    rgb, op = _limpiar(rgb, op, lim)
                lista.append(((rgb, op), ancla * escala))
            reducidos[nombre] = lista

        muestras = np.concatenate([rgb[op] for fr in reducidos.values() for (rgb, op), _ in fr])
        pal_img = Image.fromarray(muestras.reshape(1, -1, 3)).quantize(n_colores, method=Image.Quantize.MEDIANCUT)
        paleta = np.array(pal_img.getpalette()[:n_colores * 3]).reshape(-1, 3)

        sprites = {}
        for nombre, fr in reducidos.items():
            lista = []
            for (rgb, op), ancla in fr:
                d = ((rgb[..., None, :].astype(int) - paleta[None, None]) ** 2).sum(-1)
                # los efectos claros (tajo, brillo de ojos) conservan su color original
                claro = rgb.max(-1) > 190
                rgb = np.where(claro[..., None], rgb, paleta[d.argmin(-1)]).astype(np.uint8)
                rgba = np.zeros(rgb.shape[:2] + (4,), np.uint8)
                rgba[op, :3] = rgb[op]; rgba[op, 3] = 255
                if lim.get("contorno"):
                    rgba = _con_contorno(rgba, lim["contorno"])
                    ancla += 1.0                     # el contorno corre todo 1 px
                ys, xs = np.nonzero(rgba[..., 3])
                lista.append((rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1], ancla - xs.min()))
            sprites[nombre] = lista

        todos = [s for l in sprites.values() for s in l]
        izq = max(a for _, a in todos)
        der = max(r.shape[1] - a for r, a in todos)
        cw = int(2 * np.ceil(max(izq, der))) + 2
        ch = max(r.shape[0] for r, _ in todos) + 2
        ncols = max(len(l) for l in sprites.values())
        hoja = Image.new('RGBA', (cw * ncols, ch * len(orden)), (0, 0, 0, 0))
        regiones = {}
        for fila, nombre in enumerate(orden):
            for col, (rgba, ancla) in enumerate(sprites[nombre]):
                ox = col * cw + round(cw / 2 - ancla)
                oy = fila * ch + ch - 1 - rgba.shape[0]
                hoja.alpha_composite(Image.fromarray(rgba, 'RGBA'), (ox, oy))
                regiones[(nombre, col)] = (col * cw, fila * ch)
        (RAIZ / png).parent.mkdir(parents=True, exist_ok=True)
        hoja.save(RAIZ / png)
        escribir_tres(RAIZ / tres, png, orden, sprites, anims, regiones, cw, ch, uid)
        print(f"{png}: celda {cw}x{ch} (el offset de los pies lo calcula el juego solo)")

def escribir_tres(ruta, png, orden, sprites, anims, regiones, cw, ch, uid):
    subs, bloques = [], []
    for nombre in orden:
        _, fps, loop, _ = anims[nombre]
        ids = []
        for col in range(len(sprites[nombre])):
            x, y = regiones[(nombre, col)]
            sid = f"Atlas_{nombre.replace(' ', '_')}_{col}"
            subs.append(f'[sub_resource type="AtlasTexture" id="{sid}"]\natlas = ExtResource("1_hoja")\nregion = Rect2({x}, {y}, {cw}, {ch})\n')
            ids.append(sid)
        frames = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % i for i in ids)
        bloques.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}' % (frames, "true" if loop else "false", nombre, fps))
    cab = '[gd_resource type="SpriteFrames" format=3%s]\n\n' % (f' uid="{uid}"' if uid else "")
    cab += f'[ext_resource type="Texture2D" path="res://{png}" id="1_hoja"]\n\n'
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_text(cab + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(bloques) + "]\n", encoding="utf-8", newline="\n")

def armar_proyectil(nombre):
    archivo, fps, salidas = PROYECTILES[nombre][:3]
    opciones = PROYECTILES[nombre][3] if len(PROYECTILES[nombre]) > 3 else {}
    print(f"== {nombre}")
    P = np.array(Image.open(FUENTES / archivo).convert('RGB')).astype(float)
    frames = separar_frames(quitar_magenta(P), cantidad=opciones.get("cantidad"))
    largos = [(R[..., 3] > 0.5).any(0).sum() for R in frames]
    largo_ref = float(max(largos) if opciones.get("largo") == "max" else np.median(largos))
    print(f"Volar: {len(frames)} frames, largo de referencia {largo_ref:.0f}px")
    for png, tres, largo in salidas:
        escala = largo / largo_ref
        sprites = []
        for R in frames:
            rgb, op = reducir(R, escala)
            rgba = np.zeros(rgb.shape[:2] + (4,), np.uint8)
            rgba[op, :3] = rgb[op]; rgba[op, 3] = 255
            ys, xs = np.nonzero(op)
            sprites.append(rgba[ys.min():ys.max() + 1, xs.min():xs.max() + 1])
        cw = max(r.shape[1] for r in sprites) + 2
        ch = max(r.shape[0] for r in sprites) + 2
        hoja = Image.new('RGBA', (cw * len(sprites), ch), (0, 0, 0, 0))
        regiones = {}
        for col, rgba in enumerate(sprites):
            y = ch - 1 - rgba.shape[0] if opciones.get("alinear") == "abajo" else (ch - rgba.shape[0]) // 2
            hoja.alpha_composite(Image.fromarray(rgba, 'RGBA'), (col * cw + (cw - rgba.shape[1]) // 2, y))
            regiones[("Volar", col)] = (col * cw, 0)
        (RAIZ / png).parent.mkdir(parents=True, exist_ok=True)
        hoja.save(RAIZ / png)
        anims = {"Volar": (None, fps, True, None)}
        escribir_tres(RAIZ / tres, png, ["Volar"], {"Volar": sprites}, anims, regiones, cw, ch, None)
        print(f"{png}: celda {cw}x{ch}")

if __name__ == "__main__":
    import sys
    for nombre in (sys.argv[1:] or list(ENEMIGOS) + list(PROYECTILES)):
        if nombre in PROYECTILES:
            armar_proyectil(nombre)
        else:
            armar(nombre)
