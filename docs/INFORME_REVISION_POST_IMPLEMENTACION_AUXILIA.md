# Informe de revision post implementacion: Auxilia

## 0. Ficha del documento

- Fecha: 2026-12-08.
- Rama revisada: `Auxilia`.
- HEAD revisado: `3b1c271af` (`Documentacion`).
- Objeto: la implementacion del sistema Auxilia / Guardia Imperial que esta sin commitear
  en el worktree (24 ficheros modificados y 1 sin trackear).
- Tipo de documento: **revision**. No se modifico codigo de juego ni datos. Este informe no
  implementa nada: describe lo que hay, lo que funciona y lo que esta roto.
- Documentos relacionados:
  - `PLAN_IMPLEMENTACION_AUXILIA.md`: plan normativo, con las ocho decisiones de balance
    cerradas.
  - `INFORME_IMPLEMENTACION_AUXILIA.md`: informe de quien implemento el plan.
  - `GUARDIA_IMPERIAL_AUXILIA_INDOMITUS.md`, `PROPUESTA_DISPOSICION_INDOMITUS.md` y
    `REVISION_TECNICA_Y_ENFOQUE_AUXILIA.md`: documentos de investigacion previos.
- Modelo de IA que realizo esta revision: Nvidia MiniMax M3.1 Flash.

## 1. Resumen ejecutivo

La implementacion respeta el plan en lo estructural. Los ocho macros coinciden con las
decisiones cerradas, los datos de armas, armadura y plantillas son copias literales del
fork, los gates de equipo funcionan, la progresion por veterania es la correcta y la
integracion con la interfaz esta completa.

Aun asi, hay un fallo funcional grave: **un Auxilia no puede desequiparse nunca**, y esa
regla se propaga a la muerte en combate, con lo que **el equipo de los Guardsmen muertos se
destruye en lugar de recuperarse en el arsenal**. Acompanian a ese fallo un hueco en el
override del comercio (puede consumir recursos ofrecidos por encima del precio de
requisicion), una duplicacion de los Guardsmen en el panel HEADQUARTERS del resumen de
gestion, y la fase de retratos sin ejecutar. Nada de esto estaba en la lista de pendientes
del informe de implementacion.

| Id | Severidad | Hallazgo | Fichero principal |
|---|---|---|---|
| H1 | Grave | El Auxilia no puede desequiparse; el arma de un Guardsman muerto no se recupera | `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml` |
| H2 | Medio | El override del comercio no comprueba las ofertas, solo las demandas | `scripts/scr_trade/scr_trade.gml` |
| H3 | Medio | Los Guardsmen se listan dos veces en el panel HEADQUARTERS del resumen | `scripts/scr_management/scr_management.gml` |
| H4 | Medio | La fase de retratos no esta ejecutada y la ruta no coincide con el nombre del recurso | `scripts/scr_draw_unit_image/scr_draw_unit_image.gml` |
| H5 | No aplica | La revision cuestiono el parametro posicional, pero coincide con el plan aprobado | `scripts/scr_add_man/scr_add_man.gml` |
| H6 | Bajo | La promocion es inmediata y sin confirmacion; el popup puede anunciar 0 promociones | `scripts/scr_promote/scr_promote.gml` |
| H7 | Bajo | Se perdieron los comentarios que justifican el codigo no obvio | varios |
| H8 | Menor | Segundo nombre literal para el rol de Guardsman en el filtro de roster | `scripts/scr_roster/scr_roster.gml` |
| H9 | Preexistente | Panel vacio creado dos veces en la misma coordenada | `scripts/scr_management/scr_management.gml` |

## 2. Metodo y limites de la revision

- Se leyeron los 24 ficheros modificados y el informe sin trackear, con foco en las capas
  tocadas por el plan: datos, creacion de unidades, comercio, gestion, roster, combate,
  veterania y restricciones de equipo.
- Se comprobaron los ocho macros contra las decisiones cerradas de la seccion 19 del plan.
- Se parsearon los tres JSON de datos con Python, retirando en memoria el comentario de
  bloque preexistente de `unit_stats.json` (sin modificar el fichero).
- Se verifico que todas las lineas anadidas por la implementacion son ASCII de 7 bits.
- `git diff --check`: sin errores.
- **Limites**: no hay GameMaker ni Igor en este entorno, asi que no se compilo, no se
  ejecuto y no se hizo ninguna prueba en runtime. Todo lo que sigue es analisis estatico y
  traza de codigo. Las trazas se pueden leer con los numeros de linea indicados, que
  corresponden al worktree tal y como esta ahora.

## 3. Hallazgos

### 3.1 H1 (grave). Un Auxilia no puede desequiparse

**Ubicacion**: `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml:27-33`.

La funcion que decide si un arma es permitida para los roles de Auxilia es:

```gml
function guard_weapon_permitted(_role, _weapon) {
    static _guard_infantry_weapons = ["Lasgun", "Autogun", "Hellgun", "Bayonet", "Guard Chainsword", "Laspistol"];
    if (!array_contains(auxilia_roles(), _role)) {
        return true;
    }
    return array_contains(_guard_infantry_weapons, _weapon);
}
```

La funcion no distingue entre "equipar un arma no autorizada" y "dejar el slot vacio". La
cadena vacia no esta en la lista, asi que `guard_weapon_permitted("Guardsman", "")` devuelve
false. Ese resultado se usa como rechazo en las dos funciones de cambio de arma:

- `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml:162-164` (`wep1`).
- `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml:227-229` (`wep2`).

**Por que importa**: esas dos funciones son la unica via del juego para dejar un slot de arma
vacio. Todo lo que las llama con `""` queda bloqueado para los roles de Auxilia.

**Impacto 1, perdida de equipo al morir en combate (el grave).**
`scripts/scr_kill_unit/scr_kill_unit.gml:46-56` retira el equipo de una unidad muerta y lo
devuelve al arsenal:

```gml
function kill_and_recover(recover_equipment = true, gene_seed_collect = true) {
    if (recover_equipment) {
        var strip = {
            "wep1": "",
            "wep2": "",
            "mobi": "",
            "armour": "",
            "gear": "",
        };
        alter_equipment(strip, false, true);
    }
```

La armadura y el equipo se devuelven bien, porque no tienen gate. Las armas no: la llamada
se rechaza y **el arma no vuelve al arsenal**. `objects/obj_ncombat/Alarm_7.gml:34-35` es
la ruta que lo dispara en cada muerte, con `recover = !obj_ncombat.defeat`, es decir, con
devolucion de equipo cuando la batalla se gana. Una leva de 1000 Guardsmen que pierde a 100
hombres pierde 100 Lasguns que el juego deberia devolver al arsenal. El resto de unidades
del juego no tienen ese problema.

**Impacto 2, equipo recuperado que no vuelve (perdido en el balance de post-batalla)**.
`scripts/scr_after_combat/scr_after_combat.gml:451-462` hace el mismo trabajo para el
equipo de los muertos y llama a `update_weapon_one("", false, _recover)`. Para un Auxilia la
llamada se rechaza, asi que:

- Con `_recover = true` el item se registra en `post_equipment_recovered`
  (`scr_after_combat.gml:447`), el registro de combate anuncia "Equipment Recovered: 1
  Lasgun" (`objects/obj_ncombat/Alarm_5.gml:244-248`) y el item **no llega al arsenal**.
- Con `_recover = false` el item se registra como perdido (`scr_after_combat.gml:443`), lo
  cual es coherente, pero la unidad muerta conserva el arma equipada.

Ademas, `scripts/scr_after_combat.gml:237` mete a **todas** las unidades por este camino
cuando el jugador pierde la batalla (`obj_ncombat.defeat != 0`), no solo a las muertas. En
ese caso las armas recuperables de los supervivientes tambien desaparecen.

**Impacto 3, retirada de items del arsenal**.
`scripts/scr_check_equip/scr_check_equip.gml:37-49` llama a `update_weapon_one("", false,
false)` para quitar un item a una unidad que lo tiene equipado. El rechazo no se propaga, y
`remove_item` se decrementa igual, asi que el llamante cree que lo quito.

**Impacto 4, la interfaz de re-equipamiento bloquea "(None)"**.
`scripts/scr_reequip_units/scr_reequip_units.gml:457-468` convierte `ITEM_NAME_NONE` en
`""` antes de aplicar el equipo. La comprobacion previa de
`scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml:911-917` evalua el mismo
gate sobre `"(None)"`, marca el slot como invalido y escribe el aviso "Auxilia may not
equip (None)." (`:933-940`). El boton Equip queda deshabilitado mientras haya un arma en
`(None)`. Un Guardsman no puede quitarse ni cambiar un arma por la via normal.

**Arreglo propuesto (minimo)**: tratar la ausencia de arma como siempre permitida, por
ejemplo al principio de `guard_weapon_permitted`:

```gml
    if (_weapon == "" || _weapon == ITEM_NAME_NONE) {
        return true;
    }
```

Alternativa equivalente: pasar el flag `_unequipping`, que ya existe en
`scr_update_unit_weapon_one` (`:147`) y `scr_update_unit_weapon_two` (`:211`), y buscar el
nombre del item de "ninguno" sin comparar literales. La primera opcion es la mas pequena y
la que menos acopla el gate al resto del sistema.

**Verificacion tras el arreglo**:

1. Un Guardsman puede dejar su arma en `(None)` desde el popup de re-equipamiento.
2. Un marine normal (no Auxilia) sigue teniendo el mismo comportamiento.
3. Un Guardsman muerto en una batalla ganada devuelve su Lasgun al arsenal.
4. Un Skitarii con Hellgun sigue pudiendo equiparlo y recuperarlo.

### 3.2 H2 (medio). El override del comercio solo mira las demandas

**Ubicacion**: `scripts/scr_trade/scr_trade.gml:732-753`.

El override comprueba que la unica demanda sean Guardsmen y que la requisicion ofrecida
cubra `ceil(cantidad * 0.25)`. En ese caso pone `deal_chance = 100` (trato garantizado) o
`0` (trato imposible). Lo que **no** comprueba es que lo que el jugador ofrece sea solo
requisicion.

`scripts/scr_trade/scr_trade.gml:132-188` (`successful_trade_attempt`) consume todo lo
ofrecido y entrega todo lo demanded, sin volver a mirar el override: la requisicion se
descuenta (`:141`), igual que los gene seeds (`:159-166`), los STC (`:167-182`), los info
chips (`:183-184`) y los favores (`:185-187`).

Resultado: se puede pedir una leva de Guardsmen y ofrecer requisicion **mas** gene seed,
info chips o STC. Si la requisicion alcanza el coste, el trato se cierra garantizado y
tambien consume los recursos adicionales ofrecidos. Esto no regala bienes al jugador:
puede hacer que pague mas recursos de los previstos. Si la requisicion no alcanza el
coste, esos bienes adicionales no cuentan para el override y el trato queda rechazado.

**Por que importa**: el plan afirma lo contrario. `PLAN_IMPLEMENTACION_AUXILIA.md`, seccion
8.4 (linea 807), dice: *"Only triggers when guardsmen are the sole demand, so it cannot be
used to slip other goods through cheaply"*. La intencion es correcta y la implementacion la
cumple solo en la mitad de las demandas. El comportamiento viene heredado del fork
(`Otros Forks (NO TOCAR TODAVIA)/Chapter-Master-1.5-Adeptus-Indomitus-main/scripts/scr_trade/scr_trade.gml`),
pero el plan afirma que no se puede abusar de el, y esa afirmacion no se sostiene.

**Opciones**:

1. Exigir que lo ofrecido sea solo requisicion (recomendada): si hay alguna otra oferta
   distinta de requisicion con numero mayor que cero, el override no se aplica y vuelve el
   calculo normal por valor.
2. Corregir el texto del plan para que describa el comportamiento real, y decidir si ese
   comportamiento es aceptable.

La opcion 1 mantiene la decision de balance ya cerrada (la requisicion es el precio) y
anade una sola condicion al codigo.

### 3.3 H3 (medio). Duplicacion de los Guardsmen en el panel HEADQUARTERS

**Ubicacion**: `scripts/scr_management/scr_management.gml:74-94`.

En el resumen de gestion, el panel HEADQUARTERS se construye primero:

```gml
        pane = instance_create(700, 180 - 48, obj_managment_panel);
        ...
        var _command_units = _command_company.index_roles();
```

y el panel AUXILIA se construye despues, extrayendo los roles de Auxilia de `_command_company`
con `remove_from = true`:

```gml
        var _auxilia_units = _command_company.get_from({ roles: auxilia_roles() }, true, true);
```

`get_from` con `remove_from = true` borra las unidades del grupo de origen
(`scripts/scr_UnitGroup/scr_UnitGroup.gml:77-91`), pero para cuando se construye el panel
HEADQUARTERS esa extraccion todavia no ha ocurrido. Como los Guardsmen viven en la compania
0, `index_roles()` los cuenta y el panel los lista. El resultado es que el resumen de
gestion muestra "Guardsman xN" dentro de HEADQUARTERS **y** dentro de AUXILIA.

La exclusion si esta implementada, pero solo en la vista de detalle:
`scripts/scr_special_view/scr_special_view.gml:94` quita los roles de Auxilia del listado de
la HQ. Por eso el duplicado aparece en el panel de resumen y no en la vista 11.

El plan lo anticipaba: `PLAN_IMPLEMENTACION_AUXILIA.md`, seccion 9.2 (linea 953): *"Sin esta
linea, los guardsmen salen dos veces: en la Auxilia y en el Cuartel General"*.

**Arreglo propuesto**: construir el panel AUXILIA antes del panel HEADQUARTERS, de modo que
`get_from(..., remove_from = true)` ya haya quitado los roles de Auxilia del grupo cuando se
indexa la HQ. No hace falta tocar el resto de la logica.

### 3.4 H4 (medio). La fase de retratos no esta ejecutada

**Ubicacion**: `scripts/scr_draw_unit_image/scr_draw_unit_image.gml:479-500`.

El codigo carga los retratos en runtime:

```gml
        global.guardsman_portrait = sprite_add(working_directory + "/images/units/guardsman.png", 1, false, false, 0, 0);
...
        global.sarge_portrait = sprite_add(working_directory + "/images/units/sarge.png", 1, false, false, 0, 0);
```

Dos problemas:

1. **Los recursos faltaban en el worktree al momento de la revision**. La ruta de runtime `/images/units/` corresponde
   a `datafiles/images/units/` en el arbol del repositorio (mismo criterio que
   `working_directory + "/data/unit_stats.json"` para `datafiles/data/unit_stats.json`). En
   `datafiles/images/` solo hay `title_splash.png` e `instructions.txt`; no existe el
   subdirectorio `units/`. El fork si tiene los dos ficheros:
   `datafiles/images/units/guardsman.png` y `datafiles/images/units/Sarge.png`. Es decir, la
   decision 6 (retrato `sarge.png` copiado del fork) estaba **pendiente de ejecutar**.
   Despues de la revision, ambos PNG se copiaron al worktree; el sargento se guardo como
   `sarge.png` para coincidir exactamente con la ruta de runtime. La redistribucion de los
   recursos aun no se ha verificado.
2. **La ruta no coincidia con el nombre del recurso en el fork**. El fork llama al fichero `Sarge.png`
   (con mayuscula) y el codigo pide `sarge.png`. En Windows no hay diferencia, pero en un
   sistema de archivos sensible a mayusculas la carga fallara. Como el juego se distribuye
   tambien para Linux y Steam Deck, el nombre del fichero y el de la ruta deben coincidir
   exactamente. La copia incorporada ya usa el nombre que pide el codigo:
   `datafiles/images/units/sarge.png`. La correccion de errata ya esta aplicada en
   `docs/GUARDIA_IMPERIAL_AUXILIA_INDOMITUS.md`.

**Nota de robustez**: cuando el PNG falta, `sprite_add` devuelve -1, `sprite_exists(-1)` es
false, se registra un error y se dibuja sin retrato. El juego no se rompe, pero el
Guardsman y el sargento aparecen sin cara y el error se repite en cada redibujado de la
unidad. La cache en `global` evita el coste repetido, asi que el problema es visual y de
registro, no de rendimiento.

### 3.5 H5 (no es hallazgo). `skip_company_order` como parametro posicional

**Ubicacion**: `scripts/scr_add_man/scr_add_man.gml:2`.

El plan aprobado pide expresamente el parametro opcional despues de `other_data`. La
implementacion lo coloca como noveno parametro:

```gml
function scr_add_man(man_role, target_company, spawn_exp, spawn_name, corruption, other_gear, home_spot, other_data = {}, skip_company_order = false) {
```

Las llamadas existentes estan bien formadas (`scripts/scr_trade/scr_trade.gml:97` y `:100`,
`scripts/scr_cheatcode/scr_cheatcode.gml`). La revision confundio la decision anterior de
no inspeccionar `other_data` con el contenido del plan vigente. No es una desviacion ni
requiere cambio de codigo.

### 3.6 H6 (bajo). La promocion es inmediata y el popup puede anunciar cero

**Ubicacion**: `scripts/scr_promote/scr_promote.gml:3-16`.

La rama de la vista 16 promociona en el acto y luego informa:

```gml
    scr_popup(localize("Veteran Guard"), localize("Promoted {0} Guardsmen to Veteran Guard.", [_vets]), "");
```

El comportamiento coincide con lo que dice el plan (seccion 12.4), asi que **no es una
desviacion**. Se deja anotado por dos motivos: no hay confirmacion previa (el jugador
promociona con un clic, sin poder rectificar), y si la seleccion no llega a 90 XP el popup
anuncia "Promoted 0 Guardsmen to Veteran Guard.", que es ruido.

### 3.7 H7 (bajo). Comentarios de "por que" perdidos

El plan justificaba dos puntos no obvios y la implementacion los dejo sin comentario:

- `scripts/scr_marine_struct/scr_marine_struct.gml:623-626`: el `return` temprano con
  tamano 0.1 para los roles de Auxilia. El plan lo explicaba: *"Sin esto, una leva de
  1000 guardsmen ocupa 1000 huecos de transporte (los mismos que 1000 marines) y no cabe en
  ninguna nave"*.
- `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml:27-33`: la lista de armas
  permitidas esta hardcodeada por nombre aunque el JSON ya usa tags para el Hellgun.

El estilo del repositorio pide comentario cuando el codigo existe por un motivo no
evidente. No es un fallo, pero el coste de reexplicarlo dentro de seis meses es alto.

### 3.8 H8 (menor). Segundo nombre para el mismo concepto

`scripts/scr_roster/scr_roster.gml:129` y `:314` usan el literal `"guardsman"` (minusculas)
como tipo de escuadra ficticio, mientras que el rol real es `"Guardsman"` (con mayuscula) y
la fuente unica de verdad es `auxilia_roles()`
(`scripts/scr_roster/scr_roster.gml:805-808`). Funciona, porque son dos espacios de nombres
distintos (filtro de formacion frente a rol), pero conviene saberlo antes de tocar esa zona.

### 3.9 H9 (preexistente, fuera del alcance de esta revision)

`scripts/scr_management/scr_management.gml:61-62` crea dos paneles en la misma coordenada:

```gml
        pane = instance_create(925, 180 - 48, obj_managment_panel);
        pane = instance_create(1125, 180 - 48, obj_managment_panel);
```

El primero se sobrescribe en la segunda linea y queda un panel vacio en x=925. No es de esta
implementacion (ya estaba en el repo), pero conviene arreglarlo por separado. El panel
AUXILIA nuevo, en x=25, no choca con nada: el hueco estaba libre.

## 4. Comprobaciones superadas

Todo lo que sigue se verifico contra el plan y contra las decisiones cerradas, y es
correcto.

| Decision cerrada | Valor | Implementacion | Correcto |
|---|---|---|---|
| 1. Precio por cabeza | 0.25 | `GUARD_REQUISITION_PER_HEAD 0.25` y `relative_trade_values["Guardsman"] = 0.25` | Si |
| 2. Disposicion | permiso, umbral 35, no baja | `new_demand_buttons(GUARD_DISPOSITION_GATE, "Guardsman", "merc", GUARD_TRADE_MAX)`; el campo `disp` solo habilita el boton | Si |
| 3. Cover save | Guardia 0.4, Astartes 0.15, nadie mas | `scripts/scr_clean/scr_clean.gml`, rama determinista | Si |
| 4. Sargentos | 1 por cada 10 | `scr_trade.gml:99-101`, `floor(num / GUARD_SQUAD_SIZE)` | Si |
| 5. Sargento sin ordenes ni aura | sin ordenes, buffs ni aura | no hay codigo de aura ni de ordenes para el rol | Si |
| 6. Retrato del sargento | copiado del fork | fase 8 sin ejecutar (H4) | No |
| 7. Tope de compra | 2000 | `GUARD_TRADE_MAX 2000` | Si |
| 8. Veterania | 5 XP por victoria, umbral 90 | `GUARD_BATTLE_XP 5`, `GUARD_VETERAN_XP 90`, 10 XP iniciales | Si |

Comprobaciones adicionales:

- Los datos de `weapons.json` (Lasgun, Autogun, Bayonet, Guard Chainsword), `armour.json`
  (Flak Armour con `ranged_mod` 0) y `unit_stats.json` (plantillas `guardsman` y
  `guard_sergeant`) son copias literales del fork, incluido `melee_hands: 0` en la Bayonet.
- El Hellgun lleva los tags `veteran_guard_only` y `requires_power_pack`. El segundo queda
  inerte, que es lo que decidio el plan (fase 11 opcional, el Power Pack no existe todavia
  en este repo).
- El tag `veteran_guard_only` se aplica en los dos slots de arma y tambien en la
  comprobacion previa del Armamentarium, con mensajes distintos para "arma no autorizada" y
  "solo Veteran Guard".
- El Skitarii queda fuera del gate de roles de Auxilia y conserva su Hellgun.
- La progresion cuadra: 10 XP de salida mas 5 por victoria son 90 XP en la victoria 16.
- El XP se reparte solo a supervivientes del indice real de participantes
  (`objects/obj_ncombat/Alarm_7.gml:414-422`), no a toda la compania.
- La mitigacion es determinista y no cambia a Skitarii, Sororitas, Rangers ni Orks.
- El tamano de transporte es 0.1 para los tres roles de Auxilia.
- `auxilia_roles()` es la fuente unica de verdad y la usan de forma coherente
  `scr_clean`, `scr_roster`, `scr_marine_struct`, `scr_unit_equip_functions`,
  `scr_special_view`, `scr_trade`, `scr_promote` y `objects/obj_controller/Alarm_6.gml`.
- La UI esta completa: vista 16, exclusion de la HQ en el detalle, atajo U, wrap de empresa
  ajustado a 16, titulos en los dos sitios, panel AUXILIA en hueco libre, filtro de roster y
  colocacion en la linea de mercenarios.
- Los tres JSON de datos parsean correctamente.
- Todas las lineas anadidas por la implementacion son ASCII de 7 bits. Los bytes no ASCII
  que quedan en los ficheros tocados son preexistentes.
- `git diff --check`: sin errores.

## 5. Desviaciones respecto al plan

| Plan | Implementacion | Veredicto |
|---|---|---|
| El override solo se activa con Guardsmen como unica demanda, "para que no se puedan colar otros bienes a barato" | Se cumple en el lado de las demandas, no en el de las ofertas | Desviacion (H2) |
| Sin la exclusion, "los guardsmen salen dos veces: en la Auxilia y en el Cuartel General" | Exclusion implementada en la vista de detalle, no en el panel de resumen | Desviacion parcial (H3) |
| Parametro opcional `skip_company_order` despues de `other_data` | Noveno parametro posicional | Conforme al plan; H5 fue un error de la revision |
| Retrato `sarge.png` copiado del fork | El codigo lo pide, el recurso no esta | Desviacion (H4) |
| `get_unit_size` con comentario justificando el 0.1 | Implementado sin comentario | Desviacion de estilo (H7) |
| Promocio en la vista 16 con cambio de rol y bonus de veterania | Igual que el plan | Conforme |
| Cover save determinista 0.4 / 0.15 | Igual que el plan | Conforme |
| Sargento por cada 10, sin ordenes ni aura | Igual que el plan | Conforme |
| Requisicion como precio, disposicion como permiso | Igual que el plan | Conforme |

## 6. Estado de proceso y riesgos

- Rama `Auxilia`, HEAD `3b1c271af` (`Documentacion`).
- 24 ficheros modificados y 1 sin trackear (`docs/INFORME_IMPLEMENTACION_AUXILIA.md`).
  **Ninguno commiteado.** El trabajo completo de implementacion vive solo en el worktree: si
  se pierde, se pierde.
- Sin compilacion y sin pruebas en runtime, segun el propio informe de implementacion.
- El informe de implementacion es honesto en ese punto y no afirma validacion en runtime.
  Esta revision mantiene esa linea: nada de lo que se dice aqui ha sido ejecutado en el
  juego.
- La documentacion del plan y de los documentos de investigacion tambien esta modificada
  sin commitear.

## 7. Orden de correccion sugerido

1. **H1**: una condicion en `guard_weapon_permitted` para la cadena vacia y el nombre de
   "ninguno". Es el arreglo mas pequeno y el que mas dano evita.
2. **H3**: mover el bloque del panel AUXILIA antes del panel HEADQUARTERS en
   `scr_management.gml`.
3. **H2**: decidir entre exigir requisicion exclusivamente en las ofertas o corregir el texto
   del plan. Requiere una decision del usuario, no una decision tecnica.
4. **H4**: incorporar `guardsman.png` y `Sarge.png` al arbol del proyecto, con el nombre
   exactamente igual al de la ruta del codigo, o generate resource original equivalente.
5. **H5, H6, H7, H8**: ajustes de estilo y documentacion, en la misma pasada que el resto.
6. Commit por fases, con una entrada por fase en `AQUI VAN LOS CAMBIOS.txt`, y despues una
   entrada final con la lista de pruebas ejecutadas.

## 8. Lista de comprobaciones pendientes en runtime

Ninguna de estas se ha ejecutado. Son las que hay que hacer dentro de GameMaker, una vez
corregidos los hallazgos:

1. Compilar y arrancar sin errores.
2. Comprar una leva de 100 y otra de 1000, y comprobar que llegan a la compania 0 con un
   sargento por cada diez.
3. Comprobar que la requisicion exigida es `ceil(cantidad * 0.25)` y que la disposicion no
   baja.
4. Comprobar que un Guard Sergeant por cada diez aparece en el panel AUXILIA y no en el de
   HEADQUARTERS, y que no hay duplicados en el resumen de gestion.
5. Entrar en la vista 16 con la tecla U, seleccionar Guardsmen y comprobar que la
   promocion respeta el umbral de 90 XP.
6. Matar Guardsmen en una batalla ganada y comprobar que sus armas vuelven al arsenal.
7. Abrir el popup de re-equipamiento sobre un Guardsman y comprobar que puede dejar un arma
   en `(None)` y que el mensaje de rechazo sale solo con un arma no autorizada.
8. Comprobar que un Guardsman no puede coger un Bolter, que un Veteran Guard si puede y que
   el Hellgun sigue reservado al Veteran Guard.
9. Comprobar que el Skitarii conserva su Hellgun.
10. Comprobar el cover save: un disparo a un Guardsman inflige cerca del 60% del dano, uno a
    un marine cerca del 85%, y uno a un Skitarii el 100%.
11. Comprobar que una leva de 1000 Guardsmen entra en una nave donde no caben 1000 marines.
12. Comprobar los retratos en pantalla con los recursos incorporados.

## 9. Registro de revisiones

| Revision | Fecha | Contenido |
|---|---|---|
| 1 | 2026-12-08 | Revision post implementacion de la Auxilia sobre el worktree sin commitear de la rama `Auxilia` (HEAD `3b1c271af`). Nueve hallazgos, ocho de ellos dentro del alcance de la implementacion. Comprobaciones superadas de las ocho decisiones de balance y de las capas de datos, creacion, comercio, gestion, combate, veterania y equipo. |

## 10. Seguimiento de correcciones

En la revision inicial se detectaron los problemas H1-H4 y H7, y se sugirieron
observaciones de menor prioridad. El seguimiento del worktree queda asi:

- **H1 corregido**: el gate permite `""` y `ITEM_NAME_NONE`, sin autorizar armas fuera
  de la lista de Auxilia. La recuperacion tras muertes y el re-equipamiento aun requieren
  prueba dentro de GameMaker.
- **H2 corregido**: el trato garantizado solo se usa cuando Guardsmen son la unica demanda
  y requisicion la unica oferta activa. Con otras ofertas se usa el calculo normal.
- **H3 corregido**: la extraccion de Auxilia ahora ocurre antes de indexar HEADQUARTERS en
  el resumen de gestion.
- **H4 parcialmente resuelto**: se incorporaron `guardsman.png` y `sarge.png` en
  `datafiles/images/units/`, usando el nombre exacto de runtime. Falta probar que se cargan
  y dibujan en GameMaker; los derechos de redistribucion siguen sin verificar.
- **H5 no aplica**: el parametro posicional despues de `other_data` es lo que pide el plan
  aprobado.
- **H6 sin cambio**: la promocion inmediata coincide con el comportamiento aprobado; el
  mensaje de cero promociones es una mejora opcional de interfaz.
- **H7 corregido**: se agregaron comentarios breves sobre la capacidad de transporte y la
  lista explicita de armas.
- **H8 no requiere cambio**: `"guardsman"` identifica un tipo de filtro de formacion,
  distinto del rol `"Guardsman"`.
- **H9 sin cambio**: es codigo preexistente y queda fuera de esta correccion.

No se ha compilado ni probado el juego en runtime. Todas las correcciones anteriores
siguen pendientes de validacion dentro de GameMaker.
