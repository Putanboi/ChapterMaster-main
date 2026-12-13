import re
import json
from collections import Counter

src_path = r"C:\Users\Putan\Documents\ChapterMaster-main\scripts\scr_income\scr_income.gml"
output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\income.json"

with open(src_path, 'r', encoding='utf-8') as f:
    content = f.read()

lines = content.split('\n')
findings = []

patterns = [
    (r'disposition\s*\[', 'disposition'),
    (r'faction_status\s*\[', 'faction_status'),
    (r'p_owner\s*\[', 'ownership'),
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
    (r'income_base\s*=', 'economy'),
    (r'income_tribute\s*=', 'economy'),
    (r'income_home\s*=', 'economy'),
    (r'income_forge\s*=', 'economy'),
    (r'income_agri\s*=', 'economy'),
    (r'income_training\s*=', 'economy'),
    (r'income_fleet\s*=', 'economy'),
    (r'income_trade\s*=', 'economy'),
    (r'obj_controller\.income_\w+', 'economy'),
    (r'obj_ini\.(fleet_type|master_name|chapter_name)', 'economy'),
    (r'p_type\s*\[', 'economy'),
    (r'p_owner\s*\[', 'ownership'),
    (r'dispo\s*\[', 'disposition'),
    (r'planet_feature_bool\s*\(', 'economy'),
    (r'determine_warp_join\s*\(', 'economy'),
    (r'training_\w+', 'economy'),
    (r'global\.(apothecary|chaplain|psyker|techmarine)_training_costs', 'economy'),
    (r'tau_stars', 'economy'),
    (r'tau_messenger', 'economy'),
    (r'owner\s*==\s*eFACTION\.\w+', 'ownership'),
    (r'dispo\s*\[', 'disposition'),
]

compiled = [(re.compile(p, re.IGNORECASE), cat) for p, cat in patterns]

with open(r"C:\Users\Putan\Documents\ChapterMaster-main\scripts\scr_income\scr_income.gml", 'r', encoding='utf-8') as f:
    content = f.read()

lines = content.split('\n')
findings = []

for i, line in enumerate(lines, 1):
    stripped = line.strip()
    if not stripped or stripped.startswith('//'):
        continue
    
    for regex, cat in compiled:
        matches = list(regex.finditer(stripped))
        if matches:
            is_write = any(kw in stripped for kw in ['=', '+=', '-=', '++', '--', 'array_push', 'array_delete', 'instance_', 'with (', 'force_goodbye', 'exit', 'scr_', 'add_', 'alter_', 'remove_', 'global.', 'obj_', 'instance_', 'alter_disposition', 'alter_dispositions', 'obj_controller.income_', 'obj_controller.tau_stars', 'obj_controller.tau_messenger'])
            tipo = 'write' if is_write else 'read'
            var_match = regex.search(stripped)
            variable = var_match.group(0) if var_match else 'unknown'
            variable = variable.strip().rstrip(';').rstrip(')').rstrip('(')
            if len(variable) > 80:
                variable = variable[:80] + '...'
            
            if cat in ['disposition', 'faction_status', 'ownership', 'loyalty']:
                clasif = 'MIGRATE' if tipo == 'write' else 'PRESERVE'
            elif cat in ['audience_effect', 'random_event', 'economy']:
                clasif = 'MIGRATE' if tipo == 'write' else 'PRESERVE'
            else:
                clasif = 'EXEMPT'
            
            findings.append({
                'archivo': 'scripts/scr_income/scr_income.gml',
                'linea': i,
                'variable': variable,
                'tipo': tipo,
                'categoria': cat,
                'clasificacion': clasif
            })

output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\income.json"
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(findings, f, separators=(',', ':'))

print('Total hallazgos: {}'.format(len(findings)))
print('Guardado en: {}'.format(output_path))

cat_counts = Counter(f['categoria'] for f in findings)
clasif_counts = Counter(f['clasificacion'] for f in findings)
print('Por categoria:', dict(cat_counts))
print('Por clasificacion:', dict(clasif_counts))