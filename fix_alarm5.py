path = r"C:\Users\Putan\Documents\ChapterMaster-main\objects\obj_controller\Alarm_5.gml"
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

old = """<<<<<<< Updated upstream
        // M0 RUNNER - fin de turno
    if (variable_instance_exists(id, "m0_mode") && obj_controller.m0_mode) {
        scr_m0_check_turn_end();
    }   
=======
    // M0 RUNNER - fin de turno
    if (variable_instance_exists(id, "m0_mode") && obj_controller.m0_mode) {
        scr_m0_check_turn_end();
    }
>>>>>>> Stashed changes"""

new = """    // M0 RUNNER - fin de turno
    if (variable_instance_exists(id, "m0_mode") && obj_controller.m0_mode) {
        scr_m0_check_turn_end();
    }"""

content = content.replace(old, new)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Alarm_5 limpiado")