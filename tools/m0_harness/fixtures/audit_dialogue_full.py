import re
import json

# Leer el archivo fuente
src_path = r"C:\Users\Putan\Documents\ChapterMaster\scripts\scr_dialogue\scr_dialogue.gml"
with open(src_path, 'r', encoding='utf-8') as f:
    content = f.read()

lines = content.split('\n')
findings = []

# Patrones a buscar (case-insensitive)
patterns = [
    (r'disposition\s*\[', 'disposition'),
    (r'faction_status\s*\[', 'faction_status'),
    (r'p_owner\s*=', 'ownership'),
    (r'loyalty\s*=', 'loyalty'),
    (r'loyalty_hidden\s*=', 'loyalty'),
    (r'scr_random_event', 'random_event'),
    (r'alter_disposition\s*\(', 'disposition'),
    (r'alter_dispositions\s*\(', 'disposition'),
    (r'scr_event_log\s*\(', 'audience_effect'),
    (r'scr_alert\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'add_diplomacy_option\s*\(', 'audience_effect'),
    (r'force_goodbye\s*=', 'audience_effect'),
    (r'faction_status\s*\[\s*\w+\s*\]\s*=', 'faction_status'),
    (r'diplomacy\s*=', 'audience_effect'),
    (r'turns_ignored\s*\[', 'audience_effect'),
    (r'annoyed\s*\[', 'audience_effect'),
    (r'known\s*\[', 'audience_effect'),
    (r'chaos_rating\s*=', 'audience_effect'),
    (r'event_log\s*=', 'audience_effect'),
    (r'complex_event\s*=', 'audience_effect'),
    (r'combat\s*=', 'audience_effect'),
    (r'cooldown\s*=', 'audience_effect'),
    (r'menu\s*=', 'audience_effect'),
    (r'instance_activate_all\s*\(', 'audience_effect'),
    (r'instance_destroy\s*\(', 'audience_effect'),
    (r'remove_star_problem\s*\(', 'audience_effect'),
    (r'array_push\s*\(.*useful_info', 'audience_effect'),
    (r'array_delete\s*\(', 'audience_effect'),
    (r'scr_chaos_alliance_test\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'hunt_player_serfs\s*\(', 'audience_effect'),
    (r'alter_dispositions\s*\(', 'disposition'),
    (r'faction_status\s*\[\s*\w+\s*\]\s*=\s*"War"', 'faction_status'),
    (r'global\.defeat\s*=', 'audience_effect'),
    (r'obj_controller\.alarm\s*\[', 'audience_effect'),
    (r'obj_ncombat\.', 'audience_effect'),
    (r'obj_ini\.penitent', 'loyalty'),
    (r'obj_controller\.penitent', 'loyalty'),
    (r'obj_ini\.chaos_rating', 'audience_effect'),
    (r'with\s*\(obj_star\)', 'audience_effect'),
    (r'with\s*\(obj_ground_mission\)', 'audience_effect'),
    (r'with\s*\(obj_ncombat\)', 'audience_effect'),
    (r'instance_deactivate_all_safe', 'audience_effect'),
    (r'instance_activate_object', 'audience_effect'),
    (r'instance_activate_all', 'audience_effect'),
]

# Compilar regexes
compiled = [(re.compile(p, re.IGNORECASE), cat) for p, cat in patterns]

for i, line in enumerate(lines, 1):
    stripped = line.strip()
    if not stripped or stripped.startswith('//'):
        continue
    
    for regex, cat in compiled:
        matches = list(regex.finditer(stripped))
        if matches:
            # Determinar tipo: write vs read
            is_write = any(kw in stripped for kw in ['=', '+=', '-=', '++', '--', 'array_push', 'array_delete', 'instance_', 'with (', 'force_goodbye', 'exit', 'scr_', 'add_', 'alter_', 'remove_', 'global.', 'obj_', 'instance_', 'alter_disposition', 'alter_dispositions'])
            tipo = "write" if is_write else "read"
            
            # Extraer variable aproximada
            var_match = regex.search(stripped)
            variable = var_match.group(0) if var_match else "unknown"
            # Limpiar variable
            variable = variable.strip().rstrip(';').rstrip(')').rstrip('(')
            if len(variable) > 80:
                variable = variable[:80] + "..."
            
            # Clasificación
            if cat in ['disposition', 'faction_status', 'ownership', 'loyalty']:
                if tipo == "write":
                    clasif = "MIGRATE"
                else:
                    clasif = "PRESERVE"
            elif cat in ['audience_effect', 'random_event']:
                clasif = "REPLACE_LATER"
            else:
                clasif = "EXEMPT"
            
            findings.append({
                "archivo": "scripts/scr_dialogue/scr_dialogue.gml",
                "linea": i,
                "variable": variable,
                "tipo": tipo,
                "categoria": cat,
                "clasificacion": clasif
            })

# Guardar JSON
output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\dialogue.json"
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(findings, f, separators=(',', ':'))

print(f"Total hallazgos: {len(findings)}")
print(f"Guardado en: {output_path}")

# Resumen por categoría
from collections import Counter
cat_counts = Counter(f["categoria"] for f in findings)
clasif_counts = Counter(f["clasificacion"] for f in findings)
print("\nPor categoría:", dict(cat_counts))
print("Por clasificación:", dict(clasif_counts))