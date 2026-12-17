# ReHero — Contexto para trabajar en el proyecto

> Resumen armado el 2026-11-30 a partir del repo `Tomszip/Re-Hero` (zip `Re-Hero-main`).
> Última versión entregada: **Re-Hero-v15.zip** (2026-12-17) sobre `Re-Hero 5.zip`: Percepción→Sabiduría y las stats
> con efecto (ver STATUS), precios 8×1,35^n, gravedad x5 en escaleras, abismo transparente, DungeonBG = música de
> combate (mapa sin música), Malakor con fondo `MalakorBG.png` y música a −6 dB, `EstadoJuego.cuerpos_poseidos`.
> Jefe final Señor de las Tinieblas: propuesta en `DISENO_TINIEBLAS.md` (esperando a Thomas). Resumen general:
> `Cambios de esta rama.md`.
> Antes: **Re-Hero-v14.zip** (2026-12-17) = los cambios de v13 aplicados sobre `Re-Hero 3.zip` de
> Thomas (**trabajar siempre sobre el último zip que suba él**: tiene el Esquema y las salas buenas; no tocarlas).
> v14 suma: salas 11-13 (cámara que sigue, gravedad x2, escalera infinita con 3 vueltas, abismo que oscurece en la 13;
> todo en `main.gd`, exports del nodo Main), música `MalakorBM.mp3` en su combate (`"musica"` del kit), cartel
> `BannerPoseer.png` en los cadáveres.
> v13 (hecha sobre `Re-Hero 2.zip` que subió Thomas, v12 +
> Malakor agrandado en el mapa): ataque en modo dios, Malakor x1.6 en combate (`"escala_combate"` en el kit),
> posesión y habilidades en un solo cartel, cadáveres con cartel vacío que se guardan (`Interactivos/Cadaver/cadaver.gd`,
> `EstadoJuego.cuerpos_abandonados` y `posiciones_cadaveres`), música pausada en Slix/herrería/lámpara
> (`EstadoJuego.pausar_musica`) y lámpara nueva con el estilo de la fragua. Escalera infinita: propuesta en STATUS.md.
> v12: menú de pausa con opciones, guardado en 3 ranuras, cooldown de objetos, Slix como escena, Malakor con hoja de combate.
> Ver entradas 2026-12-16 y 2026-12-17 de `STATUS.md`. Ojo: `pantalla_10.tscn` no está en `Esquema.tscn`.
> Leer esto antes de tocar código evita re-analizar todo. El historial completo de cambios está en `STATUS.md`
> (muy detallado, mantenerlo al día) y la guía de jugador en `README.md`.

## Qué es

Plataformero 2D pixel art con **combate por turnos** y **posesión de cuerpos**. Godot **4.7**, renderer
**GL Compatibility**, GDScript, todo en español (código, nodos, comentarios). Trabajo final de la materia
Desarrollo de Videojuegos (hay equipo: "decidir con el equipo" aparece en pendientes).

Bucle: el caballero explora las catacumbas por pantallas → toca a un enemigo → el mundo se congela y se monta
el combate encima → si gana, puede **vencer** (enemigo queda tirado) o **poseer** su cuerpo (juega con sus
sprites y su kit; el cuerpo anterior queda tirado) → si pierde, "HAS CAÍDO" y revive en la última lámpara
perdiendo 50% de esquirlas.

Escena inicial: `Escenas/Menus/MenuPrincipal.tscn`. Único autoload: `EstadoJuego` (`estado_juego.gd`).

## Mapa de archivos (≈4.400 líneas de GDScript)

| Archivo | Líneas | Rol |
|---|---|---|
| `estado_juego.gd` | 283 | Autoload. Estado global: kit/sprites del enemigo en combate, posesión, enemigos derrotados (por `id_enemigo`), reaparición, música, opciones (`user://opciones.cfg`), fundido. `iniciar_combate()` / `terminar_combate(resultado)` / `revivir()` / `nueva_partida()` |
| `Escenas/main.gd` + `Main.tscn` | 100 | Mundo: `Camera2D`, `Region` (instancia de `Pantallas/Esquema.tscn`), `Jugador`, `Hud`. Sólo la pantalla actual está visible/procesando; las `Salida` (Area2D, `nombre_pantalla_destino`) llaman `cambiar_camara_a_pantalla()` con tween de 0,6 s. Cada pantalla tiene un `Marker2D` "Camara" |
| `Escenas/Pantallas/` | — | `Esquema.tscn` = nodo `Region` con Pantalla1–9 y secretas PantallaS1–S4. Todas con `S` mayúscula (`pantalla_S1..S4.tscn`) |
| `Escenas/Personaje/jugador.gd` | 608 | CharacterBody2D. Movimiento (85 px/s, salto -250, coyote 0,12 s), escaleras, atravesar plataformas (capa 2), ataque espada o proyectil si el cuerpo es a distancia, escudo (3 usos con recarga), curarse manteniendo `K` (+20), interacción con `interactivo_cercano`, 8 stats (1–10), esquirlas, llaves, `bonus_arma`/`bonus_armadura`, `aplicar_cuerpo()`, `caer()`, `revivir()` |
| `Escenas/Plataformero/Enemigos/enemigo.gd` + `enemigo.tscn` | 313 | `@tool`, `class_name Enemigo`. Máquina de estados `QUIETO, ALERTA, PERSIGUIENDO, ESPERANDO, VOLVIENDO, EN_COMBATE, DERROTADO`. Territorio fijo alrededor de la posición inicial. Modo tirador (`ataque_a_distancia`): centinela que dispara con raycast de visión. Exports: `id_enemigo`, `frames_combate`, `kit_combate`, `mira_a_la_derecha`, velocidades, tiempos, tamaño de zona. `static offset_pies()` calcula el offset por los pies |
| Escenas de enemigos | — | `zombi`, `esqueleto`, `guerrero`, `arana` (catacumbas, en uso) y `arquero` + `enemigo.tscn` base (duende, para un futuro pantano; sin usar en el mapa). Todas heredan de `enemigo.tscn` |
| `Escenas/Plataformero/Proyectiles/` | 69 | `flecha.gd` (lo usan flecha y telaraña): daña al jugador, el escudo la bloquea, se frena en paredes; la del jugador poseído rompe cajas o inicia combate |
| `Escenas/Combate/combate.gd` + `Combate.tscn` | 452 | Combate por turnos con ventana: cada turno abre con el básico automático, después ventana de 4 s (jugador, teclas 1/2/3) o 3 s (bot). Defensas `guardia` (40% del daño) y `evasion` (esquiva 1 golpe) duran hasta el fin del turno siguiente del rival. Bot con pesos (prefiere el fuerte cuando está listo, se cubre con poca vida, muerde si vida < 60%). Proyectiles reales en combate. Al ganar: panel vencer/poseer |
| `Escenas/Combate/kits_combate.gd` | 154 | `KITS`: caballero, duende, zombi, esqueleto, guerrero, arana, arquero. Cada uno: nombre, vida, danio_base, a_distancia, impacto, proyectil, 3 habilidades (tipo ataque/curacion/guardia/evasion, mult, cooldown, embestida, robo_vida, anim, icono, desc). `PROYECTILES`: flecha, telarana |
| `Escenas/Combate/hud_combate.gd` | 382 | `class_name HudCombate`: placas con retrato, barras de vida, cartel de turno con barra de tiempo, mensajes, botones de habilidad con enfriamiento, panel de posesión |
| `Escenas/Hud y Menus/` | — | `hud.gd` (vida, escudos, esquirlas, llaves), `MenuLampara/lampara_menu.gd` (sube los 8 stats con esquirlas, precio x1,5), `MenuHerrero/herrero_menu.gd` (sube `bonus_arma`/`bonus_armadura`). Ambos pausan el árbol |
| `Escenas/Menus/` | 247 / 113 | `menu_principal.gd` (libro animado: Nueva partida / Continuar deshabilitado / Opciones de volumen / Salir) y `pantalla_derrota.gd` |
| `Escenas/Plataformero/Interactivos/` | — | Lámpara (descanso y punto de reaparición), Herrero, Cofre (necesita llave y suelta esquirlas), Llave, Puerta, Palanca, ParedRompible, Escaleras, Caja/Urna (`destruible_base.gd`), Esquirla (vale de 1 a 5 al azar), `estructura_p_9.gd` (estructura activable de la Pantalla9) |
| `Escenas/Plataformero/Trampas/` | — | `trampa.gd` (pinchos), `placa.gd` (placa de presión que dispara `dardo.gd`) |
| `Herramientas/` | — | Ignorada por Godot (`.gdignore`). `armar_enemigos.py` arma hojas de sprites desde tiras IA con fondo magenta (numpy, Pillow, scipy); `recortar_iconos.py`; `construir_menu.gd` genera `MenuPrincipal.tscn` (**no volver a correrlo si se editó la escena a mano**) |

## Controles (acciones de Input Map)

`izquierda/derecha` A/D · `arriba/abajo` W/S (escaleras) · salto Espacio · `ataque` J · `bloqueo` L (escudo) ·
`curarse` K · `interactuar` I · `habilidad_1..3` 1/2/3.

## Carpetas (desde v9, 2026-12-10)

- `Escenas/Combate/`: sueltos sólo los scripts generales (`combate.gd`, `Combate.tscn`, `hud_combate.gd`,
  `kits_combate.gd`, `eventos_combate.gd`, `jefe_combate.gd`, `inspiracion.gdshader`) y **una carpeta por
  enemigo/jefe** con sus SpriteFrames: `Arana/` (+telaraña), `Arquero/` (+flecha), `Duende/`
  (`enemigo_sprite_frames.tres` = mundo del duende), `Esqueleto/`, `Guerrero/`, `Zombi/`, `Malakor/`
  (+`jefe_malakor.gd`, calavera, erupción). No existe más `Jefes/`.
- `Sprites/Enemigos/<Enemigo>/` con `X_mundo.png` y `X_combate.png` (+proyectiles/efectos), `Sprites/Personaje/Heroe.png`,
  `Sprites/Combate/FondoCombate.png`, `Sprites/Tileset/`, `Sprites/Plataformero/` (interactivos, Herrero y sus `.aseprite`),
  `Hud/`, `Menu/`, `Banners/`, `Habilidades/`.
- Enemigo nuevo: SpriteFrames en `Escenas/Combate/<Enemigo>/` y PNG en `Sprites/Enemigos/<Enemigo>/`
  (`armar_enemigos.py` ya usa esas rutas y crea las carpetas).
- Filtro de texturas: default del proyecto = Nearest; además `texture_filter = Nearest` explícito en el sprite de
  `enemigo.tscn` y en `Escenario` de `Combate.tscn`. Nada usa filtro lineal salvo partes del menú principal.
- Muro de Malakor: esqueletos delante de él (`z_index` +1) y adelantados hacia el jugador
  (`MURO_ADELANTO_X/SEPARACION_X/ADELANTO_Y` en `jefe_malakor.gd`; desde v13 ADELANTO_X = 2).
- Tamaño de un enemigo en combate: `"escala_combate"` en su kit (Malakor 1.6). En el mapa Thomas puso Malakor a escala 1.535.
- Ojo al descomprimir en Linux con `unzip`: los nombres con ñ (`daño_shader*.tres`, `araña/`) salen mal; usar
  Python `zipfile` o 7-Zip.

## Enemigos en el mapa (estado actual)

| Pantalla | Enemigos |
|---|---|
| 1 (inicio) | zombi |
| 2 (herrero) | araña |
| 4 | guerrero esqueleto |
| 5 | esqueleto + araña |
| 9 | esqueleto + araña |
| 3, 6, 7, 8, S1–S4 | ninguno (3, 7 y 8 quedaron vacías al sacar los duendes) |

Kits: Caballero 100 vida · Zombi 110 · Esqueleto 90 (daño 11) · Guerrero 130 (daño 9) · Araña 85 (telaraña) ·
Duende 100 · Arquero 80 (flecha).

## Convenciones y reglas a respetar

- Los enemigos van **siempre como hijos directos del nodo `Enemigos`** de cada pantalla, con `id_enemigo` único.
- Todas las hojas de enemigos miran **a la izquierda**; se espeja con `flip_h` / `scale.x = -1`.
- Hoja *mundo* = 23 px de alto (igual que el héroe); hoja *combate* = 63 px a escala 1 (araña 42).
- Las animaciones de enemigos usan **los mismos nombres que el héroe** (Idle, Correr, Ataque, Ataque Fuerte,
  Herido, Bloqueo, Muerte, Escudo, Salto…) para que la posesión funcione.
- El mundo **no se destruye** al entrar a combate: se pausa y oculta (`PROCESS_MODE_DISABLED`).
- Posiciones de enemigos ajustadas a mano por el usuario en Pantallas 7, 8 y 9: no moverlas sin preguntar.
- Agregar un enemigo: tiras en `Herramientas/fuentes/<región>/<enemigo>/` → entrada en `ENEMIGOS` de
  `armar_enemigos.py` → correr el script → kit en `kits_combate.gd` + valor en el `@export_enum` de
  `kit_combate` en `enemigo.gd` → escena heredada de `enemigo.tscn` → ubicarla en `Enemigos`.
- Llevar un registro en `STATUS.md` (fecha, qué cambió, qué se verificó).

## Bugs y huecos confirmados en el código

Resueltos el 2026-11-30 (ver STATUS.md): vida compartida con el combate, herrero y stats en combate, vida y
daño del cuerpo poseído, gracia de 2 s al volver de un combate (y enemigo que quedaba trabado en EN_COMBATE).

Media:
5. Sin **guardado de partida** (todo vive en memoria; "Continuar" está deshabilitado). Sin menú de pausa.
6. Stats sin efecto (el usuario decidió dejarlo así por ahora): `agilidad`, `percepcion`, `inteligencia`, `carisma` (sólo se usan constitución,
   resistencia, suerte —bonus de esquirlas— y fuerza, que no llega al combate). Se pueden comprar igual en la lámpara.
7. En el plataformero todo golpe hace 15 de daño fijo (trampas, dardos, flechas, telarañas).
8. El bot enemigo no bloquea por reacción (sólo usa su habilidad de guardia o evasión cuando le toca).
9. Sin música de combate propia; faltan íconos propios para esqueleto, guerrero y araña (reusan otros).

Prolijidad:
10. ~~Archivos `*.tmp` del editor~~ (resuelto en v9: borrados y `*.tmp` en `.gitignore`).
11. `lampara_menu.gd` tiene muchos `print("[MENU] ...")` de depuración; `cofre.gd` y `main.gd` también imprimen.
12. Assets sin uso: `Sprites/Enemigos/EnemigosSprites.png`, `Habilidades/TableroFinal.png`, `HabilidadBloqueada.png`,
    `Audio/Caminar.wav`, `Plataformero/LlaveFaltante.png`, `Tileset1.png`, `Herramientas/fuentes/duende_hoja.jpg`.
13. ~~Nombre inconsistente `pantalla_s1.tscn`~~ (resuelto en v9: ahora `pantalla_S1.tscn`).

## Ideas ya planeadas (de STATUS.md)

- Menú principal etapa 2: pestaña "Crónica" con stats reales del héroe.
- Zombi que se levanta de una cripta al acercarte (`zombi_levantarse`); araña que baja del techo.
- Región **pantano** con duende guerrero, arquero y chamán (íconos del chamán ya recortados).
- Parametrizar vida/daño por enemigo individual (más fuertes en Pantalla8).
- Resumen técnico para el equipo (PDF + página compartida).

## Combate (desde 2026-12-02, v4)

Turno = ventana de 2,5 s para encadenar habilidades 2 y 3; el básico (1) cierra el turno. Combos (+0,75 s,
+10% daño) y aturdir al rival extienden el turno. Rival: pausa 0,8–1,3 s, a veces habilidad, siempre básico.
**Nada pausa el combate** (pedido explícito: premiar la multitarea).
Controles de combate (testing, pedido del usuario): habilidades y consumibles SOLO con clic (6 ranuras vacías,
aún no hay pociones ni pergaminos), Espacio = crítico de ataque, Shift izq. = defensa perfecta, rombo con WASD
o clic. Nada de 1/2/3, QWE, ASD ni flechas. Controles universales/reasignables: más adelante.
Inspiración: el personaje brilla/parpadea en blanco (`inspiracion.gdshader`, 1,5 s); Espacio/Shift = crítico ataque/defensa,
con riesgo según de quién es el turno; sin cartel. Eventos (`eventos_combate.gd`): arriba al centro con rombo
de acciones (WASD; izq = defensiva, der = ofensiva, abajo/arriba = especial; 1 opción → abajo, 2 → izq/der, 3 → +abajo),
textos cortos en MAYÚSCULAS, 4 s. Mínimo 2 s entre Inspiración y evento. Caja del turno
encima de la barra de habilidades. Estados: aturdido, expuesto, furia, anclado.
Ajustes en el Inspector de `Combate.tscn`; F1/F2 fuerzan evento/Inspiración en el editor.
Decisión del usuario: sin esquivas/bloqueos automáticos ni flechas gratis; cada cuerpo con 3 habilidades y
rasgos propios más adelante; mejoras del herrero y la lámpara son del alma. Las 4 stats sin uso se dejan así.

## Jefe Malakor (beta, 2026-12-03)

`Escenas/Combate/jefe_combate.gd` (base con ganchos) + `Escenas/Combate/Malakor/jefe_malakor.gd`; kit `malakor` en `kits_combate.gd` con
`"jefe"`, `"inmune"`, `"poseible": false`. FURIA 3→1 bajo su vida y Golpe de escudo; fase 1 escudo (básicos 0,
vulnerable 1 turno tras el golpe); fase 2 <60% muro de 5 esqueletos (1 ataque extra c/u, cae uno cada 10%);
Orden de muerte cada 2 turnos (esqueleto: RESISTIRSE; otro cuerpo: OPONERSE = 1,5% de daño). Todos los cuerpos
poseídos están muertos (el caballero es el cuerpo original del héroe). Esqueletos inmunes a veneno/sangrado.
F3 en el editor = pelea de prueba. Thomas arma la sala y asigna frames; `malakor.tscn` ya existe.
El GDD está desactualizado en combate/enemigos/jefes/habilidades: 3 habilidades por cuerpo, alcance recortado.

## Trucos de testeo

Autoload `Trucos` (F10, sólo en el editor): invencible, sin enfriamientos, turno sin límite, vida, esquirlas,
ganar/50%/forzar evento/Inspiración y aparecer o pelear contra cualquier enemigo (Malakor incluido).
Los scripts leen `Trucos.invencible`, `Trucos.sin_enfriamientos`, `Trucos.turno_sin_limite`.
Desde v11: `Trucos.modo_dios` (también F9: volar con WASD, x3, sin daño, enemigos y Malakor no arrancan combate,
`atravesar_paredes` con cambio de pantalla automático) y sección Mercaderes (+100/+1000 esquirlas, +3 objetos, vaciar).

## Repo del compañero (Tomszip/Re-Hero, rama main)
Es otra línea: unió la v9 y siguió (pausa, guardado, Slix, inventario, intro, herrero nuevo, lámpara nueva,
pruebas automáticas). En v11 se trajo herrero y Slix/inventario/consumibles; en v12 pausa, opciones y guardado. Faltan intro y lámpara nueva. Su "cartel de turno más chico" no aplica (la HUD de combate de Thomas es otra).
Godot 4.7 headless para probar se baja de github.com/godotengine/godot-builds (release 4.7-stable).

## Diseño en curso

`DISENO_COMBATE.md` (en la raíz del proyecto): dividir `jugador.gd` con FSM por `enum` + componentes,
Inspiración y críticos (Espacio/Shift), eventos en mitad del combate guiados por datos (`eventos_combate.gd`) y jefe
Malakor (Necrópolis). El usuario quiere los cambios entregados como **zip completo** del proyecto, sin git por ahora.
Godot 4.7 headless sirve para probar: `godot --headless --path . -s prueba.gd`.
Capturas reales: `xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --audio-driver Dummy --path . -s script.gd`
(guardar `get_viewport().get_texture().get_image()` después de `RenderingServer.frame_post_draw`).
