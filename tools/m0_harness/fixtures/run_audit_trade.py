import re
import json
from collections import Counter

src_path = r"C:\Users\Putan\Documents\ChapterMaster-main\scripts\scr_trade\scr_trade.gml"
output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\trade.json"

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
    (r'obj_controller\.requisition', 'economy'),
    (r'obj_controller\.gene_seed', 'economy'),
    (r'obj_controller\.gene_seed', 'economy'),
    (r'obj_controller\.gene_sold', 'economy'),
    (r'obj_controller\.gene_xeno', 'economy'),
    (r'obj_controller\.stc_wargear_un', 'economy'),
    (r'obj_controller\.stc_vehicles_un', 'economy'),
    (r'obj_controller\.stc_ships_un', 'economy'),
    (r'obj_controller\.info_chips', 'economy'),
    (r'obj_controller\.requisition', 'economy'),
    (r'obj_controller\.disposition', 'disposition'),
    (r'obj_controller\.trade_chip', 'economy'),
    (r'obj_controller\.trade_gene', 'economy'),
    (r'obj_controller\.trade_info', 'economy'),
    (r'obj_controller\.trade_req', 'economy'),
    (r'obj_controller\.disposition', 'disposition'),
    (r'obj_controller\.liscensing', 'economy'),
    (r'obj_controller\.recruiting_worlds_bought', 'economy'),
    (r'obj_controller\.repair_ships', 'economy'),
    (r'obj_controller\.trading', 'economy'),
    (r'obj_controller\.trading_artifact', 'economy'),
    (r'obj_controller\.chaos_rating', 'economy'),
    (r'obj_controller\.useful_info', 'economy'),
    (r'edit_faction_favour\s*\(', 'audience_effect'),
    (r'has_faction_favour\s*\(', 'audience_effect'),
    (r'roll_dice_chapter\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'relationship_hostility_matrix\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'edit_faction_favour\s*\(', 'audience_effect'),
    (r'has_faction_favour\s*\(', 'audience_effect'),
    (r'faction_status\s*\[\s*\w+\s*\]\s*=', 'faction_status'),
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
    (r'obj_controller\.', 'economy'),
    (r'p_owner\s*\[', 'ownership'),
    (r'dispo\s*\[', 'disposition'),
    (r'p_type\s*\[', 'economy'),
    (r'p_feature\s*\[', 'economy'),
    (r'planet_feature_bool\s*\(', 'economy'),
    (r'obj_ini\.', 'economy'),
    (r'obj_star\.', 'economy'),
    (r'trade_\w+', 'economy'),
    (r'relative_trade_values', 'economy'),
    (r'demand_options', 'economy'),
    (r'offer_options', 'economy'),
    (r'trade_likely', 'economy'),
    (r'deal_chance', 'economy'),
    (r'their_worth', 'economy'),
    (r'my_worth', 'economy'),
    (r'trade_chip', 'economy'),
    (r'trade_gene', 'economy'),
    (r'trade_info', 'economy'),
    (r'trade_req', 'economy'),
    (r'information_value', 'economy'),
    (r'their_worth', 'economy'),
    (r'my_worth', 'economy'),
    (r'trade_chip', 'economy'),
    (r'trade_gene', 'economy'),
    (r'trade_info', 'economy'),
    (r'trade_req', 'economy'),
]

compiled = [(re.compile(p, re.IGNORECASE), cat) for p, cat in patterns]

with open(r"C:\Users\Putan\Documents\ChapterMaster-main\scripts\scr_trade\scr_trade.gml", 'r', encoding='utf-8') as f:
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
            is_write = any(kw in stripped for kw in ['=', '+=', '-=', '++', '--', 'array_push', 'array_delete', 'instance_', 'with (', 'force_goodbye', 'exit', 'scr_', 'add_', 'alter_', 'remove_', 'global.', 'obj_', 'instance_', 'alter_disposition', 'alter_dispositions', 'obj_controller.', 'edit_faction_favour', 'has_faction_favour', 'roll_dice_chapter', 'scr_dialogue', 'scr_loyalty', 'relationship_hostility_matrix', 'scr_quest', 'scr_dialogue', 'scr_add_man', 'scr_add_vehicle', 'scr_add_artifact', 'scr_add_item', 'scr_company_order', 'scr_quest', 'scr_dialogue', 'scr_loyalty', 'edit_faction_favour', 'has_faction_favour'])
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
                'archivo': 'scripts/scr_trade/scr_trade.gml',
                'linea': i,
                'variable': variable,
                'tipo': tipo,
                'categoria': cat,
                'clasificacion': clasif
            })

output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\trade.json"
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(findings, f, separators=(',', ':'))

print('Total hallazgos: {}'.format(len(findings)))
print('Guardado en: {}'.format(output_path))

cat_counts = Counter(f['categoria'] for f in findings)
clasif_counts = Counter(f['clasificacion'] for f in findings)
print('Por categoria:', dict(cat_counts))
print('Por clasificacion:', dict(clasif_counts))