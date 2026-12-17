"""Recorta las hojas de íconos de habilidades (3 íconos en fila, fondo magenta)
generadas con IA y los guarda en Sprites/Habilidades/ con el nombre que usa
kits_combate.gd. Sirve aunque la hoja venga en JPG.

Uso (desde la raíz del proyecto):
  python Herramientas/recortar_iconos.py
"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = Path(__file__).resolve().parent.parent
ICONOS = RAIZ / "Herramientas" / "fuentes" / "iconos"
DESTINO = RAIZ / "Sprites" / "Habilidades"
TAMANO = 256          # lado del ícono final (en el juego se muestra a ~40 px)

# hoja: [nombres de los 3 íconos, de izquierda a derecha]
HOJAS = {
    "icons_duende.jpg":  ["HabilidadTajo", "HabilidadTajoSalvaje", "HabilidadMuroEscudo"],
    "icons_arquero.jpg": ["HabilidadFlecha", "HabilidadFlechaCargada", "HabilidadPasoAtras"],
    "icons_zombie.jpg":  ["HabilidadZarpazo", "HabilidadEmbestida", "HabilidadMordisco"],
    "icon_chaman.jpg":   ["HabilidadFuegoVerde", "HabilidadOrbeMaldito", "HabilidadMaldicion"],
}

def recortar(hoja, nombres):
    P = np.array(Image.open(ICONOS / hoja).convert("RGB")).astype(float)
    borde = np.concatenate([P[0], P[-1], P[:, 0], P[:, -1]])
    K = np.median(borde, axis=0)
    magenta = np.minimum(P[..., 0], P[..., 2]) - P[..., 1]
    m_fondo = min(K[0], K[2]) - K[1]
    a = np.clip((m_fondo - magenta) / (m_fondo - 40.0), 0, 1)
    rgb = np.clip((P - (1 - a)[..., None] * K) / np.maximum(a, 1e-3)[..., None], 0, 255)
    op = a > 0.5
    etiquetas, total = ndimage.label(op)
    areas = ndimage.sum(op, etiquetas, range(1, total + 1))
    grandes = [int(i) + 1 for i in np.argsort(areas)[::-1][:len(nombres)]]
    cajas = ndimage.find_objects(etiquetas)
    grandes.sort(key=lambda e: cajas[e - 1][1].start)
    for e, nombre in zip(grandes, nombres):
        ys, xs = cajas[e - 1]
        rgba = np.dstack([rgb[ys, xs], a[ys, xs] * 255]).astype(np.uint8)
        icono = Image.fromarray(rgba, "RGBA").resize((TAMANO, TAMANO), Image.LANCZOS)
        icono.save(DESTINO / f"{nombre}.png")
        print(f"{hoja} -> {nombre}.png ({xs.stop - xs.start}x{ys.stop - ys.start})")

if __name__ == "__main__":
    for hoja, nombres in HOJAS.items():
        if (ICONOS / hoja).exists():
            recortar(hoja, nombres)
