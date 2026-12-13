import json
import sys

files = ['save_principio.json','save_recien_empezado.json','save_guerra_activa.json','save_endgame.json']
base = r'C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\\'

for f in files:
    path = base + f
    try:
        with open(path, 'r', encoding='utf-8') as fp:
            data = json.load(fp)
        print('OK: {} - meta.save_name={}, turn={}, class={}'.format(f, data["meta"]["save_name"], data["meta"]["turn"], data["meta"]["classification"]))
    except Exception as e:
        print('ERROR: {} - {}'.format(f, e))