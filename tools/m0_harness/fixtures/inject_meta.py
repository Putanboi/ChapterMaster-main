import json

files = [
    {
        "path": r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\save_principio.json",
        "meta": {
            "save_name": "save_principio",
            "game_version": "1.0.0",
            "turn": 20,
            "description": "Partida early game, Raven Guard, turno 20, sin eventos politicos mayores",
            "classification": "MIGRABLE"
        }
    },
    {
        "path": r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\save_recien_empezado.json",
        "meta": {
            "save_name": "save_recien_empezado",
            "game_version": "1.0.0",
            "turn": 1,
            "description": "Partida recien empezada, Raven Guard, turno 1",
            "classification": "MIGRABLE"
        }
    },
    {
        "path": r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\save_guerra_activa.json",
        "meta": {
            "save_name": "save_guerra_activa",
            "game_version": "1.0.0",
            "turn": 109,
            "description": "Mid game, Dark Angels, turno 109, guerra activa",
            "classification": "TRANSFORMADO"
        }
    },
    {
        "path": r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\save_endgame.json",
        "meta": {
            "save_name": "save_endgame",
            "game_version": "1.0.0",
            "turn": 1267,
            "description": "Late game, Emperor's Wrath, turno 1267, endgame",
            "classification": "NO_SOPORTADO"
        }
    }
]

for f in files:
    with open(f["path"], 'r', encoding='utf-8-sig') as fp:
        data = json.load(fp)
    data["meta"] = f["meta"]
    with open(f["path"], 'w', encoding='utf-8') as fp:
        json.dump(data, fp, separators=(',', ':'))
    print('OK: {} - meta inyectado correctamente'.format(f["path"].split('\\')[-1]))