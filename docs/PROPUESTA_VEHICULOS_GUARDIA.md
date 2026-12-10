# Propuesta de implementacion: vehiculos de la Guardia Imperial

## 0. Ficha del documento

| Campo | Valor |
|---|---|
| Estado | Implementado. Pendiente de prueba en runtime. |
| Alcance | Leman Russ, Chimera y Basilisk para la Auxilia |
| Base | Rama `Auxilia`, HEAD `46b8c390b` ("Parte 1") |
| Referencia | Fork `Chapter-Master-1.5-Adeptus-Indomitus-main` (solo lectura) |
| Depende de | `docs/PLAN_IMPLEMENTACION_AUXILIA.md`, fase 11 (opcional) |
| Fuera de alcance | Grid de combate, vida agrupada, item Power Pack, regiones planetarias |

### 0.1 Decisiones ya cerradas por el usuario

| Decision | Resolucion |
|---|---|
| Caracter general | Comprar vehiculos **no** resta disposicion. La disposicion es permiso, no castigo |
| D1 | Los tres vehiculos **no** entran en `vehicles.json`. Solo se compran por diplomacia |
| D5 | **Reusan** las columnas de formacion existentes: la Chimera con el Rhino, el Leman Russ con el Predator |
| D9 | La Chimera se compra **de forma independiente**, no como subproducto automatico |

Las diez decisiones de balance del apartado 10 ya fueron cerradas por el usuario.

---

## 1. Resumen ejecutivo

El repo tiene un sistema de vehiculos completo y maduro para material Astartes (9
vehiculos en `vehicles.json`, compra en el Armamentarium, forja, despliegue por roster,
columnas de formacion, dano por clase de armadura, recuperacion y mantenimiento). Lo que
no tiene son vehiculos de la Guardia.

El fork Indomitus ya tiene los tres: Leman Russ y Basilisk se compran al Adeptus
Mechanicus con un gate de disposicion, y la Chimera aparece como subproducto gratuito de
la compra de Guardsmen (una por cada 200). El fork, sin embargo, arrastra cuatro problemas
que no hay que copiar sin mas: marca el Basilisk con `veh_race = eFACTION.IMPERIUM` (que
en este repo tiene un consumidor incompatible), usa un modelo de penetracion
(`vehicle_penetration_chance`) que este repo no tiene, penaliza cada compra con un punto
de disposicion, y no le asigna columna al Basilisk.

La propuesta es portar los tres vehiculos como material del Adeptus Mechanicus que sirve a
la Auxilia, en tres subfases independientes (11A Leman Russ, 11B Chimera, 11C Basilisk),
de forma que cada una se pueda aprobar y probar sola. Todo el balance se deriva de
numeros que ya existen en el fork o en este repo, con una unica regla de reescalado
declarada. Las decisiones de balance fueron cerradas antes de escribir el codigo y se
recogen en el apartado 0.1 y en la tabla del apartado 10.

---

## 2. Estado actual del sistema de vehiculos en este repo

### 2.1 El pipeline

Un vehiculo recorre estas etapas. Omitir cualquiera de ellas produce un fallo silencioso,
no un error visible.

| Etapa | Fichero | Que hace |
|---|---|---|
| 1. Alta | `scripts/scr_add_vehicle/scr_add_vehicle.gml:11` | Crea el slot en `obj_ini.veh_*`, asigna `veh_race = 1` (linea 33), rol (81), armas (83-97) y loadout por tipo (99+) |
| 2. Compactacion | `scripts/scr_vehicle_order/scr_vehicle_order.gml:46-55` | **Whitelist de roles.** Un rol que no este en la lista se borra al reordenar la compania |
| 3. Transporte | `scripts/scr_start_load/scr_start_load.gml:67-77` | Lista de vehiculos que viajan en nave (linea 127) |
| 4. Tamano | `scripts/scr_unit_size/scr_unit_size.gml:2-17` | `get_vehicle_size_map`: cuanto ocupa en el limite de bloque |
| 5. Despliegue | `scripts/scr_roster/scr_roster.gml:685-728` | Elige columna de formacion e incrementa contadores |
| 6. Combate | `scripts/scr_roster/scr_roster.gml:743-775` | Multiplicador de vida y clase de armadura (`veh_ac`) por tipo |
| 6b. Disparo | `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml:284-330` | Inyecta los vehiculos en el bloque de disparo |
| 6c. Embestida | `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml:433+` | `create_vehicle_ram_weapon` por tipo |
| 7. Dano | `scripts/scr_clean/scr_clean.gml:317-395` | `damage_vehicles`: el dano se reduce por `veh_ac` contra la clase de penetracion |
| 8. Recuperacion | `scripts/scr_after_combat/scr_after_combat.gml:127-138` | Prioridad de recuperacion por tipo |
| 9. Mantenimiento | `scripts/scr_apothecary_ground/scr_apothecary_ground.gml:220-226` | Coste de hangar: `VEHICLE_MAINTENANCE_BIG` o `_SMALL` |
| 10. Interfaz | `scripts/scr_management/scr_management.gml:114-124` y `objects/obj_controller/Create_0.gml:1364-1374` | Listados de vehiculos en el panel de compania y en el resumen |
| 11. Datos | `datafiles/data/vehicles.json` | Valor y requisitos de forja (no se usa con D1 cerrada) |

### 2.2 Lo que no existe

- **No hay grid de combate en este repo.** `scripts/scr_grid_combat/` no existe. El fork
  si lo tiene (`scr_grid_combat.gml:211,241-243`) y es donde el fork define el
  `hp_man`, `armour`, `bal`, `rng` y `spd` de la Chimera, el Leman Russ y el Basilisk.
  Ese bloque no se puede portar: es la fase 14 del plan, declarada fuera de plan.
- **No hay mecanica de transporte terrestre.** Un grep de `transport` en todo el repo
  devuelve dos coincidencias, ambas irrelevantes. Un vehiculo no lleva infanteria a
  otra parte: se despliega individualmente en el roster. Por tanto la Chimera **no
  transporta troops** en este repo, solo combate y hace de pantalla.
- **No hay `vehicle_penetration_chance` ni retratos de vehiculo.** La primera funcion es
  una adicion del fork (`scr_clean.gml:152-160`); este repo solo tiene el modelo de
  clase de armadura. El fork tiene ademas un sistema de retratos PNG de vehiculo
  (`scr_ui_manage.gml:713-740`, con `chimera.png`); este repo no tiene nada equivalente.

### 2.3 La lista de vehiculos esta replicada en once listas de codigo

Ese es el riesgo tecnico principal de este trabajo. `vehicles.json` no es la fuente
unica: cada sitio tiene su propia lista literal de nombres, y hay ademas las armas, que
tienen su propio fichero de datos. En total, doce puntos de insercion. Olvidar uno no
lanza error:

- Olvidar el sitio 2 (whitelist de `scr_vehicle_order`): el vehiculo **desaparece** en
  cuanto se reordena la compania. Es el fallo mas grave y el mas facil de cometer.
- Olvidar el sitio 4: `scr_unit_size` registra un `LOGGER.debug` y el vehiculo no
  consume limite de bloque, con lo cual se puede meter un numero ilimitado.
- Olvidar el sitio 6: el vehiculo entra en combate sin clase de armadura (`veh_ac = 0`)
  y es destruido por cualquier disparo.
- Olvidar el sitio 8 o el 9: el vehiculo no se recupera ni se repara.

---

## 3. Referencia: el fork Indomitus

### 3.1 Que hace el fork

| Vehiculo | Via de compra | Gate de disposicion | Maximo por trato | Valor de trade | En `vehicles.json` del fork |
|---|---|---|---|---|---|
| Leman Russ | AdMech (faccion 3) | 40 | 10 | 300 | No |
| Basilisk | AdMech (faccion 3) | 50 | 5 | 400 | No |
| Chimera | Subproducto: 1 por cada 200 Guardsmen | No aplica | No aplica | No | No |

Referencias: `scr_trade.gml:22,26` (valores), `135-166` (ramas de compra),
`485-486` (botones de demanda), `111-118` (Chimera automatica).

Loadout del fork (`scr_add_vehicle.gml:136-151`):

| Vehiculo | Arma 1 | Arma 2 |
|---|---|---|
| Chimera | Multi-Laser | Heavy Bolter |
| Leman Russ | Battle Cannon | Heavy Bolter |
| Basilisk | Earthshaker Cannon | Storm Bolter |

Vida y armadura del fork (`scr_roster.gml:970-988`), que replica al enemigo:

| Vehiculo | Multiplicador de vida | `veh_ac` |
|---|---|---|
| Chimera | x2 (200) | 30 |
| Leman Russ | x3 (300) | 40 |
| Basilisk | x1.5 (150) | 30 |

Tamanos (`scr_unit_size.gml:9-10`): Chimera 10, Leman Russ 10.

### 3.2 Defectos del fork que no hay que arrastrar

1. **No estan en `vehicles.json`.** Consecuencia: `struct_exists(global.vehicles, ...)`
   es falso, no aparecen en el catalogo de vehiculos del Armamentarium
   (`Armamentarium.gml:579,904`), no tienen valor de forja, no se pueden construir en el
   hangar y las compras por STC no les alcanzan. El fork lo resuelve con un parche
   tardio en el valor de trade del Basilisk, que el propio codigo documenta
   (`scr_trade.gml:23-26`): "A Basilisk had no entry here at all; the worth calculation
   is guarded by `struct_exists`, so missing entries contribute 0 and Basilisks negotiated
   as free once the 50-disposition gate was passed."
   **Nota:** con D1 cerrada en "no" (apartado 0.1), la propuesta **si** mantiene esta
   caracteristica del fork. Se acepta a proposito: asi la compra diplomatica es la unica
   via de obtencion y no hay una via alternativa con requisicion que se salte el gate de
   disposicion. Lo que no se arrastra es el efecto secundario del fork, que es que el
   valor de trade se calculaba con un `struct_exists` que saltaba y dejaba al Basilisk
   en 0. Aqui el valor de trade es explicito y no depende de `vehicles.json`.
2. **`veh_race = eFACTION.IMPERIUM` en el Basilisk** (`scr_trade.gml:158-162`). En este
   repo `eFACTION.IMPERIUM = 2` (`scripts/enums/enums.gml:4`) y `scr_count_forces.gml:29`
   cuenta un vehiculo solo si `veh_race == 1`. Con `veh_race = 2` el Basilisk no
   apareceria en el resumen de fuerzas del fin de turno. El port debe decidir la
   pertenencia de forma explicita (decision D4).
3. **Columnas de formacion Astartes.** El fork mete la Chimera en la columna del Rhino y
   el Leman Russ en la del Predator (`scr_roster.gml:906-923`), de modo que el material de
   la Guardia y el de la Chapter aparecen visualmente en la misma linea. **Nota:** con D5
   cerrada en "reusar" (apartado 0.1), la propuesta **si** mantiene esta caracteristica
   del fork, por decision del usuario. Se acepta: la alternativa (columna propia) obliga
   a tocar las tablas de formacion y el grid de la interfaz, que es un bloque pesado de
   cambios para un beneficio puramente visual. El unico ajuste que si se hace es dar al
   Basilisk una columna real, porque el fork no le da ninguna.
4. **Modelo de penetracion propio.** El fork usa `vehicle_penetration_chance` en lugar de
   la clase de armadura. Portar los vehiculos con los numeros del fork sin portar ese
   modelo daria resultados de combate distintos a los del fork.
5. **El bloque `guard == 2`** del fork (`scr_player_combat_weapon_stacks.gml:236-263`)
   es el perfil de los Guardsmen **enemigos** con linea de tanques. No es el perfil del
   jugador y no se porta.

---

## 4. Lineamientos de diseno

1. **El Adeptus Mechanicus aporta el material pesado.** Los tres vehiculos se compran en
   la diplomacia de la faccion 3 (AdMech), igual que el Rhino, el Predator o el
   Land Raider en el Armamentarium. No se regalan y no se generan por eventos.
   **Cerrado:** al no entrar en `vehicles.json` (D1), la compra diplomatica es la **unica**
   via de obtencion. No hay catalogo, no hay forja y no hay compra con requisicion.
2. **La disposicion es permiso, no castigo.** Coherente con la decision ya cerrada para
   los Guardsmen: el gate es un umbral que se puede alcanzar, y comprar no resta
   disposicion. El fork penaliza cada compra (`alter_disposition(... -1)` por tanque,
   `scr_trade.gml:148,166`); ese castigo **no** se porta. **Cerrado.**
3. **El material de la Guardia se distingue del material de la Chapter** en la
   disposicion, en la compra y en la interfaz, pero **no** en la columna de formacion:
   la Chimera se dibuja con los Rhino y el Leman Russ con los Predator (D5). Es el
   mismo criterio que usa el fork, y evita tocar las tablas de formacion y el grid de
   la interfaz, que es un bloque pesado de cambios.
4. **No hay grid.** Los vehiculos se resuelven con el modelo de combate de este repo
   (clase de armadura y multiplicador de vida), que es el unico disponible.
5. **El balance se deriva, no se inventa.** La unica regla de reescalado es la del
   apartado 5. Todos los demas numeros salen del fork o de la comparacion con los
   vehiculos Astartes ya existentes.

---

## 5. Regla de reescalado del valor de trade (aplica a los tres)

Con D1 cerrado (los vehiculos no entran en `vehicles.json`), el valor de trade es el
**unico** valor que tienen. Es el precio que paga el jugador y el valor que el AdMech
le da por su material, asi que la regla de reescalado es ahora la que fija el precio de
todo el bloque.

En este repo la Guardsman vale `GUARD_REQUISITION_PER_HEAD = 0.25` en
`relative_trade_values` (`scr_trade.gml:28`). En el fork vale 0.5 (`scr_trade.gml:21`).
El fork ya aplico esta misma operacion al portar la Auxilia (0.5 -> 0.25), asi que
repetirla sobre los vehiculos conserva la ratio infanteria/vehiculo del fork de forma
exacta:

| Vehiculo | Valor en el fork | Guardsmen equivalentes | Valor de la Guardsman aqui | **Valor propuesto aqui** |
|---|---|---|---|---|
| Leman Russ | 300 | 600 | 0.25 | **150** |
| Basilisk | 400 | 800 | 0.25 | **200** |

La columna "Guardsmen equivalentes" no cambia: lo que cambia es lo que vale cada
Guardsman. En el fork 300 / 0.5 = 600 Guardsmen; aqui 150 / 0.25 = 600 Guardsmen. La
ratio del fork se conserva exactamente, y por eso los valores propuestos son la mitad de
los del fork.

Para la Chimera el fork no tiene valor porque no se compraba, sino que se regalaba como
subproducto (una por cada 200 Guardsmen). Con D9 cerrado (compra independiente) hay que
inventar ese numero, y el unico dato del fork es el precio implicito de aquel regalo:
200 Guardsmen. Ver decision D13.

Comprobacion con el calculo de trato real de este repo: para la faccion 3,
`dif_penalty = 0.6` y `penalty = 5` (`scr_trade.gml:708-710,731`), luego
`deal_chance = 95 - (their_worth - my_worth * 0.6)`. Un Leman Russ pedido con 150 de
valor exige del jugador unos 250 puntos de requisicion para que el trato sea
razonable; con el valor del fork (300) exigiria unos 500. Con un valor de 150, el
Leman Russ cuesta cerca de 600 Guardsmen de Infanteria, que es exactamente la ratio del
fork.

---

## 6. Fase 11A: Leman Russ

### 6.1 Datos

**Decision D1 (cerrada):** el Leman Russ **no** entra en `datafiles/data/vehicles.json`.
Consecuencias:

- No tiene `value` de forja, no tiene `requires_to_forge`, no aparece en el catalogo de
  vehiculos del Armamentarium (`Armamentarium.gml:579` construye el catalogo a partir de
  `global.vehicles`) y no se puede construir en el hangar.
- No se puede comprar con requisicion: la unica via es la diplomacia del AdMech.
- Es el mismo criterio que usa el fork, y evita el parche que el fork tuvo que hacer
  para el Basilisk (`scr_trade.gml:23-26`).

El unico numero del vehiculo es su valor de trade: **150** (regla del apartado 5).

Nota sobre el alcance de D1: la entrada en `vehicles.json` solo afecta al Armamentarium
y a la forja. Las estadisticas de combate no salen de ahi: la vida base la pone
`scr_add_vehicle` (100, `scr_add_vehicle.gml:154`) y la aplica el multiplicador de
`add_vehicle_to_battle` (`scr_roster.gml:743-775`), y el bonus de STC de vehiculo
(`scr_roster.gml:777-790`) se aplica a cualquier vehiculo con tipo, este en
`vehicles.json` o no. Es decir: D1 no cambia el balance en combate, solo las vias de
obtencion.

### 6.2 Compra

- `scripts/scr_trade/scr_trade.gml`, `relative_trade_values` (linea 28 y siguientes):
  anadir `"Leman Russ": 150`.
- `scripts/scr_trade/scr_trade.gml`, rama `case 3:` (linea 424-428):
  `new_demand_buttons(40, "Leman Russ", "merc", 10);` (gate y maximo del fork).
- `scripts/scr_trade/scr_trade.gml`, rama `"merc"` (linea 94 en adelante): nueva rama
  `_type == "Leman Russ"` que llama a `scr_add_vehicle("Leman Russ", 0)` y despues
  `scr_company_order(0)`, con el mismo esquema que la rama de Guardsman.
- **Sin castigo de disposicion. Cerrado:** no se porta el `alter_disposition(-1)` del
  fork.

**Decision D2 (cerrada):** gate de disposicion. Se usan 40 para el Leman Russ y Chimera,
y 50 para el Basilisk. El fork usa 40 para el Leman Russ y 50
para el Basilisk, sobre una escala donde los Guardsmen usan 35 (`GUARD_DISPOSITION_GATE`).
Propuesta: mantener 40 y 50 tal cual, porque esos gates ya estan calibrados contra el
resto de la escala del AdMech (Skitarii 25, Techpriest 55) y no dependen del valor de
compra. La alternativa es 35 para los tres, por coherencia con la Auxilia.

### 6.3 Armamento

El fork usa "Battle Cannon" (ataque 650, alcance 18, `arp` 4, `spli` 8) y "Heavy
Bolter". Este repo **no tiene** "Battle Cannon": `datafiles/data/weapons.json` no lo
contiene. Si existen "Lascannon" (linea 1527), "Heavy Bolter" (1055), "Storm Bolter"
(2581), "Autocannon Turret" (99), "Demolisher Cannon" (3251), "Whirlwind Missiles"
(3179) y "Twin Linked Lascannon Turret" (2922).

**Decision D3 (cerrada):** el carro usa un `Battle Cannon` nuevo. El motor de
combate tiene que ser coherente. Tres caminos:

- **D3-a. Crear el item "Battle Cannon"** en `weapons.json`, copiando la ficha del fork
  (ataque 650, alcance 18, municion 12, `arp` 4, `spli` 8, `value` 40) con la etiqueta
  `vehicle`. Es la via fiel. Se anade un item de datos nuevo y su balancing tiene que ser
  validado contra el Rhino y el Predator, no contra el fork.
- **D3-b. Reusar "Lascannon"** (ya existe), que en este repo tiene `arp` 2 y no el `arp`
  4 del Battle Cannon. El Leman Russ seria entonces un Land Raider con menos armadura.
- **D3-c. Reusar "Demolisher Cannon"** (ya existe, ataque 750, alcance 6). Es
  corto de alcance para un carro de linea.

La propuesta del investigador es **D3-a**, porque el "Lascannon" de este repo es el arma
de un Vehicle de guerra y el Leman Russ tiene que ser distinguishable del Predator en
combate. El arma secundaria si puede ser "Heavy Bolter", que ya existe y coincide con el
fork.

### 6.4 Alta y persistencia

- `scripts/scr_add_vehicle/scr_add_vehicle.gml:99+`: rama de loadout.
  `veh_wep1 = "Battle Cannon"`, `veh_wep2 = "Heavy Bolter"`.
- `scripts/scr_vehicle_order/scr_vehicle_order.gml:55`: anadir `|| veh_role[...] == "Leman Russ"`
  a la whitelist. **Este es el punto critico de toda la fase.**
- `scripts/scr_start_load/scr_start_load.gml:76`: anadir "Leman Russ" a `_vehicles`.
- `scripts/scr_unit_size/scr_unit_size.gml:13`: anadir `"Leman Russ": 10` al mapa de
  tamanos (mismo valor que el fork y que el Predator).

### 6.5 Combate

- `scripts/scr_roster/scr_roster.gml:691-728`: columna de formacion.
  **Decision D5 (cerrada):** reusa la columna del Predator, igual que el fork
  (`scr_roster.gml:919-923`). No se toca ninguna tabla de formacion ni el grid de la
  interfaz.
- `scripts/scr_roster/scr_roster.gml:751-754`: multiplicador de vida x3 y `veh_ac = 40`
  (identico al Predator, como en el fork).
- `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml:433+`:
  `create_vehicle_ram_weapon`: el fork define un "Tank RAM" con ataque 150, `spli` 8,
  `arp` 3 (`scr_player_combat_weapon_stacks.gml:632-648`). Este repo tiene un unico
  "RAM" generico con ataque 100, `spli` 6, `arp` 3.

**Decision D6 (cerrada):** se usa el "RAM" generico de este repo. Con el
generico, el Leman Russ se comporta en melee como un Rhino, lo cual es coherente con su
`veh_ac` de 40 pero no con su papel de carro de batalla pesado.

### 6.6 Recuperacion y mantenimiento

- `scripts/scr_after_combat/scr_after_combat.gml:127-138`: anadir `"Leman Russ": 6`.
  El fork usa 3 para el Leman Russ y para el Rhino, 5 para el Predator y 10 para el Land
  Raider. **Decision D7 (cerrada):** el valor es 5, igual que el Predator.
  y el Land Raider (10), por ser material de la Guardia pesado pero mas barato que el
  Land Raider.
- `scripts/scr_apothecary_ground/scr_apothecary_ground.gml:220-226`: el Leman Russ entra
  en la rama de `VEHICLE_MAINTENANCE_BIG` (junto con Land Raider, Stormraven y
  Fellblade) o en la de `_SMALL`. **Decision D8 (cerrada):** se usa `_SMALL`, porque
  el fork lo coloca junto al Predator (`veh_ac` 40, misma clase de armadura) y porque
  `_BIG` esta reservado al material pesado de la Chapter (Land Raider 500, Stormraven
  1000 y Fellblade 1200 en `vehicles.json`).

### 6.7 Interfaz

- `scripts/scr_management/scr_management.gml:114-124`: anadir "Leman Russ" al array
  `nam`.
- `objects/obj_controller/Create_0.gml:1364-1374`: anadir "Leman Russ" a `_vehicle_display`.
- Sin retrato: este repo no tiene sistema de retratos de vehiculo. Si se quiere, es un
  sistema nuevo, no un fichero nuevo.

---

## 7. Fase 11B: Chimera

### 7.1 Que es una Chimera aqui

En este repo la Chimera **no transporta infanteria** (no existe la mecanica). Es un
vehiculo de combate de la Guardia, pesado y lento, con una identidad de pantalla. El
nombre "Chimera" y su carga de infanteria son solo flavor de fondo.

### 7.2 Datos

**Decision D1 (cerrada):** la Chimera **no** entra en `datafiles/data/vehicles.json`, con
las mismas consecuencias que para el Leman Russ (apartado 6.1).

El unico numero de la Chimera es su valor de trade.

**Decision D13 (cerrada):** el valor de trade de la Chimera es 75. El fork no tiene ninguno
porque no se compraba, sino que se regalaba como subproducto: una Chimera por cada 200
Guardsmen. Ese regalo equivale a 200 Guardsmen de valor, que en esta escala son
200 * 0.25 = **50**. Ese era el precio implicito del fork. El usuario fijo el valor final
en **75** para darle a la Chimera un precio intermedio como vehiculo independiente. Es
el unico numero de toda la propuesta que no sale directamente de un valor del fork.

Comparacion: el Leman Russ cuesta 150 (tres veces mas) y el Basilisk 200 (cuatro veces
mas). La proporcion es coherente con los perfiles de combate (Chimera: 200 de vida y
`veh_ac` 30; Leman Russ: 300 y 40; Basilisk: 150 y 30).

### 7.3 Compra: tres modelos posibles

- **Modelo A, subproducto automatico (fork):** 1 Chimera por cada 200 Guardsmen
  comprados, sin coste ni decision del jugador (`scr_trade.gml:111-118`). Desaparece
  junto con la compra, no se puede reponer.
- **Modelo B, compra independiente (elegido):** boton propio en la diplomacia del
  AdMech, con gate y valor propios, igual que el Leman Russ. El jugador decide cuando
  gastar.
- **Modelo C, ambos:** compra independiente mas una dotacion gratuita de base.

**Decision D9 (cerrada): Modelo B.** El plan de la Auxilia decidio que el unico
subproducto automatico de la compra de Guardsmen que entra en el alcance principal es el
sargento (uno por cada 10). La ratio de una Chimera por cada 200 no se rechazo: quedo
aplazada a la fase opcional 11, que es precisamente este documento. Lo que se decide ahora
es si esa fase mantiene el mecanismo automatico del fork o si lo cambia por una compra
independiente. Se elige la compra independiente, porque un vehiculo que aparece y
desaparece con la compra de infanteria, sin que el jugador lo decida, es exactamente el
tipo de automatico que el plan descarto para el sargento.

Consecuencia: la rama de compra de la Chimera en `scr_trade.gml` es una rama propia del
tipo "merc", al lado de la del Leman Russ, y **no** cuelga de la rama de Guardsman.

### 7.4 Armamento

El fork usa "Multi-Laser" (ataque 150, alcance 10, `arp` 2) y "Heavy Bolter". Este repo
no tiene "Multi-Laser". **Decision D10 (cerrada):** se crea un `Multi-Laser` nuevo.

- **D10-a. Crear "Multi-Laser"** en `weapons.json` copiando la ficha del fork con la
  etiqueta `vehicle`.
- **D10-b. Reusar "Heavy Bolter" en ambos slots.** Es lo mas simple y el arma de la
  infanteria de la Guardia, pero hace la Chimera indistinguible de un Rhino pesado.
- **D10-c. "Heavy Bolter" en el slot 1 y "Laspistol" o "" en el slot 2.**

Propuesta: **D10-a**, por el mismo motivo que D3-a: el Leman Russ y la Chimera tienen que
poder distinguirse en el bloque de disparo.

### 7.5 Persistencia, combate e interfaz

Es identica al Leman Russ, con estos valores del fork:

- Tamano 10 (`scr_unit_size.gml`).
- Vida x2 (200) y `veh_ac = 30` (`scr_roster.gml:970-974`).
- RAM generico de este repo (ataque 100, `spli` 6, `arp` 3), como el Rhino.
- Prioridad de recuperacion 3, igual que el Rhino de este repo (el fork le da 2 a la
  Chimera).
- Mantenimiento `_SMALL` (la Chimera es material ligero de la Guardia).
- Columna de formacion: **Decision D5 (cerrada)**, reusa la columna del Rhino, igual que
  el fork (`scr_roster.gml:908-912`).

---

## 8. Fase 11C: Basilisk

### 8.1 Que es un Basilisk aqui

Artilleria autopropulsada. En el grid del fork tiene `spd` 0.5 (la mitad que un Leman
Russ), `rng` 7 y `bal` 21 (`scr_grid_combat.gml:243`). En este repo el grid no existe,
asi que la velocidad no es un factor: el Basilisk se diferencia por su alcance y por su
`veh_ac` bajo, que es lo que hace que sea fragile frente a los proyectiles Astartes.

**Decision D11 (cerrada):** el alcance del Basilisk sera 24, superior al Whirlwind. El
alcance largo no se puede expresar sin el
grid. Hay que decidir si el "Earthshaker Cannon" se anade con su alcance real (24, el
del fork) o con un alcance reducido que lo acerque al resto del arsenal. Con el alcance
real y `veh_ac` 30, el Basilisk puede disparar desde fuera del alcance de casi todo lo
dems, lo cual es exactamente su papel, pero tambien puede ser demasiado poco castigado
por el alcance de los enemigos.

### 8.2 Datos

**Decision D1 (cerrada):** el Basilisk **no** entra en `datafiles/data/vehicles.json`, con
las mismas consecuencias que para el Leman Russ (apartado 6.1).

Valor de trade: **200** (regla del apartado 5).

### 8.3 Compra

Igual que el Leman Russ, pero con gate 50 y maximo 5 por trato (valores del fork
`scr_trade.gml:486`). Valor de trade **200** (regla del apartado 5).

**Decision D2 (cerrada):** el gate del Basilisk es 50.

### 8.4 Armamento

El fork usa "Earthshaker Cannon" (ataque 700, alcance 24, municion 8, `arp` 3, `spli` 12)
y "Storm Bolter" para la defensa cercana. Este repo no tiene "Earthshaker Cannon".

**Decision D12 (cerrada):** se crea un `Earthshaker Cannon` nuevo con la ficha del fork.

### 8.5 Persistencia, combate e interfaz

- Tamano 10.
- Vida x1.5 (150) y `veh_ac = 30` (`scr_roster.gml:981-987` del fork).
- RAM generico.
- Prioridad de recuperacion: el fork no le da prioridad propia (queda en 1), porque es
  material caro y fragile. Propuesta: 3.
- Mantenimiento `_SMALL`.
- Columna: **Decision D5 (cerrada),** reusar columna existente. El fork **no le asigna
  ninguna**: el Basilisk no aparece en el `switch` de `add_vehicle_to_battle`
  (`scr_roster.gml:900-939`), con lo cual el vehiculo se despliega pero se queda en la
  columna por defecto (1). Eso es un fallo del fork: el Basilisk no tiene linea propia y
  se dibuja fuera de toda linea de armadura. Al reusar columnas, la propuesta es la del
  **Whirlwind** (`bat_whirlwind_column`), que es el vehiculo de artilleria de la Chapter:
  el Basilisk es su equivalente de la Guardia y asi no se solapa con el Rhino ni con el
  Predator. El contador `new_combat.whirlwinds` no se toca, porque es del bloque de
  artilleria Astartes y sumarlo ahi haria que la artilleria de la Chapter contase
  material de la Guardia.

---

## 9. Inventario de ficheros a tocar

Con D1 cerrado, `vehicles.json` **no** se toca: el bloque de datos de vehiculos queda
fuera. Quedan once ficheros de codigo y uno de datos de armas.

| # | Fichero | Cambio | 11A | 11B | 11C |
|---|---|---|---|---|---|
| 1 | `datafiles/data/weapons.json` | Armas nuevas (D3-a, D10-a, D12) | Si | Si | Si |
| 2 | `scripts/scr_trade/scr_trade.gml` | `relative_trade_values`, boton de demanda, rama `merc` | Si | Si | Si |
| 3 | `scripts/scr_add_vehicle/scr_add_vehicle.gml` | Loadout | Si | Si | Si |
| 4 | `scripts/scr_vehicle_order/scr_vehicle_order.gml` | Whitelist (**critico**) | Si | Si | Si |
| 5 | `scripts/scr_start_load/scr_start_load.gml` | Lista de vehiculos que viajan | Si | Si | Si |
| 6 | `scripts/scr_unit_size/scr_unit_size.gml` | Mapa de tamanos | Si | Si | Si |
| 7 | `scripts/scr_roster/scr_roster.gml` | Columna, vida y `veh_ac` | Si | Si | Si |
| 8 | `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml` | RAM por tipo | Si | Si | Si |
| 9 | `scripts/scr_after_combat/scr_after_combat.gml` | Prioridad de recuperacion | Si | Si | Si |
| 10 | `scripts/scr_apothecary_ground/scr_apothecary_ground.gml` | Rama de mantenimiento | Si | Si | Si |
| 11 | `scripts/scr_management/scr_management.gml` | Lista del panel de compania | Si | Si | Si |
| 12 | `objects/obj_controller/Create_0.gml` | `_vehicle_display` del resumen | Si | Si | Si |

Ficheros que **no** se tocan, y por que:

- `datafiles/data/vehicles.json`: por D1. Los vehiculos no tienen entrada de datos.
- `scripts/scr_clean/scr_clean.gml`: el modelo de dano por clase de armadura ya es
  generico. No hace falta tocarlo para que un vehiculo nuevo reciba dano.
- `scripts/scr_grid_combat/`: no existe en este repo.
- `scripts/scr_ui_formation_bars/scr_ui_formation_bars.gml`: no se crean columnas
  nuevas (D5), asi que las barras de formacion no cambian.
- `scripts/scr_apothecary_ground/scr_apothecary_ground.gml:98` (`veh_race != 0`): el
  vehiculo se registra como jugador (race 1), asi que ya entra en el mantenimiento.

---

## 10. Decisiones cerradas

Resumen de las decisiones usadas durante la implementacion. Las decisiones estan
cerradas por el usuario y se reflejan en el codigo y en el apartado 14.

| # | Decision | Opciones | Propuesta | Estado |
|---|---|---|---|---|
| D1 | Entrada en `vehicles.json` | Si / No | **No** | **Cerrada: No** |
| D2 | Gate de disposicion | 40 (Leman Russ) y 50 (Basilisk) / 35 para todos | **40, 40 y 50** para Leman Russ, Chimera y Basilisk | Cerrada |
| D3 | Arma principal del Leman Russ | Crear "Battle Cannon" / reusar "Lascannon" / reusar "Demolisher Cannon" | **Crear "Battle Cannon"** | Cerrada |
| D4 | Pertenencia del vehiculo | `veh_race = 1` (Chapter) / `veh_race = eFACTION.IMPERIUM` (2) | **`veh_race = 1`** | Cerrada |
| D5 | Columna de formacion | Columna propia de la Guardia / reusar Rhino / reusar Predator | **Reusar Rhino y Predator**, como el fork | **Cerrada: reusar** |
| D6 | Embestida del Leman Russ | "Tank RAM" del fork / "RAM" generico | **"RAM" generico** | Cerrada |
| D7 | Prioridad de recuperacion | 5 / 6 / 3 | **5**, igual que el Predator | Cerrada |
| D8 | Mantenimiento | `_SMALL` / `_BIG` | **`_SMALL`** | Cerrada |
| D9 | Modelo de compra de la Chimera | Subproducto automatico / compra independiente / ambos | **Compra independiente** | **Cerrada: independiente** |
| D10 | Arma principal de la Chimera | Crear "Multi-Laser" / reusar "Heavy Bolter" | **Crear "Multi-Laser"** | Cerrada |
| D11 | Alcance del Basilisk | Alcance real 24 / reducido | **Alcance 24**, superior al Whirlwind | Cerrada |
| D12 | Arma principal del Basilisk | Crear "Earthshaker Cannon" / reusar "Lascannon" / reusar "Demolisher Cannon" | **Crear "Earthshaker Cannon"** | Cerrada |
| D13 | Valor de trade de la Chimera | 50 / 75 / 100 | **75** | Cerrada |

### Decision previa de caracter general

**La compra de vehiculos no resta disposicion. Cerrado.** Es la extension de la decision
ya cerrada para los Guardsmen ("la disposicion es permiso, no baja por compra"). El fork
resta 1 punto por tanque y por Basilisk (`scr_trade.gml:148,166`); ese castigo no se
porta.

---

## 11. Riesgos

| Riesgo | Impacto | Mitigacion |
|---|---|---|
| Olvidar la whitelist de `scr_vehicle_order` | El vehiculo desaparece al reordenar la compania | Revisar los doce puntos de insercion antes de dar por cerrada una fase |
| El vehiculo no esta en `vehicles.json` | Es el estado decidido (D1): no aparece en el Armamentarium, no tiene valor de forja y no se puede comprar con requisicion. Solo es un problema si se esperaba lo contrario | Decision D1 ya cerrada; queda documentado para que nadie lo lea como un olvido |
| `veh_race = eFACTION.IMPERIUM` | El vehiculo no se cuenta en el resumen de fuerzas | Decision D4: `veh_race = 1` |
| Reusar los numeros de vida y armadura del fork sin su modelo de penetracion | El vehiculo se comporta de otra forma que en el fork | Los numeros del fork son validos aqui tambien porque ambos repos comparten la misma base de combate; lo que no se porta es `vehicle_penetration_chance` |
| El `veh_ac` de 40 del Leman Russ lo hace tan resistente como el Land Raider | Puede ser demasiado fuerte | El `veh_ac` solo resta dano (`scr_clean.gml:361`), no decide quien muere primero; el limite real es la vida y el numero de disparos enemigos |
| La compra es una sola vez y los vehiculos no se reponen | Un Leman Russ perdido en una batalla no vuelve | Es el comportamiento actual de todos los vehiculos Astartes (`scr_after_combat.gml:126-138` solo recupera). No es un problema especifico de esta fase |
| El balance de las armas nuevas no se puede probar | No hay GameMaker ni Igor en este entorno | Toda validacion es estatica: parseo de JSON, revision de los doce puntos de insercion y lectura del flujo completo |

---

## 12. Orden de ejecucion sugerido

1. Fase 11A (Leman Russ) completa, con sus armas nuevas. Es la referencia: la mas cara,
   la mas pesada y la que mas superficie toca.
2. Fase 11B (Chimera). Comparte casi todo con la 11A y valida la estructura de la propuesta.
3. Fase 11C (Basilisk). Es la unica que necesita un arma de alcance largo.
4. Al final, una pasada de los doce puntos de insercion verificando que las tres fases
   tocaron exactamente los mismos sitios.

---

## 13. Lo que esta propuesta **no** incluye

- El grid de combate y sus tablas de unidades (`scr_grid_combat`): fase 14 del plan,
  declarada fuera de plan.
- La vida agrupada del HWT y del Guard Squad (fase 10): es el bloque de "vida agrupada"
  que el fork marca como no usado en juego normal, y arrastra la logica de bajas del
  motor.
- El item "Power Pack" y la degradacion del Hellgun sin mochila: la otra mitad de la
  fase 11 del plan, sin relacion con los vehiculos.
- El reclutamiento planetario de Guardsmen (fase 13) y las regiones planetarias.
- Los vehiculos enemigos (Chaos Leman Russ, Chaos Basilisk, Chimera heretica): el fork
  los tiene en `scr_region_functions.gml:3670-3671` y `obj_ncombat/Alarm_0.gml`, pero
  esa es la campana del enemigo y no toca la Auxilia.

---

## 14. Estado de implementacion

Las fases 11A, 11B y 11C fueron implementadas con las decisiones cerradas por el
usuario:

- Leman Russ: valor 150, gate 40, `Battle Cannon`, `RAM` generico, recuperacion 5 y
  mantenimiento `SMALL`.
- Chimera: valor 75, gate 40, maximo 10 por trato, `Multi-Laser` y compra independiente.
- Basilisk: valor 200, gate 50, maximo 5 por trato, `Earthshaker Cannon` con alcance 24.
- Los tres vehiculos usan `veh_race = 1`, tamano 10 y permanecen fuera de
  `vehicles.json`.
- La Chimera reutiliza la columna del Rhino y el Leman Russ la del Predator. El
  Basilisk reutiliza la columna del Whirlwind sin incrementar el contador Astartes de
  Whirlwinds.

La validacion estatica confirma que `weapons.json` parsea, que los scripts modificados
no tienen diagnosticos del editor y que `git diff --check` no reporta errores. Falta
recompilar y probar en GameMaker la compra diplomatica, el despliegue, el combate, la
recuperacion, el mantenimiento y la persistencia en partidas guardadas.
