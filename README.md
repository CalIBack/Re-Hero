# ReHero

Plataformero 2D en pixel art con **combate por turnos** y **posesión de cuerpos**, hecho en
Godot 4.7 como trabajo final de la materia Desarrollo de Videojuegos.

Un caballero recorre las catacumbas de una necrópolis. Cuando toca a un enemigo, el mundo se
congela y empieza un combate por turnos. Si gana, puede **poseer el cuerpo del enemigo** y seguir
la aventura con su aspecto y sus habilidades: por ejemplo, como araña dispara telarañas.

## Cómo jugar

1. Instalar [Godot 4.7](https://godotengine.org/) (versión estándar, no .NET).
2. Abrir `project.godot` y apretar **F5**. El juego arranca en el menú principal.

| Acción | Tecla |
|---|---|
| Moverse / escaleras | `A` `D` / `W` `S` |
| Saltar | `Espacio` |
| Atacar | `J` |
| Escudo | `L` |
| Curarse | `K` |
| Interactuar (lámparas, herrero, puertas) | `I` |
| Habilidades en combate | `1` `2` `3` |

## Mecánicas

- **Exploración**: el mapa se divide en pantallas conectadas y la cámara salta de una a otra.
  Hay llaves, cofres, objetos destructibles, trampas y esquirlas (la moneda del juego).
- **Enemigos**: cada uno cuida su territorio. Si entrás, te persigue; si salís, espera unos
  segundos y vuelve a su lugar. La araña no se mueve, pero te escupe telaraña apenas te ve.
- **Combate por turnos con ventana de tiempo**: cada turno abre con un ataque básico automático.
  Después hay unos segundos para usar habilidades con enfriamiento: ataques fuertes, curación,
  guardia o esquiva. El enemigo es un bot que elige según su vida y sus habilidades disponibles.
- **Posesión**: al ganar, podés quedarte con el cuerpo del enemigo. Tu cuerpo de caballero
  queda tirado donde peleaste y peleás con el kit de habilidades del cuerpo nuevo.
- **Progreso**: en las lámparas (punto de descanso) se suben estadísticas con esquirlas, y el
  herrero vende mejoras. Si caés, revivís en la última lámpara y perdés parte de las esquirlas.

### Enemigos de las catacumbas

| Enemigo | Estilo | Habilidades |
|---|---|---|
| Zombi | Lento y resistente | Zarpazo · Embestida · Mordisco (se cura) |
| Esqueleto | Rápido, dos espadas | Doble Tajo · Danza de Huesos · Espadas Cruzadas (guardia) |
| Guerrero esqueleto | Escudo, mucha vida | Estocada · Escudazo · Muro de Hierro (guardia) |
| Araña de la cripta | A distancia | Telaraña · Red Venenosa · Trepar (esquiva) |

## Estructura del proyecto

```
estado_juego.gd        Autoload: estado global (combate, posesión, enemigos vencidos,
                       música, opciones, revivir)
Escenas/
  Main.tscn, main.gd   Mundo: pantallas dentro de "Region" y cámara por pantalla
  Pantallas/           Cada pantalla del mapa (Esquema.tscn las ubica todas)
  Personaje/           Jugador: movimiento, escudo, curación, posesión
  Plataformero/
    Enemigos/          enemigo.gd (IA) + una escena por tipo, heredada de enemigo.tscn
    Proyectiles/       Flecha y telaraña (de enemigos o del jugador poseído)
    Interactivos/      Lámparas, cofres, destructibles, trampas…
  Combate/             combate.gd (turnos y bot), kits_combate.gd (habilidades de
                       cada cuerpo), hud_combate.gd (interfaz), hojas de sprites (.tres)
  Menus/               Menú principal y pantalla de derrota
  Hud y Menus/         HUD, menú del herrero y de la lámpara
Sprites/               Héroe, enemigos (versión mundo y combate), íconos, tileset
Herramientas/          Scripts para armar sprites (no forman parte del juego)
  armar_enemigos.py    Arma las hojas de enemigos a partir de tiras generadas con IA
  recortar_iconos.py   Recorta los íconos de habilidades
  fuentes/             Imágenes originales, por región y enemigo
Tipografias/           Jacquard 24 y Pixelify Sans (licencia SIL OFL)
STATUS.md              Registro detallado de cambios y lista de pendientes
```

### Cómo funciona un combate

1. El enemigo detecta al jugador (`enemigo.gd`) y llama a `EstadoJuego.iniciar_combate()`.
2. `EstadoJuego` congela y oculta el mundo (no lo descarga) y monta `Combate.tscn` encima,
   con el kit y los sprites del enemigo.
3. Al terminar (`vencer`, `poseer` o `derrota`) se quita el combate y el mundo sigue exactamente
   donde estaba. El enemigo vencido queda marcado para no volver a aparecer.

### Agregar un enemigo nuevo

1. Guardar las tiras de animación (fondo magenta, mirando a la izquierda) en
   `Herramientas/fuentes/<región>/<enemigo>/`.
2. Configurarlo en `ENEMIGOS` dentro de `armar_enemigos.py` y correr
   `python Herramientas/armar_enemigos.py <enemigo>` (requiere numpy, Pillow y scipy).
3. Crear su kit en `kits_combate.gd` y una escena heredada de `enemigo.tscn` con sus sprites
   (ver `zombi.tscn`).
4. Ubicarlo en una pantalla, dentro del nodo `Enemigos`.

## Créditos

- Tipografías: Jacquard 24 y Pixelify Sans (Google Fonts, SIL Open Font License 1.1).
- Los sprites de los enemigos y los íconos de habilidades se generaron con IA y después se
  procesaron con las herramientas del proyecto.
