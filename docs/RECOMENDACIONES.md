# Recomendaciones de promocion: ChapterMaster (fork EttyKitty), fork Indomitus, fork Space-Brigade-Master, trabajo de OH296 y barrido de los demas forks

Documento de trabajo interno. NO forma parte del juego y NO debe copiarse a `datafiles/`,
`scripts/`, `objects/` ni `docs/` del proyecto.

Fecha de elaboracion: 2026-11-26 (seccion 15 ampliada el 2026-11-28).
Base de trabajo: repositorio local `ChapterMaster-main`, HEAD `80d048385` ("Parte 2"), que
arranca de `908f51f` ("Parte 1").
Referencias usadas:

| Ref | SHA | Fecha | Que es |
|---|---|---|---|
| `upstream/main` | `c9bbb8589f3c18e4846009473ed6730e7559bc62` | 2026-11-25 | Adeptus-Dominus/ChapterMaster, estado al empezar el trabajo |
| `upstream/main` | `c42b7fbe4` | 2026-11-28 | Estado actual tras el fetch del 2026-11-28 (fusiona el PR #1741 de OH296) |
| `fork` | rama local del fork EttyKitty | - | Base real de este proyecto |
| `refs/remotes/indomitus/main` | `d7d2023874c745f0d1652f87546f17b54dc5abb0` | 2026-08-01 | KestasV/Chapter-Master-1.5-Adeptus-Indomitus |
| base de Indomitus | `ab6de8e139b961ffb6ea9a963ff5eba624163b9b` | 2026-07-27 | Punto de divergencia con upstream |
| `refs/remotes/sbm/cmbeta` | `d26284cd3` | 2026-01-30 | Blogaugis/Space-Brigade-Master, rama `cmbeta` |
| `refs/remotes/sbm/feat-imperial-missions` | `98e95f1f` | 2026-06-13 | Space-Brigade-Master, misiones imperiales y de las Hermanas |
| `refs/remotes/sbm/servitors` | `89c48f0c` | 2025-04-13 | Space-Brigade-Master, perfiles de servidor |
| PR upstream #1003 | - | 2025-09-05 | "Tech Tree Expansion" de Blogaugis, cerrado sin fusionar el 2025-11-27 |
| `OH296/ChapterMaster` | rama de trabajo de OH296 | 2026-11-26 | Mantenedor del upstream, 533 PRs, 200+ ramas |
| PR upstream #1525 | - | 2026-09-07 | "feat: Sector areas/clusters" de OH296, abierto |
| PR upstream #1082 | - | 2025-12-27 | "feat: Multi-part missions and governor profiles" de OH296, abierto |
| `refs/remotes/fk/*`, `fk2/*`, `fk3/*` | refs de solo lectura | 2026-11-28 | 55 forks del upstream, para el barrido de la seccion 15 |

---

## 0. Resumen ejecutivo

El fork Indomitus **no es una base de merge viable** (ver seccion 1), pero contiene tres
sistemas con valor real para el usuario:

1. Resolucion de batalla de IA con rosteres de unidades reales (en vez de dados).
2. El Sector Governor como actor que defiende el sector con ordenes permanentes.
3. El papel expandido de la Imperial Guard (Auxilia).

Medicion hecha sobre la base actual: **los tres tienen mas base ya hecha de lo que parecian**,
pero uno de ellos (la guerra de fondo por poblaciones) esta atado a un modelo de datos
(Headcount por planeta) que el juego actual no tiene.

Conclusion operativa: portar por piezas, no mergear. Orden recomendado: datos primero,
despues el battle resolver, despues las directivas del Governor. Auxilia y Regions solo
si el usuario decide invertir en ellas.

El fork Space-Brigade-Master (`cmbeta`) esta un paso mas atras todavia: **nace antes de la
arquitectura de datos en JSON**, asi que sus armas y armaduras no son portables (las 123
armas compartidas difieren todas) y sus numeros de balance se descartan enteros. Aporta
ideas, no codigo (ver seccion 11). Lo aprovechable de verdad: los perfiles de servidor,
las desventajas de regresion tecnologica, el WAAAGH proporcional, las misiones temporales
de faccion y el manejo del cult genestealer en las purgas.

---

## 1. Por que NO mergear Indomitus

Datos medidos:

- 237 commits propios, contra 398 commits de upstream que se han perdido.
- 495 archivos de upstream modificados desde la base; 116 archivos solapados; 80 de esos
  conflictos son limpios.
- Superficie de conflicto: 188 archivos en el PR upstream **#1271** ("feat: Imperial Guard
  Auxilia"), +26.966 / -1.663 lineas, 372 commits, **cerrado sin fusionar** el 2026-07-27
  (estaba en draft).
- El propio fork tiene PRs abiertos sin fusionar al morir: **#3** (Imperium Navy fleet click,
  2026-07-20), **#5** "Fix/grid combat crashes" (2026-08-01), **#6**
  "Fix/vehicle use multiple weapons" (2026-08-03). Un fork con tres PRs de crash abiertos
  no es una base estable.
- `docs/MERGE_STATUS.md` del fork documenta corrupciones de archivo y defectos conocidos.
- Anti-patterns ya identificados en el review del PR #1271: regresiones de save/load
  (`ship_guardsmen`, `p_regions` en `Create_0`), `Basilisk` ausente de
  `get_vehicle_size_map()`, `log_history` / `log_view_lines` / `log_scroll` sin inicializar en
  `obj_ncombat/Draw_0`, y el bug de save `orbiting = 0`.
- Upstream refactorizo despues las areas tocadas: **#1684** (destruccion de entorno de
  combate), **#1688** (cola de batalla y objeto Battle), **#1737** (clase PlayerBase),
  **#1735** (migracion a enumrefs), **#1734** (organizacion de scripts), **#1658** (equipo por
  tags), **#1562** (misiones OOP). Ademas,i18n en `datafiles/lang/{en,zh}.json` y
  `battle_organisation_formats.json`.
- Nota de upstream: `docs/CHANGELOG.md:892` dice que el combate terrestre "a more thorough
  rework is still due". Cualquier port de la resolucion de IA-vs-IA va a chocar con eso.

**Conclusion**: usar Indomitus como *fuente de ideas, tablas de datos y referencias de diseno*,
y reimplementar sobre la base actual.

---

## 2. Medicion de la base actual (que ya existe)

Todo esto verificado sobre HEAD `908f51f` del proyecto.

### 2.1 IA contra IA

`scripts/scr_enemy_ai_a/scr_enemy_ai_a.gml` (1.306 lineas) ya tiene la matriz completa de
combate planeta a planeta entre facciones:

- Guard (`guard_attack`) contra orks, tau, traitors, chaos, tyranids y PDF.
- PDF (`pdf_attack`) contra orks, tau, traitors, chaos, guard, tyranids y sisters.
- Sisters, tau, orks, traitors, CSM, tyranids y necrons atacandose entre si.
- Resolucion por multiplicadores de dados: `rand1 = choose(1..6) * score` contra
  `rand2 = choose(1..6) * score_contrario`.
- Perdidas bilaterales (`after_combat_*`) y traspaso de propiedad al final del bloque.
- La `planet_saved` cierra el ciclo: si no queda ninguna faccion hostil, el planeta vuelve a
  Imperium / Mechanicus / jugador segun `p_first` y tipo de planeta.

**Lo que falta no es la infraestructura, es la calidad de la resolucion**: son dados, no
batallas. No hay unidades, ni bajas por tipo, ni terreno.

### 2.2 Imperial Guard

- Pool numerico por planeta: `p_guardsmen[planet]`.
- `scripts/scr_ground_ai_helpers/scr_ground_ai_helpers.gml`:
  `system_guard_total()`, `planet_imperial_base_enemies()`, `has_imperial_enemies()`,
  `guard_find_planet_with_most_enemy_forces()`, `ensure_no_planet_negatives()`,
  `planet_forces_array()`.
- `scripts/scr_PlanetData/scr_PlanetData.gml`:
  `guard_score_calc()` (linea 951, escala 0.5 a 7),
  `continue_to_planet_battle()` (linea 974),
  `pdf_will_support_player()` (linea 1025),
  `guard_attack_matrix()` (linea 1039).
- Los guardsmen se teletransportan entre planetas: en `scr_enemy_ai_a.gml:12-21` se busca el
  planeta con mas enemigos y se mueve el pool entero alli.

Es una version abstracta de lo que Indomitus llama Auxilia. La maquinaria de la Guardia ya
esta ahi; lo que falta es que la Guardia sea una unidad *jugable*.

### 2.3 PDF y plasticos

- Regeneracion automatica de PDF desde la poblacion, al final de
  `scr_enemy_ai_a.gml:1238-1304` (regla `military = population / 470`, 75% a PDF).
- `scripts/scr_garrison/scr_garrison.gml:350`:
  `determine_pdf_defence(pdf, garrison = noone, planet_forti = 0, enemy = 0)`.

### 2.4 Governor

- Disposicion por planeta: `dispo[planet]`, ajustada por
  `scripts/scr_gov_disp/scr_gov_disp.gml` (`scr_gov_disp`, clamp -5000 a 100).
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml:41`: `alter_disposition()`.
- El "Gobernador" actual es un numero de disposicion, no un actor con voluntad.

### 2.5 Sector

No existe el concepto estructural de sector. En la base solo es narrativa
(`obj_ini.sector_name`, textos de diplomacia, `random_sector_exit_point`). Todo el
sistema de regiones de Indomitus es nuevo.

---

## 3. Pieza A: IA que pelea con rosteres reales (battle resolver)

### Que es

`scripts/scr_battle_resolver/scr_battle_resolver.gml` (859 lineas) en el fork. Resuelve la
batalla planeta a planeta como un combate de rondas entre los dos lados, usando las unidades
reales de cada faccion, en vez de `choose(1..6) * score`.

Piezas del sistema:

| Componente | Ubicacion en Indomitus | Tamano |
|---|---|---|
| Perfiles de combate por unidad | `scr_battle_resolver.gml:15` (`battle_unit_profiles()`) | ~300 filas estaticas: `{off, ap, splash, ac, hp, dr, veh}` |
| Resolucion de rondas + perdida | `scr_battle_resolver.gml:765` (`resolve_ai_planet_battle`) | resto del archivo |
| Composicion de roster por nivel | `scr_region_functions.gml:3695` (`faction_ladder_composition`) | 9 facciones x 6 niveles, tabla estatica |
| Composicion de orks | `scr_region_functions.gml:3504` (`ork_composition`) | derivado de headcount |

El nucleo de dano se tomo del simulador tactico real (`obj_enunit/Alarm_1` y `scr_shoot`
lineas 355-399), de forma que las batallas de IA usan las mismas reglas que una batalla del
jugador, solo que resueltas numericamente en vez de renderizadas.

### Punto de enganche

Aqui esta la buena noticia: el diff entre la base actual y `scr_enemy_ai_a.gml` de Indomitus
es de **16 lineas**. La integracion es:

```gml
if ((!stop) && ((!variable_global_exists("br_ai_battles")) || global.br_ai_battles)) {
    resolve_ai_planet_battle(id, _run);
} else if (!stop) {
    // ... ruta actual de dados ...
}
```

Ademas Indomitus corrige la llamada a `determine_pdf_defence` (ver seccion 6).

### Coste y bloqueos

- **Medio**. Son 859 lineas + una tabla de datos grande + un ladder de datos grande.
- La unica dependencia dura es `faction_ladder_composition`, que vive en
  `scr_region_functions.gml` (6.437 lineas). Pero **8 de las 9 facciones ya son ladders por
  nivel**, que es exactamente el modelo de la base actual. Solo los orks dependen de
  headcount (`ork_composition(level_to_count(...))`), y se puede sustituir por el ladder de
  nivel de orks que ya existe en la tabla estatica.
- No depende de `p_race_pop` si se extrae la tabla de composicion a un archivo propio.
- Riesgo: la paridad del nucleo de dano con `scr_shoot` actual. Upstream toco combate en
  #1684 y #1688 despues de la base de Indomitus. Revisar antes de copiar.

### Por que compensa

Es el cambio que convierte de verdad el "la IA pelea sola" en algo con feeling tactico:
bajas de los dos lados, unidades que mueren segun su perfil, y propiedad del planeta que
cambia segun el resultado de la pelea y no segun una suma de dados.

---

## 4. Pieza B: el Sector Governor defendiendo el sector

### Que es

`scripts/scr_sector_directive/scr_sector_directive.gml` (391 lineas) en el fork. El jugador
pide al Sector Commander (dialogo de diplomacia, boton "Discuss") una orden permanente:

| Directiva | Efecto |
|---|---|
| `defend` (por defecto) | Los mundos del Imperium reconstruyen PDF lentamente |
| `reclaim` | Cada `SECTOR_RECLAIM_INTERVAL` turnos la Guard contraataca el mundo hostil con menor agarre, reduciendole el nivel de fuerza |
| `contain_ork` | Cada `SECTOR_DIRECTIVE_STRIKE_INTERVAL` turnos golpea el mundo mas fuerte del ork |
| `contain_tau` | Idem para tau |
| `contain_eldar` | Idem para eldar, y ademas retrasa la proxima incursion eldar |
| `contain_chaos` | Idem para chaos |

Estado en `obj_controller.sector_directive`, `sector_directive_turn`,
`sector_directive_target_star`, `sector_directive_target_planet`. Con cooldown, duracion y
lapse automatico a `defend`. Coste de disposicion por(orderes no defensivas).

### Dos mitades, costes distintos

1. **Directivas (barata, portable)**: `defend`, `reclaim`, `contain_*`.
   La pieza clave es `sector_directive_force_reduce`, que hace
   `p_orks[planet] = max(0, p_orks[planet] - 1)`. En la base actual "bajar un nivel" es
   exactamente la perdida que ya aplica `after_combat_ork_force -= 1` en
   `scr_enemy_ai_a.gml`. O sea, la semantica encaja 1:1 y no hace falta el modelo de
   poblaciones para esto.

2. **Guerra de fondo (cara, NO portable tal cual)**: `sector_background_war_planet` y
   `sector_background_apply_pop` hacen atricion continua sobre el *headcount* de la faccion
   enemiga, reescalando `p_race_pop` y recalculando el nivel. Depende de:
   `p_race_pop`, `planet_faction_pop`, `faction_planet_level`, `count_to_level`,
   `level_to_count`, `faction_pop_clamp_to_level`, `count_to_level_anchors`.
   **Ninguno de esos existe en la base actual** (verificado con grep: 0 resultados).

### Funciones de apoyo

Presentes en la base: `find_star_by_name()` (`scr_system_search_helpers.gml:279`),
`alter_disposition()` (`scr_diplomacy_helpers.gml:41`),
`scr_orbiting_fleet()` (`scr_fleet_functions.gml:533`), `scr_roman()`.

Faltantes (hay que escribir sustitutos triviales): `region_faction_name()`,
`region_faction_is_hostile()`, `faction_pop_clamp_to_level()`, `count_to_level()`.

### Coste

- Directivas: **medio**. Un script nuevo de ~300 lineas, un hook en `scr_end_turn`, un hook
  en la pantalla de diplomacia del Imperium, y las macros `SECTOR_*`.
- Guerra de fondo: **alto**, y arrastra el modelo de poblaciones completo (ver seccion 5).

---

## 5. Pieza D: Regions y el modelo de poblaciones (el bloqueante)

### Que es

`scripts/scr_region_functions/scr_region_functions.gml`, **6.437 lineas**. Superpone
"regiones" a los planetas, con un catalogo de construccion, y sobre todo cambia el modelo de
fuerzas:

- **Base actual**: `p_orks[planet]`, `p_tau[planet]`, etc. son *niveles* (1 a 7). Un nivel es
  una banda de fuerza.
- **Indomitus**: los mismos arrays pasan a ser *niveles*, pero el headcount real vive en
  `p_race_pop[planet][faction]`, y la conversion se hace con `count_to_level` /
  `level_to_count` / `faction_pop_clamp_to_level`.

`docs/REGIONS.md` documenta el modelo: los escalares de planeta siguen siendo autoritativos y
las regiones son un overlay derivado. `regions_rollup` existe pero **no se llama** en juego
normal, para que las perdidas de combate no se sobrescriban.

### Por que bloquea

Es un cambio de balance global, no un port. Afecta a la lectura de TODOS los valores de
fuerza en el juego: combate, eutanasia de populacion, IA, puntuacion de PDF, screen de planeta,
bombardeo, orks. Si se hace a medias, el juego queda incoherente.

Ademas `scr_ork_fleet_functions.gml` de Indomitus es una reescritura distinta de la de
EttyKitty (`feat/orks`), asi que portar regions arrastra conflicto con el trabajo de orks
que ya esta en el fork.

### Coste

**Muy alto**. Solo tiene sentido como decision de diseno propia, no como "port de Indomitus".

---

## 6. Bug real encontrado en la base actual (y en upstream)

`scripts/scr_enemy_ai_a/scr_enemy_ai_a.gml:120`:

```gml
pdf_score = determine_pdf_defence(_planet_data.pdf,, _planet_data.fortification_level)[0];
```

Doble coma. **Heredado de upstream**: `upstream/main` en `c9bbb85` tiene exactamente la
misma linea.

La firma real es `determine_pdf_defence(pdf, garrison = noone, planet_forti = 0, enemy = 0)`
(`scripts/scr_garrison/scr_garrison.gml:350`). El argumento vacio hace que `garrison` reciba
el valor equivocado o `undefined`; el `try/catch` de las lineas 122-126 se traga la excepcion
y `pdf_score` se queda en 0.

Consecuencia: **cuando el jugador no apoya con sus fuerzas, la defensa PDF del planeta no
puntua**, y el_guard contra IA se decide solo contra el resto de fuerzas.

Indomitus lo corrige pasando `noone` explicito y anadiendo un quinto parametro
(`guardsmen`) a `determine_pdf_defence`.

**Fix de una linea, recomendado como Fase 0.**

---

## 7. Pieza C: Auxilia (Guard jugable)

### Que es

PR upstream **#1271** "feat: Imperial Guard Auxilia", cerrado sin fusionar el 2026-07-27.
188 archivos, +26.966 / -1.663 lineas, 372 commits, en estado draft.

Permite_embarcar, desplegar yestinguard en losPodcast:
- `scripts/scr_player_ship_functions/scr_player_ship_functions.gml`: `ship_guardsmen_max`
  por clase de nave (Battle Barge 500.000, Strike Cruiser 150.000, Gloriana 1.000.000),
  mas `raise` y `deploy`.
- `scripts/scr_roster/scr_roster.gml`: `auxilia_roles()` (linea 1021) como fuente unica de
  verdad de los roles de la Auxilia, y `promote_auxilia_to_veteran()` (linea 1051).
- `scripts/scr_trade/scr_trade.gml`: levy del Governor (Guardsmen, Chimera, Leman Russ,
  Basilisk),drawn del mismo homeworld que las levas del jugador.
- `scripts/scr_management/scr_management.gml`: pantalla "AUXILIA".
- `scripts/scr_special_view/scr_special_view.gml`: fila de Auxilia en la vista especial.
- `scripts/scr_ui_manage/scr_ui_manage.gml`: colapso de escuadra de Guard.
- `scripts/scr_promote/scr_promote.gml`: promocion de rol directa.
- `scripts/scr_clean/scr_clean.gml`: reglas de limpieza de Guard (sin modelos individuales,
  losses en bloque).
- `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml`: disciplina de armeria, la
  infanteria de Auxilia solo puede llevar armas de patron Guard.
- `scripts/scr_cheatcode/scr_cheatcode.gml`: boton de promocion a Veteran Guard.

### Coste

**Alto**. Es una reimplementacion, no un port. Ademas el PR fue cerrado sin fusionar con
defectos de save/load ya detectados.

### Recomendacion

Dejarlo para el final, y solo si el usuario decide que la Guardia jugable es el objetivo.
Si se hace, primero el vertical minimo (un rol de Guard, una nave que lo transporte, un
boton de levy) y luego se amplia.

---

## 8. Datos extraibles sin tocar codigo

Pipeline de balance ya montado en `C:\Users\Putan\AppData\Local\Temp\opencode`:
`apply_balance.py`, `verify_applied.py`, `verify_diff.py`, `diff_xlsx.py`, `drop_key.py`,
`inspect_json.py`.

Reglas que se deben respetar:

- El pipeline aplica **solo los campos cuyo valor cambio** entre la hoja original y la
  editada, para que claves obsoletas del Excel no pisen valores mas nuevos del JSON.
- Columnas ignoradas: `name`, `Nota`, `calc: ...` (computadas) y `categoria`.
- **`categoria` es solo de Excel (para filtrar). No debe existir en los JSON del juego.**
  Se documenta en la hoja `Leeme` del Excel.
- Las entradas nuevas se crean completas y se insertan en orden alfabetico.
- `Vehiculo` se escribe con el acento real en UTF-8 (unica excepcion no-ASCII permitida).
- JSON: indentacion de 4 espacios, CRLF en la copia de trabajo (git normaliza a LF),
  newline final.

### 8.1 Armas que Indomitus tiene y la base no

`datafiles/data/weapons.json`:

- `Lasgun`
- `Autogun`
- `Bayonet`
- `Guard Chainsword`
- `Multi-Laser`
- `Earthshaker Cannon`
- `Battle Cannon`

### 8.2 Armadura y equipo

- `datafiles/data/armour.json`: `Flak Armour`
- `datafiles/data/gear.json`: `Power Pack`

### 8.3 Perfiles de unidad de Guard

`datafiles/data/unit_stats.json`: `guardsman`, `guard_squad`, `guard_sergeant`,
`heavy_weapons_team`.

Advertencias:

- Estos perfiles son **inertes** hasta que exista el rol jugable, porque `scr_roster` tiene
  los roles hardcodeados. Anadirlos al JSON sin el rol no cambia nada en juego.
- `heavy_weapons_team` arranca con **Heavy Bolter**, que es un arma de Astartes. Es un
  copy-paste del fork y hay que corregirlo: deberia llevar un arma de la Infanteria de Guard.
- `guard_sergeant` arranca con `Guard Chainsword` + `Laspistol`. `Laspistol` ya existe en la
  base; `Guard Chainsword` hay que anadirla (seccion 8.1).
- La base ya tiene `Laspistol` y `Heavy Bolter`; no tiene `Chain Sword` (el arma estandar de
  Astartes es `Chainsword`, con `s`).

### 8.4 Armas de la base que Indomitus no tiene

No son un problema: son mas nuevas que la base de Indomitus.
`Demolisher Cannon`, `Fellblade Accelerator Cannon`, `Quad Linked Lascannon Sponsons`,
`Skyhammer Missile Launcher`, `Stormstrike Missile Launcher`, `Typhoon Missile Launcher`.

---

## 9. Plan por fases propuesto

| Fase | Contenido | Coste | Dependencias |
|---|---|---|---|
| 0 | Arreglar el bug de la doble coma en `scr_enemy_ai_a.gml:120` | 1 linea | Ninguna |
| 1 | Meter las 7 armas + Flak Armour + Power Pack en el Excel y aplicar al JSON | Bajo | Codex debe haber terminado sus armas |
| 2 | Portar el battle resolver (Pieza A) adaptado a niveles | Medio | Revisar paridad con `scr_shoot` actual |
| 3 | Portar las directivas del Governor (Pieza B, mitad directa) | Medio | Sustitutos de `region_faction_name`, etc. |
| 4 | Auxilia (Pieza C), reimplementada | Alto | Decidir si es el objetivo |
| 5 | Regions + poblaciones (Pieza D) | Muy alto | Decision de diseno global |

Fases 0, 1, 2 y 3 son las recomendadas. La 2 es la que mas cambia la sensacion del juego.

---

## 10. Pendientes administrativos

- El Excel esta en la base de upstream `4f0cdf3` (2026-11-15); el JSON del fork es mas
  nuevo (por ejemplo, Dreadnought ya requiere `dreadnought_2, relic_2`). El pipeline
  diff-driven existe precisamente para esto.
- Reaplicar el balance cuando el usuario termine de meter las 6 armas nuevas de Codex en el
  Excel: `apply_balance.py --write` y luego `verify_applied.py`. Comprobar que `categoria`
  sigue fuera del JSON.
- `git fetch upstream` y comparar contra `upstream/main` (`c9bbb85`) antes de integrar
  cambios grandes: el trabajo de balance y el de Codex estan sobre `f7db7f75`.
- `scripts/Armamentarium/Armamentarium.gml`: `update_costs` (linea 72) y
  `_get_tech_display_name` (linea 150) loguean error y bloquean la forja ante claves de
  tecnologia desconocidas. Relevant si Codex introduce tecnologias nuevas.
- La separacion con Codex se mantiene: Codex no reescribe `armour.json` / `weapons.json`
  completos, y este trabajo no toca `technologies.json` / `vehicles.json` ni el `.gml` de
  vehiculos. Reconciliar al final de la sesion.

---

## 11. Revision profunda de Space-Brigade-Master (cmbeta)

### 11.0 Identificacion y alcance

Fork `Blogaugis/Space-Brigade-Master`, rama `cmbeta`, commit `d26284cd3` (2026-01-30).
11 ramas en total. La copia local `Space-Brigade-Master-cmbeta/` es identica byte a byte.

| Ref | SHA | Fecha | Que es |
|---|---|---|---|
| `sbm/cmbeta` | `d26284cd39b9415b6dd3f2a56af4d42a4c1c7f3b` | 2026-01-30 | Rama principal del fork |
| `sbm/main` | `f35284a757c9254470b4e1cbab92e88c86e21791` | 2023-12-31 | Rama original del fork |
| `sbm/sbm` | `f4003c30` | 2024-09-28 | Rama de desarrollo temprana |
| `sbm/obliterated-fix` | `821f24fc` | 2025-02-26 | Arreglo del disadvantage "Obliterated" |
| `sbm/ship-stats` | `f9c3bc61` | 2025-02-26 | Stats de naves por clase |
| `sbm/feat-Crusade-Rename` | `116ce66d` | 2025-04-13 | Renombrado de cruzada |
| `sbm/servitors` | `89c48f0c` | 2025-04-13 | Servidores (rama grande) |
| `sbm/feat-SRC-LITE` | `d8a9f836` | 2025-10-08 | "Strength Rating Changes Lite" |
| `sbm/feat-imperial-missions` | `98e95f1f` | 2026-06-13 | Misiones imperiales y de las Hermanas |
| `sbm/feat-mk2-sprites` | `b161ff95` | 2026-06-19 | Sprites Mark II |

Rama `cmbeta`: 1.372 commits en el rango, de los que unos 120 son propios de Blogaugis.
Politica igual que Indomitus: **fuente de ideas, no base de merge**.

### 11.1 Por que NO es base de merge

- **Atraso de 11 meses.** cmbeta se detiene en upstream `c54515d929` (2025-12-31); la base
  actual es `c9bbb85` (2026-11-25). Todo el trabajo de upstream de 2026 (combate #1684/#1688,
  `PlayerBase` #1737, enumrefs #1735, reorganizacion #1734, equipo por etiquetas #1658,
  misiones OOP #1562, i18n) es posterior a cmbeta.
- **Nace antes de la arquitectura de datos.** En cmbeta (y en upstream a 2025-12-31)
  `datafiles/data/` solo contiene `dialogue/`, `psychic_disciplines.json`,
  `psychic_powers.json` y `traits.json`. **No existen** `weapons.json`, `armour.json`,
  `technologies.json`, `vehicles.json` ni `unit_stats.json`. Las armas y armaduras viven en
  GML (`global.weapons` dentro de `scripts/scr_weapon/scr_weapon.gml`) y las tecnologias en
  `objects/obj_controller/Create_0.gml`. Ningun dato de cmbeta entra en el pipeline del Excel.
- **Sus numeros de armas no son portables.** De las 143 armas de cmbeta, 123 existen en el
  `weapons.json` actual y **las 123 difieren en al menos un stat**. cmbeta multiplica el
  melee por ~6 (Chainsword 50 -> 300, Power Sword 180 -> 550, Combat Knife 25 -> 100),
  aplica `arp = 0` a casi todo y reescribe `melee_mod` a 0/5/10. El balance del Excel del
  usuario es la referencia; el de cmbeta se descarta entero.
- **Reescala la economia.** cmbeta cambia las poblaciones de los planetas (Desert de
  100-250 millones a 3-5 millones, Lava de 500-2.000 a 3-5 millones) y por tanto todo el
  ingreso, el tributo y el `max_kill` de las purgas. Es otra escala de juego, no un ajuste.
- **Sistema de purga reescrito.** La base actual tiene `PlayerPurge` como constructor con
  metodos estructurados (`calculate_max_kills`, `calculate_influence_reduction`,
  `calculate_deaths`). El modelo de cmbeta (`aroll`, textos de genestealer, `max_kill`
  plano) ya no existe.
- **Amenaza enemiga con otro modelo.** cmbeta usa `threat` como numero bruto de fuerzas de
  la Guardia Imperial y divide por 20.000 / 6.650 / 10.000 para sacar Leman Russ, Ogryn y
  Chimera. La base usa niveles discretos 1..7 por faccion, con composicion propia en
  `obj_ncombat/Alarm_0.gml`.
- **La rama `servitors` no sirve ni de base**: 2.626 archivos cambiados, porque absorbe casi
  todo upstream hasta 2025-04.

### 11.2 Lo que ya esta en la base (no portar, ya cobrade)

| Concepto de cmbeta | Estado en la base actual |
|---|---|
| `damage_resistance_mod` como stat de equipo | Ya existe el pipeline completo: `scr_equipment_struct.gml`, `scr_marine_struct.gml:1285`, `scr_ui_manage.gml:143`, `scr_librarium.gml` |
| Los 47 rasgos de `astartes_trait_dist` | Todos presentes. La base tiene 65 en `datafiles/data/traits.json` |
| `datafiles/data/dialogue/sisters.json` | Ya existe |
| `bombard_protection` por faccion | La base va mejor: 0..4 con `clamp` y `bombard_protect_scores` (`scr_bomb_world.gml:128`) |
| Clamp de influencia tras bombardeo | Ya esta para TAU (`scr_bomb_world.gml:291-297`), con TODO de hacerlo para todas |
| WAAAGH "los orks casi derrotados" | Ya existe (`scr_ork_fleet_functions.gml:170`) |
| Purga contra el cult genestealer | Reescrita como constructor `PlayerPurge` |
| Stats de nave por clase | Ya estan en `datafiles/data/ships.json` |
| Enum de trials con `CHALLENGE` | Ya existe como `eTRIALS.CHALLENGE` |
| Arbol de tecnologias con `requires_to_forge` | Ya existe (`technologies.json`, 22 IDs planos) |

### 11.3 Conceptos todavia unicos, por valor

#### A. Servidores como unidad jugable (rama `servitors`)

Commits `acb9f9e0` ("struct and trait addition for servitors") y `f0eeb2d4` ("Split
Maintenance into 2").

- Descomenta el bloque `chapter_servitor` que en la base actual sigue commented en
  `datafiles/data/unit_stats.json:414-432`.
- Lo parte en dos perfiles:
  - `combat_servitor`: fuerza 38, constitucion 37, WS/BS 32, dexterity 38, inteligencia 38,
    tecnologia 29, equipo Scout Armour + Combat Knife + Bolt Pistol, rasgos `lobotomized` +
    `combat_protocols`.
  - `maintenance_servitor`: fuerza 38, constitucion 37, inteligencia 39, tecnologia 31,
    movilidad Servo-arm, rasgos `lobotomized` + `maintenance_protocols`.
- Anade dos rasgos nuevos que el autor deja escritos como **excluyentes entre si**:
  `combat_protocols` (fuerza +2, dexterity +2, WS +2, BS +2) y `maintenance_protocols`
  (tecnologia +2, inteligencia +1).
- Ademas, `lobotomized` deja de penalizar inteligencia: cmbeta comenta el `-50` y cambia el
  sabor a "missing portion of nervous system". La base actual mantiene `intelligence: -50`
  y `wisdom: -50` (`traits.json:441-449`).
- Estado: **unico**. Coste: bajo (solo JSON). Valor: alto, es el unico cuerpo no-Astartes
  jugable con stats propios y da una justificacion de juego al Penitorium.

#### B. Progresion tribal -> convencional -> 40k con variantes rituales

12 armas nuevas en `scr_weapon/scr_weapon.gml`: Simple Spear, Greatclub, Ritual Stone Knife,
Stone Hammer, Bow, Sling, Crossbow, Iron Sword, Ritual Iron Sword, Iron Hammer, Steel Sword,
Ritual Steel Sword.

- Escala de ataque: tribal 45/50/55, early conventional 55/65/75, hierro 75/90/105, acero
  105/130/150 (standard / master_crafted / artifact).
- Cada arma susceptible de ritualizar tiene su gemela `Ritual ...` con
  `specials.psychic_amplification = 10` ("Spell damage +10%") y la etiqueta `force`.
- Rango 1 en cuerpo a cuerpo, 4-5 en primitivas de distancia, `spli` 3-6.
- En la tienda (`obj_shop/Create_0.gml`) las capas se filtran por eje tecnologico:
  `research.psi[0] > 0` para las rituales, `research.metallurgy[0] > 0` para hierro,
  `research.metallurgy[0] > 1` para acero.
- Estado: **unico en contenido**, pero colgado del arbol por ejes (11.3.C) y de tecnologias
  nuevas. La idea "cada arma tiene una version ritual de hechicero" si es portable por
  separado; el set completo no, salvo que Codex anada las tecnologias.

#### C. Arbol tecnologico por ejes y diez niveles de armadura

`objects/obj_controller/Create_0.gml:527-593`. cmbeta sustituye el eje unico de armadura por
`armourmk1`..`armourmk8` (Mark I a Mark VIII), mas `hvyarmcon` (Heavy Powered Armour
Concept) y `dread` (Dreadnought Technology). Anade 7 ejes nuevos:

| Eje | Niveles y nombres |
|---|---|
| `animal` | Animal Husbandry |
| `metallurgy` | Early Metallurgy, Advanced Metallurgy |
| `mechanisms` | Early Mechanisms |
| `chemistry` | Early Chemistry |
| `combustion` | Combustion |
| `plastics` | Plastics |
| `mechnchem` | Advanced Mechanisms and Chemistry |

Ejes 40k: `flame` (Flamer Technology), `bolt` (Bolter Technology, Bolter Miniaturization,
Combi Weaponry), `plasma`, `psi` (Rune Analysis, Warp-Affecting Materials), `melta`, `grav`,
`chasis`, `chain`, `power_fields`, `las`.

- Estado: **unico**, pero es una re-arquitectura, no una adicion. El
  `datafiles/data/technologies.json` actual es un mapa plano de 22 IDs con `requires_to_forge`,
  y `scripts/Armamentarium/Armamentarium.gml` resuelve cada tecnologia por clave. El modelo
  de cmbeta (`[niveles, {}]` por eje) no cabe en ese schema.
- Coste: alto. Recomendacion: **no hacerlo ahora**. Guardar la idea de fondo (que el
  progreso tecnologico tenga nombres por epoca y varios tramos visibles) para un futuro
  trabajo de tecnologias, que es territorio de Codex.

#### D. Desventajas de regresion tecnologica

Tres disadvantages que recortan el arbol tecnologico:

- `Tech Regression: Late Conventional`: plastics, mechnchem, bolt y power_fields a 0.
- `Tech Regression: Medieval`: metallurgy a 1 y combustion, plastics, mechnchem, bolt y
  power_fields a 0.
- `Tech Regression: Stone Age`: metallurgy, mechanisms, chemistry, combustion, plastics,
  mechnchem, bolt, psi y power_fields a 0.

- Estado: **unico**. Coste: bajo, si se implementan en
  `datafiles/main/chapter_disadvantages.json` (no toca `technologies.json`, asi que no pisa a
  Codex). Encaje bueno: el JSON actual ya usa `points` y `meta` para clasificar.
- Decision pendiente: si la regresion **borra** tecnologias ya adquiridas o solo limita el
  forjado futuro. La segunda es mucho menos invasiva.

#### E. Arranque en guerra con el Imperium

`objects/obj_controller/Create_0.gml:1137-1172`.

- Ventaja `Enemy: Imperium` (cmbeta la trata como desventaja): guerra con Imperium,
  Mechanicus, Inquisition y Ecclesiarchy (disposicion -40, `known = 2`), y **antagonismo**
  con Chaos y Heretics (disposicion +35, `known = 2`).
- Ventajas `Enemy: Eldar` y `Enemy: Tau`: arrancan directamente en guerra.
- `Suspicious` en cmbeta no baja la disposicion de la Inquisicion, sino que pone
  `known[eFACTION.Inquisition] = 0`, porque cmbeta desactiva las inspecciones.
- Aviso de diseno del propio autor: a -35 de disposicion la UI se pinta en rojo, y el rojo
  deberia reservar para guerra, con amarillo o naranja para antagonismo. Es una critica de UI
  valida, no tocada en la base.
- Estado: **unico**, pero con **colision de semantica**: en el JSON actual `Enemy: Tau` y
  `Enemy: Eldar` ya existen como ventajas de "mas dano contra Tau/Eldar". Habria que
  renombrarlas (por ejemplo `Renegade: Imperium`) para no romper las capitulas existentes.
- Coste: medio (logica en `obj_controller`, no JSON puro).

#### F. Misiones temporales de faccion (rama `feat-imperial-missions`, 8 commits)

Ficheros nuevos: `scripts/scr_imperium_mission/` y `scripts/scr_sisters_mission/`.

- Flujo documentado en la cabecera del script: `scr_random_event` tira el evento ->
  `scr_inquisition_mission` busca planetas validos -> `mission_<nombre>` calcula el plazo y
  abre el popup -> `obj_popup.Step_0` gestiona aceptar o rechazar -> `scr_mission_functions`
  lo registra en el registro de misiones.
- Mecanica: busca una estrella con planeta que tenga `P_features.Ancient_Ruins` y que no
  este junto a la flota del jugador; calcula el plazo con `scr_mission_eta(x, y, 1)` y lo
  acota a 3..100 meses; el popup ofrece aceptar o rechazar.
- Al aceptar se registra como problema de planeta (`has_problem_planet_and_time(i, "recon", 0)`)
  y `scr_enemy_ai_d` avisa cuando caduca ("Imperium Mission Opportunity: Investigate
  registry, Expired.").
- Los dos eventos son de "buena suerte" y se descartan si la faccion no te conoce, si la
  disposicion es negativa o si estas en guerra.
- Estado: **unico**. Coste: medio-alto, pero es el unico sistema de misiones con plazo del
  fork y el marco es reutilizable para Inquisicion, Imperium, Hermanas y Mechanicus.
- Nota: la rama incluye ademas `scr_cheatcode.gml` con codigos de depuracion.

#### G. WAAAGH! como resurreccion escalable

`scripts/scr_ork_fleet_functions/scr_ork_fleet_functions.gml`, `init_ork_waagh`:

- Solo dispara con 5 estrellas orks o menos, y la probabilidad escala con la debilidad:
  `roll_dice(1, 5) <= numero de estrellas orks` (1 estrella -> 20%, 5 estrellas -> 100%).
- Ademas produce naves en todos los planetas orks (`ork_ship_production`) y elige el planeta
  del Warboss priorizando los que tienen `p_orks >= 2` y sin guarnicion.
- La base actual tiene la misma rama "los orks casi derrotados" pero con probabilidad fija
  de 1/3 (`scr_ork_fleet_functions.gml:170`).
- Estado: **unico** en la parte proporcional. Cambio de 3 lineas, riesgo bajo.
- Nota: la rama `sbm` del fork es la que ya trae este `irandom(300)` / `irandom(3)`; cmbeta
  lo simplifica a `roll_dice`.

#### H. El cult genestealer como contenido de la purga

`scripts/scr_purge_world/scr_purge_world.gml` en cmbeta:

- Purga por fuego: -15 de influencia tyranid si hay rastros de infeccion **sin** cult
  activo, con texto que avisa de que quedan supervivientes y habra que repetir o guarnicionar.
- Purga selectiva: -5 o -1 de influencia segun el nivel de influencia, con texto que
  recomienda una purga mas drastica o guarnicion permanente.
- La base ya tiene el equivalente estructurado en `PlayerPurge.calculate_influence_reduction`
  y un TODO que dice "hacerlo para todas las influences".
- Estado: **unico en contenido**, implementacion parcialmente obsoleta.
- Aviso: cmbeta cambia `aroll += 10` por `aroll -= 10` en "Ambushers" y `aroll += 5` por
  `aroll -= 5` en "Lightning Warriors". Es una inversion de signo, no un ajuste. **No
  portar ese cambio.**

#### I. Influencia tyranid tras bombardeo y borrado del cult

`scripts/scr_bomb_world/scr_bomb_world.gml` en cmbeta: tras el bombardeo,
`system.p_influence[planet][eFACTION.Tyranids] -= sci1` con clamp a 0, y borra la feature
`Gene_Stealer_Cult` del planeta.

- La base actual solo resta influencia TAU con clamp (`scr_bomb_world.gml:291-297`) y tiene
  el TODO de hacerlo para todas las facciones. cmbeta hace la parte de Tyranids y no la de
  Tau, asi que ambas implementaciones son complementarias, no la misma linea.
- Estado: **unico**. Coste: bajo. Mismo TODO que la base.

#### J. Suerte de los eventos aleatorios

`scripts/scr_random_event/scr_random_event.gml`: cmbeta pasa de 45/10/45
(bueno/neutro/malo) a 33/34/33, dejando el tramo neutro casi testimonial. La base mantiene
45/10/45 (`scr_random_event.gml:51-59`).

- Estado: **unico**. Cambio de 3 lineas.
- Decision de diseno: mas eventos extremos da mas variacion pero tambien mas ruido; el
  tramo neutro de 10 puntos es casi Tests de Robinson.

#### K. Economia: ingreso base plano y tributo por tipo de planeta

`scripts/scr_income/scr_income.gml` en cmbeta:

- `income_base` 32/40 -> 50/50, con lo que desaparece la penalizacion por no estar en el
  mundo natal; `income_home` 8 -> 10.
- Tributo: Death +1, Desert +2, Ice +2, Lava +1 ("alta actividad tectonica libera mas
  minerales"), y desaparecen Feudal, Forge y Hive.
- La base mantiene 32/40, home 8, y tributo Feudal +1, Desert/Temperate +2, Forge/Hive +3
  (`scr_income.gml:151-168`).
- Estado: **unico en la forma**, pero los numeros estan atados al reescalado de poblaciones
  de cmbeta (obsoleto). La parte portable es "ingreso base plano" y "el tributo depende del
  recurso del tipo de planeta".
- La base ya tiene el recurso por tipo de planeta (el tributo), asi que el margen real aqui
  es pequeno.

#### L. Penitorium que recupera equipo y gene-seed

Textos de `scripts/scr_ui_advisors/scr_ui_advisors.gml` y
`scripts/scr_apothecarium/scr_apothecarium.gml` en cmbeta: el Penitorium "puede retener
prisioneros" y "ejecutar a los hermanos caidos en gracia asegura que su equipo y su
gene-seed no se desperdicien"; el Apothecarium menciona extraer gene-seed de los caidos en
batalla si hay un apothecario presente, y el diezmo al Mechanicus cada 2 anos.

- Estado: **unico**, solo de texto, pero el texto **promete una mecanica que no existe** en
  la base. Antes de cambiarlo hay que verificar si la recuperacion de equipo y gene-seed al
  ejecutar herejes esta implementada. Si no, la mecanica es interesante y economica.

#### M. Recruit flavor y textos mas cortos

cmbeta reescribe en clave "informe corto" los textos del Librarium, Reclusiam y
Apothecarium, y reescribe los dialogos de faccion en una version mas breve. Tambien
reescribe el evento "War of Succession" para que termine en una oportunidad de instalar un
gobernador simpatizante.

- Estado: **unico**, solo estilo. Los dialogos de cmbeta ademas traen comillas tipograficas
  y erratas, y el resto del proyecto exige ASCII.

#### N. Reclutamiento y pesos de rasgos

cmbeta ajusta los pesos de `recruit_world_type` y `recruit_trial` (por ejemplo
`beast_slayer`: Death -10, Lava +1, y los trials `CHALLENGE` +1 y `BLOODDUEL` +2), y
sustituye el trial inicial `BLOODDUEL` por `CHALLENGE` en `scr_chapter_new.gml`.

- Estado: la estructura ya existe en la base; solo son **ajustes de balance** en el mismo
  sitio donde el usuario esta tocando el balance. La unica excepcion: el cambio de trial
  inicial es una decision de diseno, no un numero.

#### O. Lo que se descarta de forma explicita

- Todos los numeros de armas y armaduras de cmbeta (no portables, ver 11.1).
- La reescala de poblaciones de los planetas y todo lo que depende de ella.
- La inversion de signo del `aroll` en "Ambushers" y "Lightning Warriors".
- La semantica de "Suspicious" basada en `known = 0`, que solo funciona porque cmbeta
  desactiva las inspecciones de la Inquisicion.
- La desactivacion de inspecciones (`feat: disable inspections`, #44).
- La reescrita de los textos de dialogo (solo estilo, y con caracteres no ASCII).
- El sistema de `threat` como numero bruto para la Guardia Imperial.
- La rama `servitors` completa como base de merge.
- Los ficheros de notas (`notes/`), que en cmbeta son solo un log de conversion de
  GameMaker y no contienen diseno.

### 11.4 Estado real del proyecto: la backlog esta abierta

Medido sobre la API de GitHub de `Blogaugis/Space-Brigade-Master` (2026-11-27). Esto explica
la sensacion de "ideas sin llevar": **lo emocionante que se anuncia en Discord esta, en su
mayoria, en issues sin implementar**.

Repo: creado 2023-12-10, 0 stars, 0 forks, `default_branch = cmbeta`, ultimo push
2026-06-19. 45 issues y PRs en total, **8 sin cerrar**.

#### 11.4.1 Los 8 issues y PRs abiertos (ideas sin llevar)

| # | Titulo | Abierto | Que es |
|---|---|---|---|
| 45 | feat: adjust planet values for production | 2026-06-13 | Los planeta ya se agrupan en harsh / earth-likes / ecumenopolises, pero `scr_forge_world_functions.gml` no tiene esos valores ajustados. Es el ultimo trabajo suyo |
| 39 | feat: scr_weapon.gml todos | 2026-01-16 | Reconoce que `scr_weapon.gml` es incoherente, que las armas 30k necesitan etiquetas coherentes y que habria que revisar sus stats. El propio autor lo marca como "low priority" |
| 36 | feat: imperial missions | 2025-12-24 | PR de las misiones imperiales y de las Hermanas. **Su checklist de testeo esta vacio**: sin compilar, sin meter en el juego, sin probar la mision |
| 33 | feat: transform missions as opportunities | 2025-12-21 | La idea mas ambiciosa del repo (ver abajo) |
| 30 | feat: revert artifacts | 2025-12-07 | Volver a mostrar al jugador las peculiaridades demonicas y caoticas de los artefactos, que se perdieron cuando el sabor se hizo vago |
| 27 | feat: create a (placeholder) sororitas mission | 2025-12-04 | Hoy solo hay misiones de 2 de las 4 facciones imperiales (Inquisicion y Mechanicus). Sin misiones del Governor y de las Hermanas, la unica via de subir disposicion son artefactos, liberar planetas y comandos de consola |
| 13 | Change naming of Gene-seed | 2024-09-22 | Cambiar "Gene-seed" por algo generico (DNA samples, Space Marine Organs, Biolics) para el flavour "Space Brigade" |
| 12 | General TODO | 2024-09-22 | El proyecto entero: sustituir textos, codigos, imagenes y musica de 40k por versiones "Space Marine Brigade" |

El issue **#33** es el que mejor explica la expectativa. Texto del autor: las misiones, en
`main` y en la version original de Duke, se tratan como *eventos buenos*; el quiere que sean
**neutrales**, porque pueden dar disposicion y beneficios, pero que fallar duela mas. Pide
que "las misiones de otras facciones se conviertan en oportunidades para el jugador, y no en
algo obligatorio que le dana la disposicion al fallar", que el jugador pueda elegir entre
"orderkind" y "chaoskind", y que "se muestre el matiz". Anade que el jugador deberia poder
completar misiones para facciones caoticas, asumiendo que eso atrae la ira de otros
imperiales si se enteran. Y que los rasgos deberian fijar mas el camino del capitulo, pero
que el jugador pudiera transformar el capitulo cuando las perdidas son graves. **Sin una sola
respuesta humana desde 2025-12-21.**

#### 11.4.2 Sus 26 PRs contra el upstream oficial

| Resultado | PRs |
|---|---|
| Fusionados | 40k-ification of SRs/TLs (#588), fix de descripciones (#953), fix del combat log (#952), webber en el armamentarium (#944), servo-arms para capitulos "Sieged" (#893), cap de capellanes en Small Reclusiam (#892) |
| Cerrados sin fusionar | **Tech Tree Expansion (#1003)**, Strength Rating Changes Lite (#948), Crusade rename (#719), Trait Removal (#543), "Lost Fleet" disadvantage (#536), Depleted Armamentarium Stocks (#535), WAAAAGH flavor text (#1063), Bolter Burden values (#1012) |
| Sin cerrar | ship-stats (#516) |

El patron: **se le fusionan los arreglos y las mejoras de sabor, y no los sistemas grandes**.

#### 11.4.3 El PR #1003, que es el nucleo de todo

"feat: Tech Tree Expansion" (2025-09-05, 17 commits) es el PR que lleva al upstream todo lo
que cmbeta tiene en local: los 11 campos de produccion nuevos (animal, metallurgy,
mechanisms, chemistry, combustion, plastics, mechnchem, chain, power_fields, las), las tres
desventajas de regresion tecnologica, 100+ entradas de tienda, 30+ armas nuevas y 40+ de
equipo. En su descripcion: "un intento rudimentario de imitar jugar a un juego de mesa 40k,
con equipo anadido de el".

- El propio autor lo pidio explicitamente a los maintainers: *"@Frost-bit-jpg, @KRdaMystic,
  @OH296 y @EttyKitty si podeis, necesito vuestra opinion sobre esto. Deberia la categoria
  psi ser investigacion de Librarian? Asi los bibliotecarios tendrian su propio arbol"*.
- **Lo cerro el mismo Blogaugis el 2025-11-27 y borro la rama.**
- La causa estructural es visible en el CHANGELOG de upstream: la version `[0.9000]` incluye
  *"refactored weapons and equipment, started migrating weapons and gear to json"*. Un PR que
  anade 100+ armas en `scr_weapon.gml` queda obsoleto por diseno en cuanto upstream migra a
  JSON. El trabajo no se perdio (vive en cmbeta), pero **la ventana para integrarlo se
  cerro**.
- La propia rama del PR lleva un TODO del autor: *"Anadir la funcionalidad adecuada a los
  objetos de equipo (y armadura), tambien anadir la opcion de investigacion que falta para
  los objetos psicos"*.

#### 11.4.4 El proyecto se detuvo

| Dato | Valor |
|---|---|
| Ultimo commit en `cmbeta` (rama jugable) | 2026-01-30, "feat: disable inspections (#44)" |
| Ultimo push a cualquier rama | 2026-06-19 (`feat-mk2-sprites`) |
| Ultimo release publicado | 2026-01-30 (CMB v0.11.05.08) |
| Issues sin responder | #33 (11 meses), #45 (5 meses), #45 sin comentario, #30 y #27 sin implementacion |
| Rama `servitors` | termina en el commit "2663 changed files, for some reason" |

O sea: el trabajo de 2026 (misiones imperiales y de las Hermanas, sprites Mark II) se quedo
en ramas **sin fusionar a `cmbeta` y sin publicar como ejecutable**. El PR #36 deja el
checklist de testeo completamente vacio, lo que significa que **nunca se compilo ni se
jugo**. El issue #42 ("Enemy: Imperium") se cerro con su propia lista de decisiones de
diseno sin resolver (si Chaos debe existir en el mapa al inicio, que pasa con sus fuerzas
de tierra en estado Antagonism, etc.).

Conclusion: el patron de Blogaugis es **mucha idea escrita, poca integracion mantenida**.
Sus mejores ideas no son codigo roto: son documentos. Las ideas que suenan emocionantes en
Discord son, casi con certeza, las de los issues abiertos mas las ramas sin fusionar. La
ventaja para el usuario es que hoy existe el JSON que el autor no tenia, asi que rehacer
esas ideas en el schema actual es mas barato que lo que era para el.

### 11.5 Resumen de recomendaciones para cmbeta

| # | Concepto | Estado | Coste | Prioridad | Donde tocar |
|---|---|---|---|---|---|
| A | Servidores (dos perfiles + rasgos excluyentes) | Unico | Bajo | Alta | `unit_stats.json`, `traits.json` |
| D | Desventajas de regresion tecnologica | Unico | Bajo | Alta | `chapter_disadvantages.json` |
| G | WAAAGH! con probabilidad proporcional | Unico | Bajo | Media | `scr_ork_fleet_functions.gml` |
| J | Suerte de eventos 33/34/33 | Unico | Bajo | Media (decision) | `scr_random_event.gml` |
| I | Influencia tyranid tras bombardeo + borrar cult | Unico | Bajo | Media | `scr_bomb_world.gml` |
| E | Arranque en guerra (desventaja de renegado) | Unico, colision de nombres | Medio | Media | `obj_controller/Create_0.gml` + JSON |
| F | Misiones temporales de faccion | Unico | Medio-alto | Media | Scripts nuevos + `scr_enemy_ai_d` |
| L | Penitorium: recuperar equipo y gene-seed | Unico (texto), Mecanica por verificar | Bajo | Media | `scr_ui_advisors`, `scr_apothecarium` |
| H | Purga contra el cult con texto que empuje a guarnicionar | Unico en contenido | Medio | Baja | `scr_purge_world` / `PlayerPurge` |
| B | Armas tribales y variantes rituales | Unico, colgado de tecnologias | Alto | Depende de Codex | `weapons.json` + tecnologias |
| C | Arbol tecnologico por ejes y Mark I..VIII | Unico | Muy alto | No ahora | `technologies.json` (Codex) |
| N | Pesos de rasgos y trial inicial | Ajustes | Bajo | Dentro del balance | `scr_unit_traits` |

Prioridad de ejecucion sugerida: **A, D, G, I** (todo JSON o cambios de pocas lineas y sin
rozar con Codex), luego **J** y **L** como decisiones de diseno, despues **E** y **F** como
trabajo de codigo, y **B/C** solo si Codex decide abrir el arbol tecnologico por ejes.

---

## 12. Nota sobre Grid Combat de Indomitus

Existe un motor de combate tactico en rejilla propio
(`scripts/scr_grid_combat/scr_grid_combat.gml`, 5.063 lineas, mas `objects/obj_grid_combat`),
activado **por defecto** (`global.grid_combat_enabled = true`), cableado en
`obj_ncombat/Step_0.gml:14` y `scr_drop_select_function.gml:666` (ancho del frente de region
y terreno), con cheat para volver a la version vanilla.

Es la parte mas ambiciosa del fork y tambien la mas conflictiva con el combate refactorizado
de upstream (#1684, #1688). No esta en el plan de fases. Si el usuario la quiere, es un
proyecto aparte.

---

## 13. OH296 (Nelsonh): el mantenedor de upstream, no un fork de terceros

Medido sobre la API de GitHub de `OH296` (2026-11-27). A diferencia de Indomitus y de
Space-Brigade-Master, **este no es un fork de un tercero**: OH296 es uno de los maintainers
del upstream `Adeptus-Dominus/ChapterMaster`. Su trabajo es el que gobierna el juego
oficial, y su fork es la "*branch de trabajo*" donde prepara ese trabajo.

## 13.1 El peso real

| Dato | Valor |
|---|---|
| PRs contra el upstream | **533** |
| Actividad | PR #1741 abierto el 2026-11-25; push a su fork el 2026-11-26 |
| Ramas en su fork | 200+ (`OH296/ChapterMaster`), de trabajo y de fix |
| Repos | 11, de los cuales 2 son de ChapterMaster y el resto forks de herramientas (Gobo, discourse, docuseal...) |
| Issues abiertos suyos en upstream | 0 (solo 3 cerrados) |

De los PRs inspeccionados, los que se fusionaron son los **refactors grandes**: #1737
(`PlayerBase`), #1735 (enumrefs), #1734 (organizacion de scripts), #1688 (cola de batalla y
objeto Battle), #1684 (destruccion y manejo de errores del entorno de combate), #1658
(equipo por etiquetas), #1562 (misiones como objetos OOP). Son exactamente los cambios que
chocan con un port de Indomitus, y estan documentados en la seccion 1.

## 13.2 Los 15 PRs abiertos: lo suyo que no ha entrado

A diferencia de Blogaugis (que cerraba sus PR grandes y no sacaba nada), OH296 **deja
abiertos los PRs grandes y extrae de ellos PRs pequenos que si se fusionan**. El #1082, por
ejemplo, ya ha dado lugar al #1696 (mision del trofeo) y a los cambios de crecimiento ork.

| # | Titulo | Abierto | Tamano | Que aporta |
|---|---|---|---|---|
| 1525 | feat: Sector areas/clusters | 2026-09-07 | 3 commits, +353/-0, 2 ficheros | Agrupa estrellas vecinas conectadas por warp en 5-8 clusters y las dibuja como regiones sombreadas en el mapa. Constructores `SectorCluster` y `SectorClusterBuilder` |
| 1082 | feat: Multi-part missions and governor profiles | 2025-12-27 | 106 commits, +6.705/-5.054, 61 ficheros | La bolsa de ideas mas grande (ver abajo) |
| 496 | feat: Rework The Loyalty System | 2025-02-19 | 4 commits, +237/-91 | Que el jugador pueda recuperar lealtad con el tiempo, y que el paradigma de lealtad pueda cambiar a otra faccion, hasta un dios del Caos |
| 387 | feat: Gene seed overhaul | 2025-01-05 | 5 commits, +536/-216, 35 ficheros | El gene-seed como objetos, con mutaciones visibles antes de implantar, defectos heredables a los incubadores de esclavos y harvested gene-seed que conserva las mutaciones del marine padre |
| 312 | feat: Ship Structs and Tyranid hive fleets | 2024-06-02 | 190 commits, +8.508/-8.885, 246 ficheros | Hive fleets que llegan de fuera del sector a los cultos que han tomado el planeta y que atacan primero los sistemas "bio rich"; rework del combate espacial con arcos de fuego visibles, lineas de disparo, frenado inteligente, flanqueo y abordaje |
| 890 | feat: New loot table concept | 2025-06-23 | 2 commits, +341/-65 | Tablas de botin nuevas |
| 862 | feat: New Opening Game text with servo skull | 2025-06-05 | - | Texto de apertura |
| 655 | chore: Coords obj implementation | 2025-04-01 | - | Objeto de coordenadas |
| 306 | Dungeon crawler mk2 | 2024-05-25 | - | Mazos |
| 199 | testing script and object | 2023-11-04 | - | Utilidades de testeo |
| 1741 | fix: Standardised how fortress monastaries are referenced | 2026-11-25 | - | Fix |
| 1725 | refactor: Simplify setting up fleet battles | 2026-11-20 | - | Refactor |
| 1651 | refactor: Rationalise diplomacy and diplomacy variables into a helper | 2026-10-27 | - | Refactor |
| 1646 | feat: Mechanical Cult cultural names | 2026-10-21 | - | Nombres culturales |
| 1639 | fix: Sororitas armour crash | 2026-10-14 | - | Fix |

El checklist de testeo de varios de ellos sigue **sin marcar**, y el #1082 dice literalmente
"Testing done: None, and I understand the risks".

## 13.3 El contenido del PR #1082, que es la mayor bolsa de ideas sueltas

Ademas de lo ya descrito, la lista de features del PR incluye:

- "governors have personalities".
- La purga reduce automaticamente **el mayor entre corrupcion, influencia Tau y influencia
  de cult**.
- Se re-habilita el evento de invasion del Caos, pero **que no salte solo en el sistema natal**
  del jugador, y con flotas mas variables y mas manejables.
- Los capitulos mas pequenos reciben eventos algo mejores y los mas grandes algo peores.
- Nueva planet feature "old battle grounds": se explora con una posibilidad de encontrar
  botin, pero una vez descubierta hay que **batir a las flotas del Mechanicus** o ellos se lo
  llevan. Es una carrera contra el reloj por el botin.
- "Create marine Epitaphs": apodos que un marine puede("./") y guardar.
- Crecimiento ork del 15% al 13%, Warboss al 26%, y los Ork Strongholds reducing el tamanho
  del dado de crecimiento (mas crecimiento).
- `add_trait` devuelve descripcion y diferencia de stats para las pantallas de mision.
- El plan de purifier reescrito: la purga ahora reduce la mayor de las tres presiones.

## 13.4 Que hay ya en la base y que no

| Idea de OH296 | Estado en la base actual |
|---|---|
| Sectores / clusters en el mapa | **No existe.** Solo `obj_ini.sector_name`, que es un texto. Es el mismo concepto que Regions de Indomitus, pero aqui con el maintainer del upstream y en 353 lineas |
| Loyalty system | **Existe** (`scr_loyalty.gml`, `obj_controller.loyalty` / `loyalty_hidden`, `loyal_num[]` / `loyal_time[]` por crimen). **Falta** la regeneracion temporal y el cambio de paradigma a otra faccion o a un dios del Caos |
| Gene-seed como objetos con mutaciones | **Parcial.** Hay `mutation` y el gene-seed como contador, pero no objetos, ni mutaciones visibles antes de implantar, ni herencia de defectos entre incubadores |
| Governor con personalidad | **No.** Hay `faction_leader` con nombre y genero, pero no hay perfil de personalidad |
| Purga que reduce la mayor de las tres presiones | **No.** La base tiene `PlayerPurge` con `calculate_influence_reduction` calculada por tipo de purga, no por "el mayor entre" |
| Invasion del Caos fuera del sistema natal | **No verificado en detalle**, pero el PR dice que estaba desactivada y el la reactiva |
| "Old battle grounds" con carrera contra el Mechanicus | **No, y ademas hay codigo muerto.** La funcion `init_newly_revealed_battle_ground` esta comentada en `scripts/AiFleetProblem/AiFleetProblem.gml:221-238` y usa `P_features.OLDBATTLEGROUND`, que no existe en tu base. Ver seccion 14.5 |
| Combate espacial con arcos de fuego y flanqueo | La base tiene combate espacial propio; el PR #312 es de 2024 y muy anterior a los refactors de #1684/#1688 |

## 13.5 Lectura strategica

A diferencia de los otros dos forks, aqui el trabajo **esta vivo y es el que gobierna el
juego oficial**: OH296 fused PR ayer y el #1741 esta abierto de hace dos dias. Eso cambia la
prioridad de todo lo demas:

1. Sus 533 PRs son el mapa de lo que **ya** esta en el upstream, y por tanto de lo que tu
   base deberia rebasear. Es la lista de conflictos reales para cualquier port.
2. Sus 15 PRs abiertos son lo que **aun no** esta, y por tanto lo unico que hay que decidir
   si adoptar. Son ideas del mantenedor, con legitimidad para entrar en el juego oficial.
3. El #1525 (sectores) es el que **conecta** con Indomitus: es el mismo problema de fondo
   (dividir el sector en regiones con identidad) resuelto por el mantenedor con 353 lineas
   en vez de por un tercero con una reescritura de poblaciones.
4. El #1082 y el #387 son los de mayor valor de diseno por unidad de effort: docenas de
   features pequenas y afiladas en un PR que ya ha staindo 11 meses y que nadie ha vuelto a
   tocar.

La ventaja practica: a diferencia de Blogaugis, aqui las ideas estan **escritas en el
lenguaje del juego actual** (JSON, constructores, `PlanetData` estatico), asi que adoption
y no traduccion.

---

## 14. Tiranidos y "Random Marine": lo que hay, lo que falta, y un bug real

Medido el 2026-11-27 sobre las ramas `OH296/ChapterMaster:Tyranid_hive_fleet` (PR #312),
`OH296/ChapterMaster:random_marine_components` (PR #1082) y
`OH296/ChapterMaster:marine_profiles`, contrastadas con la base actual.

## 14.1 Tiranidos: el estado real de tu base

 Contrary a lo que parece, el tiranido **ya esta muy avanzado** en tu base. El upstream
llego a fusionar casi todo el trabajo de OH296 sobre hive fleets. Lo que hay:

- **Modelo de datos completo** (`scripts/scr_planetary_feature/scr_planetary_feature.gml:1-30`):
  `eP_FEATURES.GENE_STEALER_CULT` (con `PDF_control`, `sealed`, `player_hidden`,
  `cult_age`, `hiding` y nombre generado desde `datafiles/main/names/genestealercult.json`),
  `eP_FEATURES.RECLAMATION_POOLS` y `eP_FEATURES.CAPILLARY_TOWERS`.
- **Extraccion de biomasa ya implementada** (`scripts/scr_enemy_ai_c.gml:422-467`): un planeta
  con 5+ tiranidos y sin otras fuerzas pasa por tres fases: sin features ->
  se le anaden Capillary Towers; con Capillary Towers -> la poblacion cae al 30% y las torres
  se cambian por Reclamation Pools con poblacion 0; con Reclamation Pools -> el planeta pasa
  a "Dead" y la capital tiranida **crece** (+1, o +2 en Death/Hive) con +3 escoltas.
- **Culti genestealer completo**: se crea en `objects/obj_star/Alarm_1.gml:325` y se maneja en
  `PlanetProblem.gml:495` y `:1261`, `scr_enemy_ai_a.gml:457`, `:1148` y `:1184`,
  `scr_bomb_world.gml:327`, `scr_purge_world.gml:251`, `scr_PlanetData.gml:1029` a `:1873`,
  `obj_ncombat/Alarm_5.gml:427` y `scr_imperial_navy_functions.gml:267`.
- **Hive fleet que llega de fuera del sector** (`scripts/PlanetProblem/PlanetProblem.gml:1815-1859`):
  el problema `hive_fleet_to_cult` se dispara desde `scripts/scr_enemy_ai_d/scr_enemy_ai_d.gml:80-96`
  cuando un planeta tiene 3 o 4 tiranidos, con 7-9 capitales, 6-12 fragatas y 12-27 escoltas,
  y el evento **"Shadow in the Warp"** (el Chief Librarian lo detecta; si no hay Librarian pero
  el Chapter Master tiene poder psicico, lo senses tu).
- **Naves tiranidas**: `objects/obj_al_ship/Alarm_0.gml:722` en adelante (Leviathan, Razorfiend,
  Stalker, Prowler), con generacion en `obj_fleet_spawner/Alarm_0.gml:142` y `Alarm_1.gml:139`.
- **Combate terrestre tiranido**: `obj_ncombat/Alarm_5.gml:378` usa `p_tyranids[battle_id]`.

## 14.2 Lo que el PR #312 anade ENCIMA de eso (y tu base no tiene)

La rama `Tyranid_hive_fleet` anade **cinco cosas** que son la parte nueva de verdad. Ninguna
existe en tu base:

1. **Un pool de biomasa por flota tiranida.** `new_tyranid_fleet` crea la flota con
   `biomass = 1000` y `warp_able = false` (las flotas tiranidas no usan el warp). La funcion
   `organise_tyranid_fleet_bio` gasta esa biomasa:
   - +1 capital por 100 de biomasa (hasta 5 capitales),
   - 1 capital -> 2 fragatas,
   - +1 escolta con 1-en-4 (solo si capitales*4 > escoltas),
   - **desembarco de tropas**: hasta 6 tiranidos por planeta a 10 de biomasa cada uno, y solo en
     planetas que tengan PDF, Guardsmen u otras fuerzas.
2. **Objetivo "sistemas ricos en biomasa".** `star_biomass_value` puntua cada estrella:
   `(poblacion de los planetas grandes + 1 por cada Death/Agri pequeno + 1 + influencia/20 por
   cada planeta con culti) x 20`, menos el tiempo de viaje. `sort_planets_by_biomass_potential`
   ordena todo el sector y la hive fleet va a por los mas ricos. Es la diferencia entre "los
   tiranidos aparecen donde sale" y "los tiranidos migran hacia la biomasa".
3. **Flotas esquirlas.** `split_off_new_nid_splinter`: cuando la flota ha vaciado un sistema
   muerto y tiene mas de 1000 de biomasa, se separa una flota nueva de 4 capitales con 100 de
   biomasa hacia una de las tres estrellas mas ricas.
4. **Entrada por el borde del mapa.** `find_nearest_edge_coords` + `summon_new_hive_fleet`
   hacen que la hive fleet aparezca en el borde mas cercano en vez de fuera de pantalla al
  rededor del sistema objetivo.
5. **El culti despoja el planeta** (`tyranid_fleet_planet_action`): al actuar sobre una estrella
   con culti, el PDF se multiplica por `influencia/100`; por encima de 50 de influencia el PDF
   cae a 0 y el culti desaparece del planeta.

**Aviso importante**: el codigo de la rama es de 2024 y esta escrito contra la API vieja
(`P_features` en vez de `eP_FEATURES`, `new PlanetFeature` en vez de `new NewPlanetFeature`,
`p_influence[planeta][faccion]` en vez de `PlanetData.population_influences`,
`obj_controller.role[100]` en vez de `obj_ini.player_role_data`). Ademas tiene bugs propios:
`star_biomass_value` usa `bio_val -= _travel_timel` (variable inexistente y nombre distinto al
declarado), `split_off_new_nid_splinter` hace `biomass -= 500` fuera del `with`,
`organise_tyranid_fleet_bio` compara `bio_mass > 1000` contra `biomass` y luego mira
`split_fleet` sin el prefijo `_`, y `deploy_reclamation_pools` tiene un error de sintaxis
(`array_push(p_feature[planet], )`). **Es una reescritura, no un port.**

## 14.3 "Random Marine": que es realmente

El nombre de la rama `random_marine_components` engana: **`scr_random_marine` ya existe en
upstream con la misma firma y una version mas nueva** (la de upstream usa `fetch_unit([company,
indice])` en vez de leer `obj_ini.TTRPG` en crudo, y devuelve un array `[company, indice]`).
La rama del PR #1082 tiene la version **vieja** de esa funcion. Lo que la rama anade es otra
cosa, y el PR esta **106 commits adelante y 774 atras** de `main`.

Lo que si aporta el PR #1082, medido por commit:

| Contenido | Commit | Estado en tu base |
|---|---|---|
| Perfiles de gobernador | `5f1c21b57` | **No existe** |
| Constructor `FleetEvent` (misiones multi-parte) | `f16c6867d` | **No existe** |
| "Old battle grounds" + carrera contra el Mechanicus | `ef1ecbbd6`, `9f0747c17` | **Comentado y roto** (ver 14.5) |
| Traits del capitulo | `411efa48c` | Ya esta (`scr_ChapterTraits`) |
| Panel de perfil de marine (tecla P) | `49d3d02ec` | Ya esta (`obj_controller.unit_profile`) |
| Busqueda de especialistas | `03b9e6e93` | Ya esta (`is_specialist`) |
| Caza de bestias + entrega del trofeo | `9f0747c17` | Ya esta (`PlanetProblem.__hunt_beast_*`) |
| Purga que reduce la mayor de tres presiones | `825a5bda` | **No existe** (la base reduce un objetivo) |

## 14.4 La lista real: lo que el PR #1082 anade y tu base NO tiene

Solo cinco ficheros del PR son **verdaderamente nuevos** frente a `upstream/main`:

1. **`scripts/scr_governors/scr_governors.gml`** (52 lineas, nuevo). El constructor
   `GovernorProfile` genera un perfil completo para cada gobernador planetario:
   `born` (turno actual menos 240 a 4800, de ahi la edad), `uid`, genero, nombre del set
   `imperial_{male|female}`, y tres ejes de disposicion:
   - `astartes_view` = `irandom(4)`: de 0 (odia a los astartes) a 4 (le encantan),
   - `sector_commander_view` = `irandom(4)`,
   - `personal_security` = `irandom(4)`: de 0 (sin seguridad) a 4 (seguridad alta),
   mas `known_to_cm`, `known_to_chapter` y un bloque de stats completo (constitution 10,
   strength 10, luck 10, dexterity 10, wisdom 20-50, piety 20-60, charisma 20-60,
   technology 10-40, intelligence 20-50, weapon_skill 5, ballistic_skill 5).
   Se engancha con `p_governor[planeta] = new GovernorProfile()` en `scr_PlanetData.gml`.
   Es el "governors have personalities" del PR, y es **datos puros, sin dependencias**.
2. **`scripts/scr_fleet_events/scr_fleet_events.gml`** (60 lineas, nuevo). Constructor
   `FleetEvent` con `timer`, `state`, y callbacks con nombre (`turn_end`, `timer_end`,
   `destroy`) resueltos contra una tabla `fleet_event_functions`. Mas
   `add_event_to_fleet(event, fleet)` y `fleet.events[]`. Es el armazon que hace posible una
   mision repartida en varios pasos con su propio reloj.
3. **`scripts/scr_mechanicus_fleet_functions/scr_mechanicus_fleet_functions.gml`** (nuevo, 55
   lineas). `spawn_mechanicus_explore_fleet` crea una flota del Mechanicus (2 capitales,
   5 fragatas, 20 escoltas) en un mundo forja; `mech_fleet_explore_battle_grounds` la lleva
   al campo de batalla y, al llegar, **te bloquea el sitio**. Junto con
   `search_old_battle_grounds` (en `scr_PlanetData.gml` de la rama): al desembarcar, si la
   fuerza tiene Techmarines **y** Techpriests leales al Mechanicus, los Techpriests se
   apropian del botin para el Omnissiah ("Mars Control") y tu fuerza se queda con las manos
   vacias. Es un conflicto de interests **dentro de tu propio capitulo**.
4. **`scripts/scr_save_controller/scr_save_controller.gml`** (nuevo, 275 lineas). Tu base tiene
   `scr_load_controller` pero **no** tiene controlador de guardado.
5. **`scripts/scr_lines/scr_lines.gml`** (nuevo). Maquetador de texto: inserta marcadores "@"
   de salto de linea en los limites de palabra, que es el formato que usan los popups del
   juego. Util, pero trivial.

Ademas, `scripts/scr_tau_fleet_functions/scr_tau_fleet_functions.gml` (nuevo) con
`tau_broadcast_propaganda_to_planet` (mensajes subversivos: +10 de influencia Tau al 70%, +30 al
3%, con penalizacion en mundos forja) y `scripts/ds_map_helpers/ds_map_helpers.gml`.

## 14.5 Bug real encontrado en tu base: la feature "old battle ground" esta muerta

`scripts/AiFleetProblem/AiFleetProblem.gml:221-238` contiene la funcion
`init_newly_revealed_battle_ground` **completamente comentada**, y ademas **rota**:

- llama a `new NewPlanetFeature(P_features.OLDBATTLEGROUND)`, pero en tu base el enum se llama
  `eP_FEATURES` y **no tiene ningun valor `OLDBATTLEGROUND`** (la rama del PR #1082 si lo
  tiene, como ultima entrada del enum),
- usa `scr_get_planet_with_type(...)` y `_star.add_feature(...)`, APIs que no existen ya en la
  base.

Es codigo muerto de un merge incompleto. La feature "campo de batalla viejo" (un campo de
batalla astartes abandonado, con botin, donde el Mechanicus va por lo mismo y llega antes que
tu) **no esta implementada en tu base**, pese a que el PR #1082 la tiene y a que la base
arrastro el trozo commented.

## 14.6 Lo que ya esta en tu base y no hay que re-portar (tiranidos y random marine)

- `scr_random_marine` con `search_params` (trait, stat, role_tag, job).
- El panel de perfil de marine: `obj_controller.unit_profile`, boton "Show Profile" / "Hide
  Profile", tecla **P**, `scr_draw_unit_stat_data.gml`, `unit_profile_text`.
- La caza de bestias y la entrega del trofeo a la flota de la Marina Imperial:
  `PlanetProblem.__hunt_beast_beast_name` (nombres por tipo de planeta: Thorn-King, Frostwyrm,
  Charnel Leviathan...), `__hunt_beast_rumor`, `__hunt_beast_init`, `__hunt_beast_resolve`, y
  `AiFleetProblem.__deliver_hunt_trophy_on_destruction`.
- `scr_ChapterTraits`, `is_specialist`, `scr_UnitGroup`, `scr_player_combat_weapon_stacks`,
  `scr_event_newlines`, `scr_roman_numerals`.
- El modelo de datos de culti genestealer, Capillary Towers y Reclamation Pools, y toda la
  extraccion de biomasa de `scr_enemy_ai_c.gml`.
- El problema `hive_fleet_to_cult` con su evento "Shadow in the Warp".

## 14.7 Prioridad dentro de este bloque

1. **`GovernorProfile`**: 52 lineas, datos puros, cero dependencias, y convierte a los
   gobiernos planetarios en personajes de verdad (te dislikes astartes, te dislikes el
   comandante, tienes mucha seguridad). Es la mejor relacion valor/esfuerzo de todo el PR.
2. **El framework `FleetEvent`**: sin el, las misiones multi-parte siguen siendo codigo
   pegado. Con el, el trofeo, la exploracion del Mechanicus y el propio combate espacial se
   pueden modelar como eventos de flota con reloj propio.
3. **"Old battle ground" + carrera contra el Mechanicus**: cierra ademas el bug de codigo
   muerto de tu base, y es la feature con mas sabor de las que faltan.
4. **Purga que reduce la mayor de las tres presiones** (corrupcion, influencia Tau, influencia
   de culti): cambio pequeno de codigo con efecto tactico real, porque hoy la purga puede
   gastar el efecto en la presion que menos te duele.
5. **Pool de biomasa tiranida + objetivo por riqueza en biomasa**: el mayor cambio de juego
   para los tiranidos, pero exige reescribirlo entero contra la API actual. Es un proyecto en
   si mismo, no un port.
6. **`scr_save_controller`**: util, pero ortogonal a lo que te interesa.

---

## 15. Barrido general del resto de forks y de sus ramas

Esta seccion cubre el encargo "mira en los demas forks si existen mas ideas interesantes (y
ojala algo de codigo) flotando por ahi", sin revisar a fondo cada fork uno por uno.

### 15.0 Metodo y advertencia sobre como medir

- Se enumeraron **los 56 forks** del upstream con la API de GitHub y **todas sus ramas** con
  `git ls-remote` (que no consume rate limit). Los forks con mas de una rama o con actividad
  reciente se trajeron como refs de solo lectura dentro del repo (`refs/remotes/fk/*`,
  `refs/remotes/fk2/*`, `refs/remotes/fk3/*`, con `--filter=blob:none`). Ningun fork se toco,
  ninguno se clono.
- **Censo final: los 56 forks del upstream medidos**, con **1111 ramas** en total (55 forks
  trayendo sus refs, mas las 603 ramas de OH296 y las 11 de Space-Brigade-Master, que ya
  estaban medidas de antes). El unico fork sin ramas accesibles es `death0frost/newd`, que esta
  effectively vacio. Aparte de esos 56 estan los dos repos que ya se habian analizado antes:
  Indomitus y el propio fork EttyKitty.
- Filtro de trabajo: `git log --cherry-pick --right-only upstream/main...<rama>`, que compara
  por **patch-id** y no por SHA.
- **Aviso importante**: medir solo por SHA sobrecuenta mucho. Por ejemplo, los PRs upstream
  #352, #455, #457, #683, #685, #687 y #877 (todo el "combat-overhaul") **si** estan fusionados
  en upstream, pero con squash, asi que sus SHA no coinciden y un barrido ingenuo los daria
  como trabajo pendiente. Por eso varias ramas que "parecian" grandes (por ejemplo
  `eggbert/feat/combat-overhaul`, `rathowm/feat/combat-overhaul`, `krdamystic/wip/DurabilityTesting`)
  son en su mayoria rebases de trabajo ya fusionado.
- Durante el barrido, upstream avanzo: `upstream/main` paso de `c9bbb85` (2026-11-25) a
  `c42b7fbe4` (2026-11-28), que **fusiona el PR #1741 de OH296** ("Standardised how fortress
  monastaries are referenced"). Ese PR ya no es candidato.
- La historia del upstream estaba en profundidad 1. Se hizo `git fetch --deepen=1200` para
  poder comparar por patch-id.

### 15.1 El hallazgo grande: combate terrestre por slots (kamajuktus)

Fork `Kamajuktus/ChapterMaster-CombatEvolved`, rama `old_working_combat` (2026-06-12, 7 commits
propios) y rama `integrate-slot-combat` (2026-06-10, intento de portarlo a un arbol mas nuevo).

**No existe en upstream ni en tu base.** Es la unica reescritura completa del combate terrestre
de toda la red de forks.

Ficheros nuevos: `scripts/scr_battle_place/scr_battle_place.gml` (**2323 lineas**),
`scripts/scr_battle_resolve/`, `scripts/scr_battle_allies/`, `scripts/scr_battle_sort/`,
`objects/obj_battle_view/` (Create 300 lineas, Draw 486 lineas). Modifica ademas
`obj_ncombat`, `scr_PlanetData`, `scr_company_struct`, `scr_player_fleet_functions`,
`scr_squads` y `weapons.json`.

El modelo:

- Cada planeta-under-attack tiene un `BattleState` con hasta **3 "places"**; cada place tiene
  **10 slots de marines** (limite de despliegue del jugador) y un pool **sin tope** de escuadras
  enemigas. Un bando sin oponente en su propio place ataca al place adyacente.
- **Terreno por place**, generado una vez y persistido (`p_place_terrain[planeta]`): 8 tipos
  (Steppe, Desert, Hills, Plains, Wetland, Forest, Urban, Caves) con banda de distancia minima y
  maxima de combate. La distancia no es un dado: es un rango que depende del terreno.
- **3 roles de place**: `objective`, `reinforcement`, `base`. Exactamente uno de cada por
  planeta.
- **Control de objetivo**: un Captain Master o un portador de estandarte de compania que
  ocupe el place objective acumula turnos de control (acumulativos, no necesariamente
  seguidos); al llegar a **6 turnos** gana el planeta. El objetivo **se desplaza cada 2 turnos**.
- **Puntos de mando enemigos**: 5 CP por turno, gastados en mover o reinforces escuadras.
- **Stances**: `push` (+0.05), `hold` (-0.03), `fallback` (-0.12) sobre la reduccion de
  distancia neta del place.
- **Enum `eENEMY_TAG`** con 9 categorias (VEHICLE, INFANTRY, MONSTROUS, FLYER, ELITE, ARMOURED,
  COMMAND, CAVALRY, SNIPER) y **prioridades de disparo** derivadas de ellas: la infanteria
  busca marines de tropa, lo monstruoso busca los vehiculos del jugador, los voladores buscan al
  marine de mayor valor de disparo y los tiradores buscan al mando (capitanes, master,
  estandartes, especialistas).
- **Durabilidad enemiga**: multiplicador global 2.5 sobre la vida de cada escuadra enemiga, y
  2.0 adicional para las unidades con tag VEHICLE (absorben fuego concentrado y cubren a su
  infanteria).
- **Tags de arma usadas en combate** (el sistema de `tags` que tu base ya tiene en 144/144
  armas): **arma dual** +30% de dano, **arma de asta** +50% contra CABALRY y bypass de su
  reduccion de dano.
- **Interaccion con especialistas**: el apotecario cura 40 de vida por turno; el capellan o un
  marine estandar intenta un **salvamento** (porcentaje 0.01 de la vida maxima) con probabilidad
  d100 segun Piety, y el Techmarine hace lo mismo segun Technology.
- Los ficheros vienen con documentacion en la cabecera, tunables como `#macro` y constructores
  GML con metodos `static` (`EnemySquad`, `BattlePlace`, `BattleState`), incluido `serialize`
  para el guardado.

**Veredicto**: no es un port, es una reescritura. Toca la UI de combate (`obj_battle_view` es
un objeto nuevo con su propio Draw de 486 lineas), el formato de guardado
(`p_place_terrain`), `obj_ncombat`, y la logica de despliegue de flotas. El model
"poder de fuego por phase" (ranged/melee por place) tambien obliga a reequilibrar
`weapons.json`, que es justo donde Codex esta trabajando. **No tocar ahora.** Guardar la
referencia como proyecto propio para un futuro milestone.

### 15.2 Bugs reales de upstream (y de tu base) encontrados en los forks

Estos si son de los que se pueden portar tal cual, porque son cortas y el bug es demostrable.

#### (a) La probabilidad de exploracion de Space Hulk esta invertida y desconectada

Fork `klupien1378-droid/ChapterMaster`, rama `main` (2026-11-04).

`objects/obj_ncombat/Alarm_5.gml:313-332` (identico en upstream `c42b7fbe4` y en tu base):

```gml
part10 = "Space Hulk Exploration at ";
var ex = min(100, 100 - ((enemy_power - 1) * 20));   // lo que VE el jugador
part10 += string(ex) + "%";
...
if (dicey <= (enemy_power * 10)) {                    // lo que REALMENTE se tira
```

Con `enemy_power = 1` el jugador ve "100%" y el botin sale con un 10%. Con `enemy_power = 3`
ve "60%" y sale con un 30%. Con `enemy_power >= 6` ve "0%" o **negativo** y el botin sale con
un 60%. El numero mostrado y la tirada no tienen relacion ninguna: estan invertidos.

El fix de klupien1378-droid calcula una sola probabilidad, la clampea a 10..100, la muestra y
usa **esa misma** para la tirada, y ademas anade un mensaje de "no se ha recuperado nada" en el
caso fallo (antes no habia ninguno) y un `show_debug_message` con el desglose.

Fichero a tocar: `objects/obj_ncombat/Alarm_5.gml`, bloque `battle_special == "space_hulk"`.

#### (b) El historial de roles guarda el rol nuevo, no el viejo

Fork `Karlious/ChapterMaster`, rama `fix/role-history-old-role` (2026-08-03).

`scripts/scr_marine_struct/scr_marine_struct.gml:487` (identico en upstream y en tu base):

```gml
array_push(role_history, [role(), obj_controller.turn]);
```

Se llama **despues** de sobrescribir `role`, asi que el historial registra el rol que acaba de
asignarse en lugar del que el marine tenia antes del cambio. El fix captura el rol anterior en
una variable local antes del overwrite:

```gml
var _old_role = role();
array_push(role_history, [_old_role, obj_controller.turn]);
```

#### (c) La inspeccion de la Inquisicion cuenta una huida aunque vayas hacia el inquisitor

Fork `Werwolf-12/ChapterMaster-30k-weapons`, rama `InqInspecFleetFix` (2025-11-27).

En `scripts/scr_inquisition_fleet_functions/scr_inquisition_fleet_functions.gml`, tu base
(lineas 37-47) hace esto: si la flota del jugador tiene cualquier accion en curso (`target.action
!= ""`), fuerza `at_star = 555`, de modo que `at_star != target_at_star` **siempre** es cierto y
se cuenta un "!" (mas `scr_loyalty("Avoiding Inspections", "+")`) aunque la flota este
**hacia** el inquisitor. El fix comprueba si la flota viene realmente en camino
(`complex_route` no vacio, o la accion apunta a la estrella del inquisitor) y solo cuenta la
huida si **no** viene.

### 15.3 tyrrhene: tres correcciones y una idea de simulacion

Fork `Tyrrhene/ChapterMaster`, ramas `fix/inquisitor-missions-and-mission-log` (2026-11-17) y
`feat-population-simulation` (2025-12-27). Ninguna esta en upstream.

1. **Batch del registro de misiones** (`scripts/Problem/Problem.gml`). Patron de tres funciones
   globales: `mission_log_batch_begin()`, `mission_log_batch_end()` y
   `mission_log_update_request()`. Durante una secuencia de problema se marca el log como
   "dirty" y solo se refresca **una vez** al final, en vez de redibujar el visor de misiones en
   cada linea. Sin esto, una secuencia de 6 problemas redibuja el panel 6 veces.
2. **La caza del inquisitor solo elige estrellas alcanzables** (`scripts/SystemProblem/SystemProblem.gml`).
   Calcula `__player_reach_eta(_star)` con `get_viable_travel_time` sobre la flota del jugador
   mas su `action_eta` actual, y solo elige como destino una estrella con ETA <= 15 turnos. Si
   no hay ninguna, borra la mision en vez de generarla imposible. El buffer del inquisitor pasa
   a ser `__hunt_inquisitor_buffer = 20` turnos sobre el ETA real.
3. **La inspeccion solo cuenta si la flota viene** (mismo bug que (c) pero en la variante
   `inquisition_fleet_inspection_chase`; el fix de werwolf es la version complementaria).
4. **Simulacion de poblacion** (`feat-population-simulation`). Anade `p_target_pdf` por planeta
   en `obj_star/Create_0.gml`, y separa en `obj_star/Alarm_1.gml` la poblacion *real* de la
   *objetivo* (`p_max_population`), repartiendo el militar entre `p_guardsmen` y `p_pdf` segun
   el tipo de planeta (con umbrales de 100.000 / 5.000.000 / 10.000.000 habitantes y un factor
   `470`/`200`/`50` de militares por habitante). Ademas, el mundo Ice deja de ser exception en
   `scr_PlanetData.gml` con la condicion `planet_forces[eFACTION.Ork] >= 4 && pdf < 200000`.
   Es una idea de diseno buena (el mundo Ice deja de ser un caso especial hardcodeado) pero
   toca `scr_PlanetData` y `obj_star`, que son Nucleo, y entra en conflicto con Codex.

### 15.4 vanweapon: framework de tests automatizados de UI en AutoHotkey

Fork `VanWeapon/ChapterMaster`, rama `test-framework` (2025-04-20, 17 commits propios).
**No esta en upstream ni en tu base.** Es, con permiso, el hallazgo mas directamente
aprovechable sin riesgo de gameplay.

Contenido:

- `test_framework/CMTestingFramework.ahk`: el framework (AutoHotkey **v2**).
- `test_framework/RunAllTests.ahk`: corre como suite todos los ficheros `tests/Test*.ahk`.
- `test_framework/DiscoverUIElements.ahk` + `test_framework/ui_elements.txt`: una herramienta
  para **descubrir y registrar los elementos de UI** por coordenadas, de modo que los tests no
  dependan de pixels sueltos.
- `test_framework/tests/`: `Boilerplate.ahk` (plantilla), `StartGame.ahk`, `TestStartGame.ahk`,
  `TestObliteratedStart.ahk`, `TestReadSaveGame.ahk`.
- `test_framework/HowToUse.md`: documentacion completa.

Como funciona: el runner apunta a un `ChapterMaster.exe` compilado (se puede forzar con
`testing_options.ini` en `%LocalAppData%/ChapterMaster`), exige el juego en **ventana a
720p** para que los pixeles cuadren, y guarda resultados en `tests/results` y los errores (tanto
crashes del juego como fallos del propio test) en `tests/logs/error_log.txt`. La estructura de
un test es `framework.StartTest(...)`, `framework.LaunchApp()`, pasos, y guardado de resultado.

Utilidad para tu fork: te da un smoke test de arranque, de "Obliterated start" y de
cargar/guardar partida sin tocar el juego. Como el juego se compila para Windows, Mac y Linux,
en Windows se puede integrate en el workflow de `create_release.yml`.

### 15.5 krdamystic: Centurion Warsuit (datos puros)

Fork `KRdaMystic/ChapterMaster`, rama `feat/centurions_v2` (2026-07-12, 5 commits propios).

Entrada nueva en `datafiles/data/armour.json`:

| Campo | standard | master_crafted | artifact |
|---|---|---|---|
| `armour_value` | 30 | 35 | 40 |
| `ranged_mod` | 10 | 15 | 35 |
| `hp_mod` | 10 | 15 | 25 |
| `damage_resistance_mod` | 20 | 25 | 40 |
| `melee_mod` | 0 | 5 | 15 |

Mas: `abbreviation` "Cntrn", `melee_hands` 2, `ranged_hands` 2, `maintenance` 0.3, `value` 300,
`req_exp` 50, `renegade_buy` false, `tags` `["centurion"]`.

**Compatible con tu base sin tocar codigo**: tu `armour.json` ya acepta `tags`, `maintenance`,
`renegade_buy`, `req_exp`, `melee_hands` y `ranged_hands` (11 de tus 22 entradas ya usan
`maintenance`, 14 usan `tags`). Es una fila mas en el Excel, al lado de Contemptor y
Cataphractii, que ya tienes.

En la misma rama: `wip/DurabilityTesting` (2025-10, 43 commits) con "Enemy ARP and vehicle
toughness" y "Durability adj"; y `fix/weapon_ammo_adjustments` (2026-02) con ajustes de municion
de Terminator.

### 15.6 poligon: Lightning Warriors y Speed Force de Attack Bikes

Fork `CptMacTavish2224/CM-Poligon`, rama `LWB_1.1` (2026-07-04, 53 commits propios).

- **"Lightning Warriors Beta 1.0"** y reequilibrio de bikes, formacion de bikers, correcciones
  de encumbrance de bikes, recuento de escuadras Terminator, y soporte de **rol unico** en las
  comprobaciones de equipo.
- **Speed Force de Attack Bike pasa a ser a distancia** (commit `6680fc369`). Tu base ya tiene
  Speed Force (upstream lo tiene en `scr_flavor.gml`), pero la version de poligon saca el arma
  del arma de rango del sidecar en vez de del melee: `attack` x2, `range` 14, `ammo` 12, con el
  `spli` y el `arp` heredados del arma base, y un tag nuevo de movilidad `sf_ranged` para poder
  distinguirlo de la version melee. La llamada pasa a ser
  `unit.speed_force(mobi_item.has_tag("sf_ranged"))`.
- **Registro de combate scrollable** y refactor del "combat flavour log" (con soporte de color
  verde claro), mas la correccion de "librarian log spam".
- Refactors de apoyo: barra de formacion colapsada, mensaje de bienvenida y composicion del
  texto de apertura.

### 15.7 werwolf: contenido 30K / Horus Heresy y cultura visual

Fork `Werwolf-12/ChapterMaster-30k-weapons`, ramas `Volkite+boltPack`, `ContemptorImp`,
`30kFix`, `HHweaponsfix`, `e`, `SprieFix`.

- Armas de era HH: **Volkite** y **Bolt Pack** (`Volkite+boltPack`), con compra en la tienda y
  entrada en `scr_weapon.gml`.
- **Contemptor** (`Contemptor`, `ContemptorImp`) con su entrada en tienda, iconos y flujo de
  re-equipamiento.
- **Cataphractii** en las tablas de botin de ruinas y el trait "Ancient armoury" funcionando con
  las armas nuevas (`30kFix`, rama `main`).
- Arreglos de armas: pistola de plasma, plasma de Ryza, fixes varias de HH.
- **Cultura visual Indomitus** (`e`, `SprieFix`): rework de sombras y crestas romanas en
  `scr_culture_visuals.gml` y `scr_ComplexSet.gml`, con las luces de armadura Tartaros
  incluidas en el paquete de sombras y correccion de sombra de Indomitus.
- `WarbossTriggerRewrok`: rework del disparador del WAAAGH. **Ojo: esto ya esta en tu base y
  en upstream** (`scr_ork_fleet_functions.gml:160-171`, con `irandom(300)`, estrellas > 45 y la
  rama "orks nearly defeated"). No re-portar.

### 15.8 klupien1378-droid: Space Hulk, generacion de sector y rebalance de naves

Fork `klupien1378-droid/ChapterMaster`, rama `main` (43 commits propios, 2026-10-14 a 2026-11-04).

- El fix del Space Hulk descrito en 15.2(a).
- **"Sector Generation and Map Expansion"** (2026-11-04): anade 63 lineas a `rooms/rm_game.yy`.
- **Comando de cheat `spacehulk`** para testear las funciones de Space Hulk sin jugar una
  partida entera.
- **Rebalance de naves**: `request_duration` 30 -> 16, 4 -> 2, 10 -> 8 en `ships.json`.
- **Buff de velocidad de flota** en `scr_fleet_functions.gml`: 128 -> 384, 100 -> 300, 128 -> 400,
  174 -> 550 (x3).
- Buff de dano de fuerza de ataque: `power_reduction = 2` -> `3`.
- La feature "Secret Lair" (`scr_secret_lair_view.gml`, 656 lineas) **ya esta upstream**
  reescrita como `PlayerUpgrade.gml` con `SECRET_BASE`, `ARSENAL`, `GENE_VAULT` y `lair_styles`.
  No re-portar.
- El buff de velocidad x3 y el `power_reduction = 3` son un rebalance personal muy agresivo, no
  una mejora medible. No adoptarlos sin tus propias pruebas.

### 15.9 frostbit / chief: contador de bajas y limpieza de ruinas

- **Fork `Frost-bit-jpg/ChapterMaster`, rama `scr_battle_count`** (2025-05-17, 41 commits
  propios; el mismo trabajo aparece en `MCPO-Spartan-117/ChapterMaster-chief` con 38 commits, o
  sea que es trabajo compartido entre forks).
  `scripts/scr_battle_count/scr_battle_count.gml`: cada **10 enemigos despejados** se otorgan
  **+5 de lealtad** (`obj_controller.loyalty` y `obj_controller.loyalty_hidden`) y se saca un
  texto de sabor aleatorio de entre 5 pares (alert + event log) sobre como el Imperio ha
  notado la eficacia del capitulo. El contador se incrementa en
  `objects/obj_ncombat/Alarm_5.gml:493` y en `scripts/scr_enemy_ai_a.gml:913`, se inicializa en
  `obj_controller/Create_0.gml:184` y se persiste en el guardado. En tu base hay que adapted el
  guardado al formato JSON (serializar `obj_controller`).
  Moralmente es un buen hook: convierte "limpiar el sector" en algo que el juego reconoce.
- **Fork `MCPO-Spartan-117/ChapterMaster-chief`, rama `ruin-cleanup`** (2025-03-06): limpieza del
  sistema de ruinas antiguas, entre otras cosas el fix "Shitty Luck doesn't obliterate your
  chances" en `scr_pen_And_paper.gml` (la mala suerte no debe anular la tirada) y el
  "Use enums" para el tipado. El sistema de ruinas ya esta en tu base
  (`scripts/scr_ancient_ruins/` + `datafiles/data/ruins_loot.json`).
- Mismo fork, rama `Bombard-purge-corruption` (2025-02-07): la purga por bombardeo reduce la
  corrupcion. **Ya esta en tu base** (`scr_bomb_world.gml:30-33`, con `sci1` aleatorio entre 1 y
  3). No re-portar.

### 15.10 xzachar: refactor massive, JSDoc y generador de nombres

Fork `xzachar/ChapterMaster`.

- Rama `carys-refactor-test` (2026-06-24): refactor de **240 ficheros de codigo** con una pasada
  grande de JSDoc, formateo y limpieza de variables, mas un perfil de diagnostico de Feather que
  pone a cero los codigos de `SyntaxErrors`. Incluye fixes reales que se llevo por el camino
  ("fix: Marine Sprite disappearing partially", "fix: company creation loop"). No aporta ideas de
  juego, pero es la referencia mas completa que existe de un codebase con el estilo de
  `docs/CODE_STYLE.md` ya aplicado.
- Rama `carys-stuff` (2026-06-27): **generador de nombres** reescrito, con soporte de nombres
  eldar multi-silabicos como caso propio, y logica mas legible en general. Aporta los ficheros
  de datos `datafiles/main/names/{eldar,genestealercult,hulk,roman,imperial_male,imperial_female}.json`.
- Rama `development` (2026-06-22): CI con GameMaker CLI 2.2.0 para Windows/Mac/Linux, con
  inyeccion del webhook de Discord y sellado de version. **Ya esta upstream**
  (`.github/workflows/gamemaker_build.yml`).

### 15.10b Cinco forks mas con trabajo propio, ya medidos

- **Fork `AlAbbas999/ChapterMaster`, rama `main`** (1 commit propio, "Updating mutation system to
  trigger once threshold is reached"). El mas interesante conceptualmente de todo el barrido
  final: **un sistema de mutaciones progresivas**. Tu base (y upstream) tienen
  `scripts/scr_apothecary_ship/scr_apothecary_ship.gml` como un fichero **de 0 bytes**: el asset
  esta registrado en el `.yy` pero **no hay nada dentro**. Este commit lo rellena con dos cosas:
  1. Cada turno, los apotecarios de tus naves (los que llevan Narthecium) suman a un contador
     global `global.apoth_tech` (4 puntos por apotecario y turno).
  2. Una tabla de **12 mutaciones** con umbral (preomnor 3000, lyman 4800, omophagea 3900,
     ossmodula 4000, zygote 6000, betchers 5000, doomed 12000, catalepsean 4900, occulobe 2500,
     mucranoid 3800, membrane 3700, voice 3500). Al superar el umbral se activa la mutacion
     correspondiente y el contador se reinicia; hay un orden de prioridad para que solo salte una.
  El codigo esta a medio pulir (el `switch` de activacion esta duplicado, los umbrales son
  magic numbers), y depende de `ship_apoth[]` y del sistema de naves por `obj_ini`, que ya no
  existen en la base actual. **La idea si es valuable**: hoy las mutaciones son una eleccion
  unica en la creacion del capitulo (`obj_creation/Draw_0.gml`, `scr_initialize_custom.gml:816`)
  y **no hay ninguna progresion**: tu capitulo no puede desarrollar una mutacion nueva durante la
  partida. Las mutaciones ya tienen efecto mecanico (`scr_en_weapon.gml` usa `obj_ini.preomnor`
  para subir el dano de las armas tiranidas, y `scr_unit_detail_text.gml` las describe), asi que
  falta solo la fuente que las otorgue. Eso es una hoja de balance, no un port de codigo.
- **Fork `cyotas/ChapterMaster`, rama `main`** (2025-12-25, 3 commits propios). El mas
  interesante de los cuatro: **extrae las stats de todas las armas enemigas fuera de un switch
  gigante**. Tu `scripts/scr_en_weapon/scr_en_weapon.gml` (y el de upstream) son **2295 lineas**
  con un `switch(name)` que tiene el ataque, el ARP, la distancia, el split y la municion de cada
  arma enemiga escritos a mano, caso por caso. cyotas empieza a moverlo todo a un struct
  `global.en_weapons`, con una convencion documentada: un array de 2 elementos es un rango
  from-to, uno de mas de 2 son valores de ataque entre los que se elige al azar, y `special`
  es siempre un array de strings. El trabajo esta **incompleto** (solo llega a las armas
  tiranidas), pero la direccion es la correcta y encaja con lo que estas haciendo: si las stats
  enemigas fueran datos, se podrian reequilibrar en bloque en vez de editar un switch de 2000
  lineas. Es el mismo argumento que te llevaste al mover armas y armaduras al Excel.
- **Fork `SweetZJ/ChapterMaster`, ramas `Refactor-combat-script` y `Refactor-Combat-script-2`**
  (2026-09-21 a 2026-10-07, 11 commits propios, todos sobre `scr_after_combat.gml`). Extrae
  `end_combat_and_cleanup_objects()` fuera del fichero de post-combate. De 396 a 348 lineas.
  Es orden de codigo, no juego: util de leer, poco de portar.
- **Fork `wfelipeagudelo/ChapterMaster`, ramas `errors-fix-2` (19 commits) y
  `fix-minor-logic-improvements` (4)** (2025-09). Pasadas de correccion: comparaciones mal
  escritas en `if`, un `break` que faltaba en un `switch`, un `exit` que se habia perdido, codigo
  muerto comentado, y conversion de cadenas de `else if` a `switch` en `scr_en_weapon.gml`.
  Sirve como lista de comprobacion: son errores de estilo que un linter como Gobo no detecta y
  que si detectan las herramientas de Feather.
- **Fork `L2524818/ChapterMaster`**: `feat/combat-overhaul` (32 commits) es el mismo trabajo que
  ya esta upstream con squash (PRs #683, #685, #687). Lo unico propio es
  `stable-candidate`, con "fix: Error handling to unit_finder_panel (#436)".

### 15.10c Los forks sin nada propio

Los ultimos forks del censo se midieron con la API de comparacion de GitHub
(`/repos/Adeptus-Dominus/ChapterMaster/compare/main...<owner>:<branch>`), que da
`ahead_by`/`behind_by` sin clonar nada, y despues con `git log --cherry-pick` una vez trayendo
sus refs. Resultado:

| Fork | Ramas | Commits propios | Conclusion |
|---|---|---|---|
| `Speedislife/ChapterMaster` | 2 | 100 | Nada nuevo: es un merge de **PR #191 de OH296** (`refactor_weapons`, 2023-12-30) y **PR #233** (`promotionBlackCarpace`), mas 80 commits de limpieza de warnings ("Warnings fixed", "Error fixed"). Sin contenido propio. |
| `AtlaStar/ChapterMaster` | 23 | 22 | Casi todo son ramas de 2023 compartidas con `Zorelnam` y `Woko101` (`numbertime`, `z6603`, `release0.8`, `specweapontest`, `chaptergensprite`), que son clones entre si. Lo unico con sustancia propia es `UI-Fixes-pt-2` (ver abajo). |
| `Zorelnam/Reilax-Breaking-ChapterMaster` | 17 | 18 | Es una continuacion de AtlaStar con las mismas ramas de 2023. Nada propio. |
| `Woko101/ChapterMaster` | 25 | 25 | Las mismas ramas de 2023, mas `encucumber` (4 commits WIP: "wip weapons", "hive money" que solo anade `income_hive=0` a `scr_income.gml`, "armor time"). Sin valor. |
| `felipeStouvenel/ChapterMaster` | 33 | 33 | Todo WIP de 2023: `Feat/ground-combat-part-2` (combate sobre el mapa de planeta con `tile_info` convertido a `ds_map`, nunca terminado), `hotfix/formation-bars-fixes`, `Feat/obj_create-refactor-2`. Sin valor. |
| `FluffyRaKu/ChapterMaster` | 4 | 0 | Sin trabajo propio ( pese a llamarse `VehicleEquipFix`). |
| `Kirzral/ChapterMaster` | 2 | 0 | Sin trabajo propio. |
| `CommissarBane/ChapterMaster` | 2 | 0 | Sin trabajo propio. |
| `NexiraElimus/ChapterMaster` | 2 | 1 | Un commit sin interes. |
| `frost923/ChapterMaster` | 3 | 2 | Sin interes. |
| `carys-the-weed-cloud/ChapterMaster` | 4 | 2 | Sin interes. |
| `sky0888-ux/ChapterMaster` | 5 | 4 | Solo el fix de la tirada de psiconas (2 dados) y desactivar el reporte de bugs a Discord. |
| `death0frost/newd` | 0 | 0 | El repo no expone ninguna rama accesible. |

**Un caso aparte que si tiene sustancia** (`AtlaStar/ChapterMaster`, rama `UI-Fixes-pt-2`, 2
commits propios de 2023-12): **carga dinamica de sprites en tiempo de ejecucion**. En vez de
declarar los sprites como assets del proyecto (que es lo que hace tu `objects/obj_img/`, con
arrays de indices fijos como `creation = array_create(301, 0)`), recorre una carpeta con
`file_find_first`, lee un `.json` opcional al lado de cada PNG (con `path`, `frames`,
`removeback`, `smooth`, `xorig`, `yorig`) y crea el sprite con `sprite_add` / `sprite_add_ext`.
Upstream **ya hace esto**, pero solo para los iconos de capitulo, en
`scripts/scr_boot_sequence/scr_boot_sequence.gml`. AtlaStar lo generaliza a todo el set de
imagenes. El beneficio es reducir el tamano del `.yyp` y el tiempo de compilacion; el coste es
que toda referencia a sprite deja de ser un asset y pasa a ser una clave de string, lo que rompe
el workflow normal de trabajo con el IDE. Como el juego ya se compila en CI en tres plataformas,
el ahorro de tiempo de compilacion puede ser real, pero es un cambio de arquitectura, no un
port.

### 15.11 Ya esta en upstream o en tu base: no re-portar

Comprobado uno por uno contra `upstream/main` (`c42b7fbe4`):

| Cosa | Donde esta ya |
|---|---|
| Sistema de ruinas antiguas | `scripts/scr_ancient_ruins/`, `datafiles/data/ruins_loot.json` |
| Secret Lair (ARSENAL / GENE_VAULT / SECRET_BASE) | `scripts/PlayerUpgrade/PlayerUpgrade.gml`, `obj_temp_build` |
| Fix del icono de guarnicion obsoleto (PR #1602 de nyx) | `obj_star/Create_0.gml:203-232` (`has_garrison`, `shows_garrison_icon`) |
| Localizacion al chino | `datafiles/lang/zh.json` + CJK fonts |
| CI de build con GameMaker CLI | `.github/workflows/gamemaker_build.yml` |
| Speed Force (version melee) | `scripts/scr_flavor/scr_flavor.gml` |
| Rework del WAAAGH (45 estrellas, irandom(300), rama "casi derrotados") | `scripts/scr_ork_fleet_functions/scr_ork_fleet_functions.gml:160-171` |
| Bombard que reduce corrupcion | `scripts/scr_bomb_world/scr_bomb_world.gml:30-33` |
| Todo el "combat-overhaul" (PRs #352, #455, #457, #683, #685, #687, #877) | upstream, fusionado con squash |
| Capitulos custom (angels, deathwatch, flesh_tearers, consecrators) | `datafiles/main/chapters/`, `datafiles/images/creation/chapters/icons/` |
| Sistema de serializacion JSON del guardado | `scr_save`/`scr_load` con `serialize` en `obj_controller`, `obj_star`, flotas |
| `is_basic_variable` / `is_simple_struct` | `scripts/scr_general_variable_functions/scr_general_variable_functions.gml` |

### 15.12 Prioridad dentro de este bloque

1. **El fix del Space Hulk (15.2a)**. Bug real, demonstrable, presente en upstream y en tu base,
   y el fix son unas 30 lineas. Ademas el jugador **ve** el numero, asi que se nota.
2. **El fix del `role_history` (15.2b)**. Dos lineas, y el historial de roles es informacion que
   el jugador consulta.
3. **El fix de la inspeccion de la Inquisicion (15.2c)**. Unas 10 lineas, y corrige un caso en
   el que el jugador pierde lealtad por algo que no ha hecho.
4. **El batch del registro de misiones (15.3.1)**. Patron pequeno y reusable en cualquier parte
   del juego que refresque un panel varias veces seguidas.
5. **El framework de tests AutoHotkey (15.4)**. Cero riesgo, valor inmediato: te permite
   comprobar que una build arranca, que el start funciona y que cargar/guardar partida no
   rompe, antes de tocar nada de balance.
6. **El Centurion Warsuit (15.5)**. Una fila de datos, compatible con tu esquema actual, y
   coherente con el tema de armaduras que ya estas tocando en el Excel.
7. **La caza del inquisitor solo en estrellas alcanzables (15.3.2)**. Elimina misiones
   imposibles; es la clase de bug que hace que el jugador deje de fiarse del juego.
8. **El Speed Force a distancia de las Attack Bikes (15.6)**. Pequeno, de un solo parametro, y
   da identidad a las bikes (que ahora mismo son "speed force melee" con otro nombre).
9. **El contador de bajas con lealtad (15.9)**. Es el hook que mas "sensacion de progresion"
   aporta por linea de codigo de todo el barrido.
10. **Las mutaciones progresivas del apotecario (15.10b)**. No es codigo: es una celda mas en
   tu Excel. Las mutaciones ya existen y ya tienen efecto; lo que no existe es la fuente que
   las otorgue durante la partida.
11. **Extraer las stats de armas enemigas a datos (15.10b, cyotas)**. Es el mismo trabajo que
    ya hiciste con tus armas, aplicado al `switch` de 2295 lineas de `scr_en_weapon.gml`. Es
    la unica forma de reequilibrar los enemigos en bloque sin abrir un fichero intocable.
12. **El combate terrestre por slots de kamajuktus (15.1)**. Es el unico modelo alternativo
    completo de combate del ecosystem, pero es un proyecto de reescritura, no un port, y
    colisiona con el reequilibrio de armas de Codex. Dejarlo documentado y decidir mas adelante.
