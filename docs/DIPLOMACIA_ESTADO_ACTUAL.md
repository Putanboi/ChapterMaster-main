# Diplomacia en Chapter Master - Estado actual y propuesta de rework

## Resumen

Este documento recopila todo lo encontrado sobre el sistema de diplomacia actual de Chapter Master, su arquitectura, puntos de integracion con otros sistemas, y la propuesta de rework radical ya existente bajo `PROPUESTA BADAB/SYSTEMS/`.

Sirve de referencia tecnica antes de iniciar un rework completo, comprensivo y complejo de la diplomacia.

---

## 1. Modelo de datos actual

### 1.1 Enum de facciones (`eFACTION`)

Definido en `scripts/enums/enums.gml`. Toda la diplomacia gira en torno a este enum fijo. No hay concepto de "actor politico" separado de la faccion militar.

```gml
enum eFACTION {
    NONE = 0,
    PLAYER = 1,
    IMPERIUM = 2,
    MECHANICUS = 3,
    INQUISITION = 4,
    ECCLESIARCHY = 5,
    ELDAR = 6,
    ORK = 7,
    TAU = 8,
    TYRANIDS = 9,
    CHAOS = 10,
    HERETICS = 11,
    GENESTEALER = 12,
    NECRONS = 13,
    _COUNT,
}
```

| ID | Nombre | Tipo | Notas |
|----|--------|------|-------|
| 0 | NONE | Nulo | Sin faccion |
| 1 | PLAYER | Jugador | Capitulo del jugador |
| 2 | IMPERIUM | Institucion | Sector Commander |
| 3 | MECHANICUS | Institucion | Magos |
| 4 | INQUISITION | Institucion | Inquisitor Lord |
| 5 | ECCLESIARCHY | Institucion | Prioress |
| 6 | ELDAR | Xenos | Farseer |
| 7 | ORK | Xenos | Warboss |
| 8 | TAU | Xenos | Diplomat |
| 9 | TYRANIDS | Xenos | Enjambre |
| 10 | CHAOS | Herejia | Chaos Lord |
| 11 | HERETICS | Herejia | |
| 12 | GENESTEALER | Xenos | |
| 13 | NECRONS | Xenos | |

Facciones xenos (para advertencias de consorting):
```gml
global.xenos_factions = [ELDAR, ORK, TAU, TYRANIDS];
```

### 1.2 Arrays paralelos por faccion en `obj_controller`

Cada faccion tiene sus propios arrays indexados por `eFACTION`, inicializados en `objects/obj_controller/Create_0.gml`:

| Array | Tipo | Descripcion |
|-------|------|-------------|
| `faction[f]` | string | Nombre visible localizado (ej. "Imperium", "Ork") |
| `faction_title[f]` | string | Titulo del lider (ej. "Sector Commander", "Warboss") |
| `faction_leader[f]` | string | Nombre generado del lider |
| `faction_status[f]` | string | Estado legal ("Allied", "War", "Antagonism") |
| `faction_gender[f]` | real | Genero para textos de dialogo |
| `known[f]` | real | Nivel de conocimiento del jugador (0=desconocida, 1=acabo de conocer, 2=conocida, 4=etc.) |
| `disposition[f]` | real | Valor numerico unico de relacion (eje central del sistema) |
| `disposition_max[f]` | real | Tope maximo de disposicion |
| `faction_defeated[f]` | real | Si la faccion fue derrotada |
| `ignore[f]` | real | Si el jugador ignora a la faccion |
| `turns_ignored[f]` | real | Contador de turnos ignorados |
| `annoyed[f]` | real | Nivel de molestia (afecta si se ignora al jugador) |

### 1.3 Valores iniciales de `disposition[]`

Definidos en `obj_controller/Create_0.gml` (lineas ~780-787):

- Imperium, Mechanicus, Inquisition, Ecclesiarchy: segun `obj_ini` (disposicion inicial del sector)
- Eldar: -10
- Ork: -40
- Tau: 0
- Tyranids: -40 a -100 (aleatorio)
- Chaos: -70
- Heretics: -70
- Genestealers: 0
- Necrons: -20

Valores iniciales de `faction_status[]`:
- Imperium, Mechanicus, Inquisition, Ecclesiarchy: "Allied"
- Eldar, Tau: "Antagonism"
- Ork, Tyranids, Chaos, Heretics, Genestealers, Necrons: "War"

Valores iniciales de `known[]`:
- `known[PLAYER] = 999`
- `known[IMPERIUM] = 1`, `known[MECHANICUS] = 1`
- Otras: 0 (desconocidas)

### 1.4 `disposition_max[]`

Topes por faccion (lineas ~798-818 de Create_0.gml):
- Facciones imperiales (IDs 2-5): 40 + disposicion inicial del sector, tope 100
- Otras: 0 (sin tope definido)

### 1.5 Plantillas y datos de capitulos

Archivos:
- `datafiles/main/chapters/chapter_template.json` - plantilla con campos de disposicion inicial (imperium_disposition, mechanicus_disposition, inquisition_disposition, ecclesiarchy_disposition)
- `datafiles/main/chapters/1.JSON` a `37.json` - capitulos predefinidos con configuracion de facciones

---

## 2. La unica metrica de relacion: `disposition[]`

### 2.1 Funcion `alter_disposition()`

Archivo: `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (linea 41)

```gml
function alter_disposition(faction, alter_value, return_string = false) {
    chap_data = obj_ini.chapter_data;
    alter_value = chap_data.calc_final_disp_value(faction, alter_value);
    obj_controller.disposition[faction] += alter_value;
    if (return_string) {
        return $"{global.faction_names[faction]} : {string_plus_minus(alter_value)}{alter_value}";
    }
}
```

- Pasa el valor por `calc_final_disp_value()` de `obj_ini.chapter_data` antes de aplicarlo, permitiendo modificadores segun la faccion.
- Existe `alter_dispositions(alterations, return_strings)` para aplicar multiples cambios a la vez (linea 53).

### 2.2 Umbrales de amistad / hostilidad

Archivo: `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (linea 1, `relationship_hostility_matrix`)

Umbrales generales:
- `disposition >= 60`: friendly
- `20 <= disposition < 60`: neutral
- `disposition < 20`: hostile

Excepciones por faccion (cuando `diplomacy` es 6 o 8):
- `diplomacy == 6` (Eldar): >= 60 friendly, 0 a 59 neutral, < 0 hostile
- `diplomacy == 8` (Tau): >= 40 friendly, -15 a 39 neutral, < -15 hostile

### 2.3 Calificacion de alianza para UI

Funcion `faction_disposition_rating_string(diplomacy)` en `scr_ui_diplomacy.gml` (linea 419):
- `<= -20`: `global.alliance_grades[0]` ("Hated")
- De lo contrario: `clamp(floor((disposition + 39) / 20), 1, 7)` indexando `global.alliance_grades`

Array `global.alliance_grades[]` (definido en `scripts/globals/globals.gml`):
```
index 0: "Hated"       (disposition <= -20)
index 1: "Hostile"
index 2: "Suspicious"
index 3: "Uneasy"
index 4: "Neutral"
index 5: "Allies"
index 6: "Close Allies"
index 7: "Battle Brothers"
```

Barra de progreso visual con `scr_draw_rainbow`, color segun `(disposition / 200) + 0.5`.

---

## 3. Pantalla de diplomacia (UI)

### 3.1 Archivo principal

`scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml`

Dibujado desde `objects/obj_controller/Draw_0.gml` y `Draw_64.gml` cuando `menu == eMENU.DIPLOMACY`.

### 3.2 Pantalla principal (`diplomacy == 0`)

Muestra 8 botones de faccion (shutters): Imperium, Mechanicus, Inquisition, Ecclesiarchy, Eldar, Ork, Tau, Chaos.
Cada boton solo se dibuja si `known[faccion] > 0.7` o `global.cheat_debug`.

Cada boton muestra: imagen de la faccion, nombre, titulo del lider, estado (faction_status), disposicion numerica, barra de arcoiris de disposicion.
Tambien hay botones "Request Audience", "Ignore", "Unignore" por faccion.

Existe un boton "Meet Chaos Emissary" si `CHAOS_EMISSARY_ENABLED` es true (definido en `scripts/macros/macros.gml`), que lleva a `diplomacy == 10.1` y `diplomacy_pathway = "intro"`.

### 3.3 Al entrar a una faccion (`diplomacy > 0`)

Se muestran botones de accion fijos en `set_up_diplomacy_buttons()` (linea 137 de scr_ui_diplomacy.gml):

| Boton | Accion | Condicion |
|-------|--------|-----------|
| Trade | `open_trade_screen()` | `audience == 0 && force_goodbye == 0` |
| Demand | `scr_dialogue("trading_demand")` | `audience == 0 && force_goodbye == 0` |
| Discuss | Ninguna (tooltip "Unfinished") | Siempre visible |
| Denounce | `scr_dialogue("denounced")` | Si `diplo_last != "denounced"` |
| Praise | `scr_dialogue("praised")` | Si `diplo_last != "praised"` |
| Propose Alliance | `scr_dialogue("propose_alliance")` | Si `diplo_last != "propose_alliance"` |
| Declare War | Cambia `faction_status` a "War" | Shutter button, rojo |
| Exit | `exit_diplomacy_dialogue()` | Siempre |

### 3.4 `exit_diplomacy_dialogue()` (linea 53)

Limpieza al salir:
- Restaura musica del sector (`CONTEXT_DIPLOMACY` -> `CONTEXT_SECTOR`)
- Maneja entrega de artefactos (`trading_artifact`)
- Crea marcador de cruzada (`obj_crusade`) si `liscensing == 2 && repair_ships == 0`
- Resetea `diplomacy = 0`, `force_goodbye = 0`, `clear_diplo_choices()`
- Si hay audiencia pendiente (`audience > 0`), programa alarma de `obj_turn_end`

### 3.5 `basic_diplomacy_screen()` (linea 126)

Dibuja los botones de opcion de dialogo (`diplo_option[]`) como `UnitButtonObject`. Maneja clicks y llama a `evaluate_chosen_diplomacy_option(diplo_pressed)`.

### 3.6 `draw_character_diplomacy()` (linea 167)

Pantalla de diplomacia con personaje (`diplomacy == -1`). Muestra al personaje diplomatico y al Chapter Master con sus estadisticas.

### 3.7 `scr_toggle_diplomacy()`

Archivo: `scripts/scr_controller_helpers/scr_controller_helpers.gml`

```gml
function scr_toggle_diplomacy() {
    scr_change_menu(eMENU.DIPLOMACY, function() {
        with (obj_controller) {
            if (menu != eMENU.DIPLOMACY) {
                set_zoom_to_default();
                set_up_diplomacy_buttons();
                menu = eMENU.DIPLOMACY;
                audience = 0;
                diplomacy = 0;
                hide_banner = 1;
                character_diplomacy = false;
                LOGGER.debug("set_diplo");
            }
        }
    });
}
```

---

## 4. Dialogo y efectos (`scr_dialogue.gml`)

Archivo: `scripts/scr_dialogue/scr_dialogue.gml` (~5000 lineas)

Es el cerebro de la diplomacia actual. Usa `scr_dialogue(diplo_keyphrase, data = {})` con frases clave. No hay separacion entre reglas de negocio y presentacion: el dialogo contiene tanto el texto como los efectos meccanicos.

### 4.1 Frases clave (`diplo_keyphrase`) relevantes

| Frase | Efecto |
|-------|--------|
| `"intro"` / `"hello"` | Presentacion inicial |
| `"declare_war"` | Declaracion de guerra: `faction_status[diplomacy] = "War"`, registra evento en log |
| `"trading_demand"` | Peticion de demanda comercial |
| `"denounced"` | Denunciar faccion |
| `"praised"` | Elogiar faccion |
| `"propose_alliance"` | Proponer alianza |
| `"offer"` | Hacer oferta |
| `"trade_close"` / `"agree"` / `"disagree"` | Resultados de comercio |
| `"accept_peace"` | Aceptar paz (llama a `scr_chaos_alliance_test()`) |
| `"cs_meeting1"`, `"cs_meeting2"` | Reuniones con Chaos |
| `"civilwar_begin"`, `"civilwar_soon"` | Iniciar guerra civil |

### 4.2 Efectos comunes dentro del dialogo

- `alter_disposition(faccion, valor)` o `alter_dispositions([[faccion, valor], ...])`
- `faction_status[faccion] = "War"` / `"Antagonism"` / `"Allied"`
- `known[diplomacy] = max(2, known[diplomacy])`
- Creacion de entradas en `event_log`
- Inicio de combates (`obj_ncombat.enemy = eFACTION.X`)
- Cambios en planetas (`p_owner[p] = eFACTION.X`)

Ejemplos encontrados:
- Linea 72-74: `declare_war` establece `faction_status[diplomacy] = "War"` y escribe al log.
- Linea 1211: `alter_dispositions([[eFACTION.IMPERIUM, -5]])`
- Linea 2193: `alter_dispositions([[eFACTION.IMPERIUM, -15], [eFACTION.INQUISITION, -30], [eFACTION.ECCLESIARCHY, -10]])`
- Linea 2210: `if (obj_controller.disposition[eFACTION.INQUISITION] >= 70)`

### 4.3 Rutas específicas por faccion

Cada faccion tiene sus propios bloques de dialogo con condiciones basadas en `disposition[]`, `known[]`, `faction_status[]`, `faction_defeated[]`, etc.

---

## 5. Alianza con Chaos (`scr_chaos_alliance_test`)

Archivo: `scripts/scr_chaos_alliance_test/scr_chaos_alliance_test.gml`

Calcula probabilidad de aceptación de alianza con el Chaos basada en:
- `obj_controller.marines * 0.00375`
- `obj_controller.command * 0.00375`
- Modificadores por traits (ventajas y desventajas del capitulo)
- Verificacion de `useful_info` para `CHAOS_ANGERED` y `CHAOS_TRAP_SPRUNG`

Resultado puede ser: exito, fallo, o trampa. Si hay exito, se organiza una reunion con el Chaos Lord en un planeta (WL10) con posibilidad de ser una trampa.

---

## 6. Comercio y favores

### 6.1 `TradeAttempt` y `open_trade_screen()`

Archivo: `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (linea 108)

```gml
function open_trade_screen() {
    with (obj_controller) {
        trading = 1;
        scr_dialogue("open_trade");
        cooldown = 8;
        click2 = 1;
        trade_attempt = new TradeAttempt(diplomacy);
    }
}
```

Crea un objeto `TradeAttempt` para la faccion actual de diplomacia.

Archivo principal de comercio: `scripts/scr_trade/scr_trade.gml`

### 6.2 Valores relativos de comercio

Valores encontrados en `scr_trade.gml`:
- Requisition: 1
- Recruiting Planet: 4000 o 2000 (según disposición con Imperium)
- License: Repair: 750
- License: Crusade: 1500
- Castellax Battle Automata: 1200
- Minor Artifact: 250
- Skitarii: 15
- Techpriest: 450
- Exterminatus: 1500
- Cyclonic Torpedo: 3000

### 6.3 Sistema de favores (`favours`)

Archivo: `scripts/scr_chapter_master/scr_chapter_master.gml`

Constructor `ChapterMaster()` inicializa:
```gml
favours = {
    faction_leaders: array_create(15, 0),
    minor_characters: {},
};
```

Funciones:
- `has_faction_favour(diplomacy_faction)`: devuelve si `favours.faction_leaders[diplomacy_faction] > 0`
- `get_faction_favour(diplomacy_faction)`: devuelve el valor actual
- `edit_faction_favour(diplomacy_faction, edit_val)`: modifica con clamp entre 0 y 100000

Es un sistema paralelo a `disposition[]`, usado para trueques y licencias.

---

## 7. Audiencias y triggers automaticos

### 7.1 `obj_controller/Alarm_5.gml`

Programa audiencias automaticas de facciones segun `known[]`, `faction_defeated[]`, turnos, etc. Llama a `scr_audience(faccion, topico)`.

Ejemplos:
- Linea 433: `if (faction_status[eFACTION.ECCLESIARCHY] == "War") ? "declare_war" : "intro"`
- Linea 434: `scr_audience(eFACTION.ECCLESIARCHY, _topic)`
- Linea 440: `scr_audience(eFACTION.ELDAR, "intro1")`
- Linea 445: `scr_audience(eFACTION.ORK, "intro")`
- Linea 449: `scr_audience(eFACTION.TAU, "intro")`

Tambien modifica disposiciones segun eventos (lineas 389-392): `disposition[IMPERIUM] += 20`, etc.

### 7.2 `obj_turn_end/Alarm_1.gml`

Linea 13: `scr_toggle_diplomacy()` al terminar turno.
Linea 16: `obj_controller.diplomacy = current_audience.faction`.

### 7.3 `obj_ncombat/Alarm_7.gml`

Lineas 161-162, 276-277: `scr_toggle_diplomacy()` y `obj_controller.diplomacy = 10` al terminar combate narrativo.

---

## 8. Emisario del Caos (`diplomacy == 10.1`)

Archivo: `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (linea 264, `scr_emmisary_diplomacy_routes`)

Rutas: `intro` → `gift` → `Khorne_path` / `Nurgle_path` / `Tzeentch_path` / `Slaanesh_path` / `daemon_scorn`.

Efectos:
- Sacrificar bibliotecario: `add_trait("blood_for_blood")`, `edit_corruption(20)`, `kill()`
- Sacrificar campeon: mismo efecto
- Sacrificar escuadron tactico: `kill_members()`, `scr_company_order()`
- `cooldown = 8000` despues de cada accion
- `force_goodbye = 1`

---

## 9. Variables de estado de sesion en `obj_controller`

Definidas en `obj_controller/Create_0.gml` (lineas ~570-639):

| Variable | Tipo | Valor inicial | Descripcion |
|----------|------|---------------|-------------|
| `diplomacy` | real | 0 | Faccion actual en dialogo (0=pantalla principal, -1=personaje, 10=Chaos, 10.1=daemon) |
| `trading` | real | 0 | Si esta en pantalla de comercio |
| `trading_artifact` | real | 0 | Artefacto en comercio |
| `trading_enemy_demand` | real | 0 | Demanda enemiga |
| `trading_demand` | real | 0 | Faccion de la demanda |
| `trade_likely` | string | "" | |
| `liscensing` | real | 0 | Licencia (2=cruzada, 5=reclutamiento/info) |
| `audience` | real | 0 | Audiencia activa |
| `force_goodbye` | real | 0 | Forzar salida de dialogo |
| `diplo_pathway` | string | "" | Ruta de dialogo actual |
| `diplo_last` | string | "" | Ultima accion de dialogo |
| `diplo_text` | string | "" | Texto de dialogo |
| `diplo_txt` | string | "" | Texto mostrado |
| `diplo_char` | real | 0 | Caracter actual para escritura |
| `diplo_option` | array | [] | Opciones de dialogo disponibles |
| `diplo_alpha` | real | 0 | Transparencia UI |
| `cooldown` | real | 8 | Cooldown de interaccion |
| `diplomacy_splash` | array | | Imagenes de splash de diplomacia |
| `diplomacy_daemon` | array | | Imagenes de daemon de diplomacia |
| `diplomacy_icon` | array | | Iconos de diplomacia |

---

## 10. Archivos clave del sistema actual

### Scripts GML

| Ruta | Rol |
|------|-----|
| `scripts/enums/enums.gml` | Define `enum eFACTION` completo |
| `scripts/globals/globals.gml` | Define `global.alliance_grades[]` y `global.xenos_factions[]` |
| `scripts/macros/macros.gml` | Define `CHAOS_EMISSARY_ENABLED` |
| `scripts/AudioManager/AudioManager.gml` | Define `#macro CONTEXT_DIPLOMACY "diplomacy"` |
| `scripts/scr_controller_helpers/scr_controller_helpers.gml` | Contiene `scr_toggle_diplomacy()` |
| `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` | UI principal de diplomacia |
| `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` | Helpers: alter_disposition, rutas Caos, trade screen |
| `scripts/scr_dialogue/scr_dialogue.gml` | Motor de dialogo y efectos inline (~5000 lineas) |
| `scripts/scr_chaos_alliance_test/scr_chaos_alliance_test.gml` | Prueba de alianza con Chaos |
| `scripts/scr_chapter_master/scr_chapter_master.gml` | Sistema de favores por faccion |
| `scripts/scr_trade/scr_trade.gml` | Pantalla de comercio |
| `scripts/DiploCommonComponents/DiploCommonComponents.gml` | Componentes UI comunes para diplomacia |
| `scripts/scr_cheatcode/scr_cheatcode.gml` | Cheatcodes que afectan diplomacia |
| `scripts/PlanetProblem/PlanetProblem.gml` | Problemas planetarios que afectan diplomacia |

### Objetos (Objects)

| Ruta | Rol |
|------|-----|
| `objects/obj_controller/Create_0.gml` | Inicializa arrays de facciones, disposition, estado de sesion |
| `objects/obj_controller/Draw_0.gml` | Llama a `scr_ui_diplomacy()` |
| `objects/obj_controller/Draw_64.gml` | Dibujo adicional de diplomacia |
| `objects/obj_controller/Mouse_50.gml` | Clicks en pantalla de diplomacia |
| `objects/obj_controller/Alarm_5.gml` | Audiencias automaticas por turno |
| `objects/obj_controller/Alarm_1.gml` | Toggle de diplomacia al terminar turno |
| `objects/obj_controller/Alarm_7.gml` | Diplomacia post-combate narrativo |
| `objects/obj_img/Create_0.gml` | Arrays de imagenes de diplomacia (splash, daemon, icon) |
| `objects/obj_img/Step_0.gml` | Manejo de iconos y splash de diplomacia |
| `objects/obj_turn_end/Alarm_1.gml` | Procesa pila de audiences al finalizar turno |
| `objects/obj_star_select/Mouse_50.gml` | Bloquea interaccion de estrellas si `diplomacy == 0` |
| `objects/obj_star_select/Draw_64.gml` | Verifica `faction_status[IMPERIUM] == "War"` |
| `objects/obj_fleet_select/Draw_0.gml` | Sale temprano si `diplomacy > 0` |
| `objects/obj_star/Alarm_0.gml` | Asigna faccion propietaria a estrellas/planetas |
| `objects/obj_creation/Draw_0.gml` | Muestra disposicion por faccion durante creacion de capitulo |
| `objects/obj_crusade/Mouse_50.gml` | Marcador de cruzada creado desde diplomacia |

### Datos y recursos

| Ruta | Contenido |
|------|-----------|
| `datafiles/main/chapters/chapter_template.json` | Plantilla de capitulo con disposicion inicial por faccion |
| `datafiles/main/chapters/1.JSON` a `37.json` | Capitulos predefinidos |
| `datafiles/lang/en.json` | Localizacion en ingles con strings de diplomacia |
| `datafiles/lang/zh.json` | Localizacion en chino |
| `datafiles/images/diplomacy/` | Imagenes de splash, daemon, simbolos, iconos |

---

## 11. Propuesta de rework radical existente

Ya hay un diseno completo de rework bajo `PROPUESTA BADAB/SYSTEMS/`. Estado: `PROPOSED`. No implementado.

### 11.1 `DIPLOMACIA.md` - Diplomacy and Political AI

**Problema:** La diplomacia actual esta centrada en `eFACTION` fijo. `scr_dialogue.gml` posee branching y efectos directos. `disposition[]` es el unico valor de relacion. No puede expresar Capitulos rivales, tratados, negociaciones multi-termino, ni la diferencia entre confianza, miedo, deuda y legitimidad.

**Diseno propuesto:**

- **Negotiation** como objeto con ID estable:
  - `negotiation_id`, `source_actor`, `target_actor`, `topic`, `action_type`, `status`, `opened_turn`, `deadline_turn`, `proposal`, `counteroffer`, `conditions`, `known_facts`, `resolution`, `history`
  - Estados: `draft`, `proposed`, `under_review`, `countered`, `accepted`, `rejected`, `expired`, `broken`, `fulfilled`

- **Tipos de accion:** `offer`, `request`, `demand`, `threaten`, `guarantee`, `apologize`, `forgive`

- **Tipos de termino:** `resource_transfer`, `troop_commitment`, `fleet_commitment`, `territory`, `recognition`, `non_aggression`, `mutual_defence`, `trade_concession`, `tribute_or_tithe`, `blood_debt`, `public_endorsement`, `information`, `forgiveness`, `apology`

- **Modelo de evaluacion deterministico:**
  ```
  utility = value_received - cost_of_concession - risk_of_promise
          + goal_fit + relation_modifier + legitimacy_modifier
          + fear_modifier + precedent_modifier - concession_to_other_actor
  ```

- **Resultado no binario:** `accepted`, `accepted_with_conditions`, `countered`, `rejected`, `delayed`, `misunderstood`, `leaked`, `expired`

- **Rasgos de personalidad:** `honor_bound`, `isolationist`, `expansionist`, `zealous`, `opportunist`, `pragmatic`, `vengeful`, `loyal`

- **Efectos atomicos:** `alter_relation`, `add_grievance`, `clear_grievance`, `create_debt`, `repay_debt`, `create_obligation`, `fulfill_obligation`, `break_obligation`, `alter_legitimacy`, `alter_autonomy_status`, `transfer_resource`, `commit_force`, `release_force`, `set_actor_flag`, `add_memory`, `publicize`, `start_conflict`, `propose_treaty`, `terminate_treaty`, `schedule_decision`

- **Estrategia de migracion:**
  1. Anadir modelo de negociacion y registro sin cambiar dialogo existente
  2. Representar audiencias de facciones mayores como negociaciones legacy
  3. Convertir resultados a relaciones de actor mediante adaptador
  4. Introducir audiencias de Capitulos NPC solo con el nuevo modelo
  5. Migrar cambios de `disposition` a efectos de relacion solo despues de paridad

### 11.2 `ACTORS_Y_RELACIONES.md` - Actors and Relations

**Actor politico** por encima de `eFACTION`:

| Campo | Propósito |
|-------|-----------|
| `actor_id` | ID estable unico |
| `display_name` | Nombre visible |
| `actor_type` | `chapter`, `institution`, `government`, `fleet`, `warband` |
| `faction_ref` | Valor de `eFACTION` para batallas, flotas, sprites |
| `tags` | Etiquetas semanticas (`imperial`, `astartes`, `autonomous`, `xenos`) |
| `status` | `active`, `defeated`, `exiled`, `destroyed` |
| `goals` | Lista ordenada de objetivos |
| `traits` | Modificadores comportamentales |
| `capabilities` | Valores strategicos agregados |
| `assets` | Mundos, flotas, fuerzas, recursos controlados |
| `relations` | Registros de relacion hacia otros actores |
| `memory` | Hechos persistentes |

**Registro de relacion** (bilateral):
- `opinion`, `trust`, `fear`, `debt`, `obligation`, `legitimacy`, `hostility`, `tension`, `stance`, `treaties[]`, `grievances[]`, `last_interaction_turn`

**ActorRegistry:**
- `create_actor`, `get_actor`, `find_actors_by_tag`, `get_relation`, `set_relation_dimension`, `add_fact`, `remove_actor`, `serialize_actors`, `deserialize_actors`

**Adaptador de compatibilidad:** `get_actor_for_faction(_faction_ref)`. `disposition[eFACTION]` y `faction_status[eFACTION]` siguen funcionando durante la migracion.

### 11.3 `CAPITULOS_AUTONOMOS.md`

Relacionado: Capitulos NPC con comportamiento autonomo, objetivos strategicos, diplomacia, secesion y lealtad. Cada 3-6 turnos: objetivos strategicos, logistica, propuestas de diplomacia. Una audiencia diplomatica es trigger. El jugador puede prevenir secesion mediante diplomacia.

### 11.4 `LEALTAD.md`

Conecta con diplomacia: lealtad institucional, personal, cohesion, sospecha, prestigio y honor.

---

## 12. Limitaciones y problemas del sistema actual

1. **Una sola metrica:** `disposition[]` reduce toda la relacion a un numero. No distingue confianza, miedo, deuda, obligacion, legitimidad ni hostilidad.
2. **Logica mezclada con presentacion:** `scr_dialogue.gml` contiene texto y efectos meccanicos sin separacion.
3. **No hay negociacion persistente:** Las opciones de dialogo son transitorias. No hay contraofertas, plazos, ni negociaciones que sobrevivan un turno.
4. **No hay actores politicos separados:** Dos Capitulos leales con el mismo `eFACTION` son indistinguibles politicamente.
5. **No hay tratados formales:** Solo `faction_status[]` ("Allied", "War", "Antagonism"). No hay non-aggression, mutual defence, tribute, etc.
6. **No hay memoria de hechos:** No se recuerda "el Imperium nego apoyo" o "el Capitulo X nos debe un favor".
7. **Comercio limitado:** `TradeAttempt` existe pero esta acoplado a `diplomacy` y `liscensing` de forma fragmentada.
8. **Estado de sesion disperso:** `diplomacy`, `diplo_option`, `diplo_last`, `liscensing`, `force_goodbye` viven en `obj_controller` sin encapsulacion.

---

## 13. Flujo de la diplomacia

```
1. Jugador presiona boton "Diplomacy" (ord("D")) en menu principal
   -> scr_toggle_diplomacy() -> menu = eMENU.DIPLOMACY

2. obj_controller\Draw_0.gml llama a scr_ui_diplomacy()
   -> Dibuja pantalla principal con 8 botones de faccion

3. Jugador hace clic en una faccion -> "Request Audience"
   -> obj_controller.diplomacy = _faction_enum
   -> intro_to_diplomacy(_faction_enum)
   -> scr_dialogue("intro") o scr_dialogue("hello")

4. Durante conversacion:
   - diplomacy > 0 (hablando con faccion)
   - diplomacy == -1 (hablando con personaje específico)
   - diplomacy == 10 (Chaos)
   - diplomacy == 10.1 (Daemon Emissary)

5. Acciones disponibles: Trade, Demand, Discuss, Denounce, Praise, Propose Alliance, Declare War

6. Al finalizar: exit_diplomacy_dialogue() -> scr_toggle_diplomacy() -> menu = eMENU.DEFAULT

7. Al finalizar turno: obj_turn_end\Alarm_1.gml procesa audience_stack
   -> Establece diplomacia y ejecuta dialogos pendientes
```

---

## 14. Puntos de integracion para el rework

Al implementar el rework, estos sistemas deben seguir funcionando o ser migrados:

- **Batallas y flotas:** Siguen usando `eFACTION`. El nuevo `actor.faction_ref` sirve de puente.
- **Sistema de favores (`favours.faction_leaders`):** Puede mappear a `relation.debt` o `relation.obligation`.
- **Audiencias automaticas (`Alarm_5`):** Pueden generar negociaciones del nuevo modelo.
- **Comercio (`scr_trade`):** Los trueques pueden ser terminos de negociacion (`resource_transfer`).
- **Licencias (`liscensing`):** Cruzada y reclutamiento pueden ser efectos `start_conflict` / `commit_force`.
- **Emisario del Caos:** Puede ser un actor especial con rutas de amenaza (`threaten`) y oferta (`offer`).
- **Save/load:** El `ActorRegistry` y las negociaciones deben ser serializables.
- **Localizacion:** `en.json` y `zh.json` contienen strings de diplomacia que deben conservarse.
- **Imagenes:** `datafiles/images/diplomacy/` contiene assets visuales usados por la UI.

---

## 15. Recomendaciones para el rework

1. Crear `ActorRegistry` como unico fuente de verdad de actores politicos.
2. Implementar `RelationRecord` con dimensiones multiples (opinion, trust, fear, debt, obligation, legitimacy, hostility, tension).
3. Implementar `Negotiation` como estado persistente con ID, plazo, terminos, contraofertas e historial.
4. Mantener `disposition[eFACTION]` como vista proyectada para compatibilidad legacy durante la migracion.
5. Separar reglas de negocio del dialogo: `scr_dialogue.gml` solo presenta, no decide efectos.
6. Disenar efectos atomicos idempotentes con ID de operacion unico para evitar duplicados en save/load.
7. Definir umbrales de `stance` (`allied`, `cooperative`, `cordial`, `neutral`, `strained`, `rival`, `hostile`, `at_war`) derivados de las dimensiones de relacion.

---

**Fin del documento.** Estado: referencia tecnica para rework de diplomacia.
