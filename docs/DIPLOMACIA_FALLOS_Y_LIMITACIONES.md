# Diplomacia en Chapter Master - Fallos, funcionalidades rotas y limitaciones

## Resumen

Este documento recopila todo lo que falla, no sirve, esta incompleto o esta bugueado en el sistema de diplomacia actual de Chapter Master. Sirve de referencia antes de iniciar un rework completo, para saber que hay que arreglar, que hay que tirar y que hay que reemplazar.

Cada entrada cita el archivo y, cuando es posible, la linea de codigo correspondiente.

---

## 1. Boton "Demand" - Ruta desconectada y sin efecto

### Archivo implicado
- `scripts/scr_dialogue/scr_dialogue.gml` (líneas 967-968)
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (líneas 230-246)
- `docs/PLAN_IMPLEMENTACION_CARTA_DE_CRUZADA.md` (línea 407)

### Problema
La funcion `scr_demand()` no tiene call sites en el repositorio. Antes del refactor de diplomacia se llamaba desde `objects/obj_controller/Mouse_50.gml` (commit `74c6a5f4d`). Hoy las opciones "Demand Requisition" y "Demand Military Assistance" se añaden al diálogo **sin `goto` ni `choice_func`**, y `evaluate_chosen_diplomacy_option()` no hace nada con ellas.

### Consecuencia
El botón Demand aparece en la UI (`diplo_buttons.demand` en `scr_ui_diplomacy.gml:156-170`) y llama a `scr_dialogue("trading_demand")`, pero internamente no hay lógica conectada. Es un botón fantasma: el jugador lo ve, puede hacer clic, pero no produce efecto mecánico discernible más allá de abrir un diálogo que no resuelve nada.

### Ruta histórica rota
La ruta antigua de `scr_demand()` daba la misma **cruzada gratis** (`scripts/scr_demand/scr_demand.gml:108-118`) a cambio de disposición y turnos ignorados. Esa ruta ya no existe.

---

## 2. Boton "Propose Alliance" - Sin implementación detrás

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` (líneas 215-229)

### Problema
`diplo_buttons.alliance.bind_method` llama a `scr_dialogue("propose_alliance")` y evita reabrir si `diplo_last == "propose_alliance"`. No hay más código asociado: no hay verificación de disposición mínima, no hay cálculo de probabilidad de aceptación, no hay efecto sobre `faction_status` ni sobre `disposition`.

### Consecuencia
Es un placeholder. El jugador puede hacer clic, aparece un texto de diálogo, pero no se crea una alianza formal ni se modifica la relación de forma significativa.

---

## 3. Boton "Discuss" - Completamente sin implementar

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` (líneas 173-180)

### Problema
```gml
diplo_buttons.discuss = new UnitButtonObject({
    x1: 800,
    y1: 720,
    label: "Discuss",
    tooltip: "Unfinished",
    ...
});
```

El tooltip literal dice "Unfinished". No hay `bind_method` asociado ni lógica de diálogo.

### Consecuencia
El botón existe en la UI pero no hace nada.

---

## 4. Boton "Declare War" - Efecto parcial y sin consecuencias en cadena

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` (líneas 241-248)
- `scripts/scr_dialogue/scr_dialogue.gml` (líneas 72-74, 2142-2144)

### Problema
Cambia `faction_status[diplomacy] = "War"` y escribe una entrada en `event_log`. No hay efectos en cadena: no se cancela comercio existente, no se altera disposición de facciones aliadas, no se declara guerra automáticamente a facciones vinculadas, no se movilizan flotas enemigas, no se activa `obj_ncombat.enemy`.

### Consecuencia
Es un cambio de etiqueta textual sin repercusión sistémica. La guerra declarada no se traduce en comportamiento del juego más allá del estado en pantalla.

---

## 5. Bug de `liscensing` - Estado filtrado entre sesiones de diplomacia

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` (líneas 81-91)
- `docs/PLAN_IMPLEMENTACION_CARTA_DE_CRUZADA.md` (líneas 287, 305, 398, 407, 413)

### Problema
El bloque que crea el marcador de cruzada exige:
```gml
if ((liscensing == 2) && (repair_ships == 0)) {
    ...
    liscensing = 0;
    ...
}
```

Si el jugador compra la licencia de cruzada (`liscensing = 2`) **y** la de reparación (`repair_ships > 0`) en el mismo trueque, el marcador de cruzada **no se crea** y `liscensing` se queda en 2 porque el reseteo `liscensing = 0` está dentro del bloque condicional que falla.

### Consecuencia
El estado `liscensing = 2` se filtra a la siguiente sesión de diplomacia, con la facción que esté activa en ese momento. El jugador puede crear un marcador de cruzada con una facción diferente sin haber pagado por ella en esa sesión.

### Problema adicional: `liscensing` sobrevalorado
El mismo flag `liscensing` vale:
- `2`: cruzada (tiene consumidor en `:81`)
- `5`: licencia de reclutamiento / información útil (solo cambia texto del diálogo en `scr_dialogue.gml:739-743`)
- `0`: nada

Solo el valor 2 tiene consumidor real. Los demás son muertos o solo cosméticos.

---

## 6. Bug del IOU - Máximo incorrecto y sin valor en `my_worth`

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` (línea 522)
- `docs/PLAN_IMPLEMENTACION_CARTA_DE_CRUZADA.md` (línea 305, 413)

### Problema
La opción IOU se ofrece con:
```gml
new_offer_option(, "IOU", "favour", trade_info)
```

El cuarto argumento (`trade_info`) es el máximo, pero `trade_info` son las **fichas de información** que tiene el jugador. Lo que se gasta es un **favor de facción** (`edit_faction_favour(diplomacy_faction, -_opt.number)` en línea 210). El máximo correcto sería `get_faction_favour(diplomacy_faction)` (`scripts/scr_chapter_master/scr_chapter_master.gml:41-43`).

Adicionalmente, el IOU no cuenta en `my_worth`, así que ni siquiera sirve como moneda de trueque.

### Consecuencia
El jugador puede ofrecer más IOUs de los favores que realmente tiene, o menos de los que podría. La opción es mecánicamente rota.

---

## 7. `scr_dialogue.gml` - Lógica de negocio mezclada con presentación

### Archivo implicado
- `scripts/scr_dialogue/scr_dialogue.gml` (~5000 líneas)

### Problema
Este archivo es el cerebro de la diplomacia actual, pero no hay separación entre:
- Texto de diálogo (presentación)
- Efectos mecánicos (`alter_disposition`, `faction_status`, `known`, `event_log`, combates, cambios de planetas)

Todas las frases clave (`"intro"`, `"declare_war"`, `"trading_demand"`, `"denounced"`, `"praised"`, `"propose_alliance"`, etc.) contienen tanto el texto mostrado al jugador como los efectos aplicados al estado del juego.

### Consecuencia
Es imposible reutilizar la lógica de negociación desde otra UI, imposible probar los efectos de forma unitaria, y cualquier cambio en el diálogo requiere tocar el mismo archivo que contiene la lógica de negocio. Es un monolito de ~5000 líneas.

---

## 8. Unica metrica de relacion: `disposition[]`

### Archivo implicado
- `objects/obj_controller/Create_0.gml` (líneas ~780-787)
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (línea 41, `alter_disposition`)

### Problema
Toda la relación entre el jugador y una facción se reduce a un único número entero en `disposition[faccion]`. No existe distinción entre:
- Confianza (trust)
- Miedo (fear)
- Deuda (debt)
- Obligación (obligation)
- Legitimidad (legitimacy)
- Hostilidad (hostility)
- Tensión (tension)

### Consecuencia
Dos situaciones políticas muy diferentes (ej. "tienen miedo de nosotros pero nos odian" vs. "nos respetan y nos deben un favor") se representan con el mismo número. El sistema no puede expresar matices políticos.

---

## 9. Sin actores políticos separados de las facciones militares

### Archivo implicado
- `objects/obj_controller/Create_0.gml` (arrays paralelos indexados por `eFACTION`)
- `scripts/enums/enums.gml` (`enum eFACTION`)

### Problema
No hay concepto de "actor político" separado de la facción militar. El enum `eFACTION` mezcla instituciones (Imperium, Mechanicus, Inquisition, Ecclesiarchy), xenos (Eldar, Ork, Tau, Tyranids, Necrons) y herejía (Chaos, Heretics, Genestealers).

Dos Capítulos leales con el mismo `eFACTION` son políticamente indistinguibles. No puede haber un Capítulo rival independiente, un gobernador planetario, o una flota mercenaria como actores políticos propios.

### Consecuencia
Imposible modelar diplomacia entre Capítulos NPC, secesiones, o facciones emergentes que no encajen en `eFACTION`.

---

## 10. Sin tratados formales

### Archivo implicado
- `objects/obj_controller/Create_0.gml` (`faction_status[]`)

### Problema
`faction_status[]` solo maneja tres estados textuales: `"Allied"`, `"War"`, `"Antagonism"`. No existe:
- Non-aggression pact
- Mutual defence treaty
- Tribute / tithe agreement
- Trade concession formal
- Territorial recognition
- Blood debt
- Public endorsement

### Consecuencia
Toda la diplomacia se reduce a "estamos en guerra o no". No hay compromisos a medio plazo ni obligaciones formales entre actores.

---

## 11. Sin memoria de hechos ni negociaciones persistentes

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml` (`diplo_option[]`, `diplo_last`, `diplo_text`)
- `objects/obj_controller/Create_0.gml` (estado de sesión disperso)

### Problema
Las opciones de diálogo son transitorias: aparecen en una sesión y desaparecen al salir. No hay:
- Contraofertas (`counteroffer`)
- Plazos de expiración (`deadline_turn`)
- Negociaciones que sobrevivan un turno (`Negotiation` con estado persistente)
- Memoria de hechos (`"el Imperium negó apoyo en el turno 84"`)
- Historial de interacciones por facción

### Consecuencia
Cada audiencia es un evento aislado. El jugador no puede dejar una negociación a medias y retomarla después. Las facciones no recuerdan promesas incumplidas.

---

## 12. Estado de sesión disperso y sin encapsulamiento

### Archivo implicado
- `objects/obj_controller/Create_0.gml` (líneas ~570-639)

### Problema
Todas las variables de estado de diplomacia viven directamente en `obj_controller` sin estructura ni encapsulamiento:
- `diplomacy`, `trading`, `trading_artifact`, `trading_enemy_demand`, `trading_demand`
- `trade_likely`, `liscensing`, `audience`, `force_goodbye`
- `diplo_pathway`, `diplo_last`, `diplo_text`, `diplo_txt`, `diplo_char`
- `diplo_option`, `diplo_alpha`
- `cooldown`

### Consecuencia
Cualquier script puede leer y modificar estas variables, creando acoplamiento fuerte y dificultando el mantenimiento. No hay un objeto `DiplomacyManager` o similar que sea el único propietario del estado.

---

## 13. Emisario del Caos - Rutas con TODO y estado unclear

### Archivo implicado
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (líneas 264-360, `scr_emmisary_diplomacy_routes`)
- `scripts/macros/macros.gml` (`CHAOS_EMISSARY_ENABLED`)

### Problema
- `CHAOS_EMISSARY_ENABLED` parece no estar activado por defecto, por lo que la entrada "Meet Chaos Emissary" puede no aparecer.
- Las rutas del emisario contienen comentarios `//TODO replace with methods more in line with rest of code base but this helps find bugs for now`.
- Las rutas de sacrificio (Khorne, Nurgle, Tzeentch, Slaanesh) matan unidades del jugador (bibliotecarios, campeones, escuadrones) a cambio de corrupción y traits, pero no hay clara integración con el sistema de relación general.

### Consecuencia
Es un subsistema aislado, mal integrado y posiblemente desactivado por defecto.

---

## 14. `relationship_hostility_matrix` - Umbrales hardcodeados y confusos

### Archivo implicado
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (línea 1)

### Problema
La función tiene umbrales generales y excepciones por facción hardcodeadas:
- General: `>= 60` friendly, `20-59` neutral, `< 20` hostile
- `diplomacy == 6` (Eldar): `>= 60` friendly, `0-59` neutral, `< 0` hostile
- `diplomacy == 8` (Tau): `>= 40` friendly, `-15 a 39` neutral, `< -15` hostile

Los valores `6` y `8` son IDs de `eFACTION` hardcodeados, no constantes nombradas. La lógica es difícil de mantener y extender.

### Consecuencia
Agregar una nueva facción requiere editar esta función y añadir más `if` hardcodeados. No hay tabla de configuración ni umbrales derivados de datos.

---

## 15. Comercio fragmentado y acoplado a `diplomacy` y `liscensing`

### Archivo implicado
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml` (línea 108, `open_trade_screen`)
- `scripts/scr_trade/scr_trade.gml`

### Problema
El comercio se abre mediante `open_trade_screen()` que establece `trading = 1` y crea un `TradeAttempt(diplomacy)`. Está acoplado a la variable de sesión `diplomacy` y al flag `liscensing`, en lugar de ser un sistema independiente de trueques que pueda usarse fuera de una audiencia diplomática.

### Consecuencia
No se puede comerciar con una facción sin entrar primero en el menú de diplomacia. Los trueques no son términos negociables dentro de una propuesta más amplia.

---

## 16. `scr_chaos_alliance_test` - Lógica opaca y dispersa

### Archivo implicado
- `scripts/scr_chaos_alliance_test/scr_chaos_alliance_test.gml`

### Problema
Calcula probabilidad de alianza con Chaos usando fórmulas mágicas (`marines * 0.00375`, `command * 0.00375`) con modificadores por traits dispersos (`Warp Tainted`, `Suspicious`, `Warp Touched`, `Reverent Guardians`, `Never Forgive`, `Enemy: Fallen`). Puede resultar en éxito, fallo, o trampa. Si hay éxito, organiza una reunión en un planeta (WL10) con posibilidad de trampa.

### Consecuencia
Es una "caja negra" de equilibrio. No es transparente para el jugador ni fácil de ajustar. Está desconectada del sistema de relación general (`disposition[]` no se consulta de forma clara).

---

## 17. Sin UI para ver tratados, agravios o deudas

### Archivo implicado
- `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml`

### Problema
La pantalla de diplomacia muestra solo:
- Nombre de facción, título, líder
- Disposición numérica y calificación textual
- Botones de acción fijos (Trade, Demand, Discuss, Denounce, Praise, Propose Alliance, Declare War, Exit)

No muestra:
- Tratados activos
- Agravios pendientes (grievances)
- Deudas o obligaciones
- Plazos de negociación
- Historial de interacciones

### Consecuencia
El jugador no tiene visibilidad del estado político más allá de un número de disposición.

---

## 18. Save/load no cubre estado de negociación

### Archivo implicado
- (No hay código de serialización de negociaciones, porque no existen)

### Problema
No existe un objeto `Negotiation` serializable. Si existiera, no hay `serialize_actors` ni `deserialize_actors` para negociaciones, relaciones de actores, o memoria de hechos.

### Consecuencia
Cualquier sistema de negociación persistente que se añada debe ser construido desde cero con soporte de save/load.

---

## 19. Lista resumida de elementos rotos o incompletos

| Elemento | Estado | Archivo |
|----------|--------|---------|
| Demand | Ruta desconectada, sin efecto | `scr_dialogue.gml:967-968`, `scr_diplomacy_helpers.gml:230-246` |
| Propose Alliance | Sin implementación detrás | `scr_ui_diplomacy.gml:215-229` |
| Discuss | "Unfinished", no hace nada | `scr_ui_diplomacy.gml:173-180` |
| Declare War | Solo cambia etiqueta, sin consecuencias | `scr_ui_diplomacy.gml:241-248`, `scr_dialogue.gml:72-74` |
| liscensing cruzada | Bug: estado filtra entre sesiones si se compra reparación junto | `scr_ui_diplomacy.gml:81-91` |
| liscensing valor 5 | Solo texto cosmético, sin consumidor | `scr_dialogue.gml:739-743` |
| IOU | Máximo usa `trade_info` en lugar de favores, no cuenta en `my_worth` | `scr_ui_diplomacy.gml:522`, `scr_chapter_master.gml:41-43` |
| scr_dialogue.gml | Monolito de ~5000 líneas, lógica mezclada con presentación | `scr_dialogue.gml` |
| disposition[] | Única métrica, sin matices políticos | `obj_controller/Create_0.gml` |
| Actores políticos | No existen, todo es `eFACTION` | `enums/enums.gml` |
| Tratados formales | No existen, solo 3 estados en `faction_status[]` | `obj_controller/Create_0.gml` |
| Negociaciones persistentes | No existen | `scr_ui_diplomacy.gml` |
| Estado encapsulado | Disperso en `obj_controller` | `obj_controller/Create_0.gml` |
| Emisario Caos | Rutas TODO, posiblemente desactivado | `scr_diplomacy_helpers.gml:264-360` |
| Umbrales hostility | Hardcodeados por ID de facción | `scr_diplomacy_helpers.gml:1` |
| Comercio | Acoplado a `diplomacy` y `liscensing` | `scr_diplomacy_helpers.gml:108` |
| Alianza Chaos | Caja negra, fórmulas mágicas | `scr_chaos_alliance_test/gml` |
| UI de tratados/agravios | No existe | `scr_ui_diplomacy.gml` |
| Save/load negociaciones | No hay serialización | (inexistente) |

---

**Fin del documento.** Estado: inventario de fallos para rework de diplomacia.
