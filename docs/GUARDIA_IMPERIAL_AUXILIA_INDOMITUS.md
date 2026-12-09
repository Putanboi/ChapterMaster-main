# Sistema Auxilia / Guardia Imperial del fork Indomitus

Documento de investigacion. No se ha modificado ni el fork Indomitus ni el checkout
principal `ChapterMaster-main`. Todas las referencias de linea apuntan al snapshot del
fork en `Otros Forks (NO TOCAR TODAVIA)/Chapter-Master-1.5-Adeptus-Indomitus-main/`.

La idea central del sistema: la Guardia Imperial no son "bloques de hombres" del motor
de combate, son **unidades individuales** (`TTRPG_stats`) con rol propio, que se reclutan
en compania 0 (Cuartel General), se gestionan en una pantalla propia llamada Auxilia, y
entran en batalla en la formacion "Hirelings". Todo lo demas (veterania, promocion,
compra, armamento) cuelga de ahi.

Advertencia de alcance: el fork Indomitus tiene DOS sistemas distintos de Guardia que no
deben confundirse.

1. **Auxilia** (el sistema que te interesa): mercenarios de la Guardia comprados y
   criados por el jugador, como unidades del roster.
2. **Guardia planetaria** (`p_guardsmen`, regiones, Guard Barracks): la poblacion
   militar de un planeta, que es una reserva de efectivos, no unidades.

El sistema 2 es infraestructura de regiones que **solo existe en Indomitus**. El sistema
1 es portable casi entero a tu fork.

---

## PARTE 1. Mapa de ficheros: donde vive cada pieza

### Capa 1. Datos y definiciones

| Fichero | Lineas | Que aporta |
|---|---|---|
| `datafiles/data/unit_stats.json` | 584 `guard_squad`, 638 `guardsman`, 692 `heavy_weapons_team`, 746 `guard_sergeant` | Las 4 plantillas de rol. Todas con `base_group: "human"`, `religion: "imperial_cult"`. `guardsman` y `guard_squad`: Flak Armour + Lasgun + Bayonet. `guard_sergeant`: Flak Armour + Guard Chainsword + Laspistol. `heavy_weapons_team`: Flak Armour + Heavy Bolter. No existe plantilla `veteran_guard`: el Veterano es un cambio de rol mas un bonus de stats. |
| `datafiles/data/weapons.json` | 1271 `Hellgun` | Tags `veteran_guard_only` y `requires_power_pack`, arp 2, spli 1, attack 70. En la linea 1641 `Lasgun`, 412 `Bayonet`, 98 `Autogun`, 349 `Guard Chainsword`. |
| `datafiles/data/armour.json` | 175 `Flak Armour` | La armadura de la Guardia. |
| `datafiles/images/units/guardsman.png` | (binario) | Retrato del guardsman, cargado en runtime con `sprite_add`, no es un asset compilado. |
| `datafiles/images/units/guardsman_head.png` | (binario) | Solo la cabeza, para el grid. |
| `scripts/macros/macros.gml` | 6 `GUARD_SQUAD_SIZE 10`, 11 `GUARD_HEAVY_WEAPONS_TEAM_SIZE 3`, 18 `GUARD_COVER_SAVE 0.4`, 19 `MARINE_COVER_SAVE 0.15`, 36 `GUARD_BATTLE_XP 5`, 37 `GUARD_KILL_XP 15`, 38 `GUARD_VETERAN_XP 90`, 196 `GUARD_DEFENCE_WEIGHT 3`, 473 `GUARD_VOLLEY_SIZE 100`, 485 `GUARD_DOOM 0.7` | Todos los numeros del sistema. |
| `scripts/scr_boot_sequence/scr_boot_sequence.gml` | 80 | Carga `unit_stats.json` a `global.base_stats`. |

Correccion de errata: el retrato del sargento si existe como
`datafiles/images/units/Sarge.png`. El codigo del fork solicita `sarge.png`; la diferencia
de mayusculas funciona en Windows, pero puede fallar en sistemas de archivos sensibles a
mayusculas. Al portar el recurso, el nombre del archivo y la ruta solicitada deben
coincidir exactamente.

### Capa 2. Creacion de la unidad

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_add_man/scr_add_man.gml` | 5-18 | `non_marine_roles` incluye `Guardsman`, `Guard Squad`, `Guard Sergeant`, `Heavy Weapons Team`. |
| | 33-60 | `switch` que crea `new TTRPG_stats("imperial_guard", company, slot, "guardsman" / "guard_squad" / "guard_sergeant" / "heavy_weapons_team")`. |
| | 35, 48, 53, 58 | `obj_ini.race[company][slot] = eFACTION.IMPERIUM` (la faccion, para que no cuente como Astartes). |
| | 42-44 | El 20% de los guardsmen reciben `Autogun` en vez de `Lasgun` (la leva trae el patron que estampo la manufactora local). |
| | 137-151 | Nombres `GenerateFromSet("imperial_male")`. |
| | 172-185 | `obj_ini.TTRPG[...] = _unit`, `add_exp`, `update_role`, `scr_company_order`. |
| `scripts/scr_marine_struct/scr_marine_struct.gml` | 95 | Constructor `TTPG_stats(faction, comp, mar, class, other_spawn_data)`. |
| | 196-198 | Carga la plantilla de `unit_stats.json` por `class`. |
| | 207-239 | Roll de stats. Comentario en 200-206: el orden importa, si no se enrolla antes del equipamiento, `max_health` lee un array y revienta. |
| | 241-247 | `start_gear` -> `alter_equipment` con `base_group != "astartes"`. |
| | 600-604 | **Espacio en el transporte**: un guardsman ocupa 1/10 de hueco de marine (no lleva armadura de potencia). |
| | 646-650 | `max_health` multiplica por `GUARD_SQUAD_SIZE` (squad) o `GUARD_HEAVY_WEAPONS_TEAM_SIZE` (equipo pesado): una barra de vida agrupada. |
| | 1275 | Hellgun sin Power Pack se degrada a Lasgun al calcular el ataque. |
| | 1362-1368 | Limite de DotW (weapon slots) del equipo pesado: 3. |
| `objects/obj_ini/Create_0.gml` | 123 | `race = [[]]`, el array legacy de faccion por unidad. |

### Capa 3. Compra: el comercio con el Gobernador del Sector

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_trade/scr_trade.gml` | 21 | `relative_trade_values["Guardsman"] = 0.5` (0.5 de requisition por cabeza). |
| | 22, 26 | `"Leman Russ": 300`, `"Basilisk": 400`. |
| | 97-134 | Rama `merc` para `Guardsman`: `repeat` de `scr_add_man("Guardsman", 0, ...)` con `home_planet`; un `Guard Sergeant` por cada `GUARD_SQUAD_SIZE`; un `Chimera` por cada 200; un `Heavy Weapons Team` por cada 100; `scr_company_order(0)`; y `alter_disposition(-max(1, round(numero / 200)))`, porque usar Space Marines para la Guardia Imperial ha sido mal visto desde la Herejia. |
| | 135-148 | Rama `Leman Russ`: `scr_add_vehicle` en compania 0, `alter_disposition(-1)` por tanque. |
| | 149-166 | Rama `Basilisk`: idem, y `veh_race = eFACTION.IMPERIUM` para que el reparto reste a la Guardia y no al Chapter. |
| | 167-176 | Cualquier otro mercenario sigue por la convoy. |
| | 476 | Gate: `new_demand_buttons(35, "Guardsman", "merc", 2000)`. 35 de disposicion del Gobernador. |
| | 485-486 | Gates de `Leman Russ` (40) y `Basilisk` (50). |
| | 792-819 | Override de `calculate_deal_chance`: si lo unico que se demanda es guardia, `deal_chance = 100` si la requisition ofrecida cubre `ceil(numero * 0.5)`, si no `0`. Sin override, la aritmetica de "worth" haria que una leva de 2000 nunca saliera. |
| `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` | 41-47 | `alter_disposition`. |

### Capa 4. Reclutamiento directo desde un mundo (depende de regiones)

| Fichero | Lineas | Que aporta |
|---|---|---|
| `objects/obj_star_select/Create_0.gml` | 92-110 | Boton `Recruit Guard` (`PurchaseButton`, 50 requisition). Gate: `region_planet_building_count(target, p, "guard_barracks") > 0` y `p_guardsmen >= 200`. Al pulsarlo resta 200 del `p_guardsmen` del planeta y crea 200 guardsman en el planeta natal. |
| `scripts/scr_region_functions/scr_region_functions.gml` | 4943-4948 | Edificio `guard_barracks`: +100 guardsmen por turno mientras se tiene la region. |
| | 370, 435 | Reparto de `p_guardsmen` entre regiones. |

Esta capa **no es portable tal cual**: depende de `region_planet_building_count` y del
sistema de regiones, que no existen en tu fork. Se puede reescribir contra `p_guardsmen`
planetario (que si existe en tu fork) en unas 20 lineas.

### Capa 5. Gestion: roster, formacion y la pantalla Auxilia

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_roster/scr_roster.gml` | 150-154 | Los roles de la Guardia responden al boton de filtro `guardsman`, no al de escuadra. |
| | 388-393 | Se crea el boton `new_squad_button("Guardsmen", "guardsman")` si no hay escuadra asignada. |
| | 869-884 | **Asignacion a formacion**: `Guardsman`, `Guard Sergeant` y `Veteran Guard` van a la columna `bat_hire_column` (bloque Hirelings, movible). `Heavy Weapons Team` va a `bat_devastator_column`, para que la artilleria de la Guardia este con los Marines. |
| | 1014-1023 | `auxilia_roles()`: la lista de roles de la Auxilia. Fuente unica de verdad. |
| | 1025-1038 | `promote_guardsman_to_veteran`: cambio de rol a `Veteran Guard` + `stat_boosts` (BS +8, CON +6, DEX +4). |
| | 1040-1069 | `promote_auxilia_to_veteran`: promocion masiva, con gate de `GUARD_VETERAN_XP` de experiencia. |
| `scripts/scr_special_view/scr_special_view.gml` | 75-85 | `command_group == 16` recoge la Auxilia por roles (`collect_role_group` con `{roles: auxilia_roles()}`). |
| | 103-104 | La HQ **excluye** a los roles de Auxilia, para que no salgan duplicados. |
| | 132-139 | Marca la fila de los guardsman con `GUARD_VETERAN_XP` como promocionable. |
| `scripts/scr_management/scr_management.gml` | 65-74 | Panel `AUXILIA` con `pane.manage = 16`. |
| `scripts/scr_ui_manage/scr_ui_manage.gml` | 539-541 | `case 16: _company_name = "Auxilia"`. |
| | 1134-1152 | Vista colapsada: cada escuadra es una fila en vez de 10 filas de tropa. |
| | 1814-1990 | `draw_auxilia_squad_rows`: agrupa por localizacion, un sargento + hasta `GUARD_SQUAD_SIZE` troops por escuadra, y reproduce las puertas de seleccion de `scr_draw_management_unit`. |
| | 2151 | `if (_c == 16) { return "Auxilia"; }`. |
| `objects/obj_controller/Alarm_6.gml` | 17-21 | Los roles de Auxilia nunca bloquean el boton Promote. |

### Capa 6. Combate vanilla

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml` | 66-88 | `add_squad_weapon`: dispara un arma N veces (para el Guard Squad de vida agrupada). |
| | 118-140 | `find_capped_stack_index`: parte las stacks en trozos de `GUARD_VOLLEY_SIZE` (100), para que un regimiento de lasguns no se convierta en una sola mega-volley que dispara una vez y desaparece. |
| | 380-392 | Rama `Guard Squad`: dispara `wep1` una vez por hombre vivo y `wep2` una vez por escuadra. |
| | 406-414 | Rama `Guardsman`: stack propia con tope de 100 en vez de fusionarse con el resto. |
| `scripts/scr_clean/scr_clean.gml` | 137-140 | `unit_role_is_guard(role)`. |
| | 379-419 | Cover save: la Guardia usa `GUARD_COVER_SAVE` (0.4) y los Astartes `MARINE_COVER_SAVE` (0.15). Es el equivalente mecanico de "la Guardia esta en trincheras". |
| `scripts/scr_shoot/scr_shoot.gml` | 413-419 | `obj_ncombat.guard_kills += casualties` para los disparos de la Guardia. |
| `objects/obj_ncombat/Create_0.gml` | 8-10 | `guard_kills = 0`. |
| `objects/obj_ncombat/Alarm_0.gml` | 3500-3507 | Se retira el bloque viejo "Imperial Guard auxilia" (el `player_guard` basado en headcount). Los guardsmen son unidades individuales y el motor los coloca. |
| `objects/obj_ncombat/Alarm_7.gml` | 11-23 | Al ganar, `GUARD_BATTLE_XP` a cada guardsman superviviente en el lugar de la batalla. |
| | 25-43 | Loteria de bajas: cada muerte de la Guardia da `GUARD_KILL_XP` a un superviviente aleatorio. |
| `scripts/scr_enemy_ai_b/scr_enemy_ai_b.gml` | 57-59, 96-97 | `p_guardsmen` -> `p_pdf` al cambiar de bando, y perdida del 25% por turno. Sistema planetario, no Auxilia. |

### Capa 7. Combate grid (solo Indomitus)

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_grid_combat/scr_grid_combat.gml` | 205 | Perfil de unidad `guardsmen`: 20 hombres, hp 5, armadura 5, glyph "guard", ascii "G". |
| | 238 | Perfil enemigo `ig_guardsman`. |
| | 321-325, 365-381 | La cabeza de la Guardia en el grid se carga desde `images/units/guardsman_head.png` en runtime. |
| | 752 | Las armas de la Guardia son "Lasguns". |
| | 830-870 | Reglas de cobertura y objetivo de la Guardia en el grid. |
| | 4039-4044 | `grid_role_to_type`: el rol "Guardsman" se mapea al tipo `guardsmen`. |
| | 4245-4274 | `grid_formation_columns`: la columna de la Guardia es `bat_hire_column`. |
| `objects/obj_grid_combat/Create_0.gml` | | Buffers del tally de batalla. |
| `objects/obj_grid_combat/Step_0.gml` | 535 | Arranque del grid: `grid_battle_tick(id)`. |

Todo este bloque depende del grid, que **tu fork no tiene**. Si mas adelante quieres el
grid, aqui es donde se engancha la Guardia.

### Capa 8. Equipamiento y arsenal

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml` | 3-23 | `guard_weapon_permitted(role, weapon)`: la infanteria de la Guardia solo puede usar Lasgun, Autogun, Hellgun, Bayonet, Guard Chainsword, Laspistol. Los equipos pesados, ademas Heavy Bolter, Lascannon, Autocannon, Missile Launcher. |
| | 230-244 | Gate de rol del Hellgun (`veteran_guard_only`): solo `Veteran Guard` y `Skitarii`. |
| | 311-315 | El arma secundaria obeye la misma lista blanca. |
| `scripts/Armamentarium/Armamentarium.gml` | 925-930 | Cada Hellgun sale de la forja con un Power Pack. |

### Capa 9. Cheats de prueba

| Fichero | Lineas | Que aporta |
|---|---|---|
| `scripts/scr_cheatcode/scr_cheatcode.gml` | 72-97 | `spawnguard [cantidad] [planeta]`: infla `p_guardsmen` de un planeta. |
| | 103-130 | `spawnbarracks [guard\|pdf]`: crea el edificio de Barracks de la Guardia. |
| | 177-183 | `guardsman`: crea un guardsman. |
| | 185-191 | `guardsquad`: crea un Guard Squad. |
| | 193-202 | `veteranguard`: promociona a todos los guardsman con XP suficiente. |
| | 204-218 | `guardxp [N]`: da XP a todos los guardsman. |

---

## PARTE 2. Estado de tu fork `ChapterMaster-main`

### Lo que ya tienes (no hay que portarlo)

| Pieza | Donde esta en tu fork |
|---|---|
| `collect_role_group` con filtro `roles` | `scripts/scr_UnitGroup/scr_UnitGroup.gml:659` y `SearchConditions.roles_valuate` en 799-801. |
| `index_roles` y `create_plural_strings_array` | `scripts/scr_UnitGroup/scr_UnitGroup.gml:160` y 610. |
| `TTRPG_stats` con `base_group` y `start_gear` | `scripts/scr_marine_struct/scr_marine_struct.gml:95-247`. El caso `human` ya lo usan Sororitas e Inquisicion. |
| `allegiance`, `role()`, `update_role()` | `scripts/scr_marine_struct/scr_marine_struct.gml:126, 435, 467`. |
| `obj_ini.TTRPG[company][slot]`, `fetch_unit`, `scr_wipe_unit`, `scr_company_order` | Igual que en el fork. |
| Comercio con gates de disposicion | `scripts/scr_trade/scr_trade.gml:3` (`relative_trade_values`), 369 (`new_demand_buttons`), 685 (`calculate_deal_chance`). |
| `eFACTION.IMPERIUM` | Ya existe. |
| Columna y barra "Hirelings" | `scripts/scr_ui_formation_bars/scr_ui_formation_bars.gml:122, 215`; `objects/obj_controller/Create_0.gml:713, 738`; `scripts/scr_roster/scr_roster.gml:495, 650`. La infraestructura de colocacion ya esta, solo falta que la use la Guardia. |
| Pantallas de gestion 11-15 (HQ, Apothecarium, Librarium, Reclusium, Armamentarium) | `scripts/scr_ui_manage/scr_ui_manage.gml:386-400` y 1091-1110; `scripts/scr_management/scr_management.gml`; `scripts/scr_special_view/scr_special_view.gml:29-70`. |
| `obj_star_select` con `PurchaseButton` | `objects/obj_star_select/Create_0.gml:72-109`. |
| `p_guardsmen` planetario | `objects/obj_star/Create_0.gml:48`. |
| Hellgun | `datafiles/data/weapons.json:1171`, pero **sin** los tags `veteran_guard_only` ni `requires_power_pack`. |
| Maquina de stacks de armas, `scr_shoot`, `scr_clean` | Misma estructura general que el fork. |

### Lo que falta (hay que escribirlo)

| Pieza | Donde va | Notas |
|---|---|---|
| 4 plantillas de rol | `datafiles/data/unit_stats.json` | Copiar del fork. |
| `Lasgun`, `Autogun`, `Bayonet`, `Guard Chainsword`, `Flak Armour` | `datafiles/data/weapons.json`, `datafiles/data/armour.json` | **No existen en tu fork.** Sin ellos no hay Guardia. |
| Tags del Hellgun + Power Pack | `datafiles/data/weapons.json` | El Hellgun ya existe pero sin tags ni precio de diseno. |
| Macros `GUARD_*` | `scripts/macros/macros.gml` | 10 macros. |
| 4 roles en `scr_add_man` | `scripts/scr_add_man/scr_add_man.gml` | Con el 20% de Autogun y `allegiance = "imperial_guard"`. Ojo: en tu fork **no existe `obj_ini.race`**, asi que la faccion hay que marcarla por `allegiance` en el `TTRPG_stats`, que ya es lo que hace el constructor. |
| Filtro de roster "Guardsmen" | `scripts/scr_roster/scr_roster.gml` | Donde hoy se crean los botones de escuadra. |
| Colocacion en formacion (hire / devastator) | `scripts/scr_roster/scr_roster.gml` | Tu fork usa `instance_nearest(col * 10, 240, obj_pnunit)` en vez del `formation_block(ftype, col)` del fork. Adapta la idea, no el codigo. |
| `auxilia_roles()` y las dos funciones de promocion | `scripts/scr_roster/scr_roster.gml` | Donde ya viven `collect_role_group` y los helpers. |
| `command_group == 16` y exclusion de la HQ | `scripts/scr_special_view/scr_special_view.gml` | Sigue el patron de los grupos 12-15. |
| Panel `AUXILIA` | `scripts/scr_management/scr_management.gml` | `pane.manage = 16`. |
| `case 16` en los dos titulos | `scripts/scr_ui_manage/scr_ui_manage.gml` | Lineas 386-400 y 1091-1110. |
| Filas colapsadas por escuadra | `scripts/scr_ui_manage/scr_ui_manage.gml` | `draw_auxilia_squad_rows`. Es la pieza mas larga. Se puede empezar sin ella (vista individual) y anadirla despues. |
| Gate de compra + leva | `scripts/scr_trade/scr_trade.gml` | El bloque 97-134 y el override de `calculate_deal_chance`. |
| Boton `Recruit Guard` | `objects/obj_star_select/Create_0.gml` | Version sin regiones: gate solo por `p_guardsmen >= 200`. |
| `guard_weapon_permitted` y gate de rol | `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml` | Tu fork no tiene ningun gate de rol para armas. |
| Hellgun con Power Pack al forjar | `scripts/Armamentarium/Armamentarium.gml` | |
| Cover save de la Guardia | `scripts/scr_clean/scr_clean.gml` | Tu fork no tiene cover save para nadie. Hay que decidir si se anade solo para la Guardia o para todos. |
| Stacks de 100 y rama Guard Squad | `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml` | |
| `guard_kills` y veterania | `objects/obj_ncombat/Create_0.gml`, `objects/obj_ncombat/Alarm_7.gml`, `scripts/scr_shoot/scr_shoot.gml` | |
| Rama de promocion de la Auxilia | `scripts/scr_promote/scr_promote.gml` | |
| Excepcion del veto de promocion | `objects/obj_controller/Alarm_6.gml` | |
| Retratos | `datafiles/images/units/guardsman.png`, `guardsman_head.png` | Copiar del fork. Correccion: el retrato del sargento existe como `Sarge.png`; igualar las mayusculas de archivo y ruta al portarlo. |

---

## PARTE 3. Plan de implementacion recomendado

Orden por dependencias. Cada fase deja el juego jugable.

### Fase 0. Datos (sin GML, bajo riesgo)

Copiar de Indomitus a tu fork:
- `datafiles/data/unit_stats.json`: los 4 bloques de rol.
- `datafiles/data/weapons.json`: `Lasgun`, `Autogun`, `Bayonet`, `Guard Chainsword`.
- `datafiles/data/armour.json`: `Flak Armour`.
- `scripts/macros/macros.gml`: los 10 macros `GUARD_*` mas `MARINE_COVER_SAVE`.
- `datafiles/images/units/guardsman.png` y `guardsman_head.png`.

Anadir a tu `Hellgun` los tags `veteran_guard_only` y `requires_power_pack`, y decidir el
resto de numeros del arma (el fork subio attack de 30 a 70 y arp de 1 a 2; eso es balance
del fork, no del sistema, decide tu).

### Fase 1. La unidad

En `scripts/scr_add_man/scr_add_man.gml`:
- Anadir los 4 roles a `non_marine_roles`.
- Anadir el `switch` que crea `new TTRPG_stats("imperial_guard", ...)`.
- El 20% de Autogun.
- Nombres `imperial_male`.

Verificacion: un cheat `guardsman` crea un trooper, aparece en la HQ, y lleva Lasgun y
Flak Armour. Si crashea al crearse, el problema es el orden del roll de stats frente a
`alter_equipment` (comentario del fork en `scr_marine_struct.gml:200-206`).

### Fase 2. La compra

En `scripts/scr_trade/scr_trade.gml`:
- `relative_trade_values["Guardsman"] = 0.5`.
- Gate `new_demand_buttons(35, "Guardsman", "merc", 2000)`.
- Rama `merc` con la leva completa (guardsmen, sargento por 10, HWT por 100, Chimera por 200).
- El override de `calculate_deal_chance` para que la leva pura tenga precio plano.

Verificacion: con 35 de disposicion del Gobernador, comprar 200 guardsmen por 100 de
requisition. Sin el override, el calculo de "worth" hara que casi nunca salga.

### Fase 3. La pantalla Auxilia

En `scripts/scr_special_view/scr_special_view.gml`: grupo 16, recogido por roles, y
excluido de la HQ.
En `scripts/scr_management/scr_management.gml`: panel AUXILIA.
En `scripts/scr_ui_manage/scr_ui_manage.gml`: `case 16` en los dos titulos.

Verificacion: el panel AUXILIA aparece en la pantalla de gestion y muestra los guardsmen.
Empieza con la vista **individual** (sin `draw_auxilia_squad_rows`): es opcional y es la
pieza mas larga.

### Fase 4. Que lleguen a batalla

En `scripts/scr_roster/scr_roster.gml`:
- Los roles de la Guardia van a `bat_hire_column` (el bloque Hirelings que ya tienes).
- El equipo pesado va a `bat_devastator_column`.
- El filtro de roster `guardsman`.

Verificacion: en la pantalla de formacion, los guardsmen aparecen como una linea movible
aparte. Si se solapan con los Marines, el problema es la asignacion de columna, no el rol.

### Fase 5. Que peleen bien

En `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml`:
- `find_capped_stack_index` con tope 100 para los guardsman.
- Rama de `Guard Squad` con `add_squad_weapon`.
En `scripts/scr_clean/scr_clean.gml`: cover save por rol.
En `scripts/scr_marine_struct/scr_marine_struct.gml`: espacio de transporte (1/10) y vida
agrupada.

Verificacion: una leva de 200 guardsman dispara en varias lineas y muere a lo largo de
varios turnos, no de golpe.

### Fase 6. Veterania

`guard_kills` en `obj_ncombat/Create_0.gml`, el contador en `scr_shoot.gml`, y el reparto de
XP en `obj_ncombat/Alarm_7.gml`. La promocion (`promote_guardsman_to_veteran`) y su boton.

Verificacion: gana una batalla, los guardsmen supervivientes suben de XP, y el boton
Promote ofrece el cambio a `Veteran Guard`.

### Fase 7. Cheats de prueba

`guardsman`, `guardsquad`, `veteranguard`, `guardxp`. Copiados del fork, sin tocar nada
mas.

### Fase 8 (opcional, solo si adoptas el grid)

Todo lo de la Capa 7, mas las reglas de cobertura del grid y el perfil `guardsmen`.

---

## PARTE 4. Decisiones abiertas

Esta lista describe preguntas abiertas durante la investigacion inicial. Las decisiones
vigentes para la implementacion de la Auxilia estan cerradas en
`PLAN_IMPLEMENTACION_AUXILIA.md`, que es la fuente de verdad para ese alcance.

1. **Cuanto pesa una cabeza de guardia en requisition.** El fork usa 0.5 (500 por 1000) con
   override de probabilidad. Tu economia puede ser otra.
2. **El gate de disposicion.** El fork pide 35 para la leva, 40 para el Leman Russ y 50
   para el Basilisk. Y el precio de la leva **baja la disposicion** (1 punto por cada 200
   hombres). Es el problema que ya te describi en `PROPUESTA_DISPOSICION_INDOMITUS.md`:
   en el fork la disposicion es a la vez permiso y precio. Si aplicas la propuesta, el
   gate y el precio se separan.
3. **Si el cover save es solo para la Guardia o para todos.** El fork solo lo tiene la
   Guardia (`GUARD_COVER_SAVE` 0.4 vs `MARINE_COVER_SAVE` 0.15). Si lo aplicas solo a la
   Guardia, los Marines se sienten mas fragiles de lo que estaban.
4. **Si la leva incluye sargento, equipo pesado y Chimera.** El fork automatico mete 1
   sargento por 10, 1 HWT por 100 y 1 Chimera por 200. Es mucho peso logistico para lo que
   es una compra.
5. **Que hace el sargento.** `Guard Sergeant` es un rol individual distinto de
   `Guard Squad`. El rol no da ordenes ni buffs; su plantilla tiene Chainsword y mejores
   estadisticas que un Guardsman basico.
6. **El retrato del sargento.** El fork incluye `Sarge.png`; el problema es que el codigo
   solicita el nombre en minuscula. El plan de implementacion copia el archivo como
   `sarge.png` para que coincidan.

---

## PARTE 5. Lo que NO conviene portar

- **El bloque `player_guard` / "Imperial Guard auxilia" viejo** (`obj_ncombat/Alarm_0.gml:3500-3507`):
  es un headcount que se resta del motor. Murio en favor de las unidades individuales.
- **`Guard Squad` y `Heavy Weapons Team` como pooled HP**, si no los vas a usar de verdad:
  el propio fork los marca como "RESERVED, not used in normal play". Son utiles como
  mecanismo de dano de artilleria, pero complican el motor de bajas.
- **El sistema de regiones, `guard_barracks`, `p_guardsmen` por region y el boton
  `Recruit Guard` tal cual**: son de Indomitus. Reescribe el boton contra `p_guardsmen`
  planetario, que tu fork ya tiene.
- **Las cifras de `unit_stats.json` sin revisar**: las del fork tienen `constitution [28, 1,
  "max"]`, que es una tirada de dados con minimo 28. Es un balance, no un sistema.
- **La logica de `obj_ini.race`**: tu fork no tiene ese array. Usa `allegiance` del
  `TTRPG_stats`, que ya existe y hace lo mismo.

---

## Resumen en una frase

La Guardia de Indomitus son 4 plantillas en `unit_stats.json`, 5 armas y 1 armadura, 10
macros, un `switch` en `scr_add_man`, una rama en `scr_trade`, un grupo mas en la pantalla
de gestion, dos ramas en el motor de combate y tres funciones de veterancia. Todo el
resto del fork (regiones, grid, `p_guardsmen` planetario) es infraestructura que no
necesitas para tener Auxilia, y las partes que si la usan se pueden reescribir contra la
`p_guardsmen` planetaria que ya tienes.
