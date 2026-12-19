# INFORME POST IMPLEMENTACION - M1-F

**Fecha:** 2026-12-17
**Alcance:** M1-F (identidad politica opcional en flotas legacy: solo `actor_id`)
**Plan de referencia:** `PROPUESTA BADAB/PLAN_IMPLEMENTACION_M1.md` (seccion M1-F)
**Dependencias:** M1-B (actor registry) y M1-D (adapter y almacenamiento de ordenes)
**Estado:** Implementado y verificado de forma estatica. Verificacion runtime pendiente de Clean + Rebuild en GameMaker.

---

## 1. Resumen

M1-F agrega un campo `actor_id` opcional a las flotas legacy (`obj_p_fleet` y `obj_en_fleet`) y conserva su valor entre guardado y carga. Una flota sin `actor_id` sigue funcionando igual que antes: el campo por defecto es la cadena vacia.

La implementacion real vive en `scripts/scr_compat_fleets/scr_compat_fleets.gml`, creado en M1-D y compartido con el adapter central. No se creo un script duplicado para M1-F porque el plan lista `scr_compat_fleets.gml` como unico entregable de esta tarea.

---

## 2. Entregables

| Archivo | Cambio |
|---|---|
| `scripts/scr_compat_fleets/scr_compat_fleets.gml` | API de `actor_id` opcional y almacenamiento de `strategic_order` |
| `scripts/scr_compat_fleets/scr_compat_fleets.yy` | Asset GMScript bajo `save_load` |
| `objects/obj_p_fleet/Create_0.gml` | Inicializa `actor_id = ""` y `strategic_order = "none"` |
| `objects/obj_en_fleet/Create_0.gml` | Inicializa `actor_id = ""` y `strategic_order = "none"` |
| `ChapterMaster.yyp` | Entrada unica para `scr_compat_fleets` |
| `PROPUESTA BADAB/INFORME POST IMPLEMENTACION/INFORME_M1F.md` | Este informe |

---

## 3. API publica

| Funcion | Retorno | Semantica |
|---|---|---|
| `compat_fleets_get_actor(_fleet_obj)` | String | Devuelve `_fleet_obj.actor_id` (cadena vacia si no asignado) |
| `compat_fleets_set_actor(_fleet_obj, _actor_id)` | Bool | Asigna un actor existente y activo; `false` si falta o esta inactivo |
| `compat_fleets_get_order(_fleet_obj)` | String | Devuelve `_fleet_obj.strategic_order` |
| `compat_fleets_set_order(_fleet_obj, _order)` | Bool | Valida y almacena la orden; no la ejecuta |

El adapter central expone ademas `compat_adapter_get_fleet_actor()` y
`compat_adapter_set_fleet_actor()` como fachada.

Ordenes aceptadas por `_compat_fleets_orders()`: `none`, `raid`, `defend`, `escort`,
`reinforce`, `withdraw`, `return` y `front_assign`. Una orden desconocida lanza un error
loud.

---

## 4. Persistencia y compatibilidad legacy

- `serialize()` de ambas flotas usa `copy_serializable_fields()` y no excluye `actor_id`
  ni `strategic_order`; ambos campos se guardan y se restauran en `deserialize()`.
- En saves antiguos sin esos campos, `Create_0` aplica los defaults (`""` y `"none"`) y el
  deserializador no los pisa.
- En partida nueva, `new_game_seed_init()` asigna `actor_id = "player_chapter"` y
  `strategic_order = "none"` a todas las `obj_p_fleet` existentes al terminar el world gen.
- Las flotas enemigas y las flotas player sin seed explicito conservan `actor_id = ""`.

---

## 5. Limites y decisiones

1. **Solo almacenamiento:** M1 no ejecuta ordenes estrategicas ni mueve flotas por
   `strategic_order`; la ejecucion pertenece a M4+.
2. **Sin ownership de flotas:** no se agrego una coleccion de ownership naval ni se
   reutilizo el ownership territorial de M1-C.
3. **Validacion de actor:** `compat_fleets_set_actor()` solo acepta actores existentes con
   `status == "active"`. No crea actores implicitamente.
4. **Legacy inalterado:** ninguna logica legacy de movimiento, combate o IA consulta estos
   campos todavia.

---

## 6. Verificacion

Estatica:

- `tools/m1_harness/validate_m1_static.py` comprueba la presencia de las funciones de M1-F,
  los defaults en ambos objetos de flota y la entrada unica en `ChapterMaster.yyp`.
- `scr_compat_fleets.gml` y los objetos tocados son ASCII puro, LF, sin tabs y terminan en
  newline.
- `ChapterMaster.yyp` conserva una sola entrada para `scr_compat_fleets`.

No hay `GameMaker`/`Igor` en PATH en este entorno, por lo que no se ejecuto Clean + Rebuild
ni pruebas runtime.

Runtime pendiente (ver tambien `tools/m1_harness/runtime_smoke_checks.md`):

```gml
var _fleet = instance_create(0, 0, obj_p_fleet);
show_debug_message(string(compat_fleets_get_actor(_fleet) == "")); // 1
show_debug_message(string(compat_fleets_set_actor(_fleet, "player_chapter"))); // 1
show_debug_message(compat_fleets_get_actor(_fleet)); // player_chapter
compat_fleets_set_order(_fleet, "defend");
show_debug_message(compat_fleets_get_order(_fleet)); // defend
```

Comprobar tambien que `actor_id` y `strategic_order` sobreviven a un guardado y carga
completos mediante Load Game.
