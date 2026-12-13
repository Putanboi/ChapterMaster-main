import json

files = ['save_principio.json','save_recien_empezado.json','save_guerra_activa.json','save_endgame.json']
base = r'C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\\'

for f in files:
    path = base + f
    with open(path, 'r', encoding='utf-8') as fp:
        data = json.load(fp)
    print('OK: {} - meta.save_name={}, turn={}, class={}, stars={}'.format(
        f, data["meta"]["save_name"], data["meta"]["turn"], 
        data["meta"]["classification"], len(data["stars"])
    ))
    # Verificar estructura requerida
    required = ["meta", "controller", "stars", "random_state"]
    for r in required:
        if r not in data:
            print('  FALTA: {}'.format(r))
    print('  controller keys: {}'.format(list(data["controller"].keys())))
    print('')

print('Validación completa.')