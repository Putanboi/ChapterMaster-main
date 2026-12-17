import re

path = r"C:\Users\Putan\Documents\ChapterMaster-main\objects\obj_controller\Step_0.gml"
with open(path, 'r', encoding='utf-8') as f:
    content = f.read()

# Use regex to remove conflict markers
pattern = r"<<<<<<< Updated upstream\s*\n\s*// M0 RUNNER - Trigger con Shift\+<\s*\n\s*if \(keyboard_check_pressed\(vk_shift\) && keyboard_check_pressed\(ord\(\",\"\)\)\)\s*\{?\s*\n\s*scr_m0_runner\(\"save_principio\", 10\);?\s*\}?\s*\n=======\s*\n\s*// M0 RUNNER - Trigger con tecla L\s*\n\s*if \(keyboard_check_pressed\(ord\(\"L\"\)\)\)\s*\{?\s*\n\s*show_debug_message\(\"\[M0\] Tecla L detectada - iniciando runner\"\);\s*\n\s*scr_m0_runner\(\"save_principio\", 3\);?\s*\}?\s*\n>>>>>>> Stashed changes"

new = """// M0 RUNNER - Trigger con tecla L
    if (keyboard_check_pressed(ord("L"))) {
        show_debug_message("[M0] Tecla L detectada - iniciando runner");
        scr_m0_runner("save_principio", 3);
    }"""

content = re.sub(pattern, new, content, flags=re.DOTALL | re.MULTILINE)

with open(path, 'w', encoding='utf-8') as f:
    f.write(content)

print("Step_0 limpiado con regex")