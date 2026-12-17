# PLAN DE IMPLEMENTACIÓN M1: Actor Identity, Schema, and Compatibility

**Fecha:** 2026-12-14  
**Estado:** Plan de implementación corregido según revisión Codex  
**Dependencias:** M0 (baseline existente) - *runner M0 omitido por sandbox*

---

## 1. RESUMEN EJECUTIVO

M1 introduce la **capa política fundamental** sin alterar comportamiento legacy visible.

**Principios rectores (según revisión Codex):**
1. `p_owner_actor` = autoridad; `p_owner` = proyección legacy solo lectura
2. `actor_id` = identidad real; `faction_ref` = solo compatibilidad legacy
3. Ownership por planeta: `system_owner_actor_id` + `planet_owner_actor_id[planet]`
4. `actor_registry_delete()` → tombstone (`destroyed`/`inactive`), no borrado real
5. `economy` en actor → reservado para M2 (struct vacío o omitido en M1)
5. `rng_state`: usar RNG global; no duplicar
6. Relations/facts/knowledge → arrays de objetos (no keys `"from|to"`)
6. Adapter: `p_owner_actor` = autoridad; `p_owner` proyección; escritura solo desde nuevo sistema

---

## 2. ARQUITECTURA DE CÓDIGO

### 2.1 Estructura de archivos

```
scripts/
├── m1_actor/
│   ├── scr_actor_registry.gml        # Registro central (CRUD + tombstones)
│   ├── scr_actor_definition.gml      # Constructor + definición datos actor
│   ├── scr_actor_persistence.gml     # Serialización/deserialización
│   └── scr_actor_queries.gml         # Consultas: get, find, filter
│
├── m1_political/
│   ├── scr_political_schema.gml      # Versionado, migración 0→1, validación
│   ├── scr_political_save.gml        # Serialización GameSave.Political
│   ├── scr_political_load.gml        # Reconstrucción + validación cross-ref
│   └── scr_political_migration.gml   # Migración schema 0→1 + legacy→v1
│
├── m1_compatibility/
│   ├── scr_compat_adapter.gml        # Adapter principal (read-first, write-new-only)
│   ├── scr_compat_disposition.gml    # disposition[] → relations (player→compat_faction)
│   ├── scr_compat_faction_status.gml # faction_status[] → legal/conflicts (read-only)
│   ├── scr_compat_ownership.gml      # p_owner_actor (autoridad) → p_owner (proyección)
│   └── scr_compat_fleets.gml         # fleet.actor_id (solo M1)
│
├── m1_territory/
│   ├── scr_territory_ownership.gml   # system/planet owner_actor_ids
│   ├── scr_territory_transfer.gml    # Transferencia atómica (solo vía territory_transfer)
│   └── scr_location_ids.gml          # IDs duraderos sistema/planeta
│
├── m1_knowledge/
│   ├── scr_fact_registry.gml         # Registro compartido (scoped keys, array)
│   ├── scr_knowledge.gml             # Conocimiento por observador (array, confidence)
│   ├── scr_relations.gml             # Relaciones dirigidas (array, 7 dims + confidence)
│   └── scr_stance.gml                # Proyección derivada (rebuildable)
│
└── m1_definitions/
    ├── scr_actor_definition_format.gml   # Formato definición NPC Chapter
    ├── scr_actor_definition_examples.gml # Player, NPC Chapter, Autoridad Imperial
    └── scr_definition_validator.gml      # Validación pre-gameplay
```

### 2.2 Integración con código existente

| Sistema legado | Punto de integración | Estrategia |
|----------------|---------------------|------------|
| `obj_controller` | Create_0, Step_0, Alarm_5 | Inicializar registry, hooks save/load |
| `scr_save` / `scr_load` | Serialización | Añadir `GameSave.Political` (orden tras `Controller`) |
| `obj_star` / planetas | Ownership | `system_owner_actor_id`, `planet_owner_actor_id[planet]` |
| `obj_en_fleet` / `obj_p_fleet` | Actor ID | Campo `actor_id` opcional (solo M1) |
| `scr_dialogue` | Diplomacia | Adapter expone projections read-only |
| `scr_income` / `scr_trade` | Economy | No tocar en M1 (reservado M5) |

---

## 3. ESPECIFICACIONES DETALLADAS (CORREGIDAS)

### 3.1 Actor Registry (`scr_actor_registry.gml`)

**Estructura de Actor (M1 - sin economy):**
```gml
actor = {
    actor_id: "player_chapter",           // string único, estable, nunca se reusa
    actor_type: "player_chapter",         // player_chapter | npc_chapter | imperial_authority | governor | fleet | institution | warband
    faction_ref: eFACTION.IMPERIUM,       // SOLO compatibilidad legacy
    display_name: "Raven Guard",          // nombre visible (localizable)
    status: "active",                     // active | inactive | destroyed | succeeded
    home_system_id: "system_deliverance", // location ID durable
    capabilities: {                       // capacidades agregadas (M1)
        military: 100,
        political: 75
    },
    relations: [],                        // array de relation IDs
    memory_fact_ids: [],                  // fact IDs conocidos
    goals: [],                            // array de goal IDs (vacío en M1)
    tags: ["loyalist", "codex_compliant"] // tags para queries
}
```

**Tombstones (no delete real):**
```gml
function actor_registry_destroy(_actor_id) {
    var _actor = actor_registry_get(_actor_id);
    if (!_actor) return false;
    _actor.status = "destroyed";  // tombstone
    _actor.destroyed_turn = turn;
    // NO borrar: relaciones, hechos, ownership mantienen referencias válidas
    return true;
}
```

### 3.2 Political Schema (`scr_political_schema.gml`)

**Ubicación en save:** `GameSave.Political` (añadido tras `Controller` en `scr_save`, antes de `EventLog`)

**Estructura `GameSave.Political`:**
```gml
political_state = {
    schema_version: 1,
    saved_at_turn: 144,
    actors: [                  // array de objetos actor
        { actor_id: "player_chapter", actor_type: "player_chapter", faction_ref: 1, display_name: "Raven Guard", status: "active", home_system_id: "system_deliverance", capabilities: {...}, relations: [], memory_fact_ids: [], goals: [], tags: [...] },
        { actor_id: "compat_imperium", actor_type: "compatibility_macro", faction_ref: 2, display_name: "Imperium", status: "active", ... }
    ],
    relations: [               // array de objetos (NO key "from|to")
        { from_actor_id: "player_chapter", to_actor_id: "compat_imperium", dimensions: {opinion: 15, trust: -10, fear: 35, respect: 60, affinity: 5, hostility: 0, tension: 45}, confidence: {opinion: 100, trust: 40, fear: 80, respect: 90, affinity: 30, hostility: 70, tension: 60}, stance: "strained", treaty_ids: [], grievance_ids: [], last_interaction_turn: 84 }
    ],
    facts: [                   // array de objetos fact
        { fact_id: "chaos_warlord_meeting", scope: "global", subject_id: "system_deliverance", confirmed: true, content: {type: "meeting", participants: ["player", "chaos_lord"]}, source_turn: 20, source_actor: "player_chapter" }
    ],
    knowledge: [               // array por observador
        { observer_id: "player_chapter", fact_id: "chaos_warlord_meeting", confidence: 80, interpretation: "hostile", last_updated: 20 }
    ],
    ownership: {               // objeto por system_id
        "system_deliverance": {
            system_id: "system_deliverance",
            system_owner_actor_id: "player_chapter",
            planet_owner_actor_id: { "Deliverance I": "player_chapter", "Deliverance II": "player_chapter" },
            planet_controller_actor_id: { "Deliverance I": "player_chapter" },
            planet_occupant_actor_id: { "Deliverance I": "player_chapter" },
            recognized_by: ["imperial_authority"],
            contested: false,
            last_transfer_turn: 140
        }
    }
}
```

**Migración 0→1 (`scr_political_migration.gml`):**
1. Detecta ausencia `political_schema_version`
2. Crea estado v1 vacío
3. Clasifica legacy save: `MIGRABLE` | `TRANSFORMADO` | `NO_SOPORTADO`
3. Mapea campos legacy via adapter (solo lectura en M1)
4. Valida cross-references post-load
5. Rechaza unknown future versions loudly

**Estado ausente en saves antiguos:** Si `GameSave.Political` no existe → crea estado v1 vacío + clasificada según fixture.

### 3.3 Compatibility Adapter (`scr_compat_adapter.gml`)

**Principio:** `p_owner_actor` = autoridad; `p_owner` = proyección legacy. **Escritura solo desde nuevo sistema.**

**Mapeo `disposition` (read-first):**
```gml
// Legacy read → adapter read (player → compat_faction)
function compat_adapter_get_disposition(_faction) {
    var _player = actor_registry_get("player_chapter");
    var _compat = actor_registry_get("compat_" + string(_faction).to_lower());
    if (_player && _compat) {
        var _rel = actor_registry_get_relation(_player.actor_id, _compat.actor_id);
        return _rel ? _rel.dimensions.opinion : 0;
    }
    return 0; // fallback legacy array si no existe relation
}

// New write → adapter write → legacy projection
function compat_adapter_set_disposition(_faction, _value) {
    var _player = actor_registry_get("player_chapter");
    var _compat = actor_registry_get("compat_" + string(_faction).to_lower());
    if (_player && _compat) {
        actor_registry_set_relation_opinion("player_chapter", "compat_" + string(_faction).to_lower(), _value);
        // Legacy projection: actualiza disposition[faction] para UI legacy
        disposition[_faction] = _value;
    }
}
```

**Mapeo `faction_status` (read-only en M1):**
```gml
function compat_adapter_get_faction_status(_faction) {
    var _compat = actor_registry_get("compat_" + string(_faction).to_lower());
    if (_compat) {
        var _player = actor_registry_get("player_chapter");
        var _rel = actor_registry_get_relation("player_chapter", _compat.actor_id);
        if (_rel) {
            // Derivar status desde relation.stance + legal_status
            return _derive_faction_status(_rel.stance, _get_legal_status(_faction));
        }
    }
    return faction_status[_faction]; // fallback legacy
}
// NO write en M1: faction_status es read-only legacy
```

**Ownership sync (p_owner_actor → p_owner projection):**
```gml
function compat_adapter_sync_ownership() {
    // Para cada sistema/planeta con p_owner_actor:
    //   p_owner[system] = actor_registry_get(system_owner_actor_id).faction_ref
    //   p_owner[planet] = actor_registry_get(planet_owner_actor_id).faction_ref
    // Solo proyección: p_owner NUNCA escribe a p_owner_actor
}
```

**No bidireccional:** Adapter NUNCA escribe a `p_owner_actor` desde `p_owner`. `territory_transfer()` es la única vía.

### 3.4 Territory (`scr_territory_ownership.gml` + `scr_territory_transfer.gml`)

**Estructura por sistema (en `GameSave.Political.ownership`):**
```gml
ownership = {
    "system_deliverance": {
        system_id: "system_deliverance",
        system_owner_actor_id: "player_chapter",
        planet_owner_actor_id: { "Deliverance I": "player_chapter", "Deliverance II": "player_chapter" },
        planet_controller_actor_id: { "Deliverance I": "player_chapter" },
        planet_occupant_actor_id: { "Deliverance I": "player_chapter" },
        recognized_by: ["imperial_authority"],
        contested: false,
        last_transfer_turn: 140
    }
}
```

**Transferencia atómica (`scr_territory_transfer.gml`):**
```gml
function territory_transfer(_system_id, _planet_index, _new_owner_actor_id, _transfer_type) {
    // _transfer_type: "capture" | "negotiated" | "ceded" | "secession"
    // 1. Valida actor existe y está activo
    // 2. Crea operation_id único: "transfer_" + turn + "_" + _system_id + "_" + _planet
    // 3. Actualiza ownership struct (system + planet arrays)
    // 4. Sincroniza p_owner[] via compat_adapter_sync_ownership()
    // 4. Genera fact "territory_transferred" + event_log
    // 5. Devuelve { success: bool, operation_id: string }
    // NO modifica p_owner directamente; solo vía p_owner_actor
}
```

**IDs duraderos (`scr_location_ids.gml`):**
- `system_id`: string estable (ej: `"system_deliverance"`), no `obj_star.id` (volátil)
- `planet_index`: 0-3 por sistema (estable dentro del sistema)

### 3.5 Facts, Knowledge, Relations (Arrays, no keys `"from|to"`)

**Fact (array en `GameSave.Political.facts`):**
```gml
{
    fact_id: "chaos_warlord_meeting",
    scope: "global",           // global | actor | location
    subject_id: "system_deliverance",
    confirmed: true,
    content: { type: "meeting", participants: ["player", "chaos_lord"] },
    source_turn: 20,
    source_actor: "player_chapter"
}
```

**Knowledge (array en `GameSave.Political.knowledge`):**
```gml
{
    observer_id: "player_chapter",
    fact_id: "chaos_warlord_meeting",
    confidence: 80,           // 0-100
    interpretation: "hostile",
    last_updated: 20
}
```

**Relation (array en `GameSave.Political.relations`):**
```gml
{
    from_actor_id: "player_chapter",
    to_actor_id: "compat_imperium",
    dimensions: {
        opinion: 15, trust: -10, fear: 35, respect: 60,
        affinity: 5, hostility: 0, tension: 45
    },
    confidence: {
        opinion: 100, trust: 40, fear: 80, respect: 90,
        affinity: 30, hostility: 70, tension: 60
    },
    stance: "strained",                    // projection rebuildable
    treaty_ids: [],
    grievance_ids: [],
    last_interaction_turn: 84
}
```

**Stance (proyección derivada):**
```gml
function relation_calculate_stance(_relation) {
    // Rebuildable: opinion + trust + respect - fear - hostility - tension
    var _score = _relation.dimensions.opinion + _relation.dimensions.trust + _relation.dimensions.respect
               - _relation.dimensions.fear - _relation.dimensions.hostility - _relation.dimensions.tension;
    if (_score > 50) return "friendly";
    if (_score > 10) return "neutral";
    if (_score > -30) return "strained";
    return "hostile";
}
```

### 3.6 Flotas (M1: solo `actor_id`)

```gml
// En obj_en_fleet / obj_p_fleet Create:
actor_id = "";  // string vacío = sin actor asignado

// strategic orders (solo M1, ejecución en M4+):
strategic_order = "none";  // none | raid | defend | escort | reinforce | withdraw | return | front_assign
```

---

## 4. PLAN DE IMPLEMENTACIÓN POR FASES (ORDEN CODEX)

### M1-A: Schema y Persistencia (Días 1-2)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| A1 | `scr_political_schema.gml` | Versionado, `GameSave.Political`, migración 0→1, validación |
| A2 | `scr_political_save.gml` | Serialización completa `GameSave.Political` |
| A3 | `scr_political_load.gml` | Deserialización + cross-ref validation post-load |
| A4 | `scr_political_migration.gml` | Migración 0→1 + clasificación legacy |

**Criterio salida:** Save/load roundtrip funciona; legacy saves sin `Political` cargan con estado v1 vacío; migración 0→1 clasifica y mapea; future versions rechazadas loudly.

### M1-B: Actor Registry (Días 3-4)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| B1 | `scr_actor_registry.gml` | CRUD + tombstones (`destroyed`/`inactive`), IDs únicos |
| B2 | `scr_actor_definition.gml` | Constructor + validation (sin economy) |
| B3 | `scr_actor_persistence.gml` | Serialize/deserialize actors (array en save) |
| B4 | `scr_actor_queries.gml` | get, find, filter, by_faction_ref |

**Criterio salida:** Actor CRUD + tombstones funciona; IDs únicos; save/load actors roundtrip; queries funcionan.

### M1-C: Location IDs + Ownership (Días 5-6)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| C1 | `scr_location_ids.gml` | IDs duraderos sistema/planeta (string estable) |
| C2 | `scr_territory_ownership.gml` | system_owner_actor_id + planet_owner_actor_id[planet] |
| C3 | `scr_territory_transfer.gml` | Transfer atómica (solo vía territory_transfer) + audit |
| C4 | `scr_compat_ownership.gml` | Sync p_owner_actor → p_owner (proyección, no bidireccional) |

**Criterio salida:** `p_owner_actor` autoridad; `p_owner` proyección; transfer atómica funciona; audit trail completo.

### M1-D: Compatibility Adapter (Días 7-8)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| D1 | `scr_compat_adapter.gml` | API central (read-first, write-new-only) |
| D2 | `scr_compat_disposition.gml` | disposition[] → relations (player→compat_faction) |
| D3 | `scr_compat_faction_status.gml` | read-only legacy (derivado de stance + legal) |
| D4 | `scr_compat_fleets.gml` | fleet.actor_id opcional |

**Criterio salida:** Legacy UI funciona via adapter read; nuevo sistema escribe via adapter; NO write legacy→nuevo; legacy arrays sync via adapter write-through.

### M1-E: Relations, Facts, Knowledge (Días 9-10)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| E1 | `scr_fact_registry.gml` | Array shared facts (scoped keys) |
| E2 | `scr_knowledge.gml` | Knowledge por observador (array, confidence 0-100) |
| E4 | `scr_relations.gml` | Array relations (7 dims + confidence, stance rebuildable) |
| E5 | `scr_stance.gml` | Proyección derivada |

**Criterio salida:** Facts/knowledge/relations CRUD + queries; aislamiento por observador; stance rebuildable.

### M1-F: Flotas (M1: solo actor_id)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| F1 | `scr_compat_fleets.gml` | Campo `actor_id` opcional en obj_en_fleet/obj_p_fleet |

**Criterio salida:** Fleet puede tener `actor_id`; legacy sin actor_id sigue funcionando.

### M1-G: Definitions + Integración (Días 11-12)

| Tarea | Archivo | Descripción |
|-------|---------|-------------|
| G1 | `scr_actor_definition_format.gml` | Formato definición NPC Chapter |
| G2 | `scr_actor_definition_examples.gml` | Player, NPC Chapter, Autoridad Imperial |
| G3 | `scr_definition_validator.gml` | Validación pre-gameplay |
| G4 | Integración `obj_controller` Create/Step/Alarm | Hooks init, save, load, turn-end |
| G5 | Integración `scr_save` / `scr_load` | Sección `GameSave.Political` (orden: tras Controller) |
| G6 | Integración `obj_star` / planetas | `system_owner_actor_id`, `planet_owner_actor_id[planet]` |
| G7 | Integración `obj_en_fleet` / `obj_p_fleet` | Campo `actor_id` opcional |

**Criterio salida:** Todo integrado; save/load funciona; legacy comportamiento inalterado; M0 runner opcional funciona si se arregla sandbox.

---

## 5. CRITERIOS DE ACEPTACIÓN M1 (CORREGIDOS)

- [ ] Dos actores con mismo `faction_ref` retienen IDs, capabilities, goals, relations distintos
- [ ] Actors, facts, knowledge, relations, ownership sobreviven save/load
- [ ] Legacy fixtures cargan via migración clasificada; no soportados fallan loud sin modificar original
- [ ] `p_owner_actor` autoridad; `p_owner` proyección; sync en transferencias atómicas
- [ ] Relaciones: 7 dimensiones + confidence independientes; stance rebuildable
- [ ] Knowledge aislado por observador; confidence 0-100
- [ ] Adapter sincroniza legacy arrays via write-through; NO bidireccional
- [ ] Legacy gameplay inalterado (UI, AI, battles, saves)
- [ ] Migración no concede/remueve recursos silenciosamente
- [ ] `actor_registry_delete()` → tombstone, no borrado real
- [ ] `economy` en actor = struct vacío (reservado M2)
- [ ] `rng_state` no duplicado (usa global)
- [ ] Relations/facts/knowledge = arrays de objetos (no keys `"from|to"`)

---

## 6. ROLLBACK Y SEGURIDAD

- Sección `GameSave.Political` ausente → build anterior la ignora
- Legacy data suficiente para correr juego sin capa política
- Adapter write-through: nuevo sistema nunca escribe directo a legacy arrays
- Migración loud fail: saves ambiguos fallan sin modificar original
- `actor_registry_delete()` → tombstone, nunca borrado real

---

## 7. ENTREGABLES

1. **Código:** 18+ scripts en `scripts/m1_*/`
2. **Documentación:** `PLAN_IMPLEMENTACION_M1.md` (este archivo)
3. **Tests:** `tools/m1_harness/` (unit + integration)
4. **Migration guide:** `M1_MIGRATION_GUIDE.md`

---

## 8. PRÓXIMO PASO

**Aprobar plan corregido → Empezar M1-A: `scr_political_schema.gml` + `scr_political_save.gml` + `scr_political_load.gml` + `scr_political_migration.gml`**