# Plan de implementacion: Auxilia / Guardia Imperial

## 0. Ficha del documento

- Fecha: 2026-12-05. Revisiones 2-5: 2026-12-06 a 2026-12-07. Revision 6: 2026-12-08
  (ver seccion 24).
- Estado: **plan solamente**. No se ha escrito codigo de juego. No hay commits de
  implementacion.
- Destino: `ChapterMaster-main` (este repositorio), rama local.
- Base del plan: `ChapterMaster-main` en `30fe9d09d` ("Ignore .codex-worktrees").
- Origen del sistema: fork `Otros Forks (NO TOCAR TODAVIA)/Chapter-Master-1.5-Adeptus-Indomitus-main`
  (`refs/remotes/indomitus/main`, `d7d2023874c745f0d1652f87546f17b54dc5abb0`).
- Informe previo: `docs/GUARDIA_IMPERIAL_AUXILIA_INDOMITUS.md`
  (mapa del sistema en el fork, 11 capas, lineas exactas).
- Propuesta relacionada: `docs/PROPUESTA_DISPOSICION_INDOMITUS.md`
  (separar disposicion = permiso de requisicion = precio). Este plan aplica esa
  separacion al caso de la leva de Guardia.

Este documento se conserva en `docs/`, separado de la carpeta del fork Indomitus. Es
documentacion de planificacion, no un asset del juego: no se copia a `datafiles/`,
`scripts/` ni `objects/`.

---

## 1. Que se quiere conseguir

La Guardia Imperial debe existir como una fuerza propia del jugador:

- **Reclutable**: se compra con requisicion al Gobernador del Sector (el mismo comercio
  donde ya se compran Skitarii, Techpriests, Hermanas y Rangers).
- **Individual**: cada guardsman es una unidad real del roster (`TTRPG_stats`), con su
  nombre, su rol, su experiencia, su armadura y su arma. No es un contador de hombres.
- **Visible**: tiene su propia pantalla de gestion (la "Auxilia"), separada del
  Cuartel General.
- **Combatible**: entra en batalla en su propia linea de formacion (la de los
  "Hirelings"), dispara por volumen y muere por partes, no de golpe.
- **Progresivo**: gana experiencia y puede ascender a Veterano de la Guardia.
- **Restringida**: solo puede llevar armamento de la Guardia, y el Hellgun es un
  privilegio de Veterano.

---

## 2. Reglas de trabajo

1. Nada se implementa hasta que este plan este aprobado.
2. ASCII de 7 bits en todo el codigo y en toda la documentacion nueva.
3. Los cambios se hacen **por fases**, cada una dejando el juego jugable y verificada.
4. Cada fase es un commit propio, con su entrada en `AQUI VAN LOS CAMBIOS.txt` (modelo de
   IA con proveedor y modelo, ficheros modificados, por que, para que, fecha y hora local,
   entradas separadas por la linea de guiones).
5. Nada del fork Indomitus se modifica. Se lee y se copia, nunca se edita.
6. No se tocan balance de Astartes, vehiculos ni tecnologias que ya funcionan, salvo el
   cover save del 15% a los Astartes, que es una decision explicita de la seccion 11.2 y
   de la decision 3 de la seccion 19.
7. Los numeros de balance que porte este plan son **propuestas**, no decisiones. Las que
   dependen del criterio del usuario estan listadas en la seccion 19 y deben cerrarse
   antes de la fase correspondiente.

---

## 3. Decisiones de arquitectura

Estas ocho decisiones son el armazon del plan. Las fases que siguen las implementan.

### 3.1 Que es una unidad de la Guardia

Una unidad `TTRPG_stats` con `base_group: "human"`, `allegiance: "imperial_guard"` y
rol propio (`Guardsman`, `Guard Sergeant`, `Veteran Guard`). La plantilla sale de
`datafiles/data/unit_stats.json`, igual que las Sororitas, los Skitarii o los Rangers.

**Un guardsman = un hombre.** La escala del motor es "un marine = un bloque", asi que una
leva de 1000 guardsmen son 1000 unidades. Es lo que hace el fork y es lo que permite que
la Guardia muera de uno en uno.

### 3.2 Donde viven

- **Compania 0** (Cuartel General): las unidades se guardan en `obj_ini.TTRPG[0]`, igual
  que las Sororitas o los Skitarii.
- **Pantalla 16** ("Auxilia"): se gestionan aparte, con su propio panel, sus propios
  titulos y su propio atajo de teclado. Las unidades de la Auxilia **no** salen en la
  pantalla 11 (Cuartel General), para no aparecer duplicadas.

### 3.3 Identidad de faccion: `allegiance`, no `obj_ini.race`

El fork Indomitus usa `obj_ini.race[company][slot] = eFACTION.IMPERIUM`. **Ese array no
existe en `ChapterMaster-main`.** En este repo la faccion vive en
`TTRPG_stats.allegiance`, que el constructor ya inicializa con el primer argumento
(`scr_marine_struct.gml:126`: `allegiance = faction;`). Por eso la creacion de la Guardia
usa `new TTRPG_stats("imperial_guard", ...)`.

Consecuencia: cualquier filtro que en el fork mire `obj_ini.race` hay que reescribirlo
como `unit.allegiance == "imperial_guard"`.

### 3.4 Formacion: la columna Hirelings

`ChapterMaster-main` ya tiene el bloque Hirelings: `obj_controller.bat_hire_column`,
`obj_controller.bat_hire_for` y la barra `scr_ui_formation_bars.gml:122, 215`. La Guardia
va ahi, en su propia linea movible. Es la diferencia entre "una leva que puedes situar
donde quieras" y "200 hombres pegados a los Marines".

El fork usa `formation_block(ftype, col)` para resolver el bloque. Este repo usa
`instance_nearest(col * 10, 240, obj_pnunit)` (`scr_roster.gml:667`). La idea se porta;
el codigo no.

### 3.5 Escala del combate: volumen, no potencia

La Guardia no es mas fuerte que los Marines. Es mas numerousa y mas barata. Se traduce
en tres reglas mecanicas:

1. Las pilas de armas se trocean en **volleys de 100 disparadores**, para que el jugador
   pueda repartir el fuego entre varios bloques enemigos en vez de volcar todo en uno.
2. La Guardia tiene **cover save** (40%), los Astartes un 15%. Es el equivalente
   mecanico de "la Guardia esta en trincheras".
3. Un guardsman ocupa **un decimo** de hueco de transporte que un marine.

**Sobre el punto 2.** El cover save plano solo puede alcanzar a dos grupos: la Guardia
(que es nueva) y los Astartes. Ninguna otra unidad del jugador (Skitarii, Sororitas,
Rangers, Orks) cambia de comportamiento: hoy no tienen cover save y siguen sin
tenerlo. Los detalles estan en la seccion 11.2 y la decision esta cerrada en la
decision 3 de la seccion 19.

### 3.6 Compra: la requisicion es el precio, la disposicion es el permiso

En el fork la disposicion hace dos trabajos: abrir la puerta (umbral) y pagar la compra
(coste por unidad). Eso es lo que analiza `PROPUESTA_DISPOSICION_INDOMITUS.md` y lo que
esta propuesta arregla.

En este plan:

- La **disposicion** del Gobernador es el **permiso**: umbral 35 para poder pedir
  Guardia. La compra **no lo baja**.
- La **requisicion** es el **precio**: 0.25 por cabeza.

La variante con suelo (que la leva muerque la disposicion) esta escrita en la seccion
8.5 y aparece en la decision 2 de la seccion 19, pero **no es la version del plan**: la
decision esta cerrada y la variante queda descartada.

### 3.7 Textos: `localize()`

Todo texto nuevo que llegue al jugador pasa por `localize()`, como el resto del repo
(`scr_trade.gml:391` usa `localize("{0} disposition required", [trade_disp])`). Los
nombres de rol ("Guardsman", "Guard Sergeant", "Veteran Guard") van en el `localize()`
de los titulos y tooltips; los identificadores internos de rol van en `snake_case` solo
cuando no son cadenas de rol.

**Esto incluye los popups nuevos.** `scr_popup` recibe el titulo y el cuerpo, y los dos
van por `localize()`:

```gml
        scr_popup(localize("Veteran Guard"), localize("Promoted {0} Guardsmen to Veteran Guard.", [_vets]), "");
```

El titulo es una cadena fija ("Veteran Guard", "Guard XP") y el cuerpo lleva `localize()`
con sus variables (`localize()` admite los mismos placeholders que `string()`, con
`{0}`, `{1}`...).

Los popups de la Auxilia que se crean nuevos son:

| Popup | Fase | Origen |
|---|---|---|
| "Veteran Guard" | 6 | `scr_promote.gml` |
| "Guard XP" | 9 | `scr_cheatcode.gml` |

### 3.8 Lo que NO se porta

- El sistema de regiones, `guard_barracks`, `p_guardsmen` por region y el boton
  `Recruit Guard` tal cual: son de Indomitus.
- El bloque viejo `player_guard` / "Imperial Guard auxilia" (el headcount que se resta del
  motor): murio en favor de las unidades individuales.
- El grid de combate y sus reglas de Guardia: `ChapterMaster-main` no tiene grid.
- `Guard Squad` y `Heavy Weapons Team` con vida agrupada: en el propio fork estan marcados
  como "RESERVED, not used in normal play". Se dejan para una fase opcional (seccion 16.1).

---

## 4. Resumen de fases

| Fase | Objetivo | Ficheros tocados | Riesgo | Depende de |
|---|---|---|---|---|
| 0 | Datos: armas, armadura, plantillas, macros | 4 de datos | bajo | - |
| 1 | La unidad se crea | `scr_add_man.gml` | medio | 0 |
| 2 | La compra | `scr_trade.gml` | medio | 1 |
| 3 | La pantalla Auxilia | 4 de UI | medio | 1 |
| 4 | Que lleguen a batalla | `scr_roster.gml` | medio | 1, 3 |
| 5 | Que peleen bien | 3 de combate | alto | 4 |
| 6 | Veterania y promocion | 4 de combate/UI | medio | 5 |
| 7 | Equipamiento restringido | 3 de equipo | medio | 1 |
| 8 | Retratos | 2 | bajo | 0 |
| 9 | Cheats de prueba | 1 | bajo | 1 |
| 10 | Opcional: vida agrupada | varios | alto | 9 |
| 11 | Opcional: objetivo pesado y Power Pack | varios | alto | 9 |
| 12 | Opcional: vista colapsada por escuadra | 1 | medio | 3 |
| 13 | Opcional: reclutamiento planetario | 2 | medio | 2 |
| 14 | Fuera de plan: grid de combate | - | muy alto | - |
| 11 bis | Escuadras de la Auxilia y compra por escuadras | `docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md` | medio | 2 |

Cada fase se cierra con su checklist de verificacion y tiene su criterio de rollback
(seccion 21).

---

## 5. Inventario de ficheros

### 5.1 Ficheros a modificar

| Ruta | Que se toca | Fase |
|---|---|---|
| `datafiles/data/unit_stats.json` | 2 plantillas de rol | 0 |
| `datafiles/data/weapons.json` | Lasgun, Autogun, Bayonet, Guard Chainsword, tags del Hellgun | 0, 7 |
| `datafiles/data/armour.json` | Flak Armour | 0 |
| `scripts/macros/macros.gml` | 9 macros `GUARD_*` / `MARINE_*` | 0 |
| `scripts/scr_add_man/scr_add_man.gml` | roles, creacion, nombres, batch | 1 |
| `scripts/scr_trade/scr_trade.gml` | precio, gate, rama de leva, probabilidad | 2 |
| `scripts/scr_special_view/scr_special_view.gml` | grupo 16, exclusion de la HQ | 3 |
| `scripts/scr_management/scr_management.gml` | panel AUXILIA | 3 |
| `scripts/scr_ui_manage/scr_ui_manage.gml` | titulos, vista individual | 3 |
| `scripts/scr_company_view/scr_company_view.gml` | wraparound y atajo de la vista 16 | 3 |
| `scripts/scr_roster/scr_roster.gml` | filtro, boton Guardsmen, columna hire, funciones de promocion | 4, 6 |
| `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml` | tope de volley | 5 |
| `scripts/scr_clean/scr_clean.gml` | cover save por rol | 5 |
| `scripts/scr_marine_struct/scr_marine_struct.gml` | espacio de transporte | 5 |
| `objects/obj_ncombat/Alarm_7.gml` | reparto de XP al final de batalla | 6 |
| `scripts/scr_promote/scr_promote.gml` | rama de promocion de la Auxilia | 6 |
| `objects/obj_controller/Alarm_6.gml` | excepcion del veto de promocion | 6 |
| `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml` | lista blanca de armas | 7 |
| `scripts/Armamentarium/Armamentarium.gml` | Power Pack del Hellgun | 7 |
| `scripts/scr_draw_unit_image/scr_draw_unit_image.gml` | retratos | 8 |
| `scripts/scr_cheatcode/scr_cheatcode.gml` | cheats de la Guardia | 9 |

### 5.2 Ficheros nuevos

| Ruta | Contenido |
|---|---|
| `datafiles/images/units/guardsman.png` | retrato del guardsman (copia del fork) |
| `datafiles/images/units/guardsman_head.png` | cabeza para el grid (fase 14, fuera de plan) |
| `datafiles/images/units/sarge.png` | retrato del sargento (el fork lo tiene como `Sarge.png`) |

### 5.3 Ficheros que NO se tocan

- `datafiles/data/vehicles.json` y el registro de vehiculos: la Auxilia no trae
  Leman Russ ni Basilisk en el alcance de este plan.
- `scripts/scr_grid_combat/scr_grid_combat.gml` y todo `objects/obj_grid_combat/`: no hay
  grid en este repo.
- `scripts/scr_region_functions/scr_region_functions.gml`: las regiones llegan despues.
- Todo lo de Cataphractii (`scr_culture_visuals.gml`, `scr_draw_unit_image.gml` en su
  rama de armaduras): la linea de trabajo de Cataphractii es independiente de esta.

---

## 6. Fase 0. Datos

Sin codigo de juego: solo JSON, macros e imagenes. Riesgo bajo: si algo esta mal, el
juego no arranca y se ve immediately. (Los macros son GML, pero no contienen logica: son
constantes de compilacion.)

### 6.1 `datafiles/data/unit_stats.json`

El fichero esta ordenado alfabeticamente. Las plantillas de la Guardia van entre
`"flash_git"` (termina en la linea 207) y `"inquisition_crusader"` (empieza en la linea
208), es decir, **se insertan en la linea 208**.

Dos plantillas, no cuatro: `guardsman` y `guard_sergeant`. Las otras dos
(`guard_squad`, `heavy_weapons_team`) son de la fase opcional 10.

```json
    "guard_sergeant": {
        "ballistic_skill": [
            20,
            6
        ],
        "base_group": "human",
        "charisma": [
            18,
            1
        ],
        "constitution": [
            26,
            2
        ],
        "dexterity": [
            24,
            1
        ],
        "intelligence": [
            18,
            1
        ],
        "luck": 6,
        "piety": [
            30,
            1
        ],
        "religion": "imperial_cult",
        "start_gear": {
            "armour": "Flak Armour",
            "wep1": "Guard Chainsword",
            "wep2": "Laspistol"
        },
        "strength": [
            24,
            1
        ],
        "technology": [
            12,
            1
        ],
        "title": "Guard Sergeant",
        "weapon_skill": [
            18,
            1
        ],
        "wisdom": [
            18,
            1
        ]
    },
    "guardsman": {
        "ballistic_skill": [
            25,
            6
        ],
        "base_group": "human",
        "charisma": [
            15,
            1
        ],
        "constitution": [
            22,
            2
        ],
        "dexterity": [
            20,
            1
        ],
        "intelligence": [
            15,
            1
        ],
        "luck": 5,
        "piety": [
            25,
            1
        ],
        "religion": "imperial_cult",
        "start_gear": {
            "armour": "Flak Armour",
            "wep1": "Lasgun",
            "wep2": "Bayonet"
        },
        "strength": [
            20,
            1
        ],
        "technology": [
            10,
            1
        ],
        "title": "Guardsman",
        "weapon_skill": [
            15,
            1
        ],
        "wisdom": [
            15,
            1
        ]
    },
```

Notas sobre los numeros:

- `constitution` es `[22, 2]` para el guardsman y `[26, 2]` para el sargento. El fork usa
  `[28, 1, "max"]`, que es una tirada con **minimo 28**: sale 84 de vida maxima
  (`max_health` = `constitution * 3`, `scr_marine_struct.gml:642`) contra los 120 de un
  marine (`constitution [40, 3]`). Con `[22, 2]` el guardsman sale con 66 de vida: menos
  de la mitad que un marine, que es la relacion que quiere el disenio.
- El `"max"` del fork se descarta a proposito: es un minimo disfrazado de media y hace
  que todos los guardsmen sean iguales.
- `start_gear` usa solo `armour`, `wep1` y `wep2`, el mismo estilo que
  `sister_of_battle` (linea 561). `alter_unit_equipment` ignora las ranuras ausentes
  (`scr_unit_equip_functions.gml:416-418`), asi que no hace falta `"gear": ""` ni
  `"mobi": ""`.
- `base_group: "human"` es obligatorio: el constructor solo equipa `start_gear` si
  `base_group != "astartes"` (`scr_marine_struct.gml:236`), y `human` es el grupo que ya
  usan las Sororitas y la Inquisicion.

### 6.2 `datafiles/data/weapons.json`

Tambien esta ordenado alfabeticamente. Las cuatro armas nuevas y sus puntos de insercion:

| Arma | Se inserta en | Antes de |
|---|---|---|
| `Autogun` | linea 125 | `"Boarding Shield"` |
| `Bayonet` | linea 125 | `"Boarding Shield"` |
| `Guard Chainsword` | linea 971 | `"Hand Flamer"` |
| `Lasgun` | linea 1539 | `"Laspistol"` |

Bloques exactos (tomados del fork, con los numeros propuestos en la seccion 18):

```json
    "Autogun": {
        "abbreviation": "Autogun",
        "ammo": 12,
        "arp": 1,
        "attack": {
            "artifact": 80,
            "master_crafted": 70,
            "standard": 60
        },
        "description": "A rugged solid-slug rifle stamped out by the million on forge and hive worlds, the same pattern carried by cultist rabbles across the sector. Hits as hard as a Lasgun in a rattling burst, but the crude drum holds a dozen rounds, and past mid range the spray wanders where a las-bolt still flies true.",
        "melee_hands": 0,
        "range": 10,
        "ranged_hands": 1,
        "spli": 3,
        "tags": [
            "rifle"
        ],
        "value": 1
    },
    "Bayonet": {
        "abbreviation": "Bynt",
        "ammo": 0,
        "arp": 1,
        "attack": {
            "artifact": 22,
            "master_crafted": 20,
            "standard": 18
        },
        "description": "A short blade clamped to the muzzle of a lasgun. It gives a Guardsman something to thrust with when the foe closes, but against anything tougher than a grot it is little more than a desperate inconvenience.",
        "melee_hands": 0,
        "range": 1,
        "ranged_hands": 0,
        "spli": 0,
        "tags": [
            "knife"
        ],
        "value": 1
    },
    "Guard Chainsword": {
        "abbreviation": "GdChSw",
        "ammo": 0,
        "arp": 1,
        "attack": {
            "artifact": 190,
            "master_crafted": 150,
            "standard": 120
        },
        "description": "A mass-produced chainsword issued to Astra Militarum officers and sergeants. Cruder and less potent than an Astartes blade, but a brutal close-quarters weapon in a guardsman's hands.",
        "melee_hands": 1,
        "range": 1,
        "ranged_hands": 0,
        "spli": 4,
        "tags": [
            "chain",
            "sword",
            "savage",
            "boarding 1"
        ],
        "value": 3
    },
    "Lasgun": {
        "abbreviation": "Lasgun",
        "ammo": 40,
        "arp": 1,
        "attack": {
            "artifact": 130,
            "master_crafted": 110,
            "standard": 60
        },
        "description": "The standard-issue weapon of the Astra Militarum. A rugged two-handed las weapon firing coherent energy beams, prized for its reliability and the ease of recharging its power packs in the field. Common, dependable, and unremarkable on its own.",
        "melee_hands": 0,
        "range": 12,
        "ranged_hands": 1,
        "spli": 1,
        "tags": [
            "las"
        ],
        "value": 2
    },
```

El `Hellgun` ya existe en este repo (`weapons.json:1171`) pero **sin** los tags de la
Guardia. El tag lo usa la fase 7, pero el JSON se toca ya en la fase 0 para no dejar el
fichero a medias:

```json
        "tags": [
            "las",
            "veteran_guard_only",
            "requires_power_pack"
        ]
```

### 6.3 `datafiles/data/armour.json`

`Flak Armour` va en la **linea 202**, entre `"Fire Warrior Armour"` (183) y
`"Light Power Armour"` (202).

```json
    "Flak Armour": {
        "abbreviation": "FlkArm",
        "armour_value": {
            "artifact": 12,
            "master_crafted": 11,
            "standard": 10
        },
        "damage_resistance_mod": {
            "artifact": 0,
            "master_crafted": 0,
            "standard": 0
        },
        "description": "A simple flak jacket of ablative plates and ballistic weave, the standard protection of the Astra Militarum rank and file. It turns aside shrapnel and glancing hits but offers little against a determined blow.",
        "hp_mod": {
            "artifact": 0,
            "master_crafted": 0,
            "standard": 0
        },
        "melee_mod": {
            "artifact": 0,
            "master_crafted": 0,
            "standard": 0
        },
        "ranged_mod": {
            "artifact": 0,
            "master_crafted": 0,
            "standard": 0
        },
        "renegade_buy": true
    },
```

**Correccion sobre el fork:** el fork pone `ranged_mod` en 5 / 8 / 10. En este repo
`ranged_mod` **multiplica el ataque saliente de la unidad** (`scr_marine_struct.gml:1703-1707`:
`_final_multiplier *= (1 + _gear_mod / 100)`), no reduce el dano recibido. Con los valores
del fork, una chaqueta de flak haria que el guardsman disparase **mas** fuerte. Aqui va a
0. La proteccion de la Guardia se modela con `armour_value` (10, contra los 19 de la
Power Armour) y con el cover save de la fase 5.

`armour_value` 10 frente a 19 de la Power Armour es el numero que hace el trabajo: el
guardsman aguanta menos que un marine, y el cover save es lo que compensa.

### 6.4 `scripts/macros/macros.gml`

Se anade un bloque nuevo despues de la linea 13 (`#macro PLANET_ARRAY_SIZE 9`):

```gml
// Astra Militarum: the Auxilia is a mass infantry force, not a second chapter.
// These numbers are all tunable and are the only balance knobs the system has.
#macro GUARD_SQUAD_SIZE 10
#macro GUARD_BATTLE_XP 5
#macro GUARD_VETERAN_XP 90
#macro GUARD_VOLLEY_SIZE 100
#macro GUARD_COVER_SAVE 0.4
#macro MARINE_COVER_SAVE 0.15
#macro GUARD_REQUISITION_PER_HEAD 0.25
#macro GUARD_DISPOSITION_GATE 35
#macro GUARD_TRADE_MAX 2000
```

Comentario del bloque: explica **por que** cada numero existe (que es lo que pide
`docs/AGENTS.md`), no que hace la linea.

`GUARD_SQUAD_SIZE` es el tamano de escuadra de la Guardia: la leva compra un sargento por
cada grupo completo de este tamano (fase 2) y la vista colapsada dibuja una fila por
escuadra (fase opcional 12).

`GUARD_TRADE_MAX` es el tope de una compra de Guardia en una sola operacion. Es el
mismo tope que el fork (2000): a 0.25 de requisicion por cabeza, el maximo son 500 de
requisicion y 200 sargentos, que ya es una compra seria, y deja sitio en la lista de
dialogos del commerce para que el jugador pueda mezclar la leva con otras cosas.

**No hay `GUARD_KILL_XP`**: la veterania se gana solo por batallas sobrevividas
(decision 8 de la seccion 19, cerrada). El fork tiene un contador de bajas por rol que
en este repo no es mecanico, asi que no se porta.

### 6.5 Verificacion de la fase 0

1. El juego arranca (los JSON se cargan en `scr_boot_sequence.gml:78`: `global.base_stats`).
2. No hay errores de parseo de JSON en el log.
3. `Scr_AddItem` / `Armamentarium` muestran Lasgun, Autogun, Bayonet, Guard Chainsword y
   Flak Armour en el arsenal.
4. `Flak Armour` se puede comprar y equipar.

### 6.6 Rollback de la fase 0

Todo son JSON y macros: `git checkout -- datafiles/data/unit_stats.json
datafiles/data/weapons.json datafiles/data/armour.json scripts/macros/macros.gml`. No
deja estado en el juego.

---

## 7. Fase 1. La unidad

### 7.1 Optimizacion previa: el coste de crear 1000 unidades

`scr_add_man` llama a `scr_company_order` en **cada** creacion
(`scr_add_man.gml:114-116`). `scr_company_order` reordena toda la compania, asi que
crear N guardsmen es O(N^2). Con 1000 hombres eso es un freeze de varios segundos, y
con 2000 es inservible.

Anadir a `scr_add_man` un parametro opcional `skip_company_order = false`, despues de
`other_data`. El parametro explicito evita inspeccionar `other_data` o comprobar campos
que pertenecen a un contrato interno; las llamadas existentes mantienen su comportamiento
por el valor por defecto.

En `scripts/scr_add_man/scr_add_man.gml`, actualizar la firma y sustituir las lineas
114-116:

```gml
    if (!skip_company_order) {
        with (obj_ini) {
            scr_company_order(target_company);
        }
    }
```

La firma queda `function scr_add_man(man_role, target_company, spawn_exp, spawn_name, corruption, other_gear, home_spot, other_data = {}, skip_company_order = false)`.
Las llamadas que crean un lote pasan `{}` como `other_data` y `true` como noveno argumento,
y llaman a `scr_company_order` una vez despues del lote. No anadir comprobaciones de tipo
o de existencia de campos a esta ruta: si un llamador rompe el contrato, el error debe
quedar visible.

### 7.2 Los roles de la Guardia

En `scripts/scr_add_man/scr_add_man.gml`, anadir a `non_marine_roles` (lineas 5-14):

```gml
        "Guardsman",
        "Guard Sergeant",
```

La lista es la que decide si una unidad cuenta como marine del Chapter o como
mercenario (`scr_add_man.gml:94` y `:110`). Sin esto, un guardsman se crearia como un
scout del Chapter con armadura de potencia.

### 7.3 La creacion de la unidad

En el `switch (man_role)` de dentro de `if (other_gear == true)` (lineas 26-66), anadir
al principio del switch:

```gml
            case "Guardsman":
                spawn_exp = 10;
                _unit = new TTRPG_stats("imperial_guard", target_company, _company_slot, "guardsman");
                // The levy arrives with whatever small arms the local manufactorum last
                // stamped: roughly one trooper in five musters with an Autogun instead of a
                // Lasgun. start_gear equips the Lasgun inside the constructor, so the swap
                // happens here; the rifle never existed, so nothing goes back to the armoury.
                if (irandom(99) < 20) {
                    _unit.alter_equipment({wep1: "Autogun"}, false, false);
                }
                break;
            case "Guard Sergeant":
                spawn_exp = 10;
                _unit = new TTRPG_stats("imperial_guard", target_company, _company_slot, "guard_sergeant");
                break;
```

Notas:

- **No se toca `obj_ini.race`**: ese array no existe aqui (seccion 3.3). La faccion la
  lleva `allegiance`, que el constructor ya pone a `"imperial_guard"`.
- `alter_equipment({wep1: "Autogun"}, false, false)` con los dos ultimos parametros en
  `false` significa "no tomes del arsenal, no devuelvas al arsenal": el Lasgun de
  `start_gear` no se devuelve a la forja (`scr_unit_equip_functions.gml:167-174`, la
  devolucion solo ocurre con `_to_armoury == true`).
- `alter_unit_equipment` recorre las ranuras fijas y salta las que no esten en el struct
  (`scr_unit_equip_functions.gml:414-418`), asi que un struct con solo `wep1` es valido.

### 7.4 Los nombres

En el segundo `switch (man_role)` de `scr_add_man.gml` (lineas 78-92), anadir:

```gml
        case "Guardsman":
        case "Guard Sergeant":
            _name = global.name_generator.GenerateFromSet("imperial_male");
            break;
```

El set `imperial_male` ya existe en este repo (`datafiles/main/name_loader.json:4-7`).

### 7.5 Donde musitan

El `home_spot` que se pasa a `scr_add_man` se entrega a
`allocate_unit_to_fresh_spawn` (`scr_marine_struct.gml:2026`). **En este repo los valores
validos son `"home"`, `"default"` o el nombre de una estrella** (linea 2056 y 2068). El
fork usa `"home_planet"`, que aqui no existe: caeria en
`find_star_by_name("home_planet")`, no encontraria nada y llamaria recursivamente al
caso por defecto. Funciona por accidente, pero se pierde una busqueda por unidad.

Para la Guardia se usa **`"home"`**, que es explicito: el Governor leva los hombres desde
su planeta.

### 7.6 Verificacion de la fase 1

1. Con el cheat `guardsman 5` (que se anade en la fase 9, o calling `scr_add_man` a mano
   desde la consola de debug) se crean 5 guardsmen en la HQ.
2. Cada uno lleva Flak Armour, Lasgun y Bayonet.
3. El Autogun se asigna por tirada independiente **por unidad**, asi que no hay "uno de
   cada cinco" garantizados: con 5 guardsmen puede salir 0, 1, 2, 3, 4 o 5 Autoguns.
   Para medir la proporcion hay que crear una muestra grande (por ejemplo 1000) y
   comprobar que la proporcion de Autogun se acerca al 20% (tolerancia +-5 puntos).
4. `unit.allegiance` es `"imperial_guard"` y `unit.race()` sigue siendo 1.
5. `unit.max_health()` esta entre 60 y 72 (constitution 22 +/- 2).
6. La unidad aparece en la HQ (pantalla 11) y **no** cuenta como marine del Chapter
   (`obj_controller.marines` no sube).
7. No hay crash al crearse. Si lo hay, la causa mas probable es el orden del roll de
   stats frente a `alter_equipment` (el constructor de `scr_marine_struct.gml` hace el roll
   en 201-233 y equipa en 235-241).

### 7.7 Rollback de la fase 1

Un solo fichero (`scr_add_man.gml`). Si se revierte despues de haber creado unidades, esas
unidades quedan huerfanas en `obj_ini.TTRPG[0]` con un rol que ya no existe en el codigo;
la partida se rompe. **Rollback = volver al commit anterior y empezar una partida
nueva**, no solo revertir el fichero.

---

## 8. Fase 2. La compra

> **Actualizado.** Esta fase se implemento tal cual, pero la unidad de compra ha cambiado:
> ahora se compran **escuadras** (10 guardias y 1 sargento) y no guardias sueltos. El
> detalle esta en `docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md`, fase 2. El bono de
> "1 sargento por cada 10 guardias" desaparece: el sargento viaja con la escuadra.
> Lo que sigue describe el estado original de la fase, como referencia historica.

### 8.1 El precio

En `scripts/scr_trade/scr_trade.gml`, dentro de `relative_trade_values` (lineas 3-29),
anadir:

```gml
        "Guardsman": 0.25,
```

Ojo al tipo: el resto de entradas son enteros (15, 40, 450, 100). `0.25` es un real y
**funciona**, porque `their_worth += _opt.number * relative_trade_values[$ _opt.data_label]`
(linea 590) trabaja con reales. El valor "0.25 por cabeza" lo eligio el usuario (decision 1
de la seccion 19); el fork usa 0.5 y el resto de alternativas estan en la seccion 18.3.

### 8.2 El boton de demanda

En el `switch (diplomacy_faction)`, rama `case 2:` (lineas 404-409), anadir una linea:

```gml
            new_demand_buttons(GUARD_DISPOSITION_GATE, "Guardsman", "merc", GUARD_TRADE_MAX);
```

`GUARD_TRADE_MAX` es un macro nuevo (2000, el mismo tope que el fork; seccion 18.1).
El boton nace deshabilitado si el Gobernador esta por debajo del umbral
(`scr_trade.gml:389-392`), que es el mecanismo de "permiso" del que habla la seccion 3.6.

### 8.3 La rama de la leva

En `scripts/scr_trade/scr_trade.gml`, dentro de la rama `_opt.trade_type == "merc"`
(lineas 93-100), anadir la rama de la Guardia **antes** del `else` final:

```gml
            } else if (_opt.trade_type == "merc") {
                if (!struct_exists(trading_object, "mercenaries")) {
                    trading_object.mercenaries = {};
                }
                if (_type == "Guardsman") {
                    // The Sector Governor raises the regiment straight from his homeworld
                    // PDF, so they muster at the chapter's home planet with no convoy.
                    repeat (_opt.number) {
                        scr_add_man("Guardsman", 0, "", "", 0, true, "home", {}, true);
                    }
                    // Muster one Guard Sergeant per full group of GUARD_SQUAD_SIZE
                    // Guardsmen; this ratio does not assign a squad leader.
                    repeat (floor(_opt.number / GUARD_SQUAD_SIZE)) {
                        scr_add_man("Guard Sergeant", 0, "", "", 0, true, "home", {}, true);
                    }
                    with (obj_ini) {
                        scr_company_order(0);
                    }
                } else {
                    // Every other mercenary type arrives by trade convoy.
                    trading_object.mercenaries[$ _type] = {
                        quality: "standard",
                        number: _opt.number,
                    };
                }
```

Diferencias con el fork, y por que:

| Fork | Aqui | Motivo |
|---|---|---|
| `obj_ini.race[...] = eFACTION.IMPERIUM` | nada | `obj_ini.race` no existe en este repo |
| `scr_add_man(..., "home_planet", ...)` | `"home"` | el fork solo acepta `"home"` / `"default"` / nombre de estrella |
| un sargento por 10, un HWT por 100, una Chimera por 200 | solo el sargento por 10 | los HWT y la Chimera son vida agrupada y vehiculos; van en la fase opcional 10 y 11 |
| `alter_disposition(-max(1, round(num / 200)))` | nada (o con suelo, ver 8.5) | la disposicion es permiso, no precio |
| el `trading_object.mercenaries` se rellena para todos | solo para los no-Guardia | la Guardia no viaja en convoy |

### 8.4 La probabilidad del trato

El calculo normal de `calculate_deal_chance` (`scr_trade.gml:685-722`) compara el valor
de lo que se pide (`their_worth`, que para 2000 guardsmen es 500) con el valor de lo que
se ofrece (`my_worth`, que para la requisicion es 1 por punto). Con la requisicion
valorada a 1 y la leva a 0.25 por cabeza, la aritmetica da siempre `deal_chance` muy bajo:
el Governor nunca vendria 2000 hombres por 500 de requisicion.

El fork lo resuelve con un override (su `scr_trade.gml:792-819`). Se porta adaptado:

```gml
        // Guardsmen are abundant Imperial line troops the Sector Governor hands over by
        // the thousand, not a haggled rarity, so the base trade overhead does not apply
        // to a pure Guard levy. They cost a flat GUARD_REQUISITION_PER_HEAD requisition
        // each. If the offered requisition covers the guardsmen demanded, the Governor
        // obliges outright, otherwise he declines. Only triggers when guardsmen are the
        // sole demand, so it cannot be used to slip other goods through cheaply.
        var _guard_num = 0;
        var _other_demand = false;
        for (var gi = 0; gi < array_length(demand_options); gi++) {
            if (demand_options[gi].number > 0) {
                if (demand_options[gi].label == "Guardsman") {
                    _guard_num += demand_options[gi].number;
                } else {
                    _other_demand = true;
                }
            }
        }
        if ((_guard_num > 0) && !_other_demand) {
            var _req_offered = 0;
            for (var ri = 0; ri < array_length(offer_options); ri++) {
                if (offer_options[ri].label == "Requisition") {
                    _req_offered += offer_options[ri].number;
                }
            }
            deal_chance = _req_offered >= ceil(_guard_num * GUARD_REQUISITION_PER_HEAD) ? 100 : 0;
        }
```

Va justo despues de `deal_chance = (100 - penalty) - (their_worth - (my_worth * dif_penalty));`
(linea 717) y antes del `var _chance = clamp(...)` (linea 719).

**Que se ve en pantalla y que ocurre en realidad.** `deal_chance` se convierte en etiqueta
con `clamp(floor(deal_chance / 20), 0, 6)` y la tabla `chance_chart`
(`scr_trade.gml:675-683`) tiene siete entradas:

| Indice | Etiqueta | `deal_chance` |
|---|---|---|
| 0 | Impossible | 0 to 19 |
| 1 | Very Unlikely | 20 to 39 |
| 2 | Unlikely | 40 to 59 |
| 3 | Moderate Chance | 60 to 79 |
| 4 | Likely | 80 to 99 |
| 5 | Very Likely | 100 to 119 |
| 6 | Unrefusable | 120 o mas |

Con `deal_chance = 100` la etiqueta es **"Very Likely"**, no "Unrefusable": para llegar a
"Unrefusable" haria falta 120, y `deal_chance` esta acotado a 100 por la tirada
(`attempt_rand = roll_dice_chapter(1, 100, "high")`, `scr_trade.gml:277`, y el exito es
`attempt_rand <= deal_chance`).

Pero el **resultado si es garantizado**: con `deal_chance = 100` cualquier tirada de 1 a
100 cumple la comparacion, asi que el trato se cierra siempre. Con `deal_chance = 0` no se
cierra nunca. El override es, por tanto, un interruptor binario, y la etiqueta es
cosmetica.

Esto es lo que hace el fork tambien (su override pone 100 y 0), asi que no hay que
inventar nada. Lo que hay que tener claro es que **"Very Likely" no significa "puede
fallar"** en este caso, y que la verificacion debe comprobarse por el resultado, no por
la etiqueta. Si en algun momento se quiere que la etiqueta diga "Unrefusable", haria
falta subir el tope de la tirada, lo que toca `scr_trade.gml:277` y afecta a todos los
comercios: no entra en este plan.

### 8.5 Disposicion: permiso y no precio

Decision ya tomada en `PROPUESTA_DISPOSICION_INDOMITUS.md` y aplicada aqui: **la compra
de Guardia no baja la disposicion del Gobernador**. El precio esta en la requisicion.

Si el usuario quiere que la leva si muerque la disposicion, la version con suelo es:

```gml
                    alter_disposition_floored(diplomacy_faction, -max(1, round(_opt.number / 200)), GUARD_DISPOSITION_GATE);
```

y requiere anadir el helper `alter_disposition_floored` a
`scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` tal como esta escrito en la
propuesta. **No se implementa**: la decision 2 de la seccion 19 esta cerrada y descarta
esta variante.

### 8.6 Verificacion de la fase 2

1. Con el Gobernador por encima de 35, el boton "Guardsman" aparece y esta habilitado.
2. Con el Gobernador por debajo de 35, el boton aparece gris y el tooltip dice
   "{0} disposition required".
3. Pidiendo 200 guardsmen y ofreciendo 50 de requisicion, la etiqueta muestra
   "Very Likely" y **el trato se cierra siempre** (`deal_chance = 100`, la tirada va de 1
   a 100 y siempre es menor o igual). La leva llega al planeta natal.
4. Pidiendo 200 y ofreciendo 25, la etiqueta muestra "Impossible" y no llega nadie
   (`deal_chance = 0`, la tirada nunca es 0).
5. La compra **no** baja la disposicion del Gobernador.
6. Tras la compra hay 200 guardsmen en `obj_ini.TTRPG[0]`, mas 20 sargentos, y el juego
   **no** se congela durante la compra (si se congela, falta omitir la ordenacion por
   unidad y ordenar una sola vez al final, como indica 7.1).

### 8.7 Rollback de la fase 2

Un solo fichero (`scr_trade.gml`). La compra es transitoria: si se revierte, las unidades
compradas se quedan en la HQ y son inofensivas.

---

## 9. Fase 3. La pantalla Auxilia

### 9.1 La lista de roles

Nuevo helper, en `scripts/scr_roster/scr_roster.gml`, al final del fichero:

```gml
/// @function auxilia_roles
/// @description Single source of truth for which unit roles belong to the Auxilia screen
/// (managing 16). These are non-Astartes auxiliary mercenaries mustered into company 0
/// alongside the Headquarters, but managed on their own screen. Add future merc roles here
/// and they will automatically appear under Auxilia and be excluded from the Headquarters
/// detail view.
/// @returns {array}
function auxilia_roles() {
    return ["Guardsman", "Guard Sergeant", "Veteran Guard"];
}
```

Es el mismo helper que el fork (`scr_roster.gml:1014-1023`), reducido a los tres roles
del alcance. `Veteran Guard` aparece en la fase 6; se puede dejar desde el principio para
no tocar dos veces la misma lista.

### 9.2 El grupo 16 en la vista de especialidades

En `scripts/scr_special_view/scr_special_view.gml`:

**a) Recoger la Auxilia** (despues del bloque de la HQ, que acaba en la linea 90):

```gml
    if ((command_group == 16) || (command_group == 0)) {
        // Auxilia: the Guard levy, by role rather than by specialist group.
        var _auxilia = collect_role_group("all", "", false, { roles: auxilia_roles() });
        for (var i = 0; i < array_length(_auxilia); i++) {
            unit = _auxilia[i];
            array_push(_already_used, unit.marine_number);
            add_man_to_manage_arrays(_auxilia[i]);
        }
    }
```

`collect_role_group` con `{ roles: [...] }` ya existe en este repo
(`scr_UnitGroup.gml:659` y el filtro `roles_valuate` en `:799-801`), asi que no hay que
escribir nada nuevo de busqueda.

**b) Excluir la Auxilia de la HQ** (linea 85):

```gml
            yep = !(_unit.IsSpecialist(SPECIALISTS_TECHS) || _unit.IsSpecialist(SPECIALISTS_CHAPLAINS) || _unit.IsSpecialist(SPECIALISTS_LIBRARIANS) || _unit.IsSpecialist(SPECIALISTS_APOTHECARIES)) && !array_contains(auxilia_roles(), _unit.role());
```

Sin esta linea, los guardsmen salen dos veces: en la Auxilia y en el Cuartel General.

### 9.3 El panel AUXILIA

En `scripts/scr_management/scr_management.gml`, anadir un panel nuevo **despues** del
panel de HEADQUARTERS (que acaba en la linea 82):

```gml
        pane = instance_create(475, 180 - 48, obj_managment_panel);
        pane.company = 0;
        pane.manage = 16;
        pane.header = 3;
        pane.title = "AUXILIA";

        var _auxilia_units = _command_company.get_from({ roles: auxilia_roles() }, true, true);

        _auxilia_units = _auxilia_units.index_roles();

        pane.line = array_join(pane.line, _auxilia_units.create_plural_strings_array());
```

`get_from` con `{ roles: [...] }` es el mismo mecanismo que usan los otros paneles
(`scr_management.gml:25`, `:41`, `:55`, `:68`).

La posicion (475, 180 - 48) reutiliza el hueco del RECLUSIUM cuando este no existe
(`scr_management.gml:19`): si no hay curas, ese panel no se crea y el hueco queda libre.
Si con el panel de la Guardia choca con otro, se ajusta la coordenada.

### 9.4 Los titulos

En `scripts/scr_ui_manage/scr_ui_manage.gml`, dos sitios:

**a)** el primer `switch (managing)` (lineas 385-401):

```gml
            case 16:
                _company_name = localize("Auxilia");
                break;
```

**b)** el segundo `switch (managing)` (lineas 1091-1110):

```gml
                    case 16:
                        fx = localize("Auxilia");
                        break;
```

Sin `localize()` el titulo no se traduciria, que es justo lo que `scr_company_view.gml:387`
hace con los otros grupos.

### 9.5 La navegacion entre vistas

En `scripts/scr_company_view/scr_company_view.gml`:

**a) El wraparound** (lineas 520-531). Hoy la vista 1 es la primera y la 15 la ultima:

```gml
    if (_change) {
        var _new_view = managing + _change_value;
        if (scr_has_adv_any(["Spiritual Healers", "Tech-Cult Religion"])) {
            if (_new_view == 14) {
                _new_view += _change_value;
            }
        }
        if (_new_view > 16) {
            _new_view = 1;
        }
        if (_new_view == 0) {
            _new_view = 16;
        }
        switch_view_company(_new_view);
    }
```

El salto del 14 tiene una logica especial (el Reclusium se salta cuando hayadvanced
"Spiritual Healers" o "Tech-Cult Religion"). La Auxilia **no** tiene ese problema: es una
vista propia, siempre disponible. Por eso se baja el "siguiente" a 16 y el "anterior" de
la 1 salta a la 16.

**b) El atajo de teclado** (lineas 537-560). Se elige la **U**, que esta libre (la Q, E,
R, T, Y ya estan usados):

```gml
        } else if (press_exclusive(ord("U"))) {
            switch_view_company(16);
        }
```

### 9.6 La vista de la Auxilia: primero individual

La pieza larga del fork es `draw_auxilia_squad_rows` (`scr_ui_manage.gml:1814-1990` en el
fork): una fila por escuadra en vez de una fila por hombre. **No se porta en esta fase.**

El motivo es concreto: la vista por defecto de `scr_ui_manage.gml` (lineas 961-990)
recorre `display_unit` en bucle con un maximo de `MANAGE_MAN_SEE` (34) filas por pagina.
Con 1000 guardsmen habria que paginar 30 veces. La vista individual **funciona** desde el
primer dia; la colapsada es una mejora de comodidad, no una funcion.

Decision: la vista individual se queda. La colapsada va a la fase opcional 12.

### 9.7 Verificacion de la fase 3

1. En la pantalla de gestion aparece un panel "AUXILIA".
2. Al pulsarlo se abre la vista 16 y se listan los guardsmen y los sargentos.
3. Los guardsmen **no** aparecen en la vista 11 (Cuartel General).
4. Los botones "anterior" y "siguiente" recorren 11 -> 12 -> ... -> 16 -> 1.
5. La tecla U abre la Auxilia.
6. El titulo de la pantalla es "Auxilia, <nombre del capitulo>".

### 9.8 Rollback de la fase 3

Cuatro ficheros de UI, sin estado. Revertir los cuatro deja la gestion como estaba. La
unica trampa: si se crean unidades de la Guardia y luego se revierte la fase 3, esas
unidades aparecen en la HQ (la exclusion desaparece) pero no se rompen. Es recuperable
volviendo a la fase 3.

---

## 10. Fase 4. Que lleguen a batalla

### 10.1 El filtro del roster

En `scripts/scr_roster/scr_roster.gml`, dentro de `update_roster` (lineas 111-164), el
bloque que decide si una unidad pasa el filtro esta en las lineas 120-129:

```gml
                if (_unit.squad_type() != "none") {
                    _valid_type = array_contains(_valid_squad_types, _unit.squad_type());
                } else {
                    var _armour_data = _unit.get_armour_data();
                    if (is_struct(_armour_data)) {
                        if (_armour_data.has_tag("dreadnought")) {
                            _valid_type = _allow_dreadnoughts;
                        }
                    }
                    // The Guard answers to its own filter button rather than to the squad
                    // filters, because a guardsman has no squad type.
                    if (array_contains(auxilia_roles(), _unit.role())) {
                        _valid_type = array_contains(_valid_squad_types, "guardsman");
                    }
                }
```

### 10.2 El boton Guardsmen

En `scripts/scr_roster/scr_roster.gml`, dentro de `determine_full_roster` (el bloque que
crea los botones de escuadra alrededor de la linea 296-310), anadir:

```gml
                        // The Guard has no squad type, so it needs its own filter button.
                        if (array_contains(auxilia_roles(), _unit.role()) && !array_contains(_squads, "guardsman")) {
                            array_push(_squads, "guardsman");
                            new_squad_button("Guardsmen", "guardsman");
                        }
```

`new_squad_button` ya pluraliza el texto (`scr_roster.gml:173-187`), asi que el nombre
puede ser "Guardsman" y sale "Guardsmen" solo.

### 10.3 La columna de formacion

En `scripts/scr_roster/scr_roster.gml`, dentro de `add_unit_to_battle` (la funcion que
termina en la linea 667-672), antes de la resolucion del bloque:

```gml
    // The Guard fights in the movable Hirelings block (bat_hire_column), so the player can
    // position the levy anywhere on the formation screen as a single line, instead of
    // being pinned to a fixed front column.
    if (array_contains(auxilia_roles(), _unit.role())) {
        col = obj_controller.bat_hire_column;
    }
```

Y la resolucion del bloque se queda **como esta** en este repo:

```gml
    targ = instance_nearest(col * 10, 240, obj_pnunit);

    obj_ncombat.player_unit_index.add_to_index([unit]);
    with (targ) {
        scr_add_unit_to_roster(unit, is_local);
    }
```

El fork usa `formation_block(ftype, col)` con un `ftype` ("hire", "devastator"). Aqui no
existe esa funcion: la columna ya codifica la posicion (`col * 10` en X), y
`obj_controller.bat_hire_column` es el unico dato que hace falta.

Comprobacion previa a escribir esto: `obj_controller.bat_hire_column` tiene que estar
resuelto antes de que se llame `add_unit_to_battle`. En `setup_battle_formations`
(`scr_roster.gml:488-495`) ya se resuelve `obj_controller.bat_deva_for`,
`bat_assa_for`, `bat_tact_for`, `bat_vete_for` y `bat_hire_for`; hay que confirmar que la
columna de la Guardia se lee de ahi y no de otro sitio.

### 10.4 Verificacion de la fase 4

1. En la pantalla de formacion hay un boton "Guardsmen" que filtra solo a la Guardia.
2. Al selecionar los guardsmen y entrar en batalla, aparecen en su propia linea, separada
   de los Marines, y esa linea se puede mover desde la barra de Hirelings.
3. Los guardsmen **no** se mezclan con los Marines en la misma columna.
4. El contador de fuerzas de la Guardia es correcto al final de la batalla.

### 10.5 Rollback de la fase 4

Un solo fichero (`scr_roster.gml`). Sin estado persistente: la formacion se recalcula en
cada batalla.

---

## 11. Fase 5. Que peleen bien

### 11.1 El tope de volley

**El problema.** `find_stack_index` (`scr_player_combat_weapon_stacks.gml:61-79`) fusiona
todas las armas del mismo nombre en una sola pila. Con 1000 guardsman con Lasgun sale una
pila con `wep_num = 1000` y `att = 60000`. Esa pila es **una sola entrada** en la pantalla
de disparo: el jugador solo puede dirigirla a un bloque enemigo, y los 1000 disparos
occuren en un unico turno.

**La solucion del fork.** `find_capped_stack_index` (`scr_player_combat_weapon_stacks.gml`
del fork, lineas 118-138) trocea la pila en trozos de `GUARD_VOLLEY_SIZE` (100), de modo
que 1000 guardsmen son 10 entradas de disparo independientes. Cada entrada tiene su
propio objetivo, su propia municion y su propio turno de lectura en la interfaz.

El efectoPractico es de **direccion de fuego**, no de potencia: el jugador reparte la
leva entre varios bloques enemigos en vez de volcarla entera en uno.

En `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml`, anadir
el helper (el fork lo llama `find_capped_stack_index`):

```gml
/// @self Id.Instance.obj_pnunit
/// Like find_stack_index, but caps how many shooters share a stack so a large body of
/// identically-armed troops (a guard levy of lasguns) splits into several smaller stacks
/// instead of one levy-wide one. Each capped stack fires and picks its target on its own,
/// the way the enemy's obj_enunit blocks already do. Fills a partial chunk first, opens a
/// fresh stack when the current one is full, and only as a last resort (all stack slots
/// used) merges over the cap so fire is never silently dropped.
/// @param {string} weapon_name Name of the weapon to place.
/// @param {real} cap Maximum shooters per stack.
/// @returns {real} Index of the stack, or -1 if there is no room.
function find_capped_stack_index(weapon_name, cap) {
    // 1. a matching, un-led chunk that still has room
    for (var si = 1; si < array_length(wep); si++) {
        if (wep[si] == weapon_name && wep_title[si] == "" && wep_num[si] < cap) {
            return si;
        }
    }
    // 2. no room left in any existing chunk: start a fresh one
    for (var si = 1; si < array_length(wep); si++) {
        if (wep[si] == "" && wep_title[si] == "") {
            return si;
        }
    }
    // 3. stack slots exhausted: merge over the cap rather than drop the shots
    for (var si = 1; si < array_length(wep); si++) {
        if (wep[si] == weapon_name && wep_title[si] == "") {
            return si;
        }
    }
    return -1;
}
```

Y en `scr_player_combat_weapon_stacks()` (la rama del arma a distancia, alrededor de la
linea 234), cambiar la obtencion del indice:

```gml
                    var weapon_stack_index = find_stack_index(primary_ranged.name, head_role, unit);
```

por:

```gml
                    // The Guard levy is split into volleys of GUARD_VOLLEY_SIZE shooters so
                    // each volley picks its own target, instead of the whole regiment
                    // merging into a single lasgun stack that can only hit one block.
                    var weapon_stack_index = 0;
                    if (array_contains(auxilia_roles(), unit.role())) {
                        weapon_stack_index = find_capped_stack_index(primary_ranged.name, GUARD_VOLLEY_SIZE);
                    } else {
                        weapon_stack_index = find_stack_index(primary_ranged.name, head_role, unit);
                    }
```

El sargento y el Veterano tambien entran por la rama de la Guardia (su rol esta en
`auxilia_roles()`), asi que un sargento con Laspistol tambien se trocea. Es coherente:
la lista de roles es la fuente unica de verdad.

**Aviso de capacidad.** El numero de pilas de armas esta acotado por el tamano de los
arrays (`wep`, `att`, `apa`, `range`, `wep_num`, `ammo`, ...). Una leva de 1000 con
Lasgun necesita 10 pilas, pero si el jugador lleva tambien Bolters, Lascannons y los
vehiculos, el limite de 71 (el que usa el fork) se puede quedar corto. La rama 3 del
helper (fusionar por encima del tope) evita perder disparos, pero produce una pila
gigante: es degradacion aceptable, no un crash. **Comprobacion obligatoria**: con una
leva de 1000 guardsmen y 10 companias completas, medir cuantas pilas quedan libres.

### 11.2 El cover save

**El problema.** En este repo no hay cover save para nadie. La Guardia del fork tiene
0.4 y los Astartes 0.15, con la distancia al enemigo como factor. Aqui **no hay
distancia**: `scr_clean` recibe `(target_object, target_is_infantry, hostile_shots,
hostile_damage, hostile_weapon, hostile_range, hostile_splash, hostile_armour_pierce)`
(`scr_clean.gml:136`) y `scr_shoot` (`scr_shoot.gml:97, 133, 184`) no calcula ninguna
distancia.

**Decision.** La primera version del cover save es **plana**, sin distancia: reduce de
forma determinista el dano de cada impacto. No es una tirada aleatoria para evitar el
impacto. No cambia ninguna firma de funcion, que es lo que hace que el cambio sea barato
y reversible.

**Alcance (decision 3 de la seccion 19, cerrada):** el cover save alcanza a la Guardia
(0.4) y a los Astartes (0.15). Ninguna otra unidad cambia.

En `scripts/scr_clean/scr_clean.gml`, dentro de `damage_infantry` (lineas 199-305), justo
despues de calcular `_modified_damage` (despues de la linea 280, antes del bloque de
`Fleshborer`):

```gml
        // Keep this mitigation scoped to Guard roles and Astartes; other auxiliaries
        // share this damage path but are not part of the balance change.
        var _cover_save = 0;
        if (array_contains(auxilia_roles(), marine.role())) {
            _cover_save = GUARD_COVER_SAVE;
        } else if (marine.base_group == "astartes") {
            _cover_save = MARINE_COVER_SAVE;
        }
        if (_cover_save > 0) {
            _modified_damage = round(_modified_damage * (1 - _cover_save));
        }
```

`marine` es la variable local que ya existe en el bucle (`scr_clean.gml:240`). El acceso a
`base_group` desde fuera del struct es el patron canonico del repo (por ejemplo
`scr_boarding_actions.gml:45`, `obj_ncombat/Alarm_5.gml:53`).

**Alcance real del cambio**: el cover save plano (sin distancia) solo puede alcanzar a
dos grupos, porque el motor no tiene distancia (`scr_clean.gml:136` no la recibe y
`scr_shoot.gml:97, 133, 184` no la calcula):

1. La Guardia (0.4), que es nueva: no hay balance existente que romper.
2. Los Astartes (0.15), que reciben un **cambio de balance global deliberado**. Se aplica
   tambien cuando el jugador no recluta ni despliega Guardia; no es un efecto condicionado
   a que la Auxilia este presente.

Todo lo demas (Skitarii, Sororitas, Rangers, Orks y cualquier otra unidad del jugador que
comparte bloque) conserva el comportamiento actual, que es no tener cover save. La decision
de dar el 15% a los Astartes ya esta cerrada y debe tratarse como un cambio global de balance.
Por eso
el `else if` tiene que comprobar `base_group == "astartes"` en vez de usar un `else`.

La variante con distancia (la del fork) queda como mejora futura: requiere pasar la
distancia desde `scr_shoot` hasta `damage_infantry`, lo que toca tres firmas de funcion
y un calculo de distancia que este repo no tiene. **No entra en este plan.**

### 11.3 El espacio de transporte

En `scripts/scr_marine_struct/scr_marine_struct.gml`, dentro de `get_unit_size` (lineas
619-633):

```gml
    static get_unit_size = function() {
        var unit_role = role();
        var arm = armour();
        var sz = 1;
        // Guardsmen are line infantry and berth far denser than power-armoured Astartes:
        // a single trooper takes only a tenth of a marine's slot.
        if (array_contains(auxilia_roles(), unit_role)) {
            size = 0.1;
            return size;
        }
        if (string_count("Dread", arm) > 0) {
            sz += 5;
        } else if (array_contains(global.list_terminator_armour, arm)) {
            sz += 1;
        }
        if (unit_role == obj_ini.player_role_data[eROLE.CHAPTERMASTER].role) {
            sz++;
        }
        size = sz;
        return size;
    };
```

Sin esto, una leva de 1000 guardsmen ocupa 1000 huecos de transporte (los mismos que
1000 marines) y no cabe en ninguna nave. Con 0.1, una leva de 1000 ocupa 100 huecos.

**Aviso**: `get_unit_size` se llama en `allocate_unit_to_fresh_spawn` (linea 2048) y en
varios puntos de cambio de equipo. El `return` temprano con 0.1 es lo que hace el fork y
evita que el size se recalcule con el resto de reglas.

### 11.4 Verificacion de la fase 5

1. Una leva de 200 guardsmen aparece en la pantalla de disparo como 2 entradas de
  Laser (100 cada una) y cada una puede dirigirse a un bloque enemigo distinto.
2. Un disparo contra un guardsman inflige ~60% del dano: el cover save se nota.
3. Un disparo contra un marine inflige ~85% del dano.
4. Un disparo contra un Skitarii, una Sororita o un Ranger inflige el 100% del dano: su
   comportamiento no ha cambiado.
5. Una leva de 1000 guardsmen se transporta en una nave que no cabe en 1000 marines.
6. La Guardia no muere de golpe: tras una batalla perdida, quedan supervivientes.

### 11.5 Rollback de la fase 5

Tres ficheros (`scr_player_combat_weapon_stacks.gml`, `scr_clean.gml`,
`scr_marine_struct.gml`). Sin estado persistente. El cover save y el tope de volley son
independientes entre si: se pueden revertir por separado.

---

## 12. Fase 6. Veterania y promocion

### 12.1 La regla de veterania: una sola

**Decision cerrada: la veterania se gana solo por batallas sobrevividas** (decision 8 de
la seccion 19). Cada guardsman que sobrevive a una batalla en la que ha disputado recibe
`GUARD_BATTLE_XP` experiencia. Nada mas.

No hay XP por bajas, no hay contador `guard_kills` y no hay loteria entre supervivientes.
Los tres quedan fuera del plan de forma definitiva, no "pendientes de decidir".

**Por que.** El fork tiene las dos reglas: `GUARD_BATTLE_XP` por batalla ganada y
`GUARD_KILL_XP` por baja, con una loteria que reparte el XP de las bajas entre los
supervivientes (`obj_ncombat/Alarm_7.gml` del fork, lineas 11-43). El contador de bajas
del fork (`scr_shoot.gml:413-419` del fork) suma las bajas de **cualquier** disparo hecho
con un arma de la Guardia, sin distinguir quien disparo: es una aproximacion.

En este repo la contabilidad de bajas por rol no es mecanica: las unidades del jugador
son structs `TTRPG_stats` en `unit_struct`, pero los enemigos son bloques agregados
(`dudes_num`, `dudes_hp`) y un mismo disparo puede matar a Marines y a guardsmen en la
misma pila. Para hacerlo bien habria que marcar cada pila con su propietario y repartir
las bajas por rol, que es trabajo de motor y no de la Auxilia.

Una regla entera (batallas sobrevividas) se puede explicar al jugador en una linea y no
produce numeros raros. Con `GUARD_BATTLE_XP = 5` y `GUARD_VETERAN_XP = 90`, los
Guardsmen se crean con 10 XP (`spawn_exp = 10` en la fase 1), por lo que necesitan
**16 victorias adicionales** para llegar a 90 XP y ascender.

**Consecuencia sobre los ficheros.** La fase 6 **no toca** `objects/obj_ncombat/Create_0.gml`
ni `scripts/scr_shoot/scr_shoot.gml`. Solo toca `objects/obj_ncombat/Alarm_7.gml`,
`scripts/scr_roster/scr_roster.gml`, `scripts/scr_promote/scr_promote.gml` y
`objects/obj_controller/Alarm_6.gml`.

### 12.2 El reparto de XP

En `objects/obj_ncombat/Alarm_7.gml`, al final de una victoria, dar `GUARD_BATTLE_XP`
a cada Guardsman superviviente que participo en la batalla. La fuente de participantes
debe ser `obj_ncombat.player_unit_index`, que se llena desde `add_unit_to_battle`;
no se debe conceder XP solo por compartir `location_string` con `battle_loc`.

El fork lo hace en sus lineas 11-23 (la parte de `GUARD_BATTLE_XP`); las lineas 25-43
son la loteria de `GUARD_KILL_XP`, que no se portan.

La estructura: recorrer los Guardsmen indexados en `obj_ncombat.player_unit_index` (los
roles se guardan en `role_index`), filtrar los que siguen vivos y sumarles la experiencia.
Esto excluye tanto a los muertos como a las unidades que estaban en reserva o en la misma
ubicacion pero no fueron seleccionadas para la batalla.

### 12.3 La promocion a Veterano

En `scripts/scr_roster/scr_roster.gml`, dos funciones nuevas:

```gml
/// @description Promote one basic Guardsman to Veteran Guard: role swap plus the veteran
/// stat buff. Shared by promote_auxilia_to_veteran (bulk path) and the Auxilia screen
/// Promote button (selection path). No XP gate here; callers gate on GUARD_VETERAN_XP.
/// @param {Struct.TTRPG_stats} _unit The Guardsman to promote.
function promote_guardsman_to_veteran(_unit) {
    _unit.update_role("Veteran Guard");
    _unit.stat_boosts({
        ballistic_skill: 8,
        constitution: 6,
        dexterity: 4
    });
}

/// @description Promote every basic Guardsman that has earned enough experience, applying
/// the veteran stat buff. Pass a company index to limit promotion to one company, or
/// leave it undefined to promote every Guardsman in the Auxilia.
/// @param {real} [_company] Optional company index to limit promotion to.
/// @returns {real} Number of troopers promoted.
function promote_auxilia_to_veteran(_company = undefined) {
    var _troops = collect_role_group("all", "", false, { roles: ["Guardsman"] });
    var _count = 0;
    for (var _i = 0; _i < array_length(_troops); _i++) {
        var _unit = _troops[_i];
        if (_company != undefined && _unit.company != _company) {
            continue;
        }
        if (_unit.experience < GUARD_VETERAN_XP) {
            continue;
        }
        promote_guardsman_to_veteran(_unit);
        _count++;
    }
    return _count;
}
```

`stat_boosts` ya existe en este repo (`scr_marine_struct.gml:672`) y reequilibra la
constitucion contra la vida actual.

### 12.4 La rama de promocion de la Auxilia

En `scripts/scr_promote/scr_promote.gml`, en `setup_promotion_popup` (que empieza en la
linea 2), anadir al principio:

```gml
    // The Auxilia screen (managing 16) promotes Guardsmen with a direct role swap to
    // Veteran Guard, not with the marine company-move popup. Promote every selected basic
    // Guardsman that has earned GUARD_VETERAN_XP; sergeants and existing Veterans are
    // skipped.
    if (managing == 16) {
        var _vets = 0;
        for (var _g = 0; _g < array_length(display_unit); _g++) {
            if (man_sel[_g] == 1 && man[_g] == "man" && ma_role[_g] == "Guardsman") {
                var _grd = display_unit[_g];
                if (_grd.experience >= GUARD_VETERAN_XP) {
                    promote_guardsman_to_veteran(_grd);
                    _vets++;
                }
            }
        }
        scr_popup(localize("Veteran Guard"), localize("Promoted {0} Guardsmen to Veteran Guard.", [_vets]), "");
        exit;
    }
```

### 12.5 El veto de promocion

En `objects/obj_controller/Alarm_6.gml`, el bloque de las lineas 13-19 desactiva el boton
de promoscion cuando la unidad seleccionada no es especialista de rango ni de veterania.
Un guardsman no lo es, asi que el veto bloquea el boton. La excepcion:

```gml
                if (ma_promote[f] == 0 && (!unit.IsSpecialist(SPECIALISTS_RANK_AND_FILE)) && (!unit.IsSpecialist(SPECIALISTS_SQUAD_LEADERS)) && (!unit.IsSpecialist(SPECIALISTS_VETERANS)) && (!array_contains(auxilia_roles(), unit.role()))) {
                    sel_promoting = -1;
                }
```

Ademas, los roles de la Guardia deben entrar en el recuento de "otros" (`otha`, lineas
22-30) para que el texto de seleccion no los deje fuera:

```gml
            if ((ma_role[f] == "Ork Sniper") || (ma_role[f] == "Flash Git") || (ma_role[f] == "Crusader") || (ma_role[f] == "Skitarii")) {
                otha = 1;
            }
            if ((ma_role[f] == "Sister of Battle") || (ma_role[f] == "Sister Hospitaler") || (ma_role[f] == "Ranger")) {
                otha = 1;
            }
            if (array_contains(auxilia_roles(), ma_role[f])) {
                otha = 1;
            }
```

### 12.6 Verificacion de la fase 6

1. Tras ganar una batalla, los Guardsmen **supervivientes indexados como participantes**
   en `obj_ncombat.player_unit_index` ganan `GUARD_BATTLE_XP`.
2. Los guardsmen muertos en esa batalla **no** ganan experiencia.
3. Los Guardsmen en reserva, incluso si comparten la ubicacion de batalla, **no** ganan
   experiencia si no fueron incluidos en `player_unit_index`.
4. Con 90 de experiencia (16 victorias desde los 10 XP iniciales), el boton Promote de la vista 16 ofrece
   "Veteran Guard".
5. Al promover, el rol cambia a "Veteran Guard", las estadisticas suben y la unidad sigue
   en la Auxilia y en la linea Hirelings.
6. El Veterano puede llevar Hellgun (fase 7).
7. Un marine normal sigue sin ver el boton Promote cuando no corresponde.
8. No existe ningun contador de bajas de la Guardia en `obj_ncombat`: el XP solo viene de
   las batallas.

### 12.7 Rollback de la fase 6

Cuatro ficheros. Ojo: si se revierte despues de promover, quedan unidades con el rol
"Veteran Guard" que el codigo ya no conoce. La pantalla de la Auxilia los seguiria
mostrando (el rol es una cadena), pero el filtro del roster y la columna de formacion
dejarian de reconocerlos. **Rollback = volver al commit anterior y empezar una partida
nueva**.

---

## 13. Fase 7. Equipamiento restringido

### 13.1 La lista blanca de armas

En `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml`, anadir al principio
del fichero:

```gml
/// @description Guard armoury discipline: auxilia infantry may only equip Guard-pattern
/// weapons; every Astartes weapon (Bolters included) is off limits. Any role outside the
/// Auxilia is unrestricted here. Every weapon named in the guard unit templates
/// (unit_stats.json) must stay on these lists.
/// @param {string} _role The unit role being equipped.
/// @param {string} _weapon The weapon name being equipped.
/// @returns {bool}
function guard_weapon_permitted(_role, _weapon) {
    static _guard_infantry_weapons = ["Lasgun", "Autogun", "Hellgun", "Bayonet", "Guard Chainsword", "Laspistol"];
    if (!array_contains(auxilia_roles(), _role)) {
        return true;
    }
    return array_contains(_guard_infantry_weapons, _weapon);
}
```

Y aplicarlo en `scr_update_unit_weapon_one` (linea 133) y
`scr_update_unit_weapon_two` (linea 190), justo despues de resolver el nombre del arma:

```gml
    if (!guard_weapon_permitted(role(), new_weapon)) {
        return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
    }
```

El mensaje de error deberia ser uno propio ("no autorizado"), no `NO_ITEM_IN_ARMOURY`, que
el jugador leera como "no tienes eso en la forja". Si se quiere el mensaje propio, hace
falta un valor nuevo en la cadena de outcomes; el fork reutiliza el existente.

### 13.2 El gate del Hellgun

El Hellgun lleva el tag `veteran_guard_only`. El tag se comprueba en
`scr_unit_equip_functions.gml` (el fork lo hace en sus lineas 230-244). En este repo no
hay ningun gate por rol, asi que hay que escribirlo.

Propuesta: en `scr_update_unit_weapon_one` y `scr_update_unit_weapon_two`, despues de
resolver el arma y antes de nada mas:

```gml
    var _weapon_data = gear_weapon_data("weapon", new_weapon, "all");
    if (array_contains(auxilia_roles(), role()) && is_struct(_weapon_data) && _weapon_data.has_tag("veteran_guard_only") && (role() != "Veteran Guard")) {
        return new EquipOutcome(false, NO_ITEM_IN_ARMOURY);
    }
```

El gate de tag solo se aplica a roles de la Auxilia: Skitarii queda fuera de
`auxilia_roles()` y conserva su Hellgun. Esto tambien importa al crear unidades: el
constructor equipa `start_gear` antes de que `scr_add_man` asigne el rol, asi que la
restriccion no debe bloquear el equipo inicial de roles ya existentes.

**Firmas confirmadas en este repo**:
- `gear_weapon_data(search_area, item, wanted_data, sub_class, quality_request, arti_struct)`
  (`scr_equipment_struct.gml:656`). Con `wanted_data = "all"` devuelve un
  `EquipmentStruct`, que tiene `has_tag` (`:427`). Si el arma no existe, devuelve `false`;
  el `is_struct` documenta ese resultado real.
- `EquipmentStruct` expone `tags` (`:49`), asi que el tag `veteran_guard_only` se puede
  leer directamente si hace falta.

### 13.3 El Power Pack

El tag `requires_power_pack` dice que el Hellgun sin mochila de energia se degrada a
Lasgun. El fork lo hace en `scr_marine_struct.gml:1275` (dentro de `__calculate_attack`) y
en `Armamentarium.gml:925-930` (cada Hellgun sale de la forja con un Power Pack).

En este repo:

1. `scr_marine_struct.gml`: dentro de `__resolve_weapons` o de `__calculate_attack`, si
   el arma primario es un Hellgun y la unidad no tiene equipo de tipo "Power Pack",
   sustituir los datos del arma por los de la Lasgun.
2. `scripts/Armamentarium/Armamentarium.gml`: al forjar un Hellgun, anadir tambien un
   "Power Pack" al stock.

El Power Pack **no existe** como objeto en este repo. Es trabajo adicional (un item de
gear mas, su JSON, su icono). Alternativa: no portar el tag `requires_power_pack` y
tratar el Hellgun como un arma normal de Veterano. **Es la opcion recomendada para esta
fase**: el Hellgun es un arma que ya existe y ya se puede forjar; el Power Pack es un item
nuevo con su icono y su stock.

Decision propuesta: en la fase 7 se implementa el **gate de rol** (`veteran_guard_only`) y
**no** el Power Pack. El tag `requires_power_pack` se anade al JSON en la fase 0 pero no se
implementa hasta que exista el item (fase opcional 11).

### 13.4 Verificacion de la fase 7

1. Un guardsman no puede equiparse un Bolter desde el Armamentarium.
2. Un Veteran Guard si puede.
3. Un Skitarii sigue naciendo con Hellgun y puede volver a equiparlo.
4. El mensaje de rechazo por arma no autorizada es claro y no se confunde con falta de stock.
5. Las plantillas de `unit_stats.json` siguen siendo validas: el Guardsman nace con
   Lasgun y Bayonet (los dos en la lista), el sargento con Guard Chainsword y Laspistol
   (los dos en la lista). Si alguno no estuviera, la unidad naceria con el hueco vacio.

### 13.5 Rollback de la fase 7

Dos o tres ficheros. La lista blanca se puede relajar sin tocar nada mas: el gate es
puro.

---

## 14. Fase 8. Retratos

### 14.1 El retrato del guardsman

El codigo espera estos archivos en el directorio de imagenes del juego:

- `datafiles/images/units/guardsman.png`
- `datafiles/images/units/guardsman_head.png` (solo para el grid, fase 14, fuera de plan)

El directorio `datafiles/images/units/` **no existe** en este repo: hay que crearlo.

En `scripts/scr_draw_unit_image/scr_draw_unit_image.gml`, el bloque que dibuja los
retratos por rol esta alrededor de la linea 451-478. El patron que ya existe para los
Skitarii (linea 475-477) es el que se copia:

```gml
    // The Guard are base_group "human", so the Astartes body-part composition above is
    // skipped and the surface is left empty. Draw the static portrait here, the same way
    // Skitarii and Sisters draw theirs, loaded once from a runtime PNG because the mod
    // cannot add compiled sprite assets.
    if (role() == "Guardsman" || role() == "Veteran Guard") {
        if (!variable_global_exists("guardsman_portrait")) {
            global.guardsman_portrait = sprite_add(working_directory + "/images/units/guardsman.png", 1, false, false, 0, 0);
            if (!sprite_exists(global.guardsman_portrait)) {
                LOGGER.error("Failed to load images/units/guardsman.png");
            }
        }
        if (sprite_exists(global.guardsman_portrait)) {
            draw_sprite(global.guardsman_portrait, 0, x_surface_offset, y_surface_offset);
        }
    }
```

La comprobacion `if (role() == ...)` es la que usa el repo para los Skitarii; no se usa
`allegiance` porque el retrato depende del rol, no de la faccion.

### 14.2 El retrato del sargento

**Correccion sobre el informe previo**: el retrato del sargento **si existe** en el fork,
con mayuscula: `datafiles/images/units/Sarge.png`. El codigo del fork pide
`images/units/sarge.png` en minuscula. En Windows funciona (el sistema de ficheros no
distingue mayusculas), pero en una exportacion a Android o a un servidor Linux el
` sprite_add` falla en silencio y el sargento se dibuja sin retrato.

En este repo el fichero se copia con el nombre en minuscula, `sarge.png`, y el codigo lo
pide en minuscula:

```gml
    if (role() == "Guard Sergeant") {
        if (!variable_global_exists("sarge_portrait")) {
            global.sarge_portrait = sprite_add(working_directory + "/images/units/sarge.png", 1, false, false, 0, 0);
            if (!sprite_exists(global.sarge_portrait)) {
                LOGGER.error("Failed to load images/units/sarge.png");
            }
        }
        if (sprite_exists(global.sarge_portrait)) {
            draw_sprite(global.sarge_portrait, 0, x_surface_offset, y_surface_offset);
        }
    }
```

**Decision cerrada (seccion 19, decision 6)**: el sargento usa su propio retrato, el
`Sarge.png` del fork copiado en minuscula. La alternativa de reutilizar el retrato del
guardsman queda descartada.

### 14.3 Verificacion de la fase 8

1. El guardsman aparece con retrato en la ficha de unidad y en la gestion.
2. El sargento aparece con su propio retrato.
3. No hay errores de `sprite_add` en el log.

---

## 15. Fase 9. Cheats de prueba

En `scripts/scr_cheatcode/scr_cheatcode.gml`, anadir casos junto a los demas mercenarios
(alrededor de la linea 101):

```gml
                case "guardsman":
                    repeat (real(cheat_arguments[0])) {
                        scr_add_man("Guardsman", 0, "", "", 0, true, "home", {}, true);
                    }
                    with (obj_ini) {
                        scr_company_order(0);
                    }
                    break;
                case "guardsquad":
                    repeat (real(cheat_arguments[0])) {
                        scr_add_man("Guard Sergeant", 0, "", "", 0, true, "home", {}, true);
                    }
                    with (obj_ini) {
                        scr_company_order(0);
                    }
                    break;
                case "veteranguard":
                    var _vet_promoted = promote_auxilia_to_veteran();
                    with (obj_ini) {
                        scr_company_order(0);
                    }
                    scr_popup(localize("Veteran Guard"), localize("Promoted {0} Guardsmen to Veteran Guard.", [_vet_promoted]), "");
                    break;
                case "guardxp":
                    var _xp_amt = real(cheat_arguments[0]);
                    if (_xp_amt <= 1) {
                        _xp_amt = GUARD_VETERAN_XP;
                    }
                    var _grd_all = collect_role_group("all", "", false, { roles: ["Guardsman"] });
                    for (var _gx = 0; _gx < array_length(_grd_all); _gx++) {
                        _grd_all[_gx].add_exp(_xp_amt);
                    }
                    scr_popup(localize("Guard XP"), localize("Granted {0} experience to {1} Guardsmen.", [_xp_amt, array_length(_grd_all)]), "");
                    break;
```

El cheat `guardsquad` crea **sargentos**, no "Guard Squad" con vida agrupada: en el
alcance de este plan no existe el rol "Guard Squad" (seccion 3.8). El nombre del cheat
se mantiene por familiaridad, pero el contenido es el del sargento. Si mas adelante se
porta la vida agrupada, el cheat vuelve a su sentido original.

**Nota sobre el nombre del metodo de experiencia**: este repo define `add_exp`
(`scr_marine_struct.gml:1241`) y **no** tiene `add_experience`. El fork si define las dos
(`scr_marine_struct.gml` del fork, lineas 421 y 1206) y su codigo de la Guardia usa la
segunda. Por eso el cheat usa `add_exp`. Copiar `add_experience` a pelo seria un crash en
tiempo de ejecucion.

**Nota sobre los textos de los popups**: `scr_popup(type, text, image, popup_special)` no
traduce por si mismo (`scripts/scr_popup/scr_popup.gml:1`), asi que el `localize()` va en
la llamada. El titulo es una cadena fija ("Veteran Guard", "Guard XP") y el cuerpo lleva
`localize()` con sus variables, de modo que el jugador ve el texto en su idioma.

---

## 16. Fases opcionales

Cuatro fases opcionales. Ninguna es necesaria para que la Auxilia exista. Se hacen
despues, en este orden, y cada una se puede omitir. La quinta (fase 14, el grid) queda
fuera de plan.

### 16.1 Fase 10. Vida agrupada (Guard Squad y Heavy Weapons Team)

Porta las dos plantillas que faltan y el mecanismo de vida agrupada:

- `unit_stats.json`: `guard_squad` (vida `GUARD_SQUAD_SIZE` x) y `heavy_weapons_team`.
- `scr_marine_struct.gml`: `max_health` multiplicado por el tamano del grupo.
- `scr_player_combat_weapon_stacks.gml`: la rama `Guard Squad` que dispara `wep1` una vez
  por hombre vivo (el helper `add_squad_weapon` del fork).

Riesgo: **alto**. La vida agrupada se lleva por delante la logica de bajas del motor
(`marine_dead`, `check_dead_marines`, el reparto de XP). En el propio fork estos roles
estan marcados como "RESERVED, not used in normal play". Es una funcion, no una necesidad.

### 16.2 Fase 11. Objetivo pesado y Power Pack

- Leman Russ y Basilisk en la compra del AdMech (el fork los tiene en
  `scr_trade.gml:485-486`, con `veh_race = eFACTION.IMPERIUM`).
- El item "Power Pack" y la degradacion del Hellgun sin mochila (`requires_power_pack`).
- El tag `veteran_guard_only` para el Hellgun ya esta en la fase 7.

La parte de vehiculos de esta fase esta desarrollada en
`docs/PROPUESTA_VEHICULOS_GUARDIA.md`, que la divide en tres subfases (11A Leman Russ,
11B Chimera, 11C Basilisk) y deja doce decisiones abiertas por resolver. La Chimera,
que el plan no detallaba, se incorpora alli. El aviso del plan sobre
`veh_race = eFACTION.IMPERIUM` sigue siendo valido: ese valor no se puede portar tal
cual, porque `scr_count_forces.gml:29` solo cuenta vehiculos con `veh_race == 1`.

### 16.3 Fase 12. Vista colapsada por escuadra

`draw_auxilia_squad_rows` del fork (`scr_ui_manage.gml:1814-1990`): una fila por escuadra
en vez de una por hombre, para que 1000 guardsmen quepan en una pagina.

Es la pieza mas larga del port y la unica que es puramente de comodidad. Si se hace, hay
que respecting el limite de `MANAGE_MAN_SEE` (34 filas por pagina) y la paginacion que ya
existe.

### 16.4 Fase 13. Reclutamiento planetario

El boton "Recruit Guard" del fork (`obj_star_select/Create_0.gml:92-114`) saca 200
guardsmen de la reserva `p_guardsmen` de un planeta por 50 de requisicion.

En este repo `p_guardsmen` **si existe** (`objects/obj_star/Create_0.gml:48`), asi que la
puerta de entrada es directa. Lo que **no** existe es `region_planet_building_count` y el
edificio "guard_barracks": son del sistema de regiones, que llega despues. La version
adaptada tendria el gate en `p_guardsmen >= 200` y en que el planeta sea del jugador, sin
el edificio.

Es la pieza que conecta la Auxilia con las regiones planetarias, que son el siguiente
hito.

### 16.5 Fase 14 (fuera de plan). El grid de combate

Todo el bloque "Capa 7" del informe previo. Solo tiene sentido si se adopta el grid, que
este repo no tiene. **No se planifica aqui ni se implementa**: queda listado solo para que
el numerado no salte y para que se vea que la decision esta tomada.

---

## 17. Adaptaciones del fork a este repo

Resumen de todo lo que **no** se copia tal cual. Es la lista de trampas del port.

| En el fork | En este repo | Motivo |
|---|---|---|
| `obj_ini.race[co][i] = eFACTION.IMPERIUM` | `allegiance` del `TTRPG_stats` | `obj_ini.race` no existe aqui |
| `obj_ini.veh_race[co][i] = eFACTION.IMPERIUM` | idem, o no hacer nada | idem (y los vehiculos son fase 11) |
| `formation_block(ftype, col)` | `instance_nearest(col * 10, 240, obj_pnunit)` | `formation_block` no existe aqui |
| `ftype = "hire"` / `"devastator"` | solo `col = obj_controller.bat_hire_column` | la columna ya codifica la posicion |
| `scr_add_man(..., "home_planet", ...)` | `"home"` | el repo solo acepta `"home"`, `"default"` o un nombre de estrella |
| `scr_add_man(..., {}, true)` | nuevo parametro final `skip_company_order` | conservar `other_data` para su contrato actual y evitar introspeccion de campos |
| `add_experience(n)` | `add_exp(n)` | el fork define las dos; este repo solo tiene `add_exp` (`scr_marine_struct.gml:1241`) |
| `localize()` en algunos sitios, texto plano en otros | siempre `localize()`, tambien en `scr_popup` | `scr_popup` no traduce por si mismo (`scr_popup.gml:1`) |
| `new_demand_buttons(35, ...)` con texto plano en el tooltip | `localize("{0} disposition required", ...)` | ya lo hace el repo en `scr_trade.gml:391` |
| `PurchaseButton(50)` | `PurchaseButton({}, 50)` | firma distinta (el repo tiene dos parametros) |
| `Flak Armour` con `ranged_mod` 5/8/10 | `ranged_mod` 0 | aqui `ranged_mod` multiplica el ataque saliente |
| `Sarge.png` con S mayuscula, pedido como `sarge.png` | fichero y codigo en minuscula | el fork falla en sistemas que distinguen mayusculas |
| cover save con distancia (`COVER_SAVE_FULL_RANGE`) y aplicado a mas grupos | cover save plano, solo a la Guardia y a los Astartes | este repo no tiene distancia en `scr_clean`, y el resto de unidades no puede cambiar de comportamiento |
| `obj_ini.race` en el filtro de roles | `allegiance` o la lista `auxilia_roles()` | idem |
| 4 plantillas de rol | 2 plantillas de rol | las otras 2 son fase opcional 10 |
| 8 macros del fork que usa la Auxilia (6 se portan, 2 no) | 9 macros | el fork tiene 13 macros `GUARD_*` / `MARINE_*`, pero 5 son del grid y del combate de vehiculos, que no se portan; aqui se anaden `GUARD_REQUISITION_PER_HEAD`, `GUARD_DISPOSITION_GATE` y `GUARD_TRADE_MAX`, que el fork tiene en constantes o en numeros sueltos, y se descartan `GUARD_HEAVY_WEAPONS_TEAM_SIZE` (fase 10) y `GUARD_KILL_XP` (decision 8) |
| `guard_kills` en `obj_ncombat` | no | la contabilidad de bajas por rol no es mecanica aqui; el XP va solo por batalla |
| Pooled HP de `Guard Squad` | no | fase opcional 10 |

---

## 18. Balance propuesto

Todos estos numeros son **propuestas**. El usuario puede cambiarlos antes de que se
escriba la fase correspondiente.

### 18.1 Constantes

| Constante | Propuesto | Origen | Para que |
|---|---|---|---|
| `GUARD_SQUAD_SIZE` | 10 | fork | un sargento por cada 10; tamano de escuadra |
| `GUARD_BATTLE_XP` | 5 | fork | XP por batalla ganada |
| `GUARD_VETERAN_XP` | 90 | fork | 16 victorias desde los 10 XP iniciales |
| `GUARD_VOLLEY_SIZE` | 100 | fork | disparadores por pila |
| `GUARD_COVER_SAVE` | 0.4 | fork | 40% del dano reducido |
| `MARINE_COVER_SAVE` | 0.15 | fork | 15% para los Astartes |
| `GUARD_REQUISITION_PER_HEAD` | 0.25 | nuevo (el fork usa 0.5) | 200 hombres = 50 de requisicion |
| `GUARD_DISPOSITION_GATE` | 35 | fork | umbral del Gobernador |
| `GUARD_TRADE_MAX` | 2000 | fork | tope por compra |

### 18.2 Escalas de referencia del repo

Para calibrar sin inventar: el marine tiene `constitution [40, 3]` y 120 de vida
(`scr_marine_struct.gml:642`); la Power Armour vale 19 de armadura
(`armour.json:496-502`); una Sister of Battle tiene `constitution [12, 1]` y 36 de vida
(`unit_stats.json:543-546`); el Skitarii cuesta 15 de requisition y un Ranger 100
(`scr_trade.gml:12, 23`).

Con lo propuesto:

| | Guardsman | Sargento | Marine | Sister |
|---|---|---|---|---|
| constitution | 22 +/- 2 | 26 +/- 2 | 40 +/- 3 | 12 +/- 1 |
| vida maxima | 66 | 78 | 120 | 36 |
| armadura | 10 (flak) | 10 (flak) | 19 (power) | (Sororitas) |
| ataque principal | 60 (Lasgun) | 120 (chainsword) | Bolter | Light Bolter |
| cover save | 40% | 40% | 15% | 0% (sin cambio) |
| coste | 0.25 req | incluido | - | 40 req |

El cover save de la tabla solo se aplica a la Guardia y a los Astartes. La Sister of
Battle aparece con 0% porque no tiene: hoy no tiene y este plan no la toca. Lo mismo
vale para Skitarii, Rangers y Orks.

El guardsman es **mas barato que una Sister of Battle** (0.25 contra 40) y tiene mas vida,
pero peor armadura, peor ataque y peor aguante. Es la lectura correcta: la Guardia es
volumen barato.

### 18.3 Alternativas de precio

| Opcion | 200 hombres | 1000 hombres | Comentario |
|---|---|---|---|
| A: 0.5 (la del fork) | 100 | 500 | muy barato |
| B: 1.0 | 200 | 1000 | una leva de 1000 compite con una compra grande de la forja |
| C: 2.0 | 400 | 2000 | la Guardia seria un lujo, no una masa |
| D: 0.25 (**elegida**) | 50 | 250 | casi gratis; el Governor no reaccionaria |

Con la opcion D, comprar 1000 guardsmen cuesta 250 de requisicion (y 2000, 500): menos
que un `Ranger` (100) x 2.5. Si la Guardia va a ser la tactica de "muchos cuerpos
cheapos", D es la coherente, y es la que ha elegido el usuario (decision 1 de la seccion
19).

---

## 19. Decisiones cerradas

Las ocho decisiones de esta seccion estan cerradas por el usuario. No son preguntas
pendientes para la implementacion.

**Las ocho decisiones estan cerradas** por el usuario. Se dejan aqui con su eleccion y su
por que, para que quede constancia y no como preguntas abiertas:

| Decision | Cerrada como |
|---|---|
| 1. Precio por cabeza | 0.25 de requisicion por cabeza |
| 2. Disposicion | umbral 35; la compra **no** la baja (la requisicion es el precio) |
| 3. Cover save | Guardia 0.4 y Astartes 0.15; ninguna otra unidad cambia |
| 4. Sargento en la leva | 1 por cada 10 guardsmen |
| 5. Funcion del sargento | sin ordenes, sin buffs, sin aura |
| 6. Retrato del sargento | `sarge.png` copiado del fork |
| 7. Tope de compra | 2000 guardsmen por compra |
| 8. XP por bajas | no existe; la veterania es solo por batallas sobrevividas |

### Decision 1. Precio por cabeza

**Decision cerrada: 0.25 de requisicion por cabeza** (opcion D de la seccion 18.3). El
usuario lo eligio expresamente: la Guardia es volumen barato y la requisicion es un
trampolin, no un freno. 200 hombres cuestan 50 y 1000 cuestan 250.

El fork usa 0.5, asi que esta es una desviacion consciente respecto a Indomitus. Afecta
a la fase 2.

### Decision 2. Umbral de disposicion y si la compra la baja

**Decision cerrada: umbral 35, y la compra NO baja la disposicion.** Es la regla de
`PROPUESTA_DISPOSICION_INDOMITUS.md`: la disposicion es permiso, la requisicion es
precio. El Governador autoriza la leva (disposicion >= `GUARD_DISPOSITION_GATE`) y lo
que se paga por ella es requisicion.

La variante con suelo (1 punto por cada 200, con suelo en el umbral) queda
**descartada**: no se implementa el helper `alter_disposition_floored` y la fase 2 no
toca la disposicion del Gobernador. Afecta a la fase 2.

### Decision 3. Alcance del cover save

**Decision cerrada: la Guardia y los Astartes** (decision 3 de la seccion 19). La Guardia
recibe 0.4 (es una unidad nueva, no hay balance existente que romper) y los Astartes
0.15. Todas las demas unidades (Skitarii, Sororitas, Rangers, Orks y cualquier otra que
comparta bloque) conservan exactamente el comportamiento actual: **no tienen cover
save**.

El 15% para los Astartes es un cambio global de balance elegido por el usuario. Se aplica
tambien en partidas sin Guardia; no es una proteccion que se active o desactive al reclutar
Auxilia.

La alternativa (cover save **solo** para la Guardia) deja a los Astartes intactos. Es
menos invasivo, pero hace que la Guardia sea artificialmente mas resistente que el resto
del ejercito del jugador y rompe el "los Astartes son torpes pero blindados" del modelo.

Lo que **no** es una opcion es el `else` sin comprobar: aplicaria el 15% a Skitarii,
Sororitas y Rangers, que es un cambio de balance no anunciado. Afecta a la fase 5.

### Decision 4. La leva incluye sargento

**Decision cerrada: si, un sargento por cada 10 guardsmen.** Es el ratio del fork
(`GUARD_SQUAD_SIZE`), el usuario lo eligio expresamente, y da a la leva una jerarquia sin
necesidad de otra pieza ni de otra demanda en el comercio.

Consecuencias: 200 guardsmen traen 20 sargentos y 1000 traen 100, todos incluidos en el
precio por cabeza. La compra no necesita una demanda nueva para los sargentos. Afecta a
la fase 2.

### Decision 5. Que hace el sargento

**Decision cerrada: sin ordenes, sin buffs, sin aura.** Se copia el comportamiento del
fork: el sargento es una unidad de la guardia compuesta por un solo hombre con chainsword, "mas duro de matar" y nada
mas. El usuario lo eligio expresamente.

Consecuencias: el sargento **no** entra en `SPECIALISTS_SQUAD_LEADERS`, no se registra
como sargento de escuadra en el motor y no se le anade ningun bonus a los guardsmen de su
escuadra. El ratio de uno por cada diez Guardsmen es solo la composicion de la leva: no
crea una asignacion entre ese sargento y un grupo concreto. Por tanto, **no comanda una
escuadra**, ni mecanicamente ni mediante una relacion de roster. Afecta a las fases 1 y 6.

### Decision 6. Retrato del sargento

**Decision cerrada: `Sarge.png` del fork, copiado en minuscula como `sarge.png`.** El
usuario lo eligio expresamente. El fork lo tiene con S mayuscula pero lo pide en
minuscula, y en sistemas que distinguen mayusculas `sprite_add` falla en silencio; aqui
el nombre del fichero y el del codigo coinciden.

La alternativa (usar el retrato del guardsman para el sargento) queda descartada. Afecta
a la fase 8.

### Decision 7. Tope de compra

**Decision cerrada: 2000 guardsmen por compra**, el mismo tope que el fork. El usuario
lo eligio expresamente. Con 0.25 por cabeza, el maximo son 500 de requisicion y 200
sargentos.

La optimizacion de `scr_add_man` de la seccion 7.1 es la que hace viable ese tope: sin
omitir la ordenacion por unidad, 2000 creaciones son O(N^2) y congelan el juego. Afecta
a la fase 2.

### Decision 8. El contador de bajas de la Guardia

**Decision cerrada: no se implementa.** La veterania se gana solo por batallas
sobrevividas (`GUARD_BATTLE_XP` por victoria), que es una regla entera y no una
aproximacion.

El fork si lo tiene (15 de XP por baja), pero en este repo la contabilidad de bajas por
rol no es mecanica: las unidades del jugador son structs y los enemigos son bloques
agregados, asi que un mismo disparo puede matar a Marines y a guardsmen en la misma pila.
Aproximarlo mal da resultados que el jugador va a notar.

Consecuencia: `GUARD_KILL_XP` no existe, `obj_ncombat/Create_0.gml` y `scr_shoot.gml`
no se tocan, y la fase 6 solo reparte XP por batalla. Afecta a la fase 6.

---

## 20. Verificacion de extremo a extremo

Lista ordenada, para cuando todas las fases esten aplicadas. Es el guion de la partida
de prueba.

1. **Datos.** El juego arranca. En el Armamentarium se ven Lasgun, Autogun, Bayonet,
   Guard Chainsword y Flak Armour.
2. **Creacion.** El cheat `guardsman 10` crea 10 guardsmen en el planeta natal, con Flak
   Armour, Lasgun y Bayonet (el Autogun sale por tirada independiente, en una muestra
   grande ronda el 20%), 66 de vida, y con nombre de Imperium.
3. **Compra.** Con 35 de disposicion del Gobernador, se piden 200 guardsmen y se ofrecen
   50 de requisicion: trato seguro, los 200 llegan a casa, mas 20 sargentos, y el
   Governor no pierde disposicion. El boton de demanda no deja pasar de 2000 guardsmen
   por compra (`GUARD_TRADE_MAX`).
4. **Gestion.** El panel AUXILIA existe, lista los 220, y el Cuartel General ya no los
   muestra. La tecla U abre la vista.
5. **Formacion.** En la pantalla de formacion hay un boton "Guardsmen"; al entrar en
   batalla la leva aparece en la linea Hirelings, separada de los Marines, y se puede
   mover.
6. **Combate.** La leva aparece en el panel de disparo como 2 entradas de Lasgun. Dispara
   a dos bloques enemigos distintos. El cover save se nota: un guardsman aguanta mas que
   antes.
7. **Transporte.** 200 guardsmen ocupan 20 plazas de transporte, no 200.
8. **Veterania.** Tras ganar la batalla, cada guardsman superviviente que disputo el
   combate tiene 5 de XP mas. Los muertos y los que estaban en reserva no.
9. **Promocion.** Con 90 de XP, el boton Promote ofrece Veterano. Al promover, el rol
   cambia, las estadisticas suben y la unidad sigue en la Auxilia y en la linea Hirelings.
10. **Equipamiento.** Un guardsman no puede coger un Bolter; un Veterano si. El Hellgun
    sigue sin poderlo coger un novato.
11. **Retratos.** Guardsman y sargento tienen retrato, y no hay errores de `sprite_add`.
12. **Firmeza.** Ninguna accion de la UI se sale de la pantalla, ni con 2000 guardsmen.

---

## 21. Rollback general

- Cada fase es un commit. Se revierte con `git revert <commit>` (no con `reset`, para no
  perder historia).
- Las fases 0, 3, 7, 8 y 9 no dejan estado: revertir es seguro.
- La fase 5 (cover save) no crea unidades, pero **si cambia el balance de los Astartes**
  un 15%: revertirlo restituye el dano anterior de los Marines. Es reversible por si
  mismo, sin necesidad de partida nueva.
- La fase 4 (que lleguen a batalla) no crea unidades, pero sin la fase 1 y la 3 las
  unidades de la Guardia no se pueden ni crear ni gestionar.
- Las fases 1, 2 y 6 **crean unidades de la Guardia**. Si se revierten despues de
  que haya unidades de la Guardia en una partida, esa partida puede quedar inconsistente
  (roles que el codigo ya no conoce). **Regla: revertir y empezar una partida nueva.**
- La fase 6 tiene un riesgo extra: si se revierte despues de promover, quedan unidades
  con el rol "Veteran Guard" que el codigo ya no conoce. Misma regla: partida nueva.
- Los datos JSON se pueden revertir de forma independiente: si las plantillas se quedan
  pero el codigo no, el juego no se rompe (son entradas sin usar).
- Cada commit lleva su entrada en `AQUI VAN LOS CAMBIOS.txt` con el modelo de IA
  (proveedor y modelo), los ficheros tocados, el por que, el para que, la fecha y la hora
  local, y las entradas separadas por la linea de guiones.

---

## 22. Fuera de alcance

Explicitamente **no** se hace en este plan:

- El sistema de regiones planetarias y sus edificios.
- El grid de combate y sus reglas.
- Leman Russ, Basilisk, Chimera y cualquier vehiculo.
- El icono de estrella del clan Ork (`obj_star/Draw_0.gml` del fork), que depende del
  sistema de clanes Orks y no de la Auxilia.
- La reescritura de las races aliens (`scr_region_functions.gml` del fork, con sus
  ~250 lineas atadas al rework Orks / Tyranids / Tau).
- El trabajo de Cataphractii (sprites y reglas visuales), que es otra linea de trabajo.
- El balance de los Astartes, de los vehiculos y de las tecnologias existentes, salvo el
  cover save del 15% a los Astartes (seccion 11.2, decision 3 de la seccion 19).
- La recuperacion pasiva de la disposicion (la decision 3 del documento
  `PROPUESTA_DISPOSICION_INDOMITUS.md` sigue abierta y es independiente de la Auxilia).

---

## 23. Resumen en una frase

La primera entrega tiene **10 fases obligatorias (0-9)**, cada una verificada y reversible
por separado; las fases opcionales 10-13 y la fase 14 fuera de plan no forman parte de ese
conteo. Incluye **2 plantillas de rol**, **4 armas** y **1 armadura**, **9 macros**, una
ruta de creacion, una rama de comercio, una pantalla de gestion, cambios de combate y
promocion a Veterano.

---

## 24. Registro de revisiones

| Revision | Fecha | Que cambio |
|---|---|---|
| 1 | 2026-12-05 | Redaccion inicial del plan. |
| 2 | 2026-12-06 | Revision tecnica contra el codigo real del repo. Siete correcciones: (1) el cover save solo alcanza a la Guardia y a los Astartes, no a Skitarii, Sororitas ni Rangers; (2) `add_exp` en vez de `add_experience`; (3) `GUARD_TRADE_MAX` definido en el bloque de macros; (4) la etiqueta del trato es "Very Likely", no "Unrefusable", y el resultado si es garantizado; (5) una sola regla de veterania (batallas sobrevividas), sin XP por bajas; (6) el Autogun se mide por proporcion en una muestra grande, no "uno de cada cinco"; (7) la fase 0 no es "sin GML", el grid pasa a ser fase 14 fuera de plan y los popups nuevos pasan por `localize()`. |
| 3 | 2026-12-06 | Cierre de las decisiones 3 y 8 por el usuario: cover save para Guardia (0.4) y Astartes (0.15), y veterania solo por batallas sobrevividas. Ambas quedan marcadas como cerradas en la seccion 19. |
| 4 | 2026-12-06 | Cierre de las decisiones 1 y 2 por el usuario: `GUARD_REQUISITION_PER_HEAD` = 0.25 (no 0.5 del fork) y disposicion solo como permiso (umbral 35, la compra no la baja). Se propagan a las secciones 3.6, 6.4, 8.1, 8.4, 8.6, 18.1, 18.2, 18.3, 19 y 20. |
| 5 | 2026-12-07 | Cierre de las decisiones 4, 5, 6 y 7 por el usuario: un sargento por cada 10 guardsmen, sargento sin ordenes ni buffs ni aura, retrato `sarge.png` copiado del fork y `GUARD_TRADE_MAX` = 2000 (el tope del fork). Con el tope de 2000 se actualizan las secciones 6.4, 8.2, 8.4, 14.2, 18.1, 18.3, 19 y 20. La seccion 19 queda con las ocho decisiones cerradas. |
| 6 | 2026-12-08 | Correcciones tecnicas: JSON de Lasgun; Hellgun permitido a Veteran Guard y Skitarii; progresion corregida a 16 victorias desde los 10 XP iniciales; XP limitado a supervivientes del indice real de participantes; cover save descrito como mitigacion determinista y cambio global deliberado para Astartes; respuesta explicita sobre el sargento; referencias de documentos y conteo de fases aclarados. |
| 7 | 2026-12-08 | En respuesta a la revision de Codex, la optimizacion de `scr_add_man` usa el parametro opcional `skip_company_order` en lugar de inspeccionar `other_data`; se elimina la comprobacion defensiva sobre la referencia interna del Guardsman al promocionar. Se aclara que la proporcion de sargentos no crea una asignacion de escuadra. |




