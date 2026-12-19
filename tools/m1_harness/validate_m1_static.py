"""Static validation harness for the M1 political layer.

No GameMaker/Igor compiler is available in this environment, so this script
verifies asset registration, required functions, key invariants, and file
hygiene. Runtime checks live in runtime_smoke_checks.md and must be run in
GameMaker after a rebuild.
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

REQUIRED_SCRIPTS = [
    "scr_political_schema",
    "scr_political_save",
    "scr_political_load",
    "scr_political_migration",
    "scr_actor_definition",
    "scr_actor_registry",
    "scr_actor_persistence",
    "scr_actor_queries",
    "scr_actor_definition_format",
    "scr_actor_definition_examples",
    "scr_definition_validator",
    "scr_location_ids",
    "scr_territory_ownership",
    "scr_territory_transfer",
    "scr_compat_ownership",
    "scr_compat_adapter",
    "scr_compat_disposition",
    "scr_compat_faction_status",
    "scr_compat_fleets",
    "scr_fact_registry",
    "scr_knowledge",
    "scr_relations",
    "scr_stance",
    "scr_new_game_seed",
    "scr_political_hooks",
]

REQUIRED_FUNCTIONS = {
    "scripts/scr_actor_definition_format/scr_actor_definition_format.gml": [
        "actor_definition_format_fields",
        "actor_definition_format_npc_chapter",
    ],
    "scripts/scr_actor_definition_examples/scr_actor_definition_examples.gml": [
        "actor_definition_example_player",
        "actor_definition_example_npc_chapter",
        "actor_definition_example_imperial_authority",
    ],
    "scripts/scr_definition_validator/scr_definition_validator.gml": [
        "definition_validate",
        "definition_validate_many",
        "definition_validate_examples",
    ],
    "scripts/scr_new_game_seed/scr_new_game_seed.gml": [
        "_new_game_seed_resolve_home_system",
        "_new_game_seed_seed_home_ownership",
        "new_game_seed_init",
    ],
    "scripts/scr_territory_transfer/scr_territory_transfer.gml": [
        "territory_transfer",
        "territory_transfer_operation_id",
        "territory_transfer_fact_exists",
    ],
    "scripts/scr_compat_adapter/scr_compat_adapter.gml": [
        "compat_adapter_init",
        "compat_adapter_sync_all",
        "compat_adapter_get_disposition",
        "compat_adapter_set_disposition",
    ],
    "scripts/scr_compat_ownership/scr_compat_ownership.gml": [
        "compat_adapter_set_planet_owner",
        "compat_adapter_import_legacy_ownership",
    ],
    "scripts/scr_compat_fleets/scr_compat_fleets.gml": [
        "compat_fleets_get_actor",
        "compat_fleets_set_actor",
        "compat_fleets_get_order",
        "compat_fleets_set_order",
    ],
    "scripts/scr_political_hooks/scr_political_hooks.gml": [
        "political_turn_end_hook",
    ],
}

REQUIRED_DOCS = [
    "PROPUESTA BADAB/M1_MIGRATION_GUIDE.md",
    "PROPUESTA BADAB/INFORME POST IMPLEMENTACION/INFORME_M1F.md",
    "PROPUESTA BADAB/INFORME POST IMPLEMENTACION/INFORME_M1G.md",
    "tools/m1_harness/README.md",
]

ERRORS: list[str] = []
CHECKS = 0


def check(condition: bool, message: str) -> None:
    global CHECKS
    CHECKS += 1
    if not condition:
        ERRORS.append(message)


def read(relative: str) -> str:
    return (ROOT / relative).read_text(encoding="utf-8")


def function_body(source: str, name: str) -> str:
    match = re.search(rf"function\s+{re.escape(name)}\s*\([^)]*\)\s*\{{", source)
    if match is None:
        return ""
    depth = 0
    for index in range(match.end() - 1, len(source)):
        char = source[index]
        if char == "{":
            depth += 1
        elif char == "}":
            depth -= 1
            if depth == 0:
                return source[match.start():index + 1]
    return ""


def main() -> int:
    yyp_text = read("ChapterMaster.yyp")
    yyp = json.loads(re.sub(r",(\s*[}\]])", r"\1", yyp_text))
    resources = yyp["resources"]
    entries = [entry["id"]["name"] for entry in resources]
    entry_set = set(entries)

    for name in REQUIRED_SCRIPTS:
        gml_path = ROOT / "scripts" / name / f"{name}.gml"
        yy_path = ROOT / "scripts" / name / f"{name}.yy"
        check(gml_path.exists(), f"missing gml: {gml_path}")
        check(yy_path.exists(), f"missing yy: {yy_path}")
        check(entries.count(name) == 1, f"yyp entry count for {name}: {entries.count(name)}")

    for relative, functions in REQUIRED_FUNCTIONS.items():
        check((ROOT / relative).exists(), f"missing file: {relative}")
        if not (ROOT / relative).exists():
            continue
        source = read(relative)
        for function in functions:
            check(
                re.search(rf"\bfunction\s+{re.escape(function)}\s*\(", source) is not None,
                f"missing function {function} in {relative}",
            )

    for relative in REQUIRED_DOCS:
        check((ROOT / relative).exists(), f"missing deliverable: {relative}")

    for forbidden in ["fix_alarm5.py", "fix_conflicts.py", "fix_step0_v2.py"]:
        check(not (ROOT / forbidden).exists(), f"temporary file still present: {forbidden}")

    seed = read("scripts/scr_new_game_seed/scr_new_game_seed.gml")
    check("system_terra" not in seed, "seed still references phantom system_terra")
    check("territory_ownership_get(_home_system).system_owner_actor_id = _player_id;" in seed,
          "seed does not assign the player as home system owner")
    check("_new_game_seed_seed_home_ownership(_home_system, _player_id);" in seed,
          "seed does not seed ownership from the live home star")
    check("compat_adapter_import_legacy_ownership();" in seed,
          "new-game seed does not import ownership for every live star")

    adapter = read("scripts/scr_compat_adapter/scr_compat_adapter.gml")
    init_body = function_body(adapter, "compat_adapter_init")
    check("compat_adapter_sync_all_ownership()" in init_body, "compat_adapter_init must sync ownership")
    check("compat_adapter_sync_all()" not in init_body, "compat_adapter_init must not call sync_all")

    disposition = read("scripts/scr_compat_disposition/scr_compat_disposition.gml")
    set_body = function_body(disposition, "compat_disposition_set")
    check("compat_faction_status_project" not in set_body,
          "compat_disposition_set must not overwrite legacy faction_status")
    mapper_body = function_body(disposition, "_compat_disposition_map_legacy_to_relation")
    check("_relation.dimensions" in mapper_body and "political_relation_default_dimensions" not in mapper_body,
          "disposition mapper resets non-legacy dimensions")

    transfer = read("scripts/scr_territory_transfer/scr_territory_transfer.gml")
    check("fact_registry_create({" in transfer, "territory_transfer must use fact_registry_create")
    check("fact_registry_destroy(_fact_id);" in transfer,
          "territory_transfer rollback must use fact_registry_destroy")
    check("array_push(political_state_get().facts" not in transfer,
          "territory_transfer still mutates facts without assign-back")

    ownership_write_pattern = re.compile(r"\bp_owner\s*\[[^\]]+\]\s*=(?!=)")
    ownership_writer_files = []
    for source_path in list((ROOT / "objects").rglob("*.gml")) + list((ROOT / "scripts").rglob("*.gml")):
        if source_path.as_posix().endswith("scripts/scr_compat_ownership/scr_compat_ownership.gml"):
            continue
        source_text = source_path.read_text(encoding="utf-8")
        if ownership_write_pattern.search(source_text):
            ownership_writer_files.append(str(source_path.relative_to(ROOT)))
    check(
        not ownership_writer_files,
        "legacy p_owner writes bypass compat_adapter_set_planet_owner: "
        + ", ".join(ownership_writer_files),
    )

    schema = read("scripts/scr_political_schema/scr_political_schema.gml")
    check("legal_status" in schema and "relation_legal_statuses()" in schema,
          "schema must validate optional relation legal_status")

    faction_status = read("scripts/scr_compat_faction_status/scr_compat_faction_status.gml")
    derive_body = function_body(faction_status, "_compat_faction_status_derive")
    check('_legal_status == "recognized"' in derive_body and 'return "Allied";' in derive_body,
          "recognized legal status must preserve the Allied baseline")
    check('_legal_status == "hostile"' in derive_body and 'return "War";' in derive_body,
          "hostile legal status must preserve the War baseline")

    saveload_create = read("objects/obj_saveload/Create_0.gml")
    check("political_save_write" not in saveload_create,
          "obj_saveload Create must not eagerly write political state")

    for fleet_path in ["objects/obj_p_fleet/Create_0.gml", "objects/obj_en_fleet/Create_0.gml"]:
        fleet_create = read(fleet_path)
        check('actor_id = "";' in fleet_create, f"{fleet_path} must initialize actor_id")
        check('strategic_order = "none";' in fleet_create,
              f"{fleet_path} must initialize strategic_order")

    alarm1 = read("objects/obj_controller/Alarm_1.gml")
    alarm2 = read("objects/obj_controller/Alarm_2.gml")
    check("player_home_star = _player_star;" in alarm1,
          "Alarm_1 must capture the generated player home star")
    check("location_resolve_system_id(player_home_star)" in alarm2,
          "Alarm_2 must pass the real home system to the seed")
    check("if (global.settings.autosave)" in alarm2,
          "Alarm_2 must preserve the legacy autosave gate")

    alarm5 = read("objects/obj_controller/Alarm_5.gml")
    check("political_turn_end_hook();" in alarm5,
          "Alarm_5 must run the M1 political turn-end hook")

    root_agents = read("AGENTS.md")
    docs_agents = read("docs/AGENTS.md")
    check("Don't try to create new `.yy` files" not in root_agents,
          "root AGENTS.md still contradicts docs/.yy guidance")
    check("Always try to create new `.yy` files" in docs_agents,
          "docs/AGENTS.md lost the canonical .yy guidance")

    m1_files = [
        ROOT / "scripts" / name / f"{name}.gml" for name in REQUIRED_SCRIPTS
    ] + [
        ROOT / relative for relative in [
            "objects/obj_controller/Alarm_1.gml",
            "objects/obj_controller/Alarm_2.gml",
            "objects/obj_controller/Create_0.gml",
            "objects/obj_saveload/Create_0.gml",
        ]
    ]
    for path in m1_files:
        if not path.exists():
            continue
        data = path.read_bytes()
        check(all(byte < 128 for byte in data), f"non-ASCII byte in {path}")
        check(b"\r\n" not in data, f"CRLF line endings in {path}")
        check(b"\t" not in data, f"tab character in {path}")
        check(data.endswith(b"\n"), f"missing final newline in {path}")

    if ERRORS:
        print(f"M1 STATIC CONTRACT: FAIL ({len(ERRORS)} errors, {CHECKS} checks)")
        for error in ERRORS:
            print(f"- {error}")
        return 1

    print(f"M1 STATIC CONTRACT: PASS ({CHECKS} checks)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
