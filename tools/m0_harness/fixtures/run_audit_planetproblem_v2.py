import re
import json
from collections import Counter

src_path = r"C:\Users\Putan\Documents\ChapterMaster-main\scripts\PlanetProblem\PlanetProblem.gml"
output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\planetproblem.json"

with open(src_path, 'r', encoding='utf-8') as f:
    content = f.read()

lines = content.split('\n')
findings = []

# Patrones MÁS ESPECÍFICOS para evitar duplicados
patterns = [
    # Disposition writes/reads específicas
    (r'p_data\.add_disposition\s*\(', 'disposition'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'alter_disposition\s*\(', 'disposition'),
    (r'alter_dispositions\s*\(', 'disposition'),
    (r'obj_controller\.disposition\s*\[', 'disposition'),
    (r'disposition\s*\[', 'disposition'),
    
    # Faction status
    (r'faction_status\s*\[\s*\w+\s*\]\s*=', 'faction_status'),
    (r'faction_status\s*\[', 'faction_status'),
    
    # Ownership
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.current_owner', 'ownership'),
    (r'p_owner\s*\[', 'ownership'),
    (r'p_owner\s*=', 'ownership'),
    
    # Loyalty
    (r'obj_controller\.loyalty\s*=', 'loyalty'),
    (r'obj_controller\.loyalty_hidden\s*=', 'loyalty'),
    (r'loyalty\s*=', 'loyalty'),
    (r'loyalty_hidden\s*=', 'loyalty'),
    (r'_unit\.alter_loyalty\s*\(', 'loyalty'),
    (r'_unit\.edit_corruption\s*\(', 'loyalty'),
    (r'_unit\.update_loyalty\s*\(', 'loyalty'),
    
    # Economy - p_data methods
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.edit_pdf\s*\(', 'economy'),
    (r'p_data\.edit_guardsmen\s*\(', 'economy'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.delete_feature\s*\(', 'economy'),
    (r'p_data\.alter_fortification\s*\(', 'economy'),
    (r'p_data\.get_features\s*\(', 'economy'),
    (r'p_data\.has_feature\s*\(', 'economy'),
    (r'p_data\.recruit_pdf\s*\(', 'economy'),
    (r'p_data\.corruption', 'economy'),
    (r'p_data\.population_influences', 'economy'),
    (r'p_data\.current_owner', 'ownership'),
    (r'p_data\.guardsmen', 'economy'),
    (r'p_data\.player_forces', 'economy'),
    
    # obj_controller economy
    (r'obj_controller\.requisition\s*[+=]', 'economy'),
    (r'obj_controller\.requisition', 'economy'),
    (r'obj_controller\.loyalty\s*[+=]', 'loyalty'),
    (r'obj_controller\.loyalty_hidden\s*[+=]', 'loyalty'),
    (r'obj_controller\.turns_ignored\s*\[', 'audience_effect'),
    (r'obj_controller\.disposition\s*\[', 'disposition'),
    (r'obj_controller\.demanding', 'audience_effect'),
    
    # scr_* function calls (audience_effect)
    (r'scr_event_log\s*\(', 'audience_effect'),
    (r'scr_alert\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_popup\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_popup\s*\(', 'audience_effect'),
    (r'scr_event_log\s*\(', 'audience_effect'),
    (r'scr_alert\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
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
    
    # p_data methods
    (r'p_data\.add_disposition\s*\(', 'disposition'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.edit_pdf\s*\(', 'economy'),
    (r'p_data\.edit_guardsmen\s*\(', 'economy'),
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.delete_feature\s*\(', 'economy'),
    (r'p_data\.alter_fortification\s*\(', 'economy'),
    (r'p_data\.get_features\s*\(', 'economy'),
    (r'p_data\.has_feature\s*\(', 'economy'),
    (r'p_data\.recruit_pdf\s*\(', 'economy'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.edit_pdf\s*\(', 'economy'),
    (r'p_data\.edit_guardsmen\s*\(', 'economy'),
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    
    # obj_controller writes
    (r'obj_controller\.requisition\s*[+=]', 'economy'),
    (r'obj_controller\.loyalty\s*[+=]', 'loyalty'),
    (r'obj_controller\.loyalty_hidden\s*[+=]', 'loyalty'),
    (r'obj_controller\.turns_ignored\s*\[', 'audience_effect'),
    (r'obj_controller\.disposition\s*\[', 'disposition'),
    (r'obj_controller\.demanding', 'audience_effect'),
    (r'obj_controller\.chaos_rating', 'audience_effect'),
    
    # alter_disposition
    (r'alter_disposition\s*\(', 'disposition'),
    (r'alter_dispositions\s*\(', 'disposition'),
    
    # scr_* calls
    (r'scr_event_log\s*\(', 'audience_effect'),
    (r'scr_alert\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_popup\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
    (r'scr_vehicle_count\s*\(', 'economy'),
    (r'scr_vehicle_order\s*\(', 'economy'),
    (r'destroy_vehicle\s*\(', 'economy'),
    (r'scr_gov_disp\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
    
    # p_data methods
    (r'p_data\.add_disposition\s*\(', 'disposition'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.edit_pdf\s*\(', 'economy'),
    (r'p_data\.edit_guardsmen\s*\(', 'economy'),
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.delete_feature\s*\(', 'economy'),
    (r'p_data\.alter_fortification\s*\(', 'economy'),
    (r'p_data\.get_features\s*\(', 'economy'),
    (r'p_data\.has_feature\s*\(', 'economy'),
    (r'p_data\.recruit_pdf\s*\(', 'economy'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.edit_pdf\s*\(', 'economy'),
    (r'p_data\.edit_guardsmen\s*\(', 'economy'),
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    
    # obj_ncombat
    (r'obj_ncombat\.defeat', 'audience_effect'),
    (r'obj_ncombat\.threat', 'audience_effect'),
    (r'obj_ncombat\.leader', 'audience_effect'),
    (r'obj_ncombat\.enemy', 'audience_effect'),
    (r'obj_ncombat\.battle_special', 'audience_effect'),
    (r'obj_ncombat\.battle_object', 'audience_effect'),
    (r'obj_ncombat\.battle_loc', 'audience_effect'),
    (r'obj_ncombat\.battle_id', 'audience_effect'),
    (r'obj_ncombat\.special_feature', 'audience_effect'),
    (r'obj_ncombat\.dropping', 'audience_effect'),
    (r'obj_ncombat\.attacking', 'audience_effect'),
    (r'obj_ncombat\.local_forces', 'audience_effect'),
    
    # obj_turn_end
    (r'obj_turn_end\.add_battle\s*\(', 'audience_effect'),
    (r'obj_turn_end\.battle_opponent\s*\[', 'audience_effect'),
    (r'obj_turn_end\.battles\s*\[', 'audience_effect'),
    (r'obj_turn_end\.battle_opponent\s*\[', 'audience_effect'),
    
    # p_data fields
    (r'p_data\.corruption', 'economy'),
    (r'p_data\.population_influences', 'economy'),
    (r'p_data\.current_owner', 'ownership'),
    (r'p_data\.guardsmen', 'economy'),
    (r'p_data\.player_forces', 'economy'),
    (r'p_data\.name\(\)', 'economy'),
    (r'p_data\.add_disposition\s*\(', 'disposition'),
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    (r'p_data\.delete_feature\s*\(', 'economy'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.alter_fortification\s*\(', 'economy'),
    (r'p_data\.get_features\s*\(', 'economy'),
    (r'p_data\.has_feature\s*\(', 'economy'),
    (r'p_data\.recruit_pdf\s*\(', 'economy'),
    (r'p_data\.player_forces', 'economy'),
    (r'p_data\.add_forces\s*\(', 'economy'),
    (r'p_data\.edit_pdf\s*\(', 'economy'),
    (r'p_data\.edit_guardsmen\s*\(', 'economy'),
    (r'p_data\.set_new_owner\s*\(', 'ownership'),
    (r'p_data\.set_player_disposition\s*\(', 'disposition'),
    
    # General patterns
    (r'alter_disposition\s*\(', 'disposition'),
    (r'alter_dispositions\s*\(', 'disposition'),
    (r'obj_controller\.requisition\s*[+=]', 'economy'),
    (r'obj_controller\.loyalty\s*[+=]', 'loyalty'),
    (r'obj_controller\.loyalty_hidden\s*[+=]', 'loyalty'),
    (r'obj_controller\.turns_ignored\s*\[', 'audience_effect'),
    (r'obj_controller\.disposition\s*\[', 'disposition'),
    (r'obj_controller\.demanding', 'audience_effect'),
    (r'obj_controller\.chaos_rating', 'audience_effect'),
    (r'obj_controller\.gene_seed', 'economy'),
    (r'obj_controller\.gene_sold', 'economy'),
    (r'obj_controller\.gene_xeno', 'economy'),
    (r'obj_controller\.stc_wargear_un', 'economy'),
    (r'obj_controller\.stc_vehicles_un', 'economy'),
    (r'obj_controller\.stc_ships_un', 'economy'),
    (r'obj_controller\.info_chips', 'economy'),
    (r'obj_controller\.trade_chip', 'economy'),
    (r'obj_controller\.trade_gene', 'economy'),
    (r'obj_controller\.trade_info', 'economy'),
    (r'obj_controller\.trade_req', 'economy'),
    (r'obj_controller\.liscensing', 'economy'),
    (r'obj_controller\.recruiting_worlds_bought', 'economy'),
    (r'obj_controller\.repair_ships', 'economy'),
    (r'obj_controller\.trading', 'economy'),
    (r'obj_controller\.trading_artifact', 'economy'),
    (r'obj_controller\.useful_info', 'economy'),
    (r'obj_controller\.chaos_rating', 'audience_effect'),
    (r'obj_controller\.turns_ignored\s*\[', 'audience_effect'),
    (r'obj_controller\.demanding', 'audience_effect'),
    
    # scr_* calls
    (r'scr_event_log\s*\(', 'audience_effect'),
    (r'scr_alert\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_popup\s*\(', 'audience_effect'),
    (r'scr_quest\s*\(', 'audience_effect'),
    (r'scr_add_man\s*\(', 'audience_effect'),
    (r'scr_add_vehicle\s*\(', 'audience_effect'),
    (r'scr_add_item\s*\(', 'audience_effect'),
    (r'scr_company_order\s*\(', 'audience_effect'),
    (r'scr_add_artifact\s*\(', 'audience_effect'),
    (r'scr_loyalty\s*\(', 'loyalty'),
    (r'scr_toggle_manage\s*\(', 'audience_effect'),
    (r'scr_vehicle_count\s*\(', 'economy'),
    (r'scr_vehicle_order\s*\(', 'economy'),
    (r'destroy_vehicle\s*\(', 'economy'),
    (r'scr_gov_disp\s*\(', 'audience_effect'),
    (r'scr_dialogue\s*\(', 'audience_effect'),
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

# Deduplicar patterns
seen = set()
unique_patterns = []
for p, cat in patterns:
    if p not in seen:
        seen.add(p)
        unique_patterns.append((p, cat))

print(f"Patterns únicos: {len(unique_patterns)}")

compiled = [(re.compile(p, re.IGNORECASE), cat) for p, cat in unique_patterns]

with open(r"C:\Users\Putan\Documents\ChapterMaster-main\scripts\PlanetProblem\PlanetProblem.gml", 'r', encoding='utf-8') as f:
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
            # Solo una entrada por patrón por línea para evitar duplicados
            is_write = any(kw in stripped for kw in ['=', '+=', '-=', '++', '--', 'array_push', 'array_delete', 'instance_', 'with (', 'force_goodbye', 'exit', 'scr_', 'add_', 'alter_', 'remove_', 'global.', 'obj_', 'instance_', 'alter_disposition', 'alter_dispositions', 'obj_controller.', 'p_data.', 'scr_event_log', 'scr_alert', 'scr_add_artifact', 'scr_popup', 'scr_loyalty', 'scr_quest', 'scr_add_man', 'scr_add_vehicle', 'scr_add_item', 'scr_company_order', 'scr_vehicle_count', 'scr_vehicle_order', 'destroy_vehicle', 'scr_gov_disp', 'scr_dialogue', 'scr_toggle_manage', 'scr_add_artifact', 'scr_loyalty', 'scr_quest', 'scr_add_man', 'scr_add_vehicle', 'scr_add_item', 'scr_company_order'])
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
                'archivo': 'scripts/PlanetProblem/PlanetProblem.gml',
                'linea': i,
                'variable': variable,
                'tipo': tipo,
                'categoria': cat,
                'clasificacion': clasif
            })

# Deduplicar hallazgos: misma linea + mismo variable + misma categoria
seen_findings = set()
unique_findings = []
for f in findings:
    key = (f['linea'], f['variable'], f['categoria'])
    if key not in seen_findings:
        seen_findings.add(key)
        unique_findings.append(f)

output_path = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\audit_raw\planetproblem.json"
with open(output_path, 'w', encoding='utf-8') as f:
    json.dump(unique_findings, f, separators=(',', ':'))

print('Total hallazgos: {}'.format(len(findings)))
print('Hallazgos únicos: {}'.format(len(unique_findings)))
print('Guardado en: {}'.format(output_path))

cat_counts = Counter(f['categoria'] for f in unique_findings)
clasif_counts = Counter(f['clasificacion'] for f in unique_findings)
print('Por categoria:', dict(cat_counts))
print('Por clasificacion:', dict(clasif_counts))