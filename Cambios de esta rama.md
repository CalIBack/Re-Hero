# Cambios de esta rama

Resumen de todo lo trabajado en esta rama de **Re-Hero** (Godot 4.7, GL Compatibility), desde el combate por
turnos nuevo hasta la v15. El detalle fino, con fechas y qué se verificó en cada paso, está en `STATUS.md`.

## Combate por turnos

- **Turnos con ritmo**: tu turno es una ventana de 2,5 s para encadenar habilidades. El básico cierra el turno.
  Cada habilidad encadenada suma tiempo y +10% de daño (combo). Aturdir al rival le saca su turno.
- **Nada pausa el combate**: todo corre a la vez para premiar la multitarea.
- **Inspiración**: el personaje brilla un momento. Espacio da un crítico de ataque y Shift una defensa perfecta;
  apretar a destiempo en el turno rival se castiga. Desde la v15 la **Agilidad** sube la chance.
- **Eventos en mitad del combate** (`eventos_combate.gd`, guiados por datos): un rombo arriba con opciones
  (WASD o clic). Defensivas a la izquierda, ofensivas a la derecha y especiales abajo/arriba.
- **Estados**: aturdido, expuesto, furia, anclado, veneno, sangrado y quemadura.
- **Kits por cuerpo** (`kits_combate.gd`): caballero, zombi, esqueleto, guerrero esqueleto, araña, duende y arquero,
  con 3 habilidades cada uno. Los proyectiles (flecha, telaraña) se ven en el combate.
- **Vida compartida** con el plataformero, y las mejoras del herrero y de la lámpara llegan al combate.
- **Pociones y pergaminos** (de Slix) en las 6 ranuras, con enfriamiento por tipo. Desde la v15 la **Inteligencia**
  los potencia y a veces evita que se gasten.
- **HUD de combate** con el estilo del menú principal: placas con retrato, barras de vida, cartel de turno y
  botones con enfriamiento.
- **Posesión**: al ganar, un solo cartel pregunta si poseés el cuerpo y muestra sus 3 habilidades. El cuerpo
  anterior queda tirado en el mapa.
- **Música de combate**: DungeonBG suena en todos los combates; los jefes pueden traer la suya.

## Jefe Malakor (Necrópolis)

- Base para jefes `jefe_combate.gd` (ganchos) + `Malakor/jefe_malakor.gd`.
- **Furia 3→1** y Golpe de escudo (aturde, el suelo erupciona).
- **Fase 1**: escudo contra básicos. **Fase 2** (<60%): muro de 5 esqueletos; cada uno ataca y cae uno cada 10%.
- **Orden de muerte** cada 2 turnos: con un cuerpo de esqueleto te resistís; con otro cuerpo te oponés.
- En combate se ve **1,6 veces más grande** (`"escala_combate"` en su kit). Tiene **fondo propio** (`MalakorBG.png`)
  y su **música** (`MalakorBM.mp3`, a -6 dB).
- En su sala (Pantalla10) espera quieto y el combate arranca al pasar la mitad.

## Mundo y plataformero

- **Enemigos de las catacumbas**: zombi, esqueleto, guerrero esqueleto y araña. Tienen territorio y persiguen;
  la araña y el arquero disparan. Al tocarte arranca el combate, y el mundo no se destruye: se pausa y se oculta.
- **Cadáveres**: los enemigos vencidos y los cuerpos que dejás al poseer quedan donde cayeron, también al guardar
  y cargar. Tienen el cartel **BannerPoseer** (`Interactivos/Cadaver/cadaver.gd`); la reposesión va en `interactuar()`.
- **Registro de posesiones** (v15): `EstadoJuego.cuerpos_poseidos` guarda los tipos de cuerpo poseídos alguna vez
  y `corrupcion()` dice cuántos son. Se guarda en la partida y es la base del jefe final y de los finales.
- **Derrota**: pantalla "HAS CAÍDO". Revivís en la última lámpara perdiendo el 50% de las esquirlas.
- **Gracia de 2 s** al volver de un combate.
- **Salas 11 y 12 (escalera infinita)**: la cámara sigue al jugador y la gravedad es **x5** con tope de caída, para
  que no atraviese los escalones. Al pasar la `Mitad` de la 12 volvés al mismo escalón de la 11 sin que se note;
  después de 3 vueltas se puede bajar.
- **Sala 13 (abismo)**: a medida que avanzás a la derecha la sala se oscurece y se vuelve transparente, y al volver
  se aclara.
- Todo lo de estas salas se ajusta en el Inspector del nodo Main, en el grupo "Escalera y abismo".

## Menús

- **Menú principal** con forma de libro animado.
- **Pausa** (Esc) con continuar, guardar, cargar, opciones y salir.
- **Guardado** en 3 ranuras con miniatura.
- **Opciones**: audio (general, música y efectos), video (resolución, pantalla completa y V-Sync) y controles
  reasignables.
- **La Fragua (herrero)**: mejora arma y armadura, y los nombres cambian según el cuerpo que poseés.
- **Slix**: vende pociones y pergaminos, con descuentos por confianza. El inventario se abre con TAB.
- **Subir de nivel (lámpara)**: el menú tiene el estilo de la fragua, con llamas animadas y las 8 stats en dos
  columnas. El precio sale del nivel, así no se reinicia al cargar.
- La música se pausa mientras están abiertos Slix, la herrería o la lámpara.

## Stats (v15)

| Stat | Efecto |
|---|---|
| Constitución | +10 de vida máxima por punto |
| Resistencia | potencia la armadura |
| Fuerza | +10% de daño en combate por punto |
| Agilidad | +2% de chance de Inspiración por punto |
| Sabiduría (antes Percepción) | -4% al costo de subir de nivel por punto |
| Inteligencia | +8% al efecto de pociones y pergaminos, y +5% de chance de no gastarlos, por punto |
| Suerte | +2,5% al valor de las esquirlas por punto |
| Carisma | -4% en el herrero y en Slix por punto |

Los precios bajaron: la lámpara y el herrero arrancan en 8 esquirlas y suben x1,35 por nivel (antes 10 y x1,5).
Los números están en `estado_juego.gd` (sección "efectos de las stats"), `lampara_menu.gd` y `herrero_menu.gd`.
Las partidas viejas pasan la Percepción a Sabiduría solas.

## Herramientas para probar

- **F10**: menú de trucos (solo en el editor). Incluye invencible, sin enfriamientos, turno sin límite, vida,
  esquirlas, objetos, ganar, Malakor al 50%, forzar evento o Inspiración, y aparecer o pelear contra cualquier enemigo.
- **F9**: modo dios. Volás, atravesás paredes y también podés atacar.
- `Herramientas/armar_enemigos.py` arma las hojas de sprites a partir de las tiras con fondo magenta.

## Orden y prolijidad

- Una carpeta por enemigo en `Escenas/Combate/` y en `Sprites/Enemigos/`.
- Filtro Nearest en todo, sin `*.tmp` ni `print` de depuración en la lámpara.

## Pendiente

- Música ambiental del mapa: el mapa quedó sin música hasta que llegue la nueva.
- Reposeer cuerpos fuera de combate: el cartel ya está, falta la acción.
- **Señor de las Tinieblas** (jefe final): la propuesta de habilidades e IA está en `DISENO_TINIEBLAS.md`.
  Los sprites fuente están en `Herramientas/fuentes/tinieblas/`.
- Finales según la corrupción.
