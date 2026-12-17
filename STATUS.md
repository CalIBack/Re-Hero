# ReHero — Estado del proyecto

Plataformero 2D pixel art con combate por turnos (Godot 4.7, GL Compatibility).
Final de la materia Desarrollo de Videojuegos.

## Estructura

| Parte | Archivos |
|---|---|
| Estado global (autoload) | `estado_juego.gd` — música, opciones, fundido, posesión y combate (pausa el mundo y monta el combate encima) |
| Mundo | `Escenas/Main.tscn` + `main.gd` — pantallas dentro de `Region`, cámara por pantalla |
| Jugador | `Escenas/Personaje/jugador.gd` — movimiento, salto con coyote time, escaleras, escudo, curación, interacción |
| Enemigos (plataformero) | `Escenas/Plataformero/Enemigos/enemigo.tscn` (duende guerrero) + `enemigo.gd`; `arquero.tscn` hereda de `enemigo.tscn` |
| Proyectiles | `Escenas/Plataformero/Proyectiles/flecha.tscn` + `flecha.gd` (flechas de enemigos y del jugador poseyendo un arquero) |
| Combate | `Escenas/Combate/Combate.tscn` + `combate.gd` (turnos con ventana, bot enemigo) + `kits_combate.gd` (habilidades de cada cuerpo) + `hud_combate.gd` (interfaz) |
| Derrota | `Escenas/Menus/PantallaDerrota.tscn` + `pantalla_derrota.gd` ("HAS CAÍDO": revivir en la última lámpara o volver al menú) |
| Menú principal | `Escenas/Menus/MenuPrincipal.tscn` + `menu_principal.gd` (escena inicial del juego) |
| Menús | Herrero (mejoras), Lámpara (subir stats con esquirlas), HUD |
| Sprites | `Personaje/Heroe.png` (grilla 91x64). Enemigos en `Sprites/Enemigos/<Enemigo>/` (`X_mundo.png`, `X_combate.png`) |
| Herramientas | `Herramientas/armar_enemigos.py`, `Herramientas/construir_menu.gd` + fuentes en `Herramientas/fuentes/` (carpeta ignorada por Godot) |
| Tipografías | `Tipografias/`: Jacquard 24 y Pixelify Sans (Google Fonts, licencia SIL OFL 1.1, archivos OFL incluidos) |

### Hoja del héroe (`Heroe.png`)

Tira **secuencial** (las animaciones siguen de una fila a la otra), (fila, columna):
Correr (0,0)…(1,2) · Ataque Correr (1,3)…(3,0) · Salto (3,1)…(4,1) · Idle (4,2)…(5,1) ·
Escudo (5,2)…(6,1) · Bloqueo (6,2)…(7,1) · Descanso (9,1)…(10,0) · Muerte (10,1)…(11,4) ·
Escudo Correr (12,0)…(13,0) · Ataque (14,0)…(14,4).

### Hojas de enemigos

Armadas por `Herramientas/armar_enemigos.py` desde tiras generadas con IA (una por animación,
fondo magenta #FF00FF) en `Herramientas/fuentes/`. Cada enemigo está configurado en `ENEMIGOS`
dentro del script (qué tira es cada animación y cuáles son provisorias).

| Enemigo | Tiras propias | Provisorias | Hojas |
|---|---|---|---|
| Duende guerrero | Idle, Correr, Ataque, Muerte, Bloqueo | Escudo, Descanso, Salto… (reusan frames) | `Duende_mundo.png`, `Duende_combate.png` |
| Duende arquero | Idle, Correr, Ataque (= disparo), Muerte, Bloqueo (= herido) | Escudo, Descanso, Salto… (reusan frames) | `Arquero_mundo.png`, `Arquero_combate.png` |
| Zombi | Idle, Correr, Ataque, Ataque Fuerte (mordisco), Herido, Muerte, Levantarse | Bloqueo (= Herido), Escudo, Salto… | `Zombi_mundo.png`, `Zombi_combate.png` |
| Esqueleto | Idle, Correr, Ataque, Bloqueo (espadas cruzadas), Herido, Muerte, Levantarse | Escudo (= Bloqueo), Salto… | `Esqueleto_mundo.png`, `Esqueleto_combate.png` |
| Guerrero esqueleto | Idle, Correr, Ataque (estocada), Ataque Fuerte (escudazo), Bloqueo, Herido, Muerte | Escudo (= Bloqueo), Salto… | `Guerrero_mundo.png`, `Guerrero_combate.png` |
| Araña | Idle, Correr, Ataque, Herido, Muerte | Bloqueo (= Herido), Escudo, Salto… | `Arana_mundo.png`, `Arana_combate.png` |
| Telaraña (proyectil) | Volar (4 frames) | — | `Telarana_mundo.png`, `Telarana_combate.png` |
| Flecha (proyectil) | Volar (3 frames) | — | `Flecha_mundo.png`, `Flecha_combate.png` |

- Hoja *mundo*: plataformero y posesión, escala 1 real, 23 px de alto (igual que el héroe).
- Hoja *combate*: escena de combate, **63 px de alto a escala 1** (`ALTO_COMBATE` en el script,
  `ESCALA_SPRITES` = 1 en `combate.gd`): mismo tamaño en pantalla que el caballero pero más definida.
  Historial: 66 px x1 (muy detallado) → 42 px x1,5 (mismo píxel que el héroe, demasiado pixelado) → 63 px x1.
- Opción `"anclaje": "cuerpo"` en una tira: alinea los frames por el centro del cuerpo en vez de por los pies
  (para Idle donde las piernas cambian de pose y el personaje parecía deslizarse).
- Los pies quedan en el centro-abajo de cada celda; el juego calcula el offset solo
  (`Enemigo.offset_pies`), no hay que tocar offsets a mano al regenerar.
- Todos los frames miran **a la izquierda**; en el juego se espeja con `flip_h` / `scale.x = -1`.
- Mismos nombres de animación que el héroe, así funciona la posesión.

Regenerar: `python Herramientas/armar_enemigos.py` (todos) o `python Herramientas/armar_enemigos.py arquero`.
**Agregar una animación**: guardar la tira en `fuentes/`, sumarla a `"tiras"` del enemigo y sacarla de `"provisorias"`.

**Agregar un tipo de enemigo nuevo**: (1) tiras en `fuentes/` + entrada en `ENEMIGOS`; (2) correr el script;
(3) escena heredada de `enemigo.tscn` cambiando `Sprite2D.sprite_frames` y `frames_combate` (ver `arquero.tscn`).

## Registro de cambios

### 2026-12-17 — Stats nuevas, precios más bajos, gravedad x5, abismo transparente, música y fondo de Malakor, registro de posesiones (v15)

Base: `Re-Hero 5.zip` de Thomas (ya traía la v14). No se tocaron `Esquema.tscn` ni las pantallas.

- **Stats**: Percepción → **Sabiduría** (`jugador.sabiduria`; las partidas viejas la convierten solas). Efectos en
  `estado_juego.gd` (sección "efectos de las stats"): Carisma −4%/punto en herrero y Slix, Sabiduría −4%/punto en la
  lámpara, Agilidad +2%/punto de Inspiración (`combate.gd`), Inteligencia +8%/punto de efecto de pociones y pergaminos
  y +5%/punto de chance de no gastarlos ("¡NO SE GASTÓ!").
- **Precios**: lámpara y herrero 8 × 1,35^nivel (antes 10 × 1,5^nivel).
- **Escaleras**: `mult_gravedad` 2 → 5 y `caida_maxima` 260 px/s (`jugador.velocidad_caida_max`) para no atravesar
  los escalones. Verificado: la bajada completa con 3 vueltas llega a la 13 apoyado en el piso.
- **Abismo**: la sala 13 baja también la opacidad (`modulate` con alfa), sin bloques negros.
- **Música**: el mapa ya no tiene música (Main.tscn sin `musica_fondo`; `EstadoJuego.musica_del_mapa(null)` la corta)
  hasta que llegue la ambiental. **DungeonBG es la música de combate** (`EstadoJuego.MUSICA_COMBATE`, ahora con loop).
  Malakor: `MalakorBM` a −6 dB (`"volumen_musica_db"` en su kit). Al terminar el combate vuelve lo que sonaba en el mapa.
  El menú principal sigue usando DungeonBG.
- **Fondo de Malakor**: `"fondo": MalakorBG.png` en su kit; `combate.gd _poner_fondo()` lo escala para tapar lo mismo.
- **Registro de posesiones**: `EstadoJuego.cuerpos_poseidos` (`registrar_posesion`, `poseyo`, `corrupcion`), guardado.
- **Señor de las Tinieblas**: propuesta en `DISENO_TINIEBLAS.md`; fuentes en `Herramientas/fuentes/tinieblas/`.
- `Cambios de esta rama.md`: resumen de todo para subir la rama.

### 2026-12-17 — v13 pasada a Re-Hero 3, escalera infinita, abismo y música de Malakor (v14)

Base: `Re-Hero 3.zip` de Thomas (salas 10 a 13 en `Esquema.tscn`, `MalakorBM.mp3`, `BannerPoseer.png`, colisión
del jugador en cápsula). **No se tocaron `Esquema.tscn` ni las pantallas.** Se aplicaron todos los cambios de v13 (abajo).

- **Cadáveres**: el cartel ahora es `BannerPoseer.png` (`cadaver.gd`, `ICONO`). `interactuar()` sigue vacío.
- **Música de Malakor**: campo `"musica"` en su kit (`res://Audio/MalakorBM.mp3`, importada con loop). `EstadoJuego`
  la pone al iniciar el combate y al terminar vuelve la del mapa donde había quedado (`_volver_a_musica_del_mapa`).
- **Salas 11, 12 y 13** (todo en `main.gd`, exports en el nodo Main, grupo "Escalera y abismo"):
  - `salas_camara_sigue` (11, 12, 13): la cámara sigue al jugador y las tres salas están visibles y activas juntas.
    Dentro del grupo la sala actual sale de dónde está el jugador (rect de `Bordes`), no de las Salidas; para salir
    del grupo el jugador tiene que estar dentro de la sala destino.
  - `salas_gravedad_doble` (11, 12) y `mult_gravedad` = 2: `jugador.mod_gravedad` 0,5 → 1,0 ahí.
  - Escalera infinita: al pasar el Marker `Mitad` de la Pantalla12, jugador y cámara vuelven el salto entre las dos
    `Mitad` redondeado a 16 px ((624, 624)) → mismo escalón de la Pantalla11, sin que se note. `vueltas_escalera` = 3;
    el contador es el flag `escalera_infinita_vueltas` (se guarda en la partida). Después se baja a la 13.
  - Abismo (Pantalla13): oscuridad según la x del jugador entre el borde izquierdo de `Bordes` (+24 px) y el derecho
    (−64 px): la sala va a negro (`modulate`) y el jugador hasta `oscuridad_min_jugador` (0,3, en `Rotador`).
    Yendo a la izquierda se aclara. Al salir de la sala vuelve la luz.
- `pantalla_13.tscn` `Salida1` apuntaba a `Pantalla7`; corregido a `Pantalla12` (aprobado por Thomas). Único cambio en salas.
- Verificado con Godot 4.7: bajada completa 11→12 con 3 vueltas y paso a la 13, capturas antes/después del salto
  idénticas, abismo a 0,05 de brillo al final, música de Malakor y vuelta a DungeonBG, y las pruebas de v13.

### 2026-12-17 — Ataque en modo dios, Malakor grande, posesión en un cartel, cadáveres que se guardan, música y lámpara nueva (v13)

Base: `Re-Hero 2.zip` de Thomas (v12 + Malakor agrandado en el mapa, escala 1.535, y cambios en pantallas 3, 10, S2, Slix y herrero).

- **Ataque en modo dios (bug)**: `jugador.gd` `_mover_modo_dios()` ignoraba la tecla de ataque. Ahora volando
  también se ataca (espadazo que rompe cajas/urnas, o proyectil con un cuerpo a distancia).
- **Malakor más grande en combate**: nuevo campo `"escala_combate"` en el kit (`kits_combate.gd`, Malakor = 1.6);
  `combate.gd` lo aplica al sprite del enemigo. Los números flotantes y la calavera del hechizo se corren según la escala.
- **Muro de esqueletos**: `MURO_ADELANTO_X` 10 → 2 en `jefe_malakor.gd` (un poco más atrás, pegados a Malakor).
- **Posesión en un solo cartel**: `hud_combate.gd` `preguntar_posesion(kit)` muestra la pregunta y debajo las 3
  habilidades del cuerpo (ícono, nombre, descripción) con POSEER / DEJARLO lado a lado. Se quitó `presentar_habilidades()`.
- **Cadáveres**: nuevo `Escenas/Plataformero/Interactivos/Cadaver/cadaver.gd` (`class_name Cadaver`, Area2D armada por código):
  cartel de interacción vacío (`BannerInteractivo.png`), guarda kit, sprites de mundo y combate y si ataca a distancia;
  `interactuar()` todavía no hace nada (ahí va la reposesión).
  - Enemigos vencidos: `enemigo.gd` `mostrar_derrotado()` les agrega un `Cadaver` (salvo kits con `"poseible": false`).
    Al guardar se anota dónde quedó cada uno (`posiciones_cadaveres` en la partida) y al cargar aparecen ahí.
  - Cuerpos abandonados al poseer: `EstadoJuego.cuerpos_abandonados` (pantalla, pies, transform, sprites, kit). Se
    guardan en la partida y `mundo_listo()` los vuelve a crear. Cada uno lleva su `Cadaver`.
- **Música**: `EstadoJuego.pausar_musica(bool)`; la pausan la tienda de Slix, la herrería y la lámpara al abrir y la
  reanudan al cerrar (pausar el árbol no frenaba el reproductor).
- **Lámpara nueva** (`MenuLampara/lampara_menu.gd`, `LamparaMenu.tscn` ahora es sólo la capa con el script): tomo de
  cuero y pergamino como la fragua y Slix, título "SUBIR DE NIVEL" con dos llamas animadas, 8 stats en dos columnas con
  ícono y puntos de nivel, esquirlas y vida arriba, descripción de qué hace cada stat, chispas, destello y la llama se aviva
  al comprar. Precio = 10 × 1,5^(valor−1) (sale del valor: no se pierde al cargar). Sin los `print("[MENU]")`.
  `FilaStat.tscn` quedó sin uso.
- Verificado con Godot 4.7 (xvfb): ataque en modo dios, música pausada/reanudada en los 3 menús, compra en la lámpara,
  posesión con el cartel nuevo, cuerpo del caballero y araña vencida en su lugar después de guardar y cargar, cartel
  vacío al acercarse a un cuerpo, Malakor a 1.6 con el muro.
- Propuesta para la **escalera infinita**: bucle de 2 tramos idénticos con teletransporte (ver "Diseño: escalera infinita").

### 2026-12-17 — Menú de pausa, guardado, cooldown de objetos, Slix como escena y Malakor con hoja de combate (v12)

- **Menú de pausa (Esc)**, en el mapa y en combate (el combate se congela con `Engine.time_scale`): CONTINUAR,
  GUARDAR (3 ranuras en `user://partida_N.json` + miniatura; no se puede en combate), CARGAR, OPCIONES y SALIR AL
  MENÚ (pide confirmar). Portado del repo del compañero: `Menus/menu_pausa.gd`, `Menus/Comun/panel_opciones.gd`,
  `Menus/Comun/panel_ranuras.gd`, y en `estado_juego.gd` las secciones de opciones, pausa y partidas.
  - Opciones: AUDIO (general, música, efectos: bus nuevo "Efectos" en `default_bus_layout.tres`; todo sonido que no
    es música va ahí solo), VIDEO (resolución 1224x840 / 1280x720 / 1600x900 / 1920x1080, pantalla completa, V-Sync),
    CONTROLES (reasignar 12 acciones; si la tecla ya se usaba, se intercambian; RESTABLECER). Todo en `user://opciones.cfg`.
  - Acción nueva `saltar` (Espacio): el salto del jugador ya no usa `ui_accept` (así se puede reasignar sin romper los menús).
  - Guarda: pantalla y posición, vida, stats, esquirlas, llaves, herrero, posesión, enemigos derrotados, inventario,
    confianza de Slix, flags, lámpara de reaparición y objetos del mundo (llaves juntadas, cajas rotas, cofres, puertas,
    palancas). `main.gd` llama a `EstadoJuego.mundo_listo(self)` y tiene `pantalla_actual()`.
  - Menú principal: CONTINUAR se habilita si hay partida y abre las ranuras; OPCIONES abre el panel nuevo
    (el `%PanelOpciones` viejo de la escena quedó sin usar).
- **Pociones y pergaminos con enfriamiento** compartido por tipo (`OBJETOS.ENFRIAMIENTO`: poción 10 s, pergamino 14 s),
  con velo y segundos en las ranuras como las habilidades. "Sin enfriamientos" (F10) también los limpia.
- **Slix**: `slix.tscn` ahora es una escena como la del herrero: raíz `Node2D` (se mueve arrastrándola), hijos `Sprite`
  y `ZonaInteraccion` (Area2D) editables desde la Pantalla 3; `@tool` para verlo bien en el editor; `mira_a_la_derecha`.
- **Malakor**: se borró la hoja de mundo (`Malakor_mundo.png`, `malakor_sprite_frames.tres`). En la sala usa la hoja
  de combate achicada (`escala_en_sala` = 0,5 en el Inspector, pies apoyados solos).
- Ojo: `pantalla_10.tscn` (sala de Malakor) **no está instanciada en `Esquema.tscn`**: en el juego no se llega a ella.

Verificado con Godot 4.7: 34 casos sin ventana (cooldown, pausa congela el combate, guardar/salir/cargar, teclas) y
capturas con pantalla virtual (Malakor en su sala, Slix, pausa, opciones, ranuras de combate).

### 2026-12-16 — Herrero y Slix del repo del compañero, modo dios y trucos de mercaderes (v11)

Traído de `Tomszip/Re-Hero` (commits del 08 al 15/12) **sin tocar** la HUD de combate nueva, Malakor en la
Pantalla10 ni el menú F10:
- **Herrero**: menú nuevo "La Fragua" (`herrero_menu.gd` + `Hud y Menus/mejora_comun.gd` +
  `Menus/Comun/estilo_menu.gd`). Si poseés un cuerpo, las mejoras toman su nombre e ícono (araña: Colmillos /
  Caparazón, zombi: Garras / Carne curtida, etc.) pero suben las mismas `bonus_arma` / `bonus_armadura`. El precio
  sale del nivel (10 x 1,5^nivel). Herrero animado martillando (`herrero_frames.tres`, `Herrero_martillo.png`; el
  fondo `Herrero.png` ya no lo tiene pintado) con sonido del yunque según la distancia.
- **Slix, el duende vendedor** (Pantalla 3, en 72,143): vende 3 pociones y 3 pergaminos (`Escenas/Objetos/objetos.gd`),
  con descuentos por confianza (3 y 6 compras). Inventario del espíritu con **TAB** en el mapa (`menu_inventario.gd`,
  se beben las pociones de vida). En combate las 6 ranuras de la HUD ya usan los objetos (clic).
  Adaptado: el Carisma no abarata (`descuento_carisma()` = 1, las 4 stats siguen sin efecto); la Inteligencia no
  sube el daño de los pergaminos; "protección" usa la guardia de siempre (no existe el estado "protegido");
  "quemadura" se sumó a `DANIO_POR_TURNO` (4%/turno).
- Acciones nuevas en el Input Map: `pausa` (Esc, sólo cierra menús por ahora) e `inventario` (Tab).
- **No traído**: cartel de turno más chico (la HUD de combate es otra), menú de pausa, guardado, introducción,
  lámpara nueva, estados de combate del compañero, Agilidad = velocidad.

Trucos (F10):
- **Modo dios en el mapa** (también **F9**): volás con WASD (Espacio sube), x3 de velocidad, sin hitbox de daño,
  los enemigos (y Malakor) no arrancan combates y activa Invencible para el combate. "Atravesar paredes" (marcado
  por defecto) saca la colisión; si salís de la pantalla sin pasar por una Salida, la cámara pasa a la pantalla
  donde estés. El jugador se tiñe de dorado mientras está activo. Ojo: si lo apagás dentro de una pared, quedás
  trabado (volvé a prenderlo).
- Sección **Mercaderes**: +100 / +1000 esquirlas, +3 de cada objeto, vaciar inventario.

Verificado con Godot 4.7 headless (importa sin errores; prueba de 24 casos: vuelo, velocidad, sin daño, sin
combate, herrero con araña = Colmillos, compra en Slix, TAB, poción/pergaminos en combate).

### 2026-12-10 — Carpetas ordenadas, muro de Malakor delante y filtro de texturas

- **Combate ordenado**: `Escenas/Combate/` tiene una carpeta por enemigo/jefe (`Arana/` con la telaraña,
  `Arquero/` con la flecha, `Duende/` con `enemigo_sprite_frames.tres`, `Esqueleto/`, `Guerrero/`, `Zombi/`,
  `Malakor/` con `jefe_malakor.gd`, calavera y erupción). Se borró `Jefes/`; la base `jefe_combate.gd` quedó
  suelta en `Escenas/Combate/` junto a `combate.gd`, `hud_combate.gd`, `kits_combate.gd`, `eventos_combate.gd`.
- **Sprites ordenados**: `Sprites/Enemigos/<Enemigo>/` (hojas mundo y combate + proyectiles/efectos de cada uno),
  `Sprites/Personaje/Heroe.png`, `Sprites/Combate/FondoCombate.png`, `Sprites/Tileset/` (Tileset.png,
  Tileset1.png, Tileset.aseprite), `Herrero.png` y los `.aseprite` de palanca y pared a `Sprites/Plataformero/`.
- Todas las rutas actualizadas (`.tscn`, `.tres`, `.gd`, `.import`, `armar_enemigos.py`, que ahora crea las
  carpetas si faltan). Renombrado `pantalla_s1.tscn` → `pantalla_S1.tscn`. Borrados los `*.tmp` del editor y
  agregado `*.tmp` al `.gitignore`.
- **Muro de Malakor**: los 5 esqueletos aparecen DELANTE de Malakor (`z_index` +1) y adelantados hacia el
  jugador (constantes `MURO_ADELANTO_X`, `MURO_SEPARACION_X`, `MURO_ADELANTO_Y` en `jefe_malakor.gd`).
- **Filtro de texturas**: ningún enemigo tenía filtro lineal; todo usa el filtro por defecto del proyecto
  (Nearest), igual que el jugador. Igual se fijó `texture_filter = Nearest` en el sprite de `enemigo.tscn`
  (lo heredan todos) y en el nodo `Escenario` de `Combate.tscn`, por si alguien cambia el default.
- Verificado con Godot 4.7: las 107 escenas/recursos/scripts de `Escenas/` cargan e instancian sin errores;
  pelea de prueba contra Malakor forzando la fase 2 con captura de pantalla.

### 2026-12-03 (2) — Menú de trucos para testear (F10)
Autoload `Trucos` (`Escenas/Hud y Menus/trucos.gd`). Sólo al correr desde el editor; **F10** lo abre/cierra
y pausa el juego mientras está abierto.
- Jugador: **Invencible** (plataformero y combate), **Sin enfriamientos**, **Turno sin límite** (la ventana
  no se gasta: cerrás el turno con el básico), Vida al máximo, +100 esquirlas.
- Combate: Ganar ya, Enemigo al 50% (con Malakor dispara la fase 2), Forzar evento, Forzar Inspiración.
- Enemigos (zombi, esqueleto, guerrero, araña, duende guerrero, duende arquero, Malakor): **Aparecer** lo
  pone al lado tuyo en el mapa; **Pelear** arranca el combate ya.
- Siguen F1/F2 (en combate) y F3 (Malakor) como atajos.

### 2026-12-03 — Beta del jefe Malakor (combate)
Diseño acordado con el usuario (el GDD está desactualizado en jefes; esto manda):
- **Inmune a veneno y sangrado**, como todos los esqueletos (`"inmune"` en el kit; también esqueleto y guerrero).
  Se sumó el estado **veneno** (5% de vida al empezar el turno): lo deja la Red Venenosa de la araña (3 turnos).
- **FURIA 3** bajo su vida: baja 1 en cada turno suyo. En 1 avisa "¡FURIA 1!" y su próximo turno es el
  **Golpe de escudo** (carga con brillo, golpe de arriba x2,4, el suelo erupciona, aturde). Si está aturdido
  no ataca y la cuenta no baja. Cómo prepararse queda a elección: guardia, esquiva, aturdirlo, defensa
  perfecta con la Inspiración o aguantar con vida. Después del golpe: fase 1 → **vulnerable a básicos**
  1 turno; fase 2 → expuesto 1 turno.
- **Fase 1 (100–60%)**: escudo, los básicos hacen 0 ("¡BLOQUEADO!"). Las habilidades sí pegan.
- **Fase 2 (<60%)**: animación de transformación, rompe el escudo y levanta un **muro de 5 esqueletos**
  (sprites del esqueleto, detrás de él). Cada esqueleto vivo es un ataque extra débil (x0,3). Cae uno al
  50, 40, 30, 20 y 10% de su vida.
- **Orden de muerte** (cada 2 turnos tuyos): rombo rápido (2,2 s) con las 4 direcciones, una correcta al azar.
  Con un esqueleto o guerrero esqueleto: RESISTIRSE (si fallás, calavera fuerte y perdés la ventana; además
  Malakor te pega +25%). Con cualquier otro cuerpo (caballero incluido): OPONERSE le quita 1,5% de vida;
  fallar es una calavera chica. No salen los eventos comunes en esta pelea.
- No se posee al vencerlo (`"poseible": false`, a decidir).
- **Arquitectura**: `Escenas/Combate/jefe_combate.gd` (clase `JefeCombate`, ganchos que llama
  `combate.gd`) y `jefe_malakor.gd`. El kit dice `"jefe": ruta`. Los próximos jefes heredan la misma base.
- **Sprites** (tiras temporales en `Herramientas/fuentes/catacumbas/malakor/`, `armar_enemigos.py malakor
  calavera erupcion`): Idle, Idle 2 (fase 2), Ataque (tajo), Ataque 2 (golpe de arriba: básico de la fase 2 y
  Golpe de escudo), Herido, Bloqueo (escudo anti básicos), Transformacion (60%), Hechizo (lanzar hechizo sin
  proyectil: Orden de muerte), Cargar (era "curación": aviso del Golpe de escudo), Muerte. Proyectil
  `calavera` (el hechizo, castigo de la Orden) y efecto `erupcion` (efecto del ataque, bajo tus pies).
- `Escenas/Plataformero/Enemigos/malakor.tscn` listo para poner en su sala (quieto, no persigue).
  **F3** (desde el editor) arranca la pelea contra Malakor en cualquier lado.
- Verificado en Godot 4.7: prueba automática de la pelea (28 comprobaciones) y capturas de cada momento.

### 2026-12-02 (3) — Controles de combate de testing
Versión de testing pedida por el usuario (después se definen unos universales y reasignables):
- **Habilidades, pociones y pergaminos: solo con clic.** Sin teclas 1/2/3, Q/W/E ni A/S/D.
- **Inspiración**: Espacio = crítico de ataque, Shift izquierdo = defensa perfecta (antes X / C).
- **Rombo de eventos**: WASD (o clic en la opción). Sin flechas.
- Pociones y pergaminos todavía no existen: hay 6 ranuras vacías en la barra (arriba pociones, abajo
  pergaminos) listas para cuando haya objetos (`_usar_consumible` en `combate.gd`, `consumible()` en `hud_combate.gd`).
- Los botones de combate no toman foco, así Espacio nunca "aprieta" el último botón clickeado.

### 2026-12-02 (2) — Combate más tranquilo: nada pausa, rombo de eventos y brillo de Inspiración
Después de probar la v3: abrumaba (Inspiración y evento juntos con F1, carteles grandes que cortaban el combate).
- **Tiempos más largos**: ventana de tu turno 1,5 → **2,5 s**, cada combo +0,5 → **+0,75 s**, pausa del enemigo
  antes de atacar **0,8–1,3 s**, Inspiración 0,8 → **1,5 s** para responder, eventos **4 s** para leer y elegir.
- **Separación**: entre una Inspiración y un evento (o al revés) pasan **al menos 2 s** (`separacion_estimulos`).
- **Nada pausa el combate**: la Inspiración y los eventos corren mientras la ventana y el rival siguen.
- **Inspiración sin cartel**: el personaje brilla y parpadea en blanco (shader `inspiracion.gdshader`).
  Mientras brilla, X/C hacen el crítico de ataque o de defensa; si no apretás nada, no pasa nada.
  Aviso chico flotante: "¡INSPIRADO!", "EN GUARDIA" o "¡A DESTIEMPO!".
- **Eventos arriba con rombo de acciones** (estilo rol): 2 opciones → izquierda/derecha, 3 → izq/der/abajo,
  1 → abajo. Defensivas a la izquierda, ofensivas a la derecha, especiales abajo (o arriba). Textos cortos en
  MAYÚSCULAS ("TU ENEMIGO RESBALÓ" → "CURARTE" / "ATACAR"). Se elige con flechas/WASD o clic; la barra muestra
  el tiempo que queda. Si no elegís, la mayoría no hace nada.
- **Cronómetro del turno** movido justo encima de la barra de habilidades; los estados se ven bajo cada vida.
- Verificado en Godot 4.7: prueba automática sin fallas (Inspiración sin pausa, X → crítico, 2 s de separación,
  evento con el combate corriendo, elección con flecha, X a destiempo en turno rival, reglas del rombo) y capturas.

### 2026-12-02 — Combate nuevo: turnos con ritmo, Inspiración y eventos
Basado en el análisis del combate de Swords and Souls (jefe Sir Scarow) y las correcciones del usuario.
- **Turnos**: tu turno es una **ventana corta** (`duracion_ventana` = 1,5 s) para encadenar las habilidades 2 y 3.
  Las animaciones no gastan la ventana. El **básico (1) cierra el turno**: sale solo al terminarse la ventana o
  antes si apretás 1. Lo que apretás durante una animación o en el turno rival queda **en espera** (una a la vez).
- **Extender el turno**: cada habilidad encadenada suma `extension_combo` (0,5 s) y +10% de daño (**combo**).
  Si el rival queda **aturdido** pierde su turno y seguís vos. Aturden: **Golpe Fuerte** del caballero
  (enfriamiento 6 → 8 s) y **Escudazo** del guerrero (`"aturde": 1` en el kit).
- **Turno enemigo**: a veces una habilidad (bot, `prob_habilidad_bot`) y siempre su básico al final.
- **Inspiración** (20% por turno, 0,8 s para responder): X = atacar, C = defender.
  Tu turno: X → próximo golpe crítico (x1,5); C → defensa perfecta pero perdés la ventana.
  Turno rival: C → defensa perfecta (0 de daño); X → error: golpe crítico y quedás aturdido.
  Nuevas acciones del Input Map: `critico` (X) y `defensa_perfecta` (C).
- **Estados** con duración en turnos: aturdido, expuesto (todo golpe recibido es crítico), furia (+25% de daño),
  anclado (sin Inspiración). Se ven debajo de la vida.
- **Eventos en mitad del combate** (`Escenas/Combate/eventos_combate.gd`, guiado por datos como los kits):
  8 generales y 6 especiales con requisitos. Desde el turno 3, 15% por turno, máximo 2 por combate. Se congela
  todo y se elige con ↑ ↓ ← → (o WASD, o clic) en un rombo; si no elegís, se aplica la opción por defecto.
  "Perdonarlo" termina el combate sin posesión (`terminar_combate("perdonar")`) y suma `nobleza` en
  `EstadoJuego.flags`.
- Todo se ajusta en el Inspector de `Combate.tscn` (grupos Ritmo, Inspiración y Eventos).
  Para probar desde el editor: **F1** fuerza un evento y **F2** la Inspiración en el próximo turno.
- Verificado en Godot 4.7 con una prueba automática (29 comprobaciones) y capturas: ventana, combo, aturdido que
  salta el turno rival, tecla 1 que cierra el turno, habilidad en espera, las 4 respuestas de la Inspiración,
  evento con el combate congelado, defensa perfecta y filtros de requisitos.

### 2026-11-30 — Vida compartida, stats en combate y gracia al volver
- **Vida compartida** entre plataformero y combate (regla del GDD): el combate arranca con la vida que traés
  (`jugador.hp_actual` / `hp_maximo`) y al terminar la devuelve (`EstadoJuego.terminar_combate(resultado, vida_restante)`
  → `jugador.fijar_vida()`). Si te pegó una trampa, entrás debilitado.
- **Mejoras del herrero y stats de la lámpara llegan al combate**: `combate.gd._cargar_jugador()` lee `bonus_arma`,
  `fuerza`, `bonus_armadura` y `resistencia` del jugador (antes eran valores fijos).
- **Cuerpo poseído**: su vida y su daño base cuentan como diferencia con el caballero
  (`KitsCombate.diferencia_con_caballero()`): guerrero +30 de vida y -1 de daño, araña -15 de vida, etc. Las mejoras
  se suman encima. La vida máxima del plataformero también cambia (`EstadoJuego.bonus_vida_cuerpo()`), y al pasar a un
  cuerpo con menos vida se recorta la actual.
- **Gracia al volver**: 2 s (`EstadoJuego.GRACIA_AL_VOLVER`) en los que ningún enemigo puede arrancar otro combate, con
  parpadeo del jugador. También al revivir. Los enemigos preguntan `EstadoJuego.puede_iniciar_combate()` antes de pasar
  a `EN_COMBATE`. De paso se corrigió que un segundo enemigo que te tocaba durante el fundido quedaba trabado en
  `EN_COMBATE` para siempre. Si cuando termina la gracia seguís encima de un enemigo, el combate arranca igual
  (`_revisar_contacto()`).
- Verificado en Godot 4.7 con una prueba automática: vida al entrar y salir, daño con herrero y fuerza, armadura,
  posesión (zombi 110 de vida), gracia y enemigo que no se traba.
- Propuesta de diseño en `DISENO_COMBATE.md`: dividir `jugador.gd`, Inspiración y críticos, eventos en mitad del
  combate y jefe (Malakor).

### 2026-11-20 (2) — Combate menos pixelado
- Las hojas de combate se arman a 63 px (araña 42) con 32 colores y se muestran a escala 1
  (`ESCALA_SPRITES = 1.0`). Mismo tamaño en pantalla, la mitad de pixelado. El plataformero no cambia.
  Orígenes de proyectiles ajustados (`ORIGEN_FLECHA`, `ORIGEN_BAJO`). Verificado con los 4 combates.

### 2026-11-20 — Enemigos de las catacumbas (zombi, esqueleto, guerrero, araña)
- Tiras nuevas en `Herramientas/fuentes/catacumbas/{zombie,esqueleto,guerrero,araña}/` (JPEG, miran a la izquierda).
  `armar_enemigos.py` arma las cuatro hojas + el proyectil de telaraña. Misma estatura que el héroe
  (23 px mundo / 42 px combate x1,5, mismo tamaño de píxel); la araña mide 2/3 del héroe pero es más ancha.
  Menos colores que el dibujo original (16 mundo / 24 combate) para parecerse al estilo del caballero.
  `Araña_down` (bajar del techo) quedó afuera: el hilo agrandaba toda la hoja.
- El filtro de "restos rosados" ahora sólo borra rosa fuerte (antes se comía el violeta de la araña).
- **Kits de combate** (`kits_combate.gd`): Esqueleto (Doble Tajo / Danza de Huesos / Espadas Cruzadas),
  Guerrero Esqueleto (Estocada / Escudazo / Muro de Hierro, 130 de vida), Araña de la Cripta, a distancia
  (Telaraña / Red Venenosa con robo de vida / Trepar = esquiva). El Mordisco del zombi y el Escudazo usan su propia
  animación (`"anim": "Ataque Fuerte"`); `"impacto"` define en qué frame pega cada kit.
- **Combate**: si la hoja tiene "Herido", se reproduce al recibir un golpe. El proyectil sale del kit
  (`"proyectil": "telarana"` / `"flecha"`, `KitsCombate.proyectil()`), igual en el plataformero (enemigo y jugador poseído).
- **Mapa**: se sacaron todos los duendes y arqueros. Enemigos nuevos sólo cerca del inicio (para probar):
  Pantalla1 zombi · Pantalla2 araña · Pantalla4 guerrero · Pantalla5 esqueleto + araña · Pantalla9 esqueleto + araña
  (en los lugares donde estaban los anteriores). Pantallas 3, 7 y 8 quedaron sin enemigos.
  Las escenas y hojas de duende/arquero siguen en el proyecto (para la zona del pantano), sin usar.
- Verificado con capturas: los 6 enemigos apoyados, la araña dispara telaraña, combate con los 4 (ataque fuerte,
  herido, proyectil), victoria y vuelta al mundo, poseer la araña y disparar telaraña.
- Pendiente: íconos propios para esqueleto, guerrero y araña (hoy reusan los del duende/caballero/arquero).

### 2026-10-30 (2) — Zombi quieto en el lugar + misma densidad de píxeles que el héroe
- **Idle del zombi que "caminaba solo"**: los frames se anclaban por los pies y, como las piernas cambian de pose,
  el cuerpo saltaba hasta 5 px de un frame a otro (centros 14/18/19/14/19). Ahora el Idle usa `"anclaje": "cuerpo"`:
  centros 17/16/17/17/17 → respira en el lugar.
- **Zombi demasiado detallado**: todas las hojas de combate (duende, arquero, zombi, flecha) se arman a **44 px**
  y se muestran **x1,5** en `combate.gd` (`ESCALA_SPRITES`, también para el cuerpo poseído y las flechas;
  `ORIGEN_FLECHA` pasó a (-14, -30) en px de la hoja). Mismo tamaño en pantalla, píxel igual al del caballero.
- El zombi además usa una limpieza `"simple"` con menos colores (16 en el mundo, 24 en combate) y suavizado,
  para que la paleta se parezca al resto del juego.
- Verificado: zombi quieto en el mundo (±1 px), combate con zombi y con arquero (flecha sale del arco a x1,5),
  vuelta al mundo.

### 2026-10-30 — Zombi de la cripta + íconos definitivos
- **Fuentes reorganizadas por región** (hecho por el usuario): `Herramientas/fuentes/pantano/<enemigo>/`,
  `fuentes/catacumbas/<enemigo>/` y `fuentes/iconos/`. `armar_enemigos.py` apunta a las rutas nuevas.
- **Zombi** (`Escenas/Plataformero/Enemigos/zombi.tscn`, hereda de `enemigo.tscn`), en **Pantalla1** en lugar del
  duende guerrero (misma posición). Sprites de `fuentes/catacumbas/zombie/` (JPG): Idle, Caminar, Ataque, Herido, Muerte.
  - Las tiras salieron mirando a la DERECHA → se espejan en el script; Muerte venía en 2 filas (9 frames, se usan 8);
    en Ataque y Herido los frames se tocaban → se separan por figuras conectadas.
  - Plataformero: lógica del guerrero pero lento (38 px/s), tarda más en reaccionar, territorio más grande (130x40) y
    espera 3 s antes de volver. Misma estatura que el héroe.
  - Combate (kit "zombi", 110 de vida): Zarpazo, Embestida (x1,8) y **Mordisco** (x1,2 y se cura la mitad del daño:
    nuevo campo `robo_vida` en los kits). El bot prefiere morder cuando tiene poca vida. Poseíble.
- `armar_enemigos.py`: tiras en **varias filas**, opción `espejar`, `frames` (elegir/ordenar) y `cantidad` (separar
  frames que se tocan, por manchas conectadas). Limpieza "sin_rosa" para tiras en JPG.
- **Íconos definitivos** recortados con `Herramientas/recortar_iconos.py` desde `fuentes/iconos/`: guerrero, arquero
  (reemplazan a los provisorios), zombi y chamán (listos para cuando se arme su kit).
- Verificado: zombi apoyado, persigue lento, combate con su kit, el Mordisco cura, posesión; 14 enemigos en el piso;
  el juego arranca sin errores.


### 2026-10-22 — Revisión de estructura
- **Enemigos anidados corregidos**: en Pantalla9 los dos arqueros estaban dentro del guerrero (se movían con él y se
  borraban si lo poseías) y en Pantalla7 había un arquero dentro de otro. Ahora todos son hermanos dentro de `Enemigos`,
  en la misma posición en pantalla. Regla: **los enemigos van siempre como hijos directos del nodo `Enemigos`**.
- Verificado: 14 enemigos en total, todos apoyados en el piso; sin referencias rotas; el editor abre el proyecto sin errores.
- Se borró `Sprites/Menu/papel.png` (textura del menú que no se usaba).


### 2026-10-19 (3) — Derrota, ventana de combate nueva y arquero más nítido
- **Derrota**: si la vida llega a 0 (en combate o en el plataformero) aparece **"HAS CAÍDO"** con
  *Revivir en la última lámpara* / *Volver al menú*. Al revivir: vida llena, se pierde la mitad de las esquirlas
  (`EstadoJuego.PERDIDA_ESQUIRLAS`) y el mundo queda como estaba. Usar una lámpara la vuelve el punto de reaparición
  (si no se usó ninguna, se revive donde se empezó). El enemigo que ganó vuelve a su puesto con la vida llena; los
  enemigos ignoran al jugador caído.
- **Ventana de combate rehecha** (`hud_combate.gd`, mismo estilo que el menú):
  - placas de personaje con retrato (recortado solo de la cabeza del sprite), barra de vida e ícono de estado
    (la habilidad de guardia/esquiva activa);
  - cartel de turno con **barra de tiempo** de la ventana; al final muestra Victoria / Derrota;
  - caja de mensajes de pergamino;
  - barra de habilidades con tecla (1/2/3), nombre y enfriamiento con velo que se retira; se quitó el casillero del candado;
  - panel de posesión con estilo de libro y, al poseer, **presentación de las habilidades nuevas** del cuerpo.
  Se quitó la interfaz vieja de `Combate.tscn` (y el tablero `TableroFinal.png` ya no se usa).
- **Arquero del plataformero más nítido**: a 23 px se veía como una mancha. `armar_enemigos.py` tiene una limpieza
  para sprites chicos ("chico": suavizado leve, sin restos rosados del magenta, más contraste y contorno de 1 px) que se
  aplica sólo al arquero del mundo. Al guerrero no le hace falta (y le quedaba peor).
- Verificado: derrota en combate y en el plataformero, revivir (vida, esquirlas, posición), volver al menú, combates con
  el HUD nuevo, posesión con presentación, y todas las pruebas anteriores (memoria, flechas, bot).


### 2026-10-19 (2) — Habilidades por cuerpo y enemigos con "bot"
- **Kits de habilidades** (`Escenas/Combate/kits_combate.gd`): cada cuerpo tiene 3 habilidades, vida y daño base.

  | Cuerpo | [1] Básico | [2] Fuerte | [3] Especial | Vida |
  |---|---|---|---|---|
  | Caballero | Golpe Rápido (x1) | Golpe Fuerte (x2) | Curación (+15) | 100 |
  | Duende guerrero | Tajo (x1) | Tajo Salvaje (x1.8) | Muro de Escudo (guardia: recibe 40% del daño) | 100 |
  | Duende arquero | Flecha (x0.9) | Flecha Cargada (x2) | Paso Atrás (esquiva el próximo golpe) | 80 |

  Las defensas duran hasta el final del turno siguiente del rival. Los ataques fuertes se "cargan" con un destello
  rojo antes de pegar, para que se vean venir. Enfriamientos: básico 1 s, fuerte 6 s, especial 8-10 s.
- **Turnos**: los dos turnos abren con el **básico automático**; después, ventana de 4 s para el jugador y de 3 s para
  el enemigo.
- **Bot enemigo**: en su ventana elige al azar con pesos: el ataque fuerte apenas está disponible es lo más probable,
  se cubre más seguido con poca vida y nunca repite una defensa activa. Piensa 0,9-1,6 s entre acciones.
- **Al poseer**, el jugador pelea con el kit de ese cuerpo (íconos, nombres, descripciones en el tooltip de cada botón).
  Cada enemigo indica su kit con `kit_combate` en el Inspector (`arquero.tscn` usa "arquero").
- Mejor lectura del combate: números de daño flotantes, destello rojo al recibir golpes, paso atrás al esquivar,
  bloqueo con escudo, estado "EN GUARDIA" / "ESQUIVA LISTA" junto a la vida, mensajes en segunda persona.
- Íconos **provisorios** para las 6 habilidades nuevas (`Sprites/Habilidades/Habilidad*.png`): marco del ícono
  original + recorte del sprite. Reemplazarlos por íconos dibujados (ver propuesta de la ventana de combate).
- Verificado con combates simulados: el bot combina básicos, fuertes y defensas; jugador pasivo pierde por poco,
  jugador activo gana.


### 2026-10-19 — Memoria del mundo, posesión y lógica del arquero
- **El mundo tiene memoria al volver del combate.** Antes `Main.tscn` se destruía al entrar al combate y se recargaba
  al salir (volvían las cajas rotas, los cofres, las llaves, las palancas...). Ahora `EstadoJuego.iniciar_combate`
  **pausa y oculta** el mundo y monta el combate encima; `terminar_combate` lo vuelve a mostrar tal cual estaba
  (mismo jugador, misma cámara, mismos objetos). Se quitó el "punto de regreso" y los "stats guardados", que ya no hacen falta.
- **Posesión**: al poseer, en el piso queda el **cuerpo del caballero** (o del último cuerpo que tenías), con su
  último frame de "Muerte", y el enemigo poseído desaparece (ahora ese cuerpo sos vos). `jugador.aplicar_cuerpo()`
  cambia el cuerpo en el momento.
- **Habilidades del cuerpo poseído**:
  - Plataformero: con cuerpo de arquero el ataque **dispara flechas** (rompen cajas y urnas; si le pegan a un enemigo
    arranca el combate). No hay espadazo.
  - Combate: peleás **con el cuerpo poseído** (sus sprites, mirando a la derecha). Con el arquero, Golpe Rápido y Golpe
    Fuerte pasan a ser "Flecha" y "Flecha Cargada": disparan desde su lugar y el enemigo reacciona al impacto.
- **Arquero enemigo = centinela**: no se mueve de su puesto y **dispara apenas te ve** (hasta 160 px hacia cada lado,
  ±30 px de altura y sin paredes en el medio: lo chequea con un rayo). Espera `tiempo_entre_disparos` (1,8 s) entre
  flechas. La flecha hace daño como el dardo de las trampas, el escudo la bloquea y se frena en las paredes. Si lo
  tocás, combate. Ajustable en el Inspector: `alcance_vision`, `tolerancia_altura`, `tiempo_entre_disparos`.
- El guerrero mantiene su lógica (territorio, persecución, espera y vuelta).
- Verificado en el juego: caja rota sigue rota al volver; jugador y cámara en su lugar; enemigo vencido tirado; el
  arquero dispara, daña y no se mueve; fuera de alcance no dispara; al poseerlo queda el caballero tirado y el jugador
  dispara flechas; en combate pelea como arquero.


### 2026-10-17 (2) — Menú principal (etapa 1)
- Basado en el diseño del amigo `Menu Inicio Medieval.dc.html` (maqueta HTML), reconstruido con nodos de Godot.
- **Portada**: tomo cerrado flotando + "PULSA CUALQUIER TECLA" titilando. Cualquier tecla o clic abre el libro.
- **Libro abierto** (se abre en 4 cuadros): página izquierda con la lámina del caballero (con aura azul animada);
  página derecha con Nueva partida / Continuar / Opciones / Salir y descripción con efecto máquina de escribir.
  Ambientación: antorchas que titilan, brasas que suben, cintas marcador que se mecen, viñeta.
- Navegación: W/S o flechas, Enter/clic para aceptar, Esc para cerrar el tomo o volver de Opciones.
- **Nueva partida**: `EstadoJuego.nueva_partida()` reinicia el estado y entra al juego con fundido.
- **Continuar**: deshabilitado hasta que exista el guardado de partida.
- **Opciones**: volumen general y de música (nuevo bus de audio `Musica` en `default_bus_layout.tres`); se guardan en
  `user://opciones.cfg` y se aplican al arrancar.
- **Salir**: cierra el juego. El menú es ahora la escena inicial (`run/main_scene`).
- La escena la genera `Herramientas/construir_menu.gd` (más confiable que escribir el `.tscn` a mano). **Si se edita la
  escena a mano en Godot, no volver a correr el constructor** (pisa los cambios).
- Ilustración: `Sprites/Menu/lamina_caballero.png`, recorte del `key-art.png` con el mismo encuadre del diseño (así no
  aparecen las flechas de carrusel que tenía la captura). Ideal: pedir el original limpio.
- Detalles resueltos: degradados con filtro suave (el proyecto usa "nearest" y se veían escalones); textos de al menos
  10 px (debajo, en Pixelify Sans la "C" parece "O"); las fuentes no tienen flechas ni ◆, así que los rombos se dibujan.


### 2026-10-17 — Arquero completo + flecha en combate
- Tiras nuevas: `arquero_herido.png` (4), `arquero_muerte.png` (8, suelta el arco y queda tirado) y
  `arquero_flecha.png` (3). El arquero ya no tiene animaciones provisorias importantes.
- **Estatura del arquero = la del héroe** (23 px mundo / 66 px combate, igual que el guerrero). Se revirtió el ajuste
  anterior (29/82) que lo dejaba más alto que el héroe.
- `armar_enemigos.py`: soporte de **proyectiles** (`PROYECTILES`, se escalan por el largo y se centran en la celda) y
  mejor unión de pedacitos sueltos (las líneas de movimiento de la flecha). Genera `Flecha_mundo.png` (14 px) y
  `Flecha_combate.png` (~34 px) con su `.tres` (animación `Volar`).
- **Combate**: el arquero dispara una flecha real: sale del arco en el frame en que suelta la cuerda, vuela hasta el héroe
  y el daño se aplica al llegar.
- **Combate**: el enemigo **reacciona cuando el héroe le pega** (animación `Bloqueo`): el guerrero bloquea con el escudo y
  el arquero acusa el golpe (tira de herido). Si el golpe lo mata, pasa directo a `Muerte`.
- Verificado en el juego: tamaños en mundo y combate, vuelo de la flecha, daño al impactar y reacción al golpe.


### 2026-10-12 (3) — Vista previa en el editor + tamaño del arquero
- **El editor ahora muestra a los enemigos igual que el juego** (`enemigo.gd` es `@tool` solo para la vista previa):
  pies en su lugar y orientación de `mira_a_la_derecha`. Antes ambas cosas se aplicaban recién al jugar, por eso el arquero
  de Pantalla5 se veía mirando a la izquierda en el editor y los enemigos se ubicaban "a ojo" mal.
- **Enemigos que se caían de las tablas**: las tablas son plataformas de una vía; si el cuerpo del enemigo arranca metido
  en la tabla, la atraviesa. Con la vista previa correcta alcanza con apoyar los pies del sprite sobre la tabla.
  Arquero de Pantalla2 subido a (21, -20): queda sobre la tabla colgante más baja.
- **Arquero del mismo tamaño que el guerrero**: antes medían lo mismo de alto pero el arquero (erguido y flaco) se veía
  mucho más chico. Ahora usa la misma escala de dibujo que el guerrero: 29 px en el mundo y 82 px en combate.
- `offset_pies` pasó de `EstadoJuego` a `Enemigo.offset_pies` (el script del enemigo ahora tiene `class_name Enemigo`).


### 2026-10-12 (2) — Orientación de enemigos + arquero en Pantalla2
- Nueva opción **`mira_a_la_derecha`** en el Inspector de cualquier enemigo: hacia dónde mira mientras espera y al
  volver a su lugar (por defecto, izquierda). Conviene apuntarla hacia donde aparece el héroe.
- Arquero de Pantalla5 ahora mira a la derecha (hacia la escalera por donde sube el héroe).
- Nuevo arquero en **Pantalla2** (120, -20): sobre la tabla colgante más baja del andamio de la derecha, lejos de la
  fragua del herrero. Verificado: aparece apoyado y con la orientación correcta.


### 2026-10-12 — Duende arquero
- Tiras de IA del arquero: `arquero_idle.png` (5), `arquero_correr.png` (8, con pasos bien marcados) y
  `arquero_disparo.png` (6: saca la flecha, la carga, tensa, suelta con el arco vacío, baja el arco).
- `armar_duende.py` → **`armar_enemigos.py`**: sirve para cualquier enemigo (config `ENEMIGOS`). Une al frame
  más cercano los pedacitos sueltos (ej. líneas de movimiento del disparo). Volvió la provisoria "caída".
- **Cada enemigo lleva sus sprites de combate** (`frames_combate`) y si ataca a distancia (`ataque_a_distancia`).
  `EstadoJuego.iniciar_combate` los guarda y `combate.gd` muestra al enemigo correcto. El arquero dispara desde su lugar.
- **Posesión** según el enemigo vencido (`EstadoJuego.frames_poseido`).
- Offsets de pies calculados por código (`Enemigo.offset_pies`); se quitaron los offsets fijos de las escenas
  (de paso se corrigió medio píxel de desfase del duende).
- Nueva escena `arquero.tscn` (hereda de `enemigo.tscn`). Primer arquero en **Pantalla5** (-200, -92): rellano de arriba
  a la izquierda, donde termina la escalera (posición elevada, pensando en que después dispare).
- Mismo comportamiento que el guerrero en el plataformero (territorio, persigue, combate al tocar). Verificado en el juego:
  mundo, combate (sprites y disparo sin embestida), regreso al duende con sus sprites y posesión del arquero.


### 2026-10-10 (2) — Territorio del enemigo
- Posiciones de enemigos ajustadas a mano por el usuario en Pantalla7, 8 y 9 (se respetan; no tocar).
- **La zona de detección ahora es un territorio fijo** alrededor de la posición inicial (antes viajaba con el enemigo,
  así que nunca se "salía" de ella). Más chica: 112x40 (antes 180x48).
- Nuevo estado `ESPERANDO`: al salir el jugador del territorio, el enemigo se queda quieto mirándolo `tiempo_espera`
  segundos (2 por defecto) y después vuelve. Si el jugador vuelve a entrar mientras espera o regresa, lo persigue de nuevo.
- Al volver se acomoda exacto en su posición inicial. Se quitó `distancia_perder_interes`.
- Ajustables por enemigo en el Inspector: `tamano_zona_deteccion`, `tiempo_espera`, velocidades, `tiempo_alerta`.


### 2026-10-10 — Muerte y Bloqueo + ubicación de enemigos
- Tiras de IA nuevas integradas: **Muerte** (8 frames, termina tirado en el piso) y **Bloqueo** (5 frames, un solo escudo
  y chispa). Se borraron las versiones provisorias (caída por rotación y destello).
- Enemigo derrotado: ahora cae hasta apoyarse en el piso antes de quedarse quieto (antes quedaba flotando ~6 px).
- **Enemigos reubicados** con criterio (pisos anchos, custodiando algo, separados, sin enemigos en zonas seguras):

  | Pantalla | Posición | Qué hace |
  |---|---|---|
  | 1 (inicio) | (195, 125) | cuida el cofre de abajo a la derecha |
  | 2 (herrero) | — | zona segura |
  | 3 | (-135, -72) | cuida los 3 cofres del piso de arriba |
  | 4 | (40, 128) | pasillo entre las dos puertas |
  | 5 | (60, 2) | rellano central entre las escaleras |
  | 6 | — | sala de plataformas con pinchos (el desafío es el salto) |
  | 7 | (0, 128) | piso de abajo de las celdas, entre las cajas (lejos de la lámpara) |
  | 8 | (-160, 128) y (158, 128) | bloque de celdas: 2 guardias separados (antes 4 en fila, uno caía fuera del mapa) |
  | 9 | (40, 128) | piso de abajo (antes en una tabla colgante chica) |
  | Secretas S1–S4 | — | salas de premio |

  Verificado en el juego: los 8 aparecen apoyados en el piso; persecución y paso a combate siguen funcionando.


### 2026-10-09 (4) — Tamaño del duende + enemigo en la pantalla inicial
- Duende del plataformero achicado de 28 a 23 px de alto: mismo tamaño que el héroe (42 px × 0,556).
- Nuevo enemigo en **Pantalla1** (`Enemigos/Enemigo`, posición 195,125): abajo a la derecha,
  cuidando el cofre, lejos del punto de inicio del jugador. Probado: detecta, persigue y entra a combate.


### 2026-10-09 (3) — Duende con tiras generadas por IA
- Los intentos anteriores convirtiendo la hoja jpg dibujada se veían mal (borrosos, cara al revés,
  mancha marrón a tamaño chico). Se descartaron (`generar_duende.py`, `convertir_hoja_enemigo.py`).
- Nuevas tiras hechas con IA, todas mirando a la izquierda, fondo magenta: Idle (5), Correr (8), Ataque (5).
- `Herramientas/armar_duende.py`: quita el magenta sin borde, separa frames, iguala la escala entre
  tiras, reduce con promedio, paleta común (preservando el tajo y los ojos) y alinea por los pies.
- **Provisorias** (hasta tener sus tiras): Muerte = el Idle cayendo de espaldas (rotación);
  Bloqueo = destello y paso atrás; Escudo/Descanso = Idle; Escudo Correr/Salto = Correr; Ataque Correr = Ataque.
- Combate: el duende se muestra a escala 1 (antes 1.6). Verificado en el juego: mundo, persecución, combate y posesión.

### 2026-10-09 — Enemigo duende + detección y persecución
- Primera conversión de la hoja del duende a la grilla del héroe (reemplazada luego, ver arriba).
- `enemigo_sprite_frames.tres` tenía un mapeo de frames incorrecto (p. ej. "Muerte" solo usaba la fila 11).
- **Enemigo reescrito** como `CharacterBody2D` con máquina de estados:
  `QUIETO → ALERTA → PERSIGUIENDO → (VOLVIENDO) → EN_COMBATE`, y `DERROTADO`.
  - `ZonaDeteccion` (Area2D invisible): si el jugador entra, el enemigo hace una pausa corta y lo persigue (ver cambio 2026-10-10 (2)).
  - `ZonaContacto` (Area2D chica): al tocar al jugador se inicia el combate.
  - `DetectorBorde` (RayCast2D): no se cae de las plataformas.
  - Parámetros exportados: velocidades, tiempo de alerta, distancia, no caerse.
- **Entrada a combate centralizada** en `EstadoJuego.iniciar_combate()` con fundido a negro
  (`cambiar_escena_con_fundido`). La vuelta de combate a `Main` también usa el fundido.
- **ID de enemigo automático**: si `id_enemigo` queda vacío se usa la ruta del nodo.
  Antes los 4 enemigos de Pantalla8 compartían el id `enemigo_pantalla1`, así que al vencer a uno quedaban todos muertos.
- Probado ejecutando el juego: detección, persecución, freno en borde y paso a combate funcionan.

## Diseño: escalera infinita (propuesta, a definir con el equipo)

Pantalla especial con la cámara siguiendo al jugador (no fija por pantalla) y dos tramos de escalera IDÉNTICOS
uno a continuación del otro. Un Area2D "Bucle" a mitad del tramo 2: al cruzarla, jugador y cámara se mueven
exactamente `-desplazamiento` (la distancia entre el tramo 1 y el 2) en el mismo cuadro (`camera.reset_smoothing()`),
así queda en el mismo punto del tramo 1 sin que se note. Un contador de vueltas decide cuándo se apaga el bucle y la
escalera "termina" (o una condición: objeto, palanca, caminar para atrás). Bajando, otro Area2D en el tramo 1 lo devuelve.



Prioridad alta (afectan cómo se juega):
- [ ] **Resumen para el equipo**: sumar la sección "Detalle técnico" (memoria, derrota, posesión, enemigos, combate,
      paneles, menú, sprites) al PDF y a la página compartida (https://claude.ai/artifact/L139ER3NbDWewCmSwfCVTv).
- [x] **Vida en combate** (2026-11-30): `combate.gd` arranca con 100 de vida fija e ignora la vida real del jugador
      (`90 + constitucion*10`). La vida perdida en combate tampoco vuelve al plataformero. Ahora que el mundo no se
      destruye, el combate puede leer y devolver la vida directamente del nodo del jugador.
- [x] **Mejoras del herrero no llegan al combate** (2026-11-30): `combate.gd` lee `bonus_arma_guardado`, `fuerza_guardada`,
      `bonus_armadura_guardado` y `resistencia_guardada`, que no existen en `EstadoJuego` → siempre valores por defecto.

Arquero:
- [ ] Ubicar los arqueros junto a cofres (hoy: Pantalla2 sobre las tablas, Pantalla5 bajo el cofre colgante).
- [x] (2026-11-30) El combate se cierra y se vuelve al plataformero; si justo al volver hay otro enemigo tocándote, arranca otro
      combate al instante (sumar un par de segundos de invulnerabilidad al volver).

Prioridad media (completan el juego):
- [ ] Menú principal / pantalla de título y menú de pausa.
- [ ] Guardado de partida (hoy todo vive en memoria y se pierde al cerrar).
- [ ] Música propia de combate y sonidos del duende.
- [ ] Todos los enemigos tienen la misma vida (100) y daño (10): parametrizarlos por enemigo (ej. más fuertes en Pantalla8).
- [ ] El enemigo no usa "Bloqueo" en combate (podría bloquear a veces y reducir el daño).

Prioridad baja / prolijidad:
- [ ] Tira de **Correr** con poco movimiento de piernas (parece deslizarse); regenerar con pasos marcados.
- [ ] Tiras opcionales para Escudo, Salto y Descanso (hoy reusan Idle/Correr; solo se ven con el héroe poseído).
- [ ] Archivos `*.tmp` del editor commiteados (siguen en el repo) → agregar `*.tmp` al `.gitignore` y `git rm --cached`.
- [ ] Archivos que ya no se usan (del juego original; decidir con el equipo): `Sprites/Enemigos/EnemigosSprites.png`,
      `Sprites/Habilidades/TableroFinal.png`, `Sprites/Habilidades/HabilidadBloqueada.png`, `Audio/Caminar.wav`
      (nunca se usó), `Sprites/Plataformero/LlaveFaltante.png`, `Sprites/Tileset/Tileset1.png`.
- [ ] `Sprites/Enemigos/EnemigosSprites.png` (placeholder viejo) y `Herramientas/fuentes/duende_hoja.jpg` ya no se usan.
- [ ] README casi vacío (agregar controles, cómo correrlo, créditos de assets).

## Prompt para las tiras (IA de imágenes)
Adjuntar: imagen del duende (`fuentes/duende_referencia.webp`) + la fila del héroe de esa animación.
Pedir: pixel art, una fila de N frames, **todos mirando a la izquierda**, mismo tamaño y misma línea
de pies, sin antialias, contorno oscuro de 1 px, **fondo magenta plano #FF00FF**, sin texto ni grilla.
Guardar en PNG (no jpg) en `Herramientas/fuentes/`.

## Menú principal: próximos pasos (etapa 2)
- [ ] Pestaña **Crónica** con las estadísticas reales del héroe (vida, esquirlas, llaves, constitución, fuerza...).
- [ ] **Continuar** cuando exista el guardado de partida (y mostrar en qué pantalla quedó).
- [ ] **Menú de pausa** con el mismo estilo de libro (Esc en el juego): continuar, opciones, volver al menú.
- [ ] Pestañas Mapa y Reliquias: solo si el juego llega a tener esos sistemas.
- [ ] Pedir al amigo el `key-art.png` original sin las flechas de carrusel.

## Ventana de combate: lo que falta
- [ ] Retratos dibujados para las placas (hoy recortes del sprite). Los íconos ya son definitivos.
- [ ] Ajustar el equilibrio jugando (vida, daño, enfriamientos en `kits_combate.gd`; ritmo del bot en `combate.gd`).

## Próximo enemigo: duende chamán (en diseño)
- Referencia: `Herramientas/fuentes/chaman_referencia.webp` (mira a la DERECHA: pedir que lo espejen).
- Hechas: `chaman_idle.png` (5) y `chaman_hechizo.png` (6, el orbe se forma en la mano y se lanza).
- [ ] **Rehacer Correr**: `chaman_correr_FONDO_NEGRO_rehacer.png` salió con fondo NEGRO (el script sólo saca el magenta;
      con fondo negro se borraría también el contorno) y casi sin movimiento de piernas. Pedir 8 frames, fondo #FF00FF.
- [ ] `chaman_herido.png` (4) · [ ] `chaman_muerte.png` (8) · [ ] `chaman_orbe.png` (4, proyectil aparte)
- [ ] Opcionales: `chaman_impacto.png` (4, explosión) y `chaman_especial.png` (6, habilidad propia en combate).
- [ ] Implementarlo (kit de combate, comportamiento en el plataformero) cuando estén al menos Idle, Hechizo, Orbe y Muerte.

## Zombi: opcionales pendientes
- [ ] `zombi_levantarse` (6): que esté tirado en una cripta y se levante al acercarte.
- [ ] `zombi_mordisco` (6): animación propia para el Mordisco (hoy usa la de Ataque).

## Próximo enemigo: esqueleto de la cripta (en diseño)
- Referencia: `Herramientas/fuentes/esqueleto_referencia.webp` (de frente/derecha: pedir que mire a la IZQUIERDA).
  Esqueleto con dos espadas oxidadas y taparrabos. Cuerpo a cuerpo, sin proyectil.
- Misma estatura que el duende guerrero (adjuntar `tira_idle.png` como referencia de altura).
- Tiras: `esqueleto_idle` (5), `esqueleto_correr` (8), `esqueleto_ataque` (5), `esqueleto_herido` (4),
  `esqueleto_muerte` (8); opcionales `esqueleto_bloqueo` (4) y `esqueleto_rearmarse` (6). Íconos: `iconos_esqueleto.png`.

## Próximo enemigo: araña de la cripta (en diseño)
- Referencia: `Herramientas/fuentes/arana_referencia.webp` (vista de frente: pedir de PERFIL mirando a la IZQUIERDA).
  Araña gigante negro-violácea, ojos brillantes, colmillos. Más baja y ancha que un duende.
- Tiras: `arana_idle` (5), `arana_caminar` (8), `arana_ataque` (5, mordida), `arana_herido` (4), `arana_muerte` (8);
  opcionales `arana_escupir` (6) + proyectil `arana_telarana` (4), y `arana_bajar` (6, baja del techo colgada de un hilo).
- Al armar sus hojas: alto propio más bajo que el de los duendes (definir en `armar_enemigos.py`).
- Íconos: `iconos_arana.png`.

## Ideas próximas
- Más tipos de enemigo reutilizando la misma grilla y el script de conversión.
- Que cada enemigo pase sus stats (vida, daño, sprite) al combate vía `EstadoJuego`.
