import re, json
from collections import Counter

src = r"C:\Users\Putan\Documents\ChapterMaster-main\objects\obj_controller\Step_0.gml"
dst = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\controller_step.json"

with open(src, 'r', encoding='utf-8') as f:
    lines = f.read().split('\n')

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
    (r'income_home\s*=', 'economy'),
    (r'income_forge\s*=', 'economy'),
    (r'income_agri\s*=', 'economy'),
    (r'income_training\s*=', 'economy'),
    (r'income_fleet\s*=', 'economy'),
    (r'income_trade\s*=', 'economy'),
    (r'income_tribute\s*=', 'economy'),
    (r'income\s*=', 'economy'),
    (r'requisition\s*[+=]', 'economy'),
    (r'gene_seed\s*[+=]', 'economy'),
    (r'gene_sold\s*[+=]', 'economy'),
    (r'gene_xeno\s*[+=]', 'economy'),
    (r'stc_wargear_un\s*[+=]', 'economy'),
    (r'stc_vehicles_un\s*[+=]', 'economy'),
    (r'stc_ships_un\s*[+=]', 'economy'),
    (r'info_chips\s*[+=]', 'economy'),
    (r'trade_chip', 'economy'),
    (r'trade_gene', 'economy'),
    (r'trade_info', 'economy'),
    (r'trade_req', 'economy'),
    (r'liscensing\s*[+=]', 'economy'),
    (r'recruiting_worlds_bought\s*[+=]', 'economy'),
    (r'repair_ships\s*[+=]', 'economy'),
    (r'trading\s*[+=]', 'economy'),
    (r'trading_artifact\s*[+=]', 'economy'),
    (r'chaos_rating\s*[+=]', 'audience_effect'),
    (r'demanding\s*[+=]', 'audience_effect'),
    (r'play_time\s*[+=]', 'economy'),
    (r'turn\s*[+=]', 'economy'),
    (r'marines\s*[+=]', 'economy'),
    (r'chapter_name', 'economy'),
    (r'sector_name', 'economy'),
    (r'faction_leader', 'economy'),
    (r'faction_title', 'economy'),
    (r'faction\[', 'economy'),
    (r'faction_gender', 'economy'),
    (r'faction_status\s*\[', 'faction_status'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_income\s*\(', 'economy'),
    (r'scr_trade\s*\(', 'economy'),
    (r'scr_end_turn\s*\(', 'economy'),
    (r'scr_zoom_keys\s*\(', 'economy'),
    (r'scr_ui_formation_bars\s*\(', 'economy'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_alert\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_popup\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_gov_disp\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_vehicle_count\s*\(', 'economy'),
    (r'scr_vehicle_order\s*\(', 'economy'),
    (r'destroy_vehicle\s*\(', 'economy'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_gov_disp\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_vehicle_count\s*\(', 'economy'),
    (r'scr_vehicle_order\s*\(', 'economy'),
    (r'destroy_vehicle\s*\(', 'economy'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_gov_disp\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_vehicle_count\s*\(', 'economy'),
    (r'scr_vehicle_order\s*\(', 'economy'),
    (r'destroy_vehicle\s*\(', 'economy'),
]

compiled = [(re.compile(p, re.IGNORECASE), cat) for p, cat in patterns]
content = open(r"C:\Users\Putan\Documents\ChapterMaster-main\objects\obj_controller\Step_0.gml", 'r', encoding='utf-8').read()
lines = content.split('\n')
findings = []

for i, line in enumerate(lines, 1):
    s = line.strip()
    if not s or s.startswith('//'): continue
    for regex, cat in compiled:
        if regex.search(s):
            is_write = any(kw in s for kw in ['=', '+=', '-=', '++', '--', 'array_push', 'array_delete', 'instance_', 'with (', 'force_goodbye', 'exit', 'scr_', 'add_', 'alter_', 'remove_', 'global.', 'obj_', 'instance_'])
            tipo = 'write' if is_write else 'read'
            m = regex.search(s)
            var = (m.group(0) if m else 'unknown').strip().rstrip(';).(')
            if len(var) > 80: var = var[:80] + '...'
            if cat in ['disposition', 'faction_status', 'ownership', 'loyalty']:
                clasif = 'MIGRATE' if tipo == 'write' else 'PRESERVE'
            elif cat in ['audience_effect', 'random_event', 'economy']:
                clasif = 'MIGRATE' if tipo == 'write' else 'PRESERVE'
            else:
                clasif = 'EXEMPT'
            findings.append({'archivo': 'objects/obj_controller/Step_0.gml', 'linea': i, 'variable': var, 'tipo': tipo, 'categoria': cat, 'clasificacion': clasif})

# dedup
seen = set()
uniq = []
for f in findings:
    k = (f['linea'], f['variable'], f['categoria'])
    if k not in seen:
        seen.add(k)
        uniq.append(f)

out = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\controller_step.json"
json.dump(uniq, open(out, 'w', encoding='utf-8'), separators=(',', ':'))
print(f"Total: {len(findings)} -> Unicos: {len(uniq)} -> {out}")
from collections import Counter
print("Cats:", dict(Counter(f['categoria'] for f in uniq)))
print("Class:", dict(Counter(f['clasificacion'] for f in uniq)))