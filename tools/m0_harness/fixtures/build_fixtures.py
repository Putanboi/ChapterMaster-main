import json

# ============================================================
# FIXTURES SINTÉTICOS PARA M0
# Basados en datos reales pero estructurados según fixtures_schema.json
# ============================================================

def save_principio():
    return {
        "meta": {
            "save_name": "save_principio",
            "game_version": "1.0.0",
            "turn": 20,
            "description": "Partida early game, Raven Guard, turno 20, sin eventos politicos mayores",
            "classification": "MIGRABLE"
        },
        "controller": {
            "disposition": { "1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0 },
            "faction_status": { "1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0 },
            "loyalty": 75,
            "loyalty_hidden": 50,
            "income_base": 100,
            "income_home": 50,
            "income_forge": 0,
            "income_agri": 20,
            "income_training": 0,
            "income_fleet": -30,
            "income_trade": 10,
            "income_tribute": 0,
            "chapter_name": "Raven Guard",
            "sector_name": "Deliverance",
            "turn": 20,
            "play_time": 1108,
            "marines": 1000,
            "master_name": "Kayvaan Shrike"
        },
        "stars": [
            {
                "name": "Deliverance",
                "system_id": "system_deliverance",
                "p_owner": 1,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Deliverance I", "p_owner": 1, "p_owner_actor": None },
                    { "name": "Deliverance II", "p_owner": 1, "p_owner_actor": None }
                ]
            },
            {
                "name": "Vespae",
                "system_id": "system_vespae",
                "p_owner": 1,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Vespae I", "p_owner": 1, "p_owner_actor": None }
                ]
            }
        ],
        "random_state": {
            "seed": 3649886921
        }
    }

def save_recien_empezado():
    return {
        "meta": {
            "save_name": "save_recien_empezado",
            "game_version": "1.0.0",
            "turn": 1,
            "description": "Partida recien empezada, Raven Guard, turno 1",
            "classification": "MIGRABLE"
        },
        "controller": {
            "disposition": { "1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0 },
            "faction_status": { "1": 0, "2": 0, "3": 0, "4": 0, "5": 0, "6": 0, "7": 0, "8": 0 },
            "loyalty": 100,
            "loyalty_hidden": 100,
            "income_base": 100,
            "income_home": 50,
            "income_forge": 0,
            "income_agri": 0,
            "income_training": 0,
            "income_fleet": 0,
            "income_trade": 0,
            "income_tribute": 0,
            "chapter_name": "Raven Guard",
            "sector_name": "Deliverance",
            "turn": 1,
            "play_time": 245,
            "marines": 1005,
            "master_name": "Kayvaan Shrike"
        },
        "stars": [
            {
                "name": "Deliverance",
                "system_id": "system_deliverance",
                "p_owner": 1,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Deliverance I", "p_owner": 1, "p_owner_actor": None }
                ]
            }
        ],
        "random_state": {
            "seed": 3649886921
        }
    }

def save_guerra_activa():
    return {
        "meta": {
            "save_name": "save_guerra_activa",
            "game_version": "1.0.0",
            "turn": 109,
            "description": "Mid game, Dark Angels, turno 109, guerra activa",
            "classification": "TRANSFORMADO"
        },
        "controller": {
            "disposition": { "1": 10, "2": -20, "3": 5, "4": 0, "5": -10, "6": 0, "7": 0, "8": 0 },
            "faction_status": { "1": 1, "2": -1, "3": 0, "4": 0, "5": -1, "6": 0, "7": 0, "8": 0 },
            "loyalty": 60,
            "loyalty_hidden": 30,
            "income_base": 200,
            "income_home": 150,
            "income_forge": 80,
            "income_agri": 60,
            "income_training": -40,
            "income_fleet": -120,
            "income_trade": 30,
            "income_tribute": -50,
            "chapter_name": "Dark Angels",
            "sector_name": "Caliban",
            "turn": 109,
            "play_time": 17463,
            "marines": 1045,
            "master_name": "Azrael"
        },
        "stars": [
            {
                "name": "Caliban",
                "system_id": "system_caliban",
                "p_owner": 1,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Caliban I", "p_owner": 1, "p_owner_actor": None },
                    { "name": "Caliban II", "p_owner": 1, "p_owner_actor": None }
                ]
            },
            {
                "name": "Vespae",
                "system_id": "system_vespae",
                "p_owner": 2,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Vespae I", "p_owner": 2, "p_owner_actor": None }
                ]
            }
        ],
        "random_state": {
            "seed": 777654435
        }
    }

def save_endgame():
    return {
        "meta": {
            "save_name": "save_endgame",
            "game_version": "1.0.0",
            "turn": 1267,
            "description": "Late game, Emperor's Wrath, turno 1267, endgame",
            "classification": "NO_SOPORTADO"
        },
        "controller": {
            "disposition": { "1": 50, "2": -50, "3": 20, "4": -30, "5": -80, "6": 10, "7": 5, "8": -10 },
            "faction_status": { "1": 1, "2": -1, "3": 1, "4": -1, "5": -1, "6": 0, "7": 0, "8": 0 },
            "loyalty": 40,
            "loyalty_hidden": 10,
            "income_base": 500,
            "income_home": 300,
            "income_forge": 200,
            "income_agri": 150,
            "income_training": -100,
            "income_fleet": -300,
            "income_trade": 100,
            "income_tribute": -200,
            "chapter_name": "Emperor's Wrath",
            "sector_name": "Terra Nova",
            "turn": 1267,
            "play_time": 86967,
            "marines": 1020,
            "master_name": "Ventanus"
        },
        "stars": [
            {
                "name": "Terra Nova",
                "system_id": "system_terra_nova",
                "p_owner": 1,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Terra Nova I", "p_owner": 1, "p_owner_actor": None },
                    { "name": "Terra Nova II", "p_owner": 1, "p_owner_actor": None },
                    { "name": "Terra Nova III", "p_owner": 1, "p_owner_actor": None }
                ]
            },
            {
                "name": "Valyria",
                "system_id": "system_valyria",
                "p_owner": 1,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Valyria I", "p_owner": 1, "p_owner_actor": None }
                ]
            },
            {
                "name": "Fornax",
                "system_id": "system_fornax",
                "p_owner": 5,
                "p_owner_actor": None,
                "planets": [
                    { "name": "Fornax I", "p_owner": 5, "p_owner_actor": None }
                ]
            }
        ],
        "random_state": {
            "seed": 800534060
        }
    }

# Generar y escribir
fixtures = [
    ("save_principio.json", save_principio()),
    ("save_recien_empezado.json", save_recien_empezado()),
    ("save_guerra_activa.json", save_guerra_activa()),
    ("save_endgame.json", save_endgame())
]

base = r"C:\Users\Putan\Documents\ChapterMaster-main\tools\m0_harness\fixtures\\"

for filename, data in fixtures:
    path = base + filename
    with open(path, 'w', encoding='utf-8') as fp:
        json.dump(data, fp, separators=(',', ':'))
    print('Generado: {}'.format(filename))

print('\nTodos los fixtures generados correctamente.')