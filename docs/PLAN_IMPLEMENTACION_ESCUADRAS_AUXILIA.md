# Plan de implementacion: escuadras de la Auxilia y compra por escuadras

## 0. Ficha del documento

| Campo | Valor |
|---|---|
| Estado | Implementado. Pendiente de prueba en runtime. |
| Alcance | Escuadras de la Auxilia (10 guardias + 1 sargento) y compra de infanteria por escuadras |
| Base | Rama `Auxilia`, HEAD `46b8c390b` ("Parte 1") |
| Documentos relacionados | `docs/PLAN_IMPLEMENTACION_AUXILIA.md` (fases 1 a 10 cerradas), `docs/INFORME_REVISION_POST_IMPLEMENTACION_AUXILIA.md` (H2 y H3 abiertos), `docs/PROPUESTA_VEHICULOS_GUARDIA.md` (fase 11, vehiculos) |
| Fuera de alcance | Vehiculos de la Guardia, regiones planetarias, grid de combate, transporte de infanteria |
| Convenciones | `docs/CODE_STYLE.md`, `docs/GML_REFERENCE.md` |

### 0.1 Decisiones cerradas en este plan

La numeracion es local a este documento (E) para no mezclarla con la de la propuesta de
vehiculos (D), que tiene su propio juego de decisiones.

| # | Decision | Resolucion | Justificacion |
|---|---|---|---|
| E1 | Unidad de compra | **Solo escuadras completas**. La compra de guardias sueltos desaparece | Una escuadra son 10 guardias y 1 sargento. El bono "1 sargento por cada 10 guardias" pasa a ser la estructura de la escuadra y deja de ser un `floor()` en la compra |
| E2 | Precio del sargento | **Incluido y gratis**. La escuadra vale 2.5 de trade | Coherente con el fork Indomitus (el sargento va de regalo) y con la regla ya cerrada de la Auxilia. El sargento no aporta aura, ordenes ni buffs, asi que no tiene premium |
| E3 | Techo por trato | **200 escuadras** (500 de requisicion) | Es el mismo techo actual en cabezas: 2000 guardias. No cambia la economia, cambia la granularidad |
| E4 | Minimo de la escuadra | **8 guardias (max 10) + 1 sargento (max 1)** | Con min 8 la escuadra aguanta dos bajas y se rellena sola desde el pool. Con min 10 se disuelve a la primera baja y deja un remanente que no puede volver a formar escuadra |
| E5 | Plaza de veteran | **"Veteran Guard" con max 1 dentro del tipo de escuadra**, min 0 | Al promover a veteran el rol cambia y la escuadra perdia a un guardia. Con la plaza de veteran la escuadra no se rompe al promover |
| E6 | Columna de formacion | **"hire"**, no una columna "guardsman" | No existe una columna "guardsman" en el sistema de formacion. Ademas todos los roles de la Auxilia van a `bat_hire_column` por narices (`scr_roster.gml:673-675`), asi que la columna ficticia solo servia para romper el desplegable de la UI |

### 0.2 Decisiones heredadas que este plan sustituye o confirma

| Decision heredada | Origen | Efecto aqui |
|---|---|---|
| 1 sargento por cada 10 guardias comprados | Plan de la Auxilia, decision 5 | **Sustituida** por E1 y E2: el sargento viaja con la escuadra |
| `GUARD_REQUISITION_PER_HEAD 0.25` | `scripts/macros/macros.gml:22` | **Sustituida** por el valor de escuadra (2.5). La macro por cabeza deja de usarse en el calculo de compra |
| `GUARD_TRADE_MAX 2000` (cabezas) | `scripts/macros/macros.gml:24` | **Sustituida** por `GUARD_SQUAD_TRADE_MAX 200` (escuadras) |
| Comprar no resta disposicion | Plan de la Auxilia | Confirmada: la compra no altera la disposicion |
| El sargento no da ordenes, buffs ni aura | Plan de la Auxilia | Confirmada: estar en escuadra no activa nada de eso |
| La veterania es solo por XP sobrevivida | Plan de la Auxilia | Confirmada: sin cambio |
| Disposicion 35 como permiso, no como consumo | Plan de la Auxilia | Confirmada: el gate sigue siendo 35 y no se consume |

## 1. Estado de partida

### 1.1 Lo que ya existe (commit `46b8c390b`)

- La Auxilia como faccion interna: roles `Guardsman`, `Guard Sergeant` y `Veteran Guard`
  (`scripts/scr_roster/scr_roster.gml:805-808`).
- La compra de infanteria contra el Imperium (faccion 2) con gate de disposicion 35
  (`scripts/scr_trade/scr_trade.gml:422`) y override de probabilidad
  (`scripts/scr_trade/scr_trade.gml:732-759`).
- El sargento como bono de compra (`scripts/scr_trade/scr_trade.gml:99-101`).
- La veterania por XP (`scripts/scr_roster/scr_roster.gml:819-834`,
  `scripts/scr_promote/scr_promote.gml:9`).
- Retratos de guardia y sargento.

### 1.2 Lo que hay sin commitear ahora mismo (trabajo de Codex)

| Fichero | Cambio |
|---|---|
| `datafiles/main/squads/base_squads.json:68-84` | Tipo nuevo `guardsman_squad`: Guardsman max 10 min 10, Guard Sergeant max 1 min 1, `formation_options: ["guardsman"]`, `base: "tactical"` |
| `scripts/scr_company_order/scr_company_order.gml:111-120` | Bucle que crea escuadras de 10 + 1 a partir del pool sin escuadra |

Este plan asume que ese trabajo se conserva como base y se corrige. No se descarta
ninguna de las dos partes.

### 1.3 Hallazgos de la revision que este plan toca

| Hallazgo | Estado | Como lo trata este plan |
|---|---|---|
| H2: el override de `calculate_deal_chance` solo mira `_other_demand` | Abierto | Fase 2. El override pasa a contar escuadras y ademas se corrige para que no se anule en cuanto hay otra demanda u oferta en la misma pantalla |
| H3: los Guardsmen salen duplicados en el panel HEADQUARTERS | Abierto | No lo arregla este plan. Es un problema del panel de gestion, no de las escuadras |
| Rango de la Auxilia: la escuadra no tiene columna real | Nuevo | Fase 1, corregido con E6 |

## 2. Objetivo y reglas del sistema

1. Una escuadra de la Auxilia son **10 guardias y 1 sargento**.
2. La escuadra es la **unidad de compra**: no se compran guardias sueltos.
3. La escuadra es la **unidad de formacion**: el jugador no reagrupa a mano, el sistema
   forma escuadras completas y rellena las que estan incompletas.
4. La escuadra es la **unidad de despliegue**: en la vista de escuadra se ven sus miembros.
5. El sargento **no** da ordenes, buffs ni aura. Es un miembro mas con mas experiencia
   inicial (`datafiles/data/unit_stats.json:208-258`: Chainsword, Laspistol, Flak Armour).
6. Comprar **no** resta disposicion y **no** consume el gate de 35.
7. La escuadra **no** usa el sistema de loadout de escuadra de Astartes: cada miembro
   conserva el equipo de su plantilla (`datafiles/data/unit_stats.json:259-309`: Lasgun,
   Bayonet, Flak Armour).

## 3. Modelo de escuadra

### 3.1 Definicion del tipo

`datafiles/main/squads/base_squads.json`, tipo `guardsman_squad`:

| Rol | min | max | Comentario |
|---|---|---|---|
| Guardsman | 8 | 10 | E4 |
| Guard Sergeant | 1 | 1 | El sargento es obligatorio: una escuadra sin sargento no es escuadra |
| Veteran Guard | 0 | 1 | E5, min 0 porque no todas las escuadras tienen veteran |

`type_data`:

| Campo | Valor | Motivo |
|---|---|---|
| `display_data` | `"Guardsman {squad_name}"` | El marcador se resuelve en `scripts/scr_initialize_custom/scr_initialize_custom.gml:1612,1665` y da "Guardsman Squad" (o "Pack" o "Clave" segun el progenitor) |
| `formation_options` | `["hire"]` | E6. "hire" es una columna real: es la que usa de facto la Auxilia |
| `base` | `"tactical"` | Es lo que hace que una escuadra no vacia no se vacie al reordenar la compania (`scripts/scr_company_order/scr_company_order.gml:91-92`) |
| `class` | `["troop"]` | El resto de tipos lo llevan. `add_type_data` solo lo copia si existe (`scripts/scr_squads/scr_squads.gml:254-269`) |

### 3.2 Por que min 8 y no min 10

`update_fulfilment` (`scripts/scr_squads/scr_squads.gml:344-416`) rellena la escuadra
desde el pool hasta el max **antes** de comprobar el min. Con min 8:

- La escuadra pierde 1 o 2 guardias y sigue viva.
- La siguiente compra repone los huecos: el relleno ocurre antes de formar escuadras
  nuevas (`scripts/scr_company_order/scr_company_order.gml:80-94` frente a `111-120`).
- Con min 10, en cambio, la escuadra se disuelve a la primera baja
  (`scripts/scr_company_order/scr_company_order.gml:91-92` llama `empty_squad_to_index`) y
  sus 9 supervivientes vuelven al pool, donde no pueden volver a formar escuadra porque
  no llegan a 10. Ese remanente se queda para siempre.

Con min 8 el remanente maximo es de 7 guardias mas 1 sargento, y las compras siguientes
lo absorben. El remanente es un estado esperado, no un fallo: se documenta aqui para que
no se lea como un olvido.

### 3.3 Ciclo de vida

| Momento | Que pasa |
|---|---|
| Compra | Se anaden 10 Guardsman y 1 Guard Sergeant al pool de la compania 0 y se llama a `scr_company_order(0)` |
| Formacion | El pool con 8 o mas guardias y 1 o mas sargentos genera una escuadra: se cogen hasta 10 guardias y 1 sargento (`create_squad`, `scripts/scr_UnitGroup/scr_UnitGroup.gml:277-407`) |
| Relleno | Las escuadras existentes se rellenan desde el pool antes de formar nuevas (`update_fulfilment`) |
| Disolucion | Si tras el relleno la escuadra sigue por debajo del min, sus miembros vuelven al pool (`empty_squad_to_index`, `scripts/scr_squads/scr_squads.gml:425-435`) |
| Promocion | Un guardia que sube a Veteran Guard pasa a ocupar la plaza de veteran de la misma escuadra (E5) |

### 3.4 Equipamiento

La escuadra **no** lleva `loadout` en el JSON y se crea con `squad_loadout = false`, asi
que `sort_squad_loadout` no se llama y nadie redistribuye el equipo. Cada guardia conserva
el suyo de plantilla. El 20 por ciento de|autoguns (la tirada de `scr_add_man`) se
mantiene.

## 4. Fases de implementacion

### Fase 1: escuadras (implementada)

**Objetivo:** que la Auxilia forme escuadras de 10 + 1 que sobrevivan a las bajas y que
se comporten como escuadras de verdad en la interfaz.

**Ficheros:** `datafiles/main/squads/base_squads.json`,
`scripts/scr_company_order/scr_company_order.gml`, `scripts/scr_squads/scr_squads.gml`,
`scripts/scr_ui_manage/scr_ui_manage.gml`.

**Cambios:**

1. `base_squads.json`, tipo `guardsman_squad`:
   - min de Guardsman a 8 (E4).
   - anadir el rol `"Veteran Guard"` con min 0 y max 1 (E5).
   - `formation_options` a `["hire"]` (E6).
   - anadir `"class": ["troop"]` a `type_data`.

2. `scr_company_order.gml:111-120`, bloque de la Auxilia:
   - La condicion del `while` debe contar **el pool sin escuadra real**, no el total. Hoy
     `index_roles()` indexa `units` sin filtrar por `squad`
     (`scripts/scr_UnitGroup/scr_UnitGroup.gml:160-162`), asi que `role_count` no baja al
     crear la escuadra y el `break` deja guardsmen sin escuadrar cuando sobran guardias
     sin sargento. La forma correcta es pedir el pool con
     `get_from({squadless: true, roles: ["Guardsman", "Guard Sergeant"]})` y exigir 8
     guardias y 1 sargento antes de crear.
   - Fijar `base_company` de la escuadra creada a `co`. `create_squad` hace
     `new UnitSquad(squad_type)` y el constructor deja `base_company = company` con valor
     por defecto 0 (`scripts/scr_squads/scr_squads.gml:219-223`). Funciona solo porque la
     Auxilia vive en la compania 0; si se mueve, las escuadras dejan de rellenarse y de
     disolverse, porque `scr_company_order` solo gestiona las escuadras con
     `base_company == co` (`scripts/scr_company_order/scr_company_order.gml:82-87`).
   - Si `create_squad` devuelve `false` (escuadra no cumplida), la escuadra no se registra
     en `obj_ini.squads` y sus miembros no quedan asignados, porque tanto el registro
     como el `_unit.squad = squad.uid` estan dentro del `if (_fulfilled)`
     (`scripts/scr_UnitGroup/scr_UnitGroup.gml:381-396`). No hace falta limpiar nada,
     pero el bucle debe parar y no reintentar.

3. `scr_ui_manage.gml:579-589`, boton "Make Sgt":
   - `sgt_possible` solo descarta la escuadra de mando, asi que en una escuadra de la
     Auxilia el boton sale activo. `change_sgt` (`scripts/scr_squads/scr_squads.gml:611-625`)
     cambia el rol del seleccionado a "Guard Sergeant" **sin quitar al sargento actual**,
     porque `IsSpecialist(SPECIALISTS_SQUAD_LEADERS)` es falso para "Guard Sergeant" (la
     lista de `scripts/is_specialist/is_specialist.gml:167-172` solo tiene Sergeant y
     Veteran Sergeant de Astartes). El resultado es una escuadra con 2 sargentos, que
     `update_fulfilment` sigue dando por cumplida (`scripts/scr_squads/scr_squads.gml:396-399`
     solo marca `fulfilled = false` por debajo del min).
   - Hay que excluir el tipo `guardsman_squad` de `sgt_possible`.

**Criterios de aceptacion:**

- Con 100 guardias y 10 sargentos comprados en un solo trato, la Auxilia queda con 10
  escuadras de 10 + 1.
- Con 75 guardias y 7 sargentos, quedan 7 escuadras completas y 5 guardias sueltos.
- Al perder 2 guardias de una escuadra, la escuadra sigue existiendo y aparece con 8 + 1.
- Al perder 3, la escuadra se disuelve y sus 7 guardias vuelven al pool.
- El boton "Make Sgt" no aparece en la vista de una escuadra de la Auxilia.
- La escuadra se despliega en la columna "hire" y no en una columna "guardsman".

### Fase 2: compra por escuadras (implementada)

**Objetivo:** que la infanteria de la Auxilia se compre por escuadras y no por guardias
sueltos, con la misma economia actual.

**Ficheros:** `scripts/macros/macros.gml`, `scripts/scr_trade/scr_trade.gml`.

**Cambios:**

1. `scripts/macros/macros.gml`:
   - Anadir `GUARD_SQUAD_VALUE 2.5` (el valor de trade de una escuadra: 10 x 0.25, el
     sargento incluido y gratis, E2).
   - Anadir `GUARD_SQUAD_TRADE_MAX 200` (E3).
   - `GUARD_REQUISITION_PER_HEAD` deja de usarse en el calculo de compra. Se puede borrar
     o dejar como referencia; si se deja, hay que actualizar el comentario.
   - `GUARD_TRADE_MAX 2000` deja de usarse. Se borra o se deja como referencia.
   - `GUARD_SQUAD_SIZE 10` se mantiene: es el tamano de la escuadra y lo usan tanto el
     calculo de compra como el de la formacion.

2. `scripts/scr_trade/scr_trade.gml`:
   - `relative_trade_values` (linea 28): `"Guardsman": GUARD_REQUISITION_PER_HEAD` pasa a
     `"Guard Squad": GUARD_SQUAD_VALUE`. La clave tiene que coincidir exactamente con el
     `data_label` del boton de demanda, porque el calculo de valor busca por esa clave
     (linea 603).
   - Demanda (linea 422): `new_demand_buttons(GUARD_DISPOSITION_GATE, "Guard Squad",
     "merc", GUARD_SQUAD_TRADE_MAX)`. El gate de 35 se mantiene y no se consume.
   - Compra (lineas 95-104): por cada escuadra se anaden 10 `scr_add_man("Guardsman")` y 1
     `scr_add_man("Guard Sergeant")` con `skip_company_order = true`, y despues se llama
     una vez a `scr_company_order(0)`. El `floor(_opt.number / GUARD_SQUAD_SIZE)` actual
     desaparece: el sargento ya no es un bono, es parte de la escuadra.
   - Override de probabilidad (lineas 732-759): pasa a contar escuadras y a comparar con
     `ceil(_squad_num * GUARD_SQUAD_VALUE)`. Ademas se cierra H2: hoy el override solo
     mira `_other_demand` y `_other_offer`, y se anula en cuanto hay otra demanda u oferta
     en la misma pantalla, lo que deja al jugador con una probabilidad imposible de
     predecir. La regla que se quiere es: **la compra de escuadras es un intercambio
     limpio de requisicion**, con probabilidad 100 si la oferta cubre el coste, y sin
     descuentos ocultos.

**Numeros resultantes:**

| Escuadras | Requisicion a ofrecer | Hombres que llegan |
|---|---|---|
| 1 | 3 | 11 |
| 2 | 5 | 22 |
| 4 | 10 | 44 |
| 200 (techo) | 500 | 2200 |

La economia no cambia: hoy 10 guardias cuestan `ceil(10 x 0.25)` = 3 y dan 11 hombres
con el sargento de regalo. Solo cambia la granularidad.

**Criterios de aceptacion:**

- El boton de demanda dice "Guard Squad" y pregunta cuantos quieres.
- No existe forma de comprar guardias sueltos ni sargentos sueltos.
- Poner 1 escuadra en la demanda y ofrecer 3 de requisicion da probabilidad 100.
- Ofrecer 2 da probabilidad 0.
- La disposicion del Imperium no baja por la compra.
- Comprar 4 escuadras deja 44 unidades de la Auxilia, con 4 sargentos.

### Fase 3: limpieza de interfaz (implementada)

**Objetivo:** que la Auxilia no genere controles duplicados ni etiquetas rotas.

**Ficheros:** `scripts/scr_roster/scr_roster.gml`.

**Cambios:**

1. Botones de escuadra duplicados (`scripts/scr_roster/scr_roster.gml:298-318`): las
   unidades con escuadra crean un boton con id = `squad_type()` = `guardsman_squad`,
   mientras que las sueltas crean el pseudo boton `guardsman` (lineas 314-317). Con
   remanentes sueltos salen dos toggles con el mismo texto, y el filtro de unidades los
   separa en dos cubos (linea 121 frente a 129-130). Hay que unificar el criterio para
   que un solo boton cubra toda la Auxilia, de squadless y escuadrada.
2. Consecuencia de la unificacion: el filtro de unidades (lineas 120-132) tiene que tratar
   el rol de la Auxilia antes que el tipo de escuadra, para que un guardia escuadrado se
   puede filtrar por el mismo boton que uno suelto.

**Criterios de aceptacion:**

- En el roster hay un unico boton de la Auxilia, diga lo que diga el pool.
- Activarlo selecciona a todos los guardias y sargentos de la Auxilia.

### Fase 4: validacion

No hay GameMaker ni Igor en este entorno, asi que la validacion es estatica y manual:

| Comprobacion | Como |
|---|---|
| JSON valido | Parseo de `base_squads.json` y `unit_stats.json` |
| ASCII | Comprobacion byte a byte de los ficheros tocados |
| Sin simbolos prohibidos | Revision de guiones, comillas y demas |
| Flujo de compra | Lectura completa de `scr_trade.gml`: demanda, calculo de valor, override, compra |
| Flujo de escuadra | Lectura de `create_squad`, `update_fulfilment`, `empty_squad_to_index` y `empty_squad_to_index` con los numeros nuevos |
| Sin escuadras fantasma | Confirmar que `obj_ini.squads` solo recibe escuadras cumplidas |
| Sin regresion en Astartes | Los cambios de `scr_company_order` y `scr_roster` son compartidos con las escuadras de Astartes: revisar que el bloque de la Auxilia no las toca |

## 5. Inventario de ficheros a tocar

| # | Fichero | Cambio | Fase |
|---|---|---|---|
| 1 | `datafiles/main/squads/base_squads.json` | Tipo `guardsman_squad`: min, veteran, columna, class | 1 |
| 2 | `scripts/scr_company_order/scr_company_order.gml` | Bloque de la Auxilia: pool real, `base_company` | 1 |
| 3 | `scripts/scr_ui_manage/scr_ui_manage.gml` | Excluir `guardsman_squad` de "Make Sgt" | 1 |
| 4 | `scripts/macros/macros.gml` | `GUARD_SQUAD_VALUE`, `GUARD_SQUAD_TRADE_MAX`, limpieza de las macros por cabeza | 2 |
| 5 | `scripts/scr_trade/scr_trade.gml` | Valor, demanda, compra y override | 2 |
| 6 | `scripts/scr_roster/scr_roster.gml` | Unificar el boton de la Auxilia | 3 |

Ficheros que **no** se tocan:

- `datafiles/data/unit_stats.json`: las plantillas de `guardsman` y `guard_sergeant` ya
  tienen equipo y stats.
- `datafiles/data/weapons.json`: no hay arma nueva.
- `scripts/scr_squads/scr_squads.gml`: el sistema de escuadras ya resuelve el relleno, la
  disolucion y el vaciado. Solo se documenta el comportamiento con la Auxilia.
- `scripts/scr_UnitGroup/scr_UnitGroup.gml`: `create_squad` ya sirve para la Auxilia. No
  hace falta tocarlo.
- `scripts/scr_grid_combat/`: no existe en este repo.
- `scripts/scr_trade/scr_trade.gml` del fork Indomitus: es solo lectura.

## 6. Trampas del sistema

Estas son las trampas reales que se han encontrado leyendo el codigo. Ninguna lanza
error: fallan en silencio.

1. **La whitelist de escuadras.** Una unidad con `squad` asignado a un uid que no esta
   en `obj_ini.squads` pierde la escuadra (`scripts/scr_marine_struct/scr_marine_struct.gml:1862-1870`
   devuelve "none").
2. **`base_company` por defecto.** `new UnitSquad(squad_type)` deja `base_company = 0`.
   Solo funciona para la compania 0.
3. **`obj_ini.squads` solo recibe escuadras cumplidas.** El registro esta dentro del
   `if (_fulfilled)`, asi que una escuadra a medias no existe para el resto del juego.
4. **`role_count` cuenta unidades ya escuadradas.** `index_roles()` no filtra por `squad`.
   Cualquier bucle que use ese conteo como condicion tiene que usar el pool sin escuadra.
5. **El exceso no rompe la escuadra.** `update_fulfilment` solo marca `fulfilled = false`
   por debajo del min. Una escuadra con 2 sargentos sigue siendo valida.
6. **El sargento de la Auxilia no es un sargento de Astartes.** No esta en
   `SPECIALISTS_SQUAD_LEADERS`, asi que `change_sgt` no le quita el puesto al sargento
   anterior. Y `role_hierarchy` si lo incluye
   (`scripts/scr_company_order/scr_company_order.gml:204-206`), asi que `determine_leader`
   lo elige como lider de la escuadra y la UI lo muestra como "Squad Leader".
7. **La columna de formacion no se inventa.** El `switch (squad.formation_place)` de
   `scripts/scr_roster/scr_roster.gml:635-654` no tiene caso para una columna nueva: si
   no esta, `col` se queda en 0 y cae al `bat_hire_column` (lineas 656-658). Y todos los
   roles de la Auxilia van a `bat_hire_column` de todos modos (lineas 673-675).

## 7. Riesgos

| Riesgo | Impacto | Mitigacion |
|---|---|---|
| El override de probabilidad se rompe al mezclar con otra demanda | El jugador ve una probabilidad imposible de predecir | Fase 2 lo cierra (H2) y se documenta la regla: intercambio limpio de requisicion |
| La escuadra se disuelve y deja remanente | Guardsmen sueltos que no vuelven a formar escuadra | Es un estado acotado (7 + 1) y documentado en el apartado 3.2. Con min 8 no crece |
| El jugador ya tiene guardias sueltos de antes del cambio | Se quedan sueltos y no se pueden escuadrar | Se pueden absorber con compras nuevas. El cambio de compra es un corte: no se convierte lo que ya esta comprado |
| Un tipo de escuadra nuevo toca el camino compartido de Astartes | Regresion en la reorganizacion de companias | Fase 4: revisar que el bloque de la Auxilia no altera las escuadras de Astartes |
| La UI de escuadra asume el mismo comportamiento que las de Astartes | Botones que no aplican a la Auxilia | Fase 3 y el criterio de aceptacion del boton "Make Sgt" |
| El cambio de compra rompe el guardado | Partidas con guardias sueltos | Es un cambio de balance, no de formato: la partida sigue siendo valida, solo cambia lo que se puede comprar |

## 8. Fuera de alcance

- Los vehiculos de la Guardia (Basilisk, Leman Russ, Chimera). Van en
  `docs/PROPUESTA_VEHICULOS_GUARDIA.md`, con su propia compra por diplomacia contra el
  Adeptus Mechanicus (faccion 3). La infanteria se compra al Imperium (faccion 2), asi que
  no se mezclan.
- El panel HEADQUARTERS duplicado (H3). Es un problema del panel de gestion.
- Las regiones planetarias y el grid de combate.
- El transporte de infanteria. No existe la mecanica y la Chimera no transporta guardias.

## 9. Registro

Todo cambio de este plan se anota en `AQUI VAN LOS CAMBIOS.txt` con el formato del
proyecto: modelo de IA, ficheros modificados, por que, para que, fecha y hora local.

## 10. Estado posterior a la implementacion

Las fases 1 a 3 estan implementadas en el codigo actual. La validacion estatica confirma
que los scripts modificados no tienen errores en el editor y que `git diff --check` esta
limpio. Falta probar dentro de GameMaker la compra de escuadras, las bajas y el filtro del
roster, porque este entorno no incluye el ejecutable de GameMaker.
