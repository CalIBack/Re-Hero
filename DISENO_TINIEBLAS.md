# Señor de las Tinieblas — propuesta para discutir

Es el jefe final, hecho de oscuridad pura. Toma las formas que **el jugador poseyó alguna vez**
(`EstadoJuego.cuerpos_poseidos`, ya registrado desde la v15). Cuantas más formas tiene, más fuerte es.

## Escala con la corrupción

N = `EstadoJuego.corrupcion()`, la cantidad de tipos de cuerpo distintos que poseyó el jugador.
En la Necrópolis puede ir de 0 a 4: zombi, esqueleto, guerrero y araña.

- Vida: 300 + 80·N.
- Daño base: 11 + 2·N.
- Formas disponibles: el **Caballero corrupto** siempre, más una forma por cada cuerpo poseído.

Con N = 0 es un duelo contra tu propia sombra, y con N = 4 es una pelea larga que cambia de forma todo el tiempo.

## Formas y habilidades

Cada forma usa las 3 habilidades del cuerpo original en versión oscura, con +15% de daño. Los sprites de las
formas están en `Herramientas/fuentes/tinieblas/Sprites corruptos/`.

| Forma | Básico | Fuerte | Utilidad |
|---|---|---|---|
| Caballero corrupto (siempre) | Tajo Sombrío | Golpe Hueco (x2, aturde) | Escudo de Sombra (guardia) |
| Zombi corrupto | Zarpazo | Embestida (x1,8) | Mordisco (roba el 50% de la vida) |
| Esqueleto corrupto | Doble Tajo | Danza de Huesos (x1,9) | Espadas Cruzadas (guardia) |
| Guerrero corrupto | Estocada | Escudazo (x1,7, aturde) | Muro de Hierro (guardia) |
| Araña corrupta | Telaraña (a distancia) | Red Venenosa (veneno 3 turnos) | Trepar (esquiva) |

Además tiene 3 habilidades propias que puede usar desde cualquier forma:

1. **Transformación**: cambia a otra forma con las tiras de `Transformaciones/` (caballero, sombra y la forma
   nueva). Gasta su ataque extra de ese turno.
2. **Eco del Alma**: repite contra vos la última habilidad que usaste, con la mitad del daño.
3. **Reclamo del Alma** (evento, como la Orden de muerte de Malakor): sale un rombo "¡TU ALMA LE PERTENECE!".
   Si acertás, RESISTÍS y le sacás vida; si fallás, te roba vida. Aparece cada 3 turnos, y con N alto cada 2.

## IA: puntaje por jugada

En cada turno suyo evalúa **todas** las habilidades de **todas** sus formas que no estén en enfriamiento, les
pone un puntaje y elige la mejor. Si la mejor es de otra forma, primero se transforma. Así no hace falta una IA
distinta por forma: con más formas simplemente tiene más opciones.

Puntaje de cada habilidad (los pesos irían en el kit para ajustarlos jugando):

- Base: el básico 1, el fuerte listo 3 y la utilidad 1.
- Si tiene poca vida (<40%): +3 a la curación o al robo de vida, y +2 a guardia o esquiva.
- Si vos tenés un crítico listo o estás en Inspiración: +2 a guardia o esquiva.
- Si podés aturdirlo este turno (tenés el fuerte listo): +2 a lo que aturde, para ganarte de mano.
- Si ya estás envenenado: -3 al veneno. Si sos esqueleto (inmune): -10.
- Contra tu cuerpo: +1 a lo que te hace más daño según tu kit, y -2 a la forma igual a la tuya.
- Si usó esa habilidad en el turno anterior: -2, para que no repita.
- Un poco de azar: ±0,75.

Cambiar de forma cuesta, porque resta 1 al puntaje de la mejor jugada de otra forma, así no cambia en todos
los turnos. Por debajo del 50% y del 25% de vida se transforma sí o sí y gana "furia" por 1 turno.

## Finales (a definir)

Idea: 0 cuerpos da el final puro (el caballero vuelve a ser él), 1 o 2 dan un final gris y 3 o más el final
oscuro (el caballero se convierte en el nuevo Señor de las Tinieblas). Se elige con `EstadoJuego.corrupcion()`.

## Preguntas abiertas

- ¿Las formas de duende y arquero existen? No hay sprites corruptos de ellos.
- ¿Te sirve la lista de habilidades oscuras o querés habilidades propias por forma?
- ¿Cuántos finales hay y con qué cortes?
