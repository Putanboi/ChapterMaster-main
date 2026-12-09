# Propuesta de fix: disposicion y compras de activos externos (fork Indomitus)

Documento de trabajo interno. NO forma parte del juego ni debe copiarse a `datafiles/`,
`scripts/` u `objects/` como contenido del juego. Se conserva en `docs/` como referencia
historica.

Fecha de elaboracion: 2026-12-02.
Base de trabajo: fork local `Otros Forks (NO TOCAR TODAVIA)/Chapter-Master-1.5-Adeptus-Indomitus-main`
(`refs/remotes/indomitus/main`, `d7d2023874c745f0d1652f87546f17b54dc5abb0`), mas el parche local del
usuario del crash de dibujo (`grid_draw_unit`, `_x`/`_y` -> `_cx`/`_cy`).
Alcance: solo `scripts/scr_trade/scr_trade.gml`, `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml`
y `scripts/macros/macros.gml`. No toca el combate ni el grid.

## Estado y alcance vigente

Este documento conserva una propuesta historica de coste de disposicion con suelo; no es
una especificacion aprobada para implementar. La decision posterior para la Auxilia esta
en `PLAN_IMPLEMENTACION_AUXILIA.md`: la disposicion solo abre el acceso a la leva, y la
compra de Guardsmen no la reduce. No se debe implementar `alter_disposition_floored` para
la leva.

La nota final del usuario expresa preferencia por no cobrar disposicion en las compras y
por conservar los requisitos actuales. Por ello, la regla de coste con suelo de esta
propuesta queda superada como politica de compra: no implementar el helper ni los costes
de disposicion descritos abajo para Guardsmen, Leman Russ o Basilisk. Los cambios de
limites de compra que solicita esa nota son un trabajo posterior y no estan especificados
en este documento.

---

## 0. Resumen

El problema no es el numero, es que **la disposicion hace dos trabajos a la vez**:

1. Es el **permiso**: el umbral por encima del cual una faccion te abre una opcion de su pantalla de
   comercio (`scr_trade.gml:459-462`, `if (trader_disp < trade_disp) { _option.disabled = true; }`).
2. Es el **precio**: lo que pierdes por lo que te llevas (`scr_trade.gml:134`, `:148`, `:166`).

Pagar el precio con el permiso es lo que cierra la puerta por la que has pagado. La propuesta
separa las dos cosas:

- La **disposicion es permiso**. Ninguna compra puede dejar a una faccion por debajo del umbral que
  le concede el acceso a lo que acaba de comprar.
- El **precio va en requisicion**, que es la moneda con la que ya se paga todo lo demas del comercio
  y que se puede reconstruir jugando.
- El coste de una compra es **por lote**, nunca por unidad.

Con eso, la Auxilia sigue siendo masiva y barata de conseguir (requisition y ya), la compra de
material de guerra deja de ser un impuesto permanente y el umbral sigue significando algo: te dice
si esa faccion te prestara material pesado.

---

## 1. Diagnostico

### 1.1 La tabla de precios y umbrales (estado actual)

`scr_trade.gml:473-508` define los umbrales, `scr_trade.gml:134`, `:148` y `:166` los costes.

| Compra | Faccion | Umbral | Coste en disposicion | Precio en requisicion |
|---|---|---|---|---|
| Guardsman | Governor (2) | 35 | -1 por cada 200 | 0.5 por guardsman (levy plana) |
| Skitarii | AdMech (3) | 25 | ninguno | 15 por unidad (worth) |
| Techpriest | AdMech (3) | 55 | ninguno | 450 por unidad (worth) |
| Minor Artifact | AdMech (3) | 40 | ninguno | 250 por unidad (worth) |
| Leman Russ | AdMech (3) | 40 | **-1 por tanque** | 300 por unidad (worth) |
| Basilisk | AdMech (3) | 50 | **-1 por pieza** | 400 por unidad (worth) |

Los precios en requisicion salen de `relative_trade_values` (`scr_trade.gml:3-35`), que alimenta
`calculate_trader_trade_value` (`:655`) y de ahi el calculo de `deal_chance` (`:757`). La levy de
Guardsmen tiene su propia regla: si la requisition ofrecida cubre `ceil(num * 0.5)`, el trato es
seguro (`:811-819`).

### 1.2 El caso que muerde: el AdMech arranca justo en su propio umbral

- `scr_creation.gml:397`: `disposition[eFACTION.MECHANICUS] = 40 + ((cooperation - 5) * 2);`
  Con cooperation 5 (valor por defecto) el AdMech arranca en **40**.
- `scr_trade.gml:485`: el Leman Russ pide **40**.
- `scr_trade.gml:148`: comprar un Russ cuesta **-1**.

Resultado: comprar un solo Leman Russ deja al AdMech en 39 y la opcion se desactiva sola en la
siguiente visita (`scr_trade.gml:459-462`). El jugador pierde el acceso por haber ejercido el
acceso, y como no hay forma de recuperarlo por el paso del tiempo (ver 1.5), la compra de un tanque
es un tijeras: o no lo compras, o pierdes el privilegio de comprar mas.

El Basilisk es peor: su umbral es 50, o sea **10 puntos por encima** de donde arranca el AdMech.
Solo se desbloquea con cooperation 10 (`40 + (10 - 5) * 2 = 50`) o con una cadena de favores.

### 1.3 Solo tres de los seis mercenarios externos cobran disposicion

Los Skitarii, los Techpriests, los Crusaders, las Hermanas, los Hospitaleros y los Rangers pasan por
la rama generica de mercenarios (`scr_trade.gml:167-176`), que **no cobra disposicion**: se pagan con
requisition y viajan en convoy. Unicamente la levy de Guardsmen, el Leman Russ y el Basilisk cobran
disposicion, y de los tres solo los dos ultimos cobran **por unidad**.

Es decir: el mismo mercenario (un vehiculo pesado) se puede pedir como Skitarii, como caballero o
como Leman Russ, y segun por donde entres lo pagas en moneda o en favor. La incoherencia es
justamente la que molesta al jugador.

### 1.4 El coste se aplica despues de los rasgos del capitulo

`alter_disposition` (`scr_diplomacy_helpers.gml:41-47`) pasa el valor por
`chap_data.calc_final_disp_value` (`scr_ChapterTraits.gml:406-424`), que aplica un modificador
aditivo y uno multiplicativo. Un rasgo con `mult > 1` **multiplica el coste**: pedir 10 Leman Russ
puede costar 20 puntos de disposicion en vez de 10. El coste, por tanto, tampoco es estable: depende
de la build del capitulo.

### 1.5 La disposicion no se recupera sola

`alter_disposition` solo hace `clamp(..., -100, 100)`. No hay deriva por turno para el Imperium ni
para el AdMech: comprobados todos los sitios donde se asigna `disposition[...]` (`obj_controller/
Alarm_5.gml`, `obj_controller/Create_0.gml`, `obj_controller/Step_0.gml`, `obj_ncombat/Alarm_5.gml`,
`obj_ncombat/Alarm_7.gml`) y todas las llamadas a `alter_disposition`. El unico `scr_turn*` del fork
es `scr_turn_first.gml`, que es el primer turno de la campana, no un tick por turno.

La recuperacion existe, pero es de evento y no de reloj:

| Fuente | Ganancia | Fichero |
|---|---|---|
| Audiencia (dialogo) | +1 a +30 segun el tema | `scr_dialogue.gml:826-829`, `:1394`, `:2006-2140` |
| Regalos | +2 mas modificadores | `scr_gift_items.gml:176` |
| Limpiar un planeta (AdMech) | +10 | `obj_ncombat/Alarm_5.gml:533` |
| Fin de cruzada penitente | +20 (Imperium), +15 (AdMech) | `obj_controller/Alarm_5.gml:385-388`, `:413-416` |
| Fin de inquisicion | +2 | `obj_ncombat/Alarm_7.gml:379` |

Son fuentes que compiten con el tiempo del jugador y que exigen ganar un planeta o hacer una audiencia.
Un punto de disposicion perdido por comprar un Russ no se recupera en un turno: se recupera
conquistando.

### 1.6 La escala del problema

- 2000 Guardsmen: -10 de disposicion (1 por 200).
- 1 Leman Russ: -1 de disposicion.
- 10 Leman Russ (el maximo): -10 de disposicion.
- 5 Basilisk (el maximo): -5 de disposicion.

Una fuerza de 2000 hombres cuesta lo mismo en favor que una compania de 10 tanques, y ambas
consumen un cuarto del rango de la faccion (la escala va de -100 a 100). El coste es
proporcional a la cantidad, no al valor, y eso es lo que lo hace insostenible.

---

## 2. Regla propuesta

1. **La disposicion es permiso, no precio.** Ninguna compra puede dejar a una faccion por debajo del
   umbral que le concede el acceso a lo que acaba de comprar.
2. **El precio va en requisicion.** Es la moneda que ya usa el resto del comercio y la unica que se
   puede reconstruir jugando.
3. **El coste de disposicion es por lote.** Un pedido grande tiene que doler mas que uno pequeno,
   pero no tiene que doler *por unidad*.

---

## 3. Cambios concretos

### Cambio 1: un helper de coste con suelo (permiso != precio)

Nuevo, en `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml`, junto a `alter_disposition`:

```gml
/// @desc Applies a disposition change that cannot take the faction below _floor.
///       The threshold that opens a trade option is permission, not currency: paying
///       for war materiel must never close the door the purchase just used. The floor
///       only ever holds a value down, it never raises a disposition that already sits
///       below the threshold.
/// @param {real} faction The faction whose disposition changes.
/// @param {real} alter_value The change to apply, negative to spend favour.
/// @param {real} _floor The lowest value the result may take.
function alter_disposition_floored(faction, alter_value, _floor) {
    var _chap_data = obj_ini.chapter_data;
    alter_value = _chap_data.calc_final_disp_value(faction, alter_value);
    var _current = obj_controller.disposition[faction];
    obj_controller.disposition[faction] = clamp(max(_current + alter_value, min(_floor, _current)), -100, 100);
}
```

Notas de implementacion:

- El suelo se calcula como `min(_floor, _current)`: si la faccion ya esta por debajo del umbral
  (porque el umbral subio, o porque otro drain la bajo), el suelo **no la sube**. El helper nunca
  regala disposicion.
- Los modificadores de rasgo (`calc_final_disp_value`) se siguen aplicando antes del suelo, asi que
  un rasgo que multiplica el coste sigue notandose, pero nunca puede empujar por debajo del umbral.
- Se usa `var _chap_data` en vez de la asignacion sin `var` que usa `alter_disposition` (`chap_data =`),
  para no dejar una variable de instancia colgada en el objeto que llama.

### Cambio 2: la levy de Guardsmen no puede cerrar la puerta del Governor

`scripts/scr_trade/scr_trade.gml:130-134`:

```gml
// Space Marines commandeering Imperial Guard is frowned upon since the
// Heresy and the reign of Goge Vandire, so the Sector Governor's regard dips
// with the size of the levy: about 1 per 200 raised (so a full 2000 costs 10),
// floored at one so even a token request costs a little standing. The levy can
// spend the Governor's standing down to the threshold that opens this very
// option, never below it: the price of raising the levy must not revoke the
// permission to raise it.
alter_disposition_floored(diplomacy_faction, -max(1, round(_opt.number / 200)), _opt.disp);
```

`_opt.disp` es el umbral de la opcion, que `new_demand_buttons` ya guarda en el boton
(`scr_trade.gml:445`, `disp: trade_disp`), asi que no hace falta pasar ningun dato nuevo.

Efecto: con el Governor en 50, comprar 2000 Guardsmen baja a 40 (10 puntos, igual que ahora); la
segunda levy baja de 40 a 35 y la tercera ya no cuesta nada, porque el suelo es 35. El umbral deja
de ser una trampa y pasa a ser el suelo del gasto.

### Cambio 3: Leman Russ y Basilisk se pagan en requisicion, no en favor

`scripts/scr_trade/scr_trade.gml:146-148`:

```gml
// Handing over sacred war materiel costs the forge world some regard, one
// point per three tanks and one per purchase, floored at the threshold that
// opens this option: a full order stings, but it can never take the threshold
// away. The bulk of the price is requisition, in relative_trade_values.
alter_disposition_floored(diplomacy_faction, -max(1, ceil(_opt.number / 3)), _opt.disp);
```

`scripts/scr_trade/scr_trade.gml:166`:

```gml
// The Adeptus Mechanicus part with a Basilisk only grudgingly: one point of
// regard per two pieces and one per purchase, floored at the threshold that
// opens this option. The bulk of the price is requisition, in
// relative_trade_values.
alter_disposition_floored(diplomacy_faction, -max(1, ceil(_opt.number / 2)), _opt.disp);
```

Y el precio en requisicion sube para cargar con la parte que se ha movido
(`scripts/scr_trade/scr_trade.gml:22-26`):

```gml
"Leman Russ": 400,
// A Basilisk had no entry here at all; the worth calculation is guarded by
// struct_exists, so missing entries contribute 0 and Basilisks negotiated as
// free once the 50-disposition gate was passed.
"Basilisk": 500,
```

### Cambio 4 (opcional, solo si se quiere): el umbral del Basilisk

El Basilisk exige 50 de disposicion al AdMech y el AdMech arranca en 40. Con el suelo de los cambios
anteriores el problema deja de ser mortal (el precio ya no lo consume), pero el Basilisk sigue siendo
inalcanzable en una partida normal. Dos salidas:

- **Recomendada**: dejar el umbral en 50 y tratarlo como lo que es, material pesado que solo sale
  con cooperation alto o con varios favores ganados. No cambia nada del codigo.
- **Alternativa**: bajar el Basilisk a 45, que sigue estando por encima del umbral del Leman Russ (40)
  y por encima del punto de partida (40), y deja el material pesado como una banda entre 40 y 50.

---

## 4. Los numeros y de donde salen

| Numero | Origen |
|---|---|
| 1 punto de disposicion = 100 de requisition | Regla interna del fork: la levy de Guardsmen cuesta 1000 de requisition (0.5 x 2000) y 10 puntos de disposicion (1 por 200), o sea 100 de requisition por punto |
| Leman Russ: +100 de requisition (300 -> 400) | El coste en disposicion pasa de 1 punto por tanque a 1 por cada 3, o sea se renuncia a 2/3 de punto por tanque (unos 67 de requisition con la tasa de 100 por punto). El precio sube 100, no 67, para no abaratar la compra: el total pasa de 400 a 433 de requisition equivalentes |
| Basilisk: +100 de requisition (400 -> 500) | Mismo criterio: el coste pasa de 1 punto por pieza a 1 por cada 2, se renuncia a medio punto por pieza (50 de requisition) y el total pasa de 500 a 550 de requisition equivalentes |
| Leman Russ: 1 punto por cada 3 tanques | El maximo por pedido es 10 (`:485`); a 1 por tanque costaba 10 puntos, la cuarta parte de la escala. A 1 por 3 el pedido maximo cuesta 4 |
| Basilisk: 1 punto por cada 2 piezas | El maximo por pedido es 5 (`:486`); a 1 por pieza costaba 5 puntos, a 1 por 2 son 3 |
| Suelo = el umbral de la opcion | Es el dato que ya viaja en `_opt.disp`; no hace falta inventar otra constante |
| 100 de requisition por punto | Es un precio de MAYORISTA: el AdMech valora tu requisition a 0.6 (`scr_trade.gml:766-768`), asi que en la practica el punto de disposicion le cuesta al jugador unos 167 de requisition. El ajuste de 100 deja el peso en el lado barato, que es donde se quiere que este |

Ninguno de estos numeros cambia un umbral de acceso ni el precio en requisicion de los mercenarios
que no cobran disposicion (Skitarii 15, Techpriest 450, Hermanas 40, Hospitaleros 75, Rangers 100).

---

## 5. Lo que NO cambia

- Los **umbrales**: 35 del Governor, 25/40/55/40/50 del AdMech, 25/40/60 de la Inquisicion, 40/45 de
  la Iglesia. Un umbral sigue significando "necesitas que me respeten para esto".
- El **precio en requisicion** de Skitarii, Techpriest, Artifacts menores, Crusaders, Hermanas,
  Hospitaleros, Rangers, Licencias y Exterminatus.
- La **regla plana de la levy** (`scr_trade.gml:811-819`): 0.5 de requisition por guardsman y trato
  seguro si la requisition ofrecida cubre la levy.
- El **sistema de audiencias, regalos y misiones** que recupera disposicion.
- El **calculo de `deal_chance`**, los multiplicadores de rasgo y el clamp `[-100, 100]`.

## 6. Alternativas consideradas y descartadas

| Alternativa | Por que no |
|---|---|
| Reactivar `obj_ncombat` durante el grid (PR #6 del autor) | No es un fix de disposicion y despierta la logica vanilla de combate mientras dura el grid. Queda fuera de este documento |
| Subir la disposicion inicial del AdMech (40 -> 45) | Arregla el caso del Leman Russ pero no el caso general: el coste por unidad seguiria siendo una trampa en cualquier otra faccion y con cualquier otro umbral |
| Dejar el coste por unidad y anadir una deriva de +1 por turno | La deriva castiga al jugador por jugar largo (todo el mundo recupera igual) y hace que la disposicion deje de decidir nada. Es un cambio de balance mucho mayor que el problema que resuelve |
| Sistema de "credito" de favores (la disposicion gastada se recupera al ganar favor) | Es la solucion mas limpia a largo plazo, pero introduce estado nuevo en 4 sitios (creacion, combate, diplomacia, trade) y mas superficie de bugs. Se deja como posible segunda iteracion |
| Cobrar todo en requisition y borrar el coste de disposicion | Pierde el sabor "el material de guerra de la Forja cuesta confianza", que es justo lo que el autor quiso contar en `scr_trade.gml:146-147` |

## 7. Verificacion de la propuesta original (historica)

Los pasos siguientes verifican el diseno antiguo con coste de disposicion y suelo. Como
ese diseno fue descartado por la nota final del usuario, no deben usarse como criterios de
aceptacion de la Auxilia ni como autorizacion para implementar esos costes.

El fork trae el cheatcode `dep` (`obj_controller/Step_0.gml:88-92`), que pone todas las
disposiciones en 100: sirve para colocar cualquier caso de prueba sin tener que jugar hasta el
estado que interesa.

1. Crear un capitulo con cooperation 5 (AdMech en 40, Governor en 50).
2. Trade con el AdMech: comprar 1 Leman Russ. La disposicion debe quedar en **40** (suelo), no en 39,
   y la opcion debe seguir activa en la siguiente visita.
3. Con el cheat `dep` (AdMech en 100), comprar 10 Leman Russ: la disposicion debe bajar a 96
   (1 punto por cada 3, con suelo en el umbral) y no mas.
4. Trade con el Governor: comprar 2000 Guardsmen con el Governor en 50 -> debe bajar a 40.
   Repetir con el Governor en 40 -> debe bajar a 35 (suelo) y la opcion debe seguir activa.
5. Comprobar que la requisition pagada por los Russ y los Basilisk ha subido (400 y 500 de worth) y que
   el calculo de `deal_chance` sigue mostrando el mismo estilo de mensaje.
6. Comprobar con un capitulo con rasgo de multiplicador de disposicion que el coste se multiplica pero
   no baja del suelo.

## 8. Decisiones y seguimiento

Las alternativas de esta propuesta quedan resueltas por la respuesta final del usuario:

1. **Coste de compra:** no cobrar disposicion. Se descarta el suelo y cualquier coste de
   disposicion por unidad o por lote.
2. **Requisitos:** conservar los requisitos actuales, incluido el gate de 50 para el
   Basilisk. No se propone bajar ese umbral.
3. **Recuperacion de disposicion:** no se cambia en este trabajo; al no cobrarla en las
   compras, el modelo de recuperacion queda fuera del alcance.
4. **Limites de compra:** revisar por separado los topes de cada unidad para permitir
   compras en lote, en especial Techpriests y Skitarii. Este documento no especifica ese
   cambio.

## Lo que dice el jugador profesional de 1200 turnos

1. Me quedo con un sistema que no cobre disposicion
2. Los requisitos de disposcion se quedan igual
3. Habra que modificar el numero limite para cada unidad, me molesta que sean tan pocos en algunos casos, personalmente quisiera poder comprar en bulk unidades como techpriest o skitariis, pero ese soy yo