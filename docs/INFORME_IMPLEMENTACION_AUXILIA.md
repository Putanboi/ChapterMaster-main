# Informe de implementacion: Auxilia

## 1. Proposito y estado

Este informe registra el trabajo realizado sobre la rama `Auxilia` siguiendo el alcance
obligatorio de las fases 0-9 de `PLAN_IMPLEMENTACION_AUXILIA.md`. No reemplaza ni actualiza
el plan previo a la implementacion ni la revision tecnica previa.

Estado: implementacion y retratos presentes en el worktree, pendientes de compilacion y
pruebas dentro de GameMaker. Los retratos se copiaron desde el fork local a peticion del
usuario; sus derechos de redistribucion no se han verificado.

- Rama: `Auxilia`
- Base observada: `3b1c271af`
- No se crearon commits.
- No se descartaron los cambios documentales que ya existian antes de esta implementacion.

## 2. Alcance implementado

### Fase 0: Datos y macros

- Se agregaron las plantillas `guardsman` y `guard_sergeant` a `datafiles/data/unit_stats.json`.
- Se agregaron Lasgun, Autogun, Bayonet y Guard Chainsword a
  `datafiles/data/weapons.json`; Hellgun recibio tags de restriccion de veterano y Power
  Pack.
- Se agrego Flak Armour a `datafiles/data/armour.json`.
- Se definieron macros para tamano de escuadra, XP, umbral de veterania, limite de volley,
  mitigacion, precio, disposicion y limite de compra en `scripts/macros/macros.gml`.

### Fase 1: Creacion de unidades

- `scripts/scr_add_man/scr_add_man.gml` crea Guardsmen y Guard Sergeants como unidades
  individuales, con nombres imperiales, 10 XP iniciales y sus plantillas de equipo.
- Guardsmen reciben Autogun con probabilidad del 20%; el resto conserva Lasgun.
- Se agrego el argumento opcional `skip_company_order` para permitir creaciones por lote y
  ordenar la compania una sola vez al final. No se agrego introspeccion defensiva de
  `other_data`.

### Fase 2: Compra

- `scripts/scr_trade/scr_trade.gml` ofrece la leva al Gobernador con gate de disposicion
  35 y limite de 2000 Guardsmen por compra.
- El precio es 0.25 de requisicion por cabeza. El override de trato compara el ofrecimiento
  con `ceil(cantidad * 0.25)`, sin reducir la disposicion.
- Las compras crean un sargento por cada grupo completo de diez Guardsmen y omiten la
  ordenacion por unidad durante el lote.

### Fases 3-4: Gestion y roster

- `scripts/scr_management/scr_management.gml` agrega el panel Auxilia para la compania 0.
  Su posicion implementada es x=25 para no coincidir con Reclusium, que usa x=475.
- `scripts/scr_special_view/scr_special_view.gml` agrega la vista 16 y excluye los roles
  de Auxilia del listado de Headquarters.
- `scripts/scr_company_view/scr_company_view.gml` agrega navegacion y atajo U.
- `scripts/scr_ui_manage/scr_ui_manage.gml` muestra el titulo Auxilia.
- `scripts/scr_roster/scr_roster.gml` agrega filtro de formacion Guardsmen y coloca estos
  roles en la linea Hirelings. Los helpers de roles y promocion usados por otros scripts
  estan definidos en alcance global.
- `objects/obj_controller/Alarm_6.gml` permite la ruta de promocion de Auxilia sin tratarlos
  como Marines del Chapter.

### Fase 5: Combate y transporte

- `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml` agrupa
  disparos de Auxilia en pilas de hasta 100 unidades cuando hay espacio; si no hay una pila
  libre, conserva el comportamiento de agregar a una existente para no descartar disparos.
- `scripts/scr_marine_struct/scr_marine_struct.gml` asigna tamano 0.1 a los roles de
  Auxilia para calculos de transporte.
- `scripts/scr_clean/scr_clean.gml` aplica mitigacion determinista de 40% a Auxilia y 15%
  a Astartes. No se aplica a otras unidades.

### Fase 6: Experiencia y promocion

- `objects/obj_ncombat/Alarm_7.gml` otorga 5 XP al final de una victoria a cada Guardsman
  superviviente registrado como participante.
- `scripts/scr_promote/scr_promote.gml` promociona Guardsmen seleccionados con al menos
  90 XP a Veteran Guard desde la vista Auxilia.
- `scripts/scr_roster/scr_roster.gml` centraliza los helpers de roles y promocion.
- `scripts/scr_cheatcode/scr_cheatcode.gml` agrega cheats para crear unidades, conceder XP
  y promover.

### Fase 7: Restricciones de equipo

- `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml` restringe las armas de
  Auxilia a la lista de armas de Guardia, con Hellgun exclusivo de Veteran Guard.
- Skitarii queda fuera del gate de roles de Auxilia y conserva su Hellgun inicial y la
  posibilidad de volver a equiparlo.
- Los rechazos por arma no autorizada y por Hellgun no permitido usan outcomes y mensajes
  distintos de falta de stock. La comprobacion previa del Armamentarium tambien informa la
  restriccion.

### Fases 8-9: Retratos y cheats

- `scripts/scr_draw_unit_image/scr_draw_unit_image.gml` intenta cargar
  `images/units/guardsman.png` y `images/units/sarge.png` en runtime y registra un error si
  el recurso no existe.
- Se agregaron los retratos a `datafiles/images/units/guardsman.png` y
  `datafiles/images/units/sarge.png`, desde
  `Otros Forks (NO TOCAR TODAVIA)/Chapter-Master-1.5-Adeptus-Indomitus-main/datafiles/images/units/`.
  El archivo de origen del sargento se llama `Sarge.png`; se copio como `sarge.png` para
  coincidir exactamente con la ruta de runtime, tambien en sistemas sensibles a mayusculas.
- Las imagenes estan incorporadas, pero su visualizacion aun requiere prueba en GameMaker.
  Los derechos de redistribucion no se han verificado.
- Los cheats de prueba de Auxilia estan en `scripts/scr_cheatcode/scr_cheatcode.gml`.

## 3. Decisiones de diseno conservadas

- Guardsmen y sargentos son unidades individuales, no un contador de efectivos ni una
  unidad con vida agrupada.
- La compra ocurre en la compania 0 y llega al planeta natal.
- Precio: 0.25 de requisicion por Guardsman; el uso de `ceil` implica que una compra de
  entre 1 y 4 Guardsmen cuesta al menos 1 de requisicion.
- La disposicion minima es 35 y la compra no la reduce.
- Limite de compra: 2000 Guardsmen.
- Ratio de sargentos: uno por cada diez Guardsmen comprados; el ratio no asigna un sargento
  a una escuadra ni le concede ordenes, aura o buffs.
- Progresion: 10 XP iniciales, 5 XP por victoria sobrevivida como participante y umbral
  90 XP.
- Mitigacion: 40% para Auxilia y 15% para Astartes; se mantiene como reduccion determinista
  de dano.

## 4. Archivos de codigo y datos tocados

- Datos: `datafiles/data/armour.json`, `datafiles/data/unit_stats.json`,
  `datafiles/data/weapons.json`.
- Inicializacion y reglas: `scripts/macros/macros.gml`,
  `scripts/scr_add_man/scr_add_man.gml`, `scripts/scr_trade/scr_trade.gml`,
  `scripts/scr_unit_equip_functions/scr_unit_equip_functions.gml`,
  `scripts/scr_marine_struct/scr_marine_struct.gml`.
- Gestion y combate: `scripts/scr_management/scr_management.gml`,
  `scripts/scr_special_view/scr_special_view.gml`,
  `scripts/scr_company_view/scr_company_view.gml`,
  `scripts/scr_ui_manage/scr_ui_manage.gml`, `scripts/scr_roster/scr_roster.gml`,
  `scripts/scr_player_combat_weapon_stacks/scr_player_combat_weapon_stacks.gml`,
  `scripts/scr_clean/scr_clean.gml`, `scripts/scr_promote/scr_promote.gml`.
- Eventos y herramientas: `objects/obj_controller/Alarm_6.gml`,
  `objects/obj_ncombat/Alarm_7.gml`, `scripts/scr_cheatcode/scr_cheatcode.gml`,
  `scripts/scr_draw_unit_image/scr_draw_unit_image.gml`.

Los documentos de diseno e investigacion que ya estaban modificados antes de esta
implementacion se conservaron; este informe es la documentacion nueva del trabajo de
implementacion.

## 5. Validacion realizada

- Parseo JSON con Python de `unit_stats.json`, `weapons.json` y `armour.json`: correcto.
  Para el parseo se retiraron en memoria los comentarios de bloque preexistentes en
  `unit_stats.json`; no se modificaron esos comentarios ni se creo un archivo temporal.
- Referencias de armadura y armas iniciales de ambas plantillas: resueltas.
- Tags `veteran_guard_only` y `requires_power_pack` del Hellgun: presentes.
- `git diff --check`: correcto.
- Ambos retratos son PNG validos; las copias tienen los mismos SHA-256 que los archivos
  del fork local de origen.
- Las lineas agregadas al diff fueron revisadas para confirmar que son ASCII.
- Se revisaron estaticamente las reglas de compra, el gate de equipo, la vista Auxilia, la
  seleccion de roster, la asignacion de XP y el limite de pila. Esto no sustituye pruebas
  de ejecucion.

## 6. Pendientes y limites

1. Compilar y ejecutar en GameMaker. El entorno no tiene GameMaker ni Igor disponibles; el
   comando `gm` encontrado es un alias de PowerShell para `Get-Member`.
2. Verificar los derechos de redistribucion de los retratos antes de publicar o distribuir
   una build que los incluya.
3. Probar dentro del juego la compra, el caso de requisicion insuficiente, el pedido
   maximo, el tiempo de ordenacion, navegacion y ausencia de duplicados en gestion,
   seleccion de formacion, combate con pilas llenas, transporte, XP y promocion.
4. Probar que guardsman no puede equipar armas Astartes, Veteran Guard si puede equipar
   Hellgun, y Skitarii conserva el equipo y comportamiento previos.
5. Completar la prueba visual de los retratos incorporados.

No se ejecutaron pruebas automatizadas del juego ni una compilacion; no se afirma que la
implementacion este validada en runtime. No se creo ningun commit.
