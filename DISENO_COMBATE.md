# ReHero: propuesta de diseño (jugador, combate y jefe)

> Borrador para discutir con el equipo, 2026-11-30.
> **Actualización 2026-12-02**: las secciones 2 y 3 (turnos, Inspiración, estados y eventos) ya están
> programadas con los cambios de abajo. Ver el registro en `STATUS.md`.
>
> Cómo quedó el turno (análisis del combate de Swords and Souls + correcciones del equipo):
> - Tu turno es una ventana corta (1,5 s) para encadenar habilidades; el **básico cierra el turno**.
> - El turno se **extiende** con combos (+0,5 s y +10% de daño por habilidad encadenada) y **aturdiendo** al
>   rival (pierde su turno). No hay esquivas ni bloqueos automáticos ni flechas gratis.
> - Cada cuerpo tiene 3 habilidades y más adelante sus propios rasgos (más críticos, veneno, telarañas...).
>   Las mejoras del herrero y la lámpara son del **alma**, así se conservan al cambiar de cuerpo.
>
> **Actualización 2026-12-02 (2)**: ventana 2,5 s (+0,75 s por combo); nada pausa el combate; la Inspiración es
> un brillo blanco sobre el personaje (sin cartel) y los eventos salen arriba con un **rombo de acciones**
> (izquierda = defensiva, derecha = ofensiva, abajo/arriba = especial). Mínimo 2 s entre Inspiración y evento.
> Donde abajo dice "se congela todo" o "0,8 s", vale lo de esta nota.
> Se basa en el GDD (v1.0) y en cómo funciona hoy el código (`combate.gd`, `kits_combate.gd`).
> Va en orden: 1) dividir `jugador.gd`, 2) críticos e Inspiración, 3) eventos en mitad del combate y
> 4) jefe. Cada paso usa lo que deja armado el anterior.

---

## 1. Dividir `jugador.gd` (608 líneas)

### Qué se recomienda en Godot

Un script que hace de todo es difícil de leer y de tocar sin romper otra cosa. En Godot se suelen
usar dos ideas, muchas veces juntas:

- **Máquina de estados (FSM)**: el personaje está en **un solo estado a la vez** (quieto, en el aire,
  escalando, curándose...) y cada estado decide qué inputs escucha y a qué estado pasa. Esto reemplaza
  la cadena de `if estado_x and not estado_y and not estado_z...` que tiene hoy `_physics_process`
  (hay 10 banderas booleanas: `estado_atacando`, `estado_herido`, `estado_muerto`, `estado_aterrizando`,
  `estado_escalando`, `estado_curando`, `estado_bloqueando_impacto`, `estado_transicionando`...).
  Se puede armar de dos formas:
  - **Con `enum` dentro del script**, igual que hace `enemigo.gd` (`enum Estado {...}` + `match`).
  - **Con un nodo por estado** (`Estados/Quieto`, `Estados/Aire`...), cada uno con `entrar()`,
    `salir()` y `fisica(delta)`. Es el patrón más conocido en tutoriales (GDQuest, por ejemplo), pero
    suma muchos archivos chicos.
- **Composición con nodos hijos ("componentes")**: lo que no es "estado" se saca a nodos hijos con su
  propio script, y el jugador sólo los coordina. Por ejemplo, la vida o el escudo.

### Propuesta para ReHero

Mantener la identidad del proyecto: **FSM con `enum`, como el enemigo**, y sacar 4 componentes.

```
Jugador (CharacterBody2D)          jugador.gd (~200 líneas): enum Estado + match + movimiento
├── Salud        salud.gd          hp, stats (constitución...), recibir_danio, curar, fijar_vida,
│                                  gracia, señal vida_cambiada
├── Escudo       escudo.gd         usos (3), recarga, bloqueo de impactos, señal escudo_cambiado
├── Ataque       ataque.gd         espadazo / proyectil del cuerpo poseído, hitbox_espada
├── Interaccion  interaccion.gd    interactivo_cercano, banners flotantes
└── (Sprite, hitboxes y áreas de daño como hoy)
```

Estados: `QUIETO, CORRIENDO, EN_EL_AIRE, ATERRIZANDO, ESCALANDO, ATACANDO, CURANDO, BLOQUEANDO_IMPACTO,
HERIDO, MUERTO, TRANSICION`.

Cuidados:
- Las **señales y métodos públicos** que usan otros scripts no cambian de nombre (`vida_cambiada`,
  `aplicar_cuerpo()`, `caer()`, `revivir()`, `recalcular_stats()`, `esquirlas_alma`, `llaves`...). El
  jugador los reenvía a su componente, así el HUD, la lámpara, el herrero y `EstadoJuego` no se enteran.
- Los `@export` de la escena se mueven al componente que corresponde, así que hay que reasignarlos en
  `jugador.tscn` (los sonidos, shaders y hitboxes). Conviene hacerlo en una sola pasada y probar todo el
  plataformero: salto con coyote time, escaleras, atravesar tablas, escudo, curación, muerte y posesión.
- Hacerlo **antes** de sumar Inspiración y eventos, porque esos sistemas van a pedir estados nuevos
  (por ejemplo "aturdido").

---

## 2. Críticos e Inspiración

### Qué dice el GDD y cómo encaja hoy

El GDD pide turnos de 1 s con una ventana de 0,33 s. Hoy el combate usa **turnos con ventana de 4 s**
(3 s el enemigo), que se siente bien y ya está probado. **La propuesta mantiene las ventanas actuales** y
suma la Inspiración encima. Si después se quiere ir al ritmo del GDD, sólo cambian las constantes
`DURACION_VENTANA*`.

### Mecánica

Al empezar el ataque básico automático de cualquiera de los dos, se tira la **Inspiración**:

- Probabilidad base **15%** (constante `PROB_INSPIRACION`). Más adelante la puede subir la Agilidad,
  como dice el GDD. Hoy la Agilidad no hace nada y se deja así por ahora.
- Si sale, aparece un cartel con un destello y un "ding", y hay **0,6 s** para apretar una tecla
  (nuevas acciones en el Input Map: `critico` = **X**, `esquiva` = **C**, como en el GDD).

| Turno | X | C | No apretar |
|---|---|---|---|
| Propio | **Crítico**: el básico hace 150% | **Maniobra**: guardia gratis hasta el próximo turno rival | Básico normal |
| Enemigo | **Error crítico**: recibís el golpe al 150% y quedás **aturdido** (perdés tu próxima ventana) | **Esquiva perfecta**: el golpe hace 0 | Golpe normal |

- El bot enemigo **no** usa Inspiración (es una mecánica del jugador). Los jefes pueden tener ataques
  que la fuerzan.
- Número flotante amarillo y grande, con "¡CRÍTICO!", cuando el golpe es crítico.

### Estados nuevos de combate (los necesitan Inspiración, eventos y jefe)

Hoy existe `defensa = {true: "", false: ""}` (guardia y evasión). Se suma un diccionario de **estados
con duración en turnos** para cada lado:

| Estado | Efecto | Lo usan |
|---|---|---|
| `aturdido` | Pierde su próxima ventana (sólo hace el básico, o ni eso) | Error crítico, eventos, golpe de escudo del jefe |
| `expuesto` | Todo golpe que recibe es crítico | Eventos, jefe que falla un ataque |
| `furia` | +25% de daño | Eventos |
| `anclado` | No puede esquivar ni recibir Inspiración | Telaraña (evento de la araña) |

Quemadura, veneno y silencio (del GDD) entran después con la misma estructura.

---

## 3. Eventos en mitad del combate

### Cómo funcionan

1. Al **empezar un turno** (desde el turno 3), se tira un **12%** de chance de evento.
   Máximo **2 por combate** y al menos 3 turnos entre uno y otro.
2. Se filtran los eventos cuyos **requisitos** se cumplen y se elige uno al azar según su **peso**.
3. **El combate se congela**: se frenan los enfriamientos, la barra de la ventana y el bot.
4. Aparece el cartel del evento arriba al centro y el **rombo de acciones** (↑ ↓ ← →) con 1 a 4 opciones.
5. Hay **1,5 s** para elegir (el GDD dice ~1 s; arrancar con 1,5 y ajustar probando, la constante es
   `DURACION_EVENTO`). Si no se elige nada, se aplica la opción `"por_defecto"` del evento.
6. Se aplican los **efectos** y el combate sigue.

### Cómo se programan (igual que `kits_combate.gd`)

Un archivo de datos `Escenas/Combate/eventos_combate.gd` con un diccionario `EVENTOS`. Agregar un
evento no requiere tocar `combate.gd`:

```gdscript
"resbalon": {
	"texto": "¡%s resbaló!",                       # %s = nombre del enemigo
	"peso": 10,
	"requisitos": {"enemigo_no": ["arana"]},       # la araña no resbala
	"por_defecto": "abajo",
	"opciones": {
		"arriba": {"texto": "Atacar",       "efectos": [["golpe", 1.0, true], ["estado", "enemigo", "aturdido", 1]]},
		"abajo":  {"texto": "Recuperarte",  "efectos": [["curar_pct", 0.05], ["defensa", "jugador", "guardia"]]},
	},
},
```

**Requisitos** posibles (se combinan, todos deben cumplirse):
`enemigo` / `enemigo_no` (lista de kits), `cuerpo` (kit que poseés), `vida_jugador_menor` /
`vida_enemigo_menor` (fracción), `turno_minimo`, `enemigos_vencidos_min`, `una_vez` (en toda la partida),
`flag` (una variable de historia en `EstadoJuego`).

**Efectos** posibles (una lista corta que se reusa en todos los eventos):
`golpe` (multiplicador y si es crítico), `danio_jugador`, `curar_pct`, `defensa` (guardia o evasión),
`estado` (lado, estado, turnos), `reiniciar_enfriamientos`, `esquirlas` (+ o -),
`terminar_combate` (resultado), `flag` (para la moral y los finales del GDD).

### Eventos generales (cualquier enemigo)

| Evento | Requisito | ↑ | ↓ | Por defecto |
|---|---|---|---|---|
| **¡Tu enemigo resbaló!** | no araña | Atacar: crítico + aturdido 1 turno | Recuperarte: +5% vida y guardia | ↓ |
| **Un hueco en su guardia** | — | Atacar: golpe crítico | Prepararte: tus habilidades se recargan | nada |
| **El suelo cede** | — | Saltar atrás: esquiva el próximo golpe | Aguantar: los dos reciben 8 de daño | ↓ |
| **Polvo en los ojos** | — | Cubrirte: guardia | Atacar a ciegas: 50% crítico / 50% fallás y quedás expuesto | ↑ |
| **Te tiembla el pulso** | tu vida < 30% | Respirar: +15% vida, pero perdés tu próxima ventana | Apretar los dientes: furia 2 turnos | ↓ |
| **Grito de guerra** | turno ≥ 4 | Gritar: el enemigo queda aturdido 1 turno | Concentrarte: Inspiración segura el próximo turno | nada |
| **Esquirlas en el piso** | — | Juntarlas: +5 esquirlas, pero te pega gratis | Ignorarlas | ↓ |
| **El enemigo duda** | vida enemigo < 25% | Rematar: golpe crítico | Perdonarlo: ganás sin posesión y +1 de nobleza (flag para los finales) | ↑ |

### Eventos especiales (con requisitos)

| Evento | Requisito | Opciones |
|---|---|---|
| **El zombi tropieza con sus tripas** | enemigo zombi | ↑ Pisarlo: aturdido 2 turnos · ↓ Alejarte: guardia |
| **Sus huesos se desarman** | enemigo esqueleto, vida < 50%, una vez por combate | ↑ Patear el cráneo: golpe x2 crítico · ↓ Esperar: **se rearma y recupera 20** (usa la tira `Levantarse`, que ya existe) |
| **El escudo se le traba** | enemigo guerrero | ↑ Golpear el escudo: pierde su guardia (Muro de Hierro) el resto del combate · ↓ Rodearlo: queda expuesto 1 turno |
| **La telaraña te enreda** | enemigo araña | ↑ Cortarla: perdés tu ventana · ↓ Forcejear: 50% te liberás / 50% quedás anclado 2 turnos |
| **Te reconoce como uno de los suyos** | poseés un cuerpo del mismo tipo que el enemigo | ↑ Engañarlo: queda expuesto 2 turnos · ↓ Traicionarlo: golpe crítico y -1 de nobleza |
| **Tu fama te precede** | 3 o más enemigos vencidos | ↑ Intimidar: el enemigo pega 20% menos el resto del combate · ↓ Desafiarlo: furia para los dos |

Los flags de nobleza dejan preparado el sistema de finales A, B y C del GDD sin hacer nada más por ahora.

---

## 4. Combate de jefe

> **2026-12-03**: lo que sigue fue la primera propuesta. Lo programado (beta) es la versión acordada
> con el usuario: ver `STATUS.md` (2026-12-03) y `Escenas/Combate/Malakor/jefe_malakor.gd`.

### Qué jefe

El mapa actual son las catacumbas, o sea **la Necrópolis**. El jefe del GDD para esa región es
**Malakor, el Lord Esqueleto**, y ya hay un esqueleto y un guerrero esqueleto con sus tiras de sprites,
así que el estilo está resuelto. Hay que generar sus tiras con `armar_enemigos.py` (más grande: ~1,5 veces
el héroe en combate).

### Fases adaptadas a lo que existe

El GDD pide cosas que todavía no hay: el cuerpo de Orco Guerrero (es de la Ciénaga), el Pergamino de
Trueno y una habilidad de barrido. La adaptación:

- **Fase 1 (100% a 60%): Escudo heráldico.**
  - Los **básicos hacen 0**. Sólo dañan las habilidades y los **ataques fuertes** (mult ≥ 1,5), que
    "rompen la guardia". El Escudazo del guerrero esqueleto poseído hace el doble.
  - Cada 3 turnos, **Golpe de escudo**. Se anuncia con un cartel ("¡Malakor alza su escudo!") y el
    rombo muestra **"¡Esquivar!" en una dirección al azar** (QTE, como Grimgor en el GDD). Si acertás,
    Malakor queda **expuesto** 2 turnos. Si fallás, quedás **aturdido** y perdés tu ventana.
- **Fase 2 (menos de 60%): Muralla de huesos.**
  - Evento forzado: "¡Malakor destruye su escudo e invoca una muralla de huesos!".
  - Aparece una **segunda barra**, la Barrera, con 4 esqueletos de 25% cada uno. Mientras haya barrera,
    los golpes le pegan a ella y no a Malakor.
  - Malakor ataca **1 vez más por cada esqueleto vivo** (con daño bajo por golpe para que sea justo).
  - Los **ataques fuertes funcionan como barrido**: dañan a todos los esqueletos a la vez. Así no hace
    falta inventar el pergamino todavía.
- Al ganar: **no se puede poseer** (o sí, como premio final, a decidir). Queda marcado para no volver a
  aparecer (ya lo hace `enemigos_derrotados`).

### Cómo se programa

- Un kit más en `KITS` (`"malakor"`) con `"jefe": "res://Escenas/Combate/Malakor/jefe_malakor.gd"`.
- Una clase base `jefe_combate.gd` con "ganchos" que `combate.gd` llama si el kit tiene jefe:
  `al_empezar_turno(turno)`, `modificar_danio_recibido(habilidad, danio)`, `al_cambiar_vida(fraccion)`,
  `elegir_accion()` (reemplaza al bot común). Cada jefe sólo sobrescribe lo que necesita. Grimgor,
  Valerius y el Rey Demonio salen igual más adelante.
- Los anuncios y QTE del jefe **usan el mismo rombo de los eventos**, por eso los eventos van antes.
- En el mundo: una pantalla nueva como **arena del jefe** al final de las catacumbas (después de la
  Pantalla 9), con una puerta que se cierra al entrar, música propia y una lámpara antes.

### Orden de trabajo sugerido

1. Dividir `jugador.gd` (FSM + componentes).
2. Estados de combate (aturdido, expuesto, furia, anclado) + Inspiración y críticos.
3. Rombo de acciones + sistema de eventos + 8 generales + 6 especiales.
4. Base de jefe + Malakor (lógica primero, con sprites provisorios del guerrero esqueleto agrandados).
5. Sprites de Malakor, arena, música y ajuste de dificultad.

### Decisiones abiertas para el equipo

- ¿Mantenemos las ventanas de 4 s o vamos al ritmo del GDD (1 s / 0,33 s)?
- En el GDD las habilidades son del espíritu y la raza sólo da bonus pasivos. Hoy cada cuerpo tiene su
  propio kit. ¿Lo cambiamos o queda como está?
- ¿Malakor se puede poseer al vencerlo?
