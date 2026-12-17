import re

# Fix Step_0.gml
path = r"C:\Users\Putan\Documents\ChapterMaster-main\objects\obj_controller\Step_0.gml"
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

old = """<<<<<<< Updated upstream
    // M0 RUNNER - Trigger con Shift+<
    if (keyboard_check_pressed(vk_shift) && keyboard_check_pressed(ord(","))) {
        scr_m0_runner("save_principio", 10);
    }
=======
    // M0 RUNNER - Trigger con tecla L
    if (keyboard_check_pressed(ord("L"))) {
        show_debug_message("[M0] Tecla L detectada - iniciando runner");
        scr_m0_runner("save_principio", 3);
    }
>>>>>>> Stashed changes"""

new = """// M0 RUNNER - Trigger con tecla L
    if (keyboard_check_pressed(ord("L"))) {
        show_debug_message("[M0] Tecla L detectada - iniciando runner");
        scr_m0_runner("save_principio", 3);
    }"""

content = content.replace(old, new)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Step_0 limpiado")