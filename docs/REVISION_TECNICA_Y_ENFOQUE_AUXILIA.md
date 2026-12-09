# Revision tecnica y enfoque de implementacion: Auxilia

## 1. Proposito

Este documento de revision acompana a `PLAN_IMPLEMENTACION_AUXILIA.md`; no lo reemplaza
ni lo modifica. Resume una revision tecnica independiente y propone un orden de trabajo
para implementar la Auxilia por fases, con pruebas que permitan detectar regresiones
antes de continuar.

Estado: analisis y enfoque propuesto. No se ha modificado codigo del juego.

## 2. Contexto de revision

- Rama revisada: `Auxilia`.
- HEAD de codigo revisado antes de los cambios documentales: `3b1c271af`
  (`Documentacion`).
- El plan identifica como base `30fe9d09dca685316bbcd106461ef51bbb6a7b6e`.
- La comparacion entre esa base y HEAD no muestra cambios de codigo fuente; incluye
  documentacion, `.gitignore` y archivos PNG. Cada fase debe partir del HEAD real de la
  rama y registrar su commit base.
- El plan ya incorpora decisiones de precio, disposicion, cover save, sargentos,
  promociones, retratos y limite de compra.

## 3. Valoracion general

La arquitectura propuesta es viable para una primera version: cada Guardsman es una
unidad individual; vive en la compania 0; la Auxilia tiene una vista propia; y la columna
Hirelings permite incorporarla a batalla sin crear un sistema de formacion paralelo.
Dividir el trabajo y verificar cada fase reduce el riesgo de integrar muchas superficies
del juego a la vez.

La primera entrega debe mantenerse en ese alcance. No incluiria todavia Plasma Guns,
Heavy Weapons Teams, vehiculos ni unidades con vida agrupada. Son extensiones razonables,
pero requieren decisiones y pruebas de balance propias.

## 4. Enfoque propuesto

La implementacion debe seguir las dependencias del plan, no intentar completar toda la
Auxilia en un solo cambio. Cada fase termina con una partida o prueba focalizada y un
commit separado, segun la convencion del repositorio.

Los "Pasos" de esta revision son una secuencia de preparacion y verificacion, no una
segunda numeracion de fases. La numeracion canonica es la del plan:

| Paso de esta revision | Fase canonica |
|---|---|
| 0. Preparar base y pruebas | Preparacion, no es una fase de implementacion |
| 1. Datos y macros | Fase 0 |
| 2. Creacion de unidades | Fase 1 |
| 3. Compra y rendimiento | Fase 2 |
| 4. Gestion y roster | Fases 3 y 4 |
| 5. Combate y transporte | Fase 5 |
| 6. Experiencia y promocion | Fase 6 |
| 7. Restricciones de equipo | Fase 7 |
| 8. Retratos, cheats y regresion final | Fases 8 y 9 |

### Paso 0. Confirmar la base y preparar la prueba

1. Confirmar que la rama activa es `Auxilia` y que no hay cambios ajenos en el worktree.
2. Registrar el HEAD que sirve de base real para la implementacion.
3. Revisar los comandos de validacion documentados por el repositorio y preparar una
   partida de prueba. No asumir que una validacion automatica reemplaza las pruebas dentro
   de GameMaker.
4. Mantener el fork Indomitus como referencia de solo lectura.

Salida esperada: base reproducible, lista de validaciones y ningun cambio de juego.

### Paso 1. Datos y macros

Anadir las plantillas, armas, armadura y macros de la fase 0. Validar el JSON, arrancar el
juego y comprobar que el arsenal carga los elementos nuevos. No introducir aun roles o
reglas de combate.

Salida esperada: datos cargados sin errores y equipo visible en el Armamentarium.

### Paso 2. Creacion de unidades individuales

Anadir Guardsman y Guard Sergeant a la ruta de creacion existente. Comprobar el orden del
constructor, el equipo inicial, `allegiance`, los nombres, salud, ubicacion y contadores
de Marines. Para las creaciones en lote, usar el parametro opcional
`skip_company_order = false` de `scr_add_man`, pasar `true` y ejecutar la ordenacion una
vez al final. No inspeccionar campos opcionales de `other_data` ni anadir guardas de tipo
en esta ruta interna: los errores de contrato deben hacerse visibles.

Salida esperada: se pueden crear unidades de prueba sin compra, sin congelar el juego y
sin contarlas como Marines del Chapter.

### Paso 3. Compra y rendimiento

Anadir la demanda al comercio del Gobernador, el umbral de disposicion y el precio de la
leva. Confirmar el caso de compra completa, el rechazo por pago insuficiente, el numero
de sargentos, la disposicion sin cambios y el tiempo de creacion para el maximo previsto.

La formula actual usa `ceil(numero * GUARD_REQUISITION_PER_HEAD)`. Con un precio de 0.25,
eso hace que cualquier compra positiva de 1 a 4 Guardsmen cueste al menos 1 de
requisicion. La prueba debe comprobar y documentar este redondeo, o cambiar la regla si
se espera cobrar fracciones literales por grupos pequenos.

Salida esperada: el precio y el resultado del trato coinciden con la regla acordada y el
pedido maximo no bloquea la interfaz.

### Paso 4. Gestion y roster

Crear la vista Auxilia y excluir sus roles de la HQ. Comprobar filtros, paginacion,
navegacion, atajo y titulos. Despues, incorporar los roles al roster de batalla y asignar
la columna Hirelings.

Salida esperada: las unidades aparecen una sola vez en gestion y se pueden seleccionar
para una batalla en una linea separada.

### Paso 5. Combate y transporte

Implementar el limite de volley y el espacio de transporte. Probar una leva de 200 y otra
cercana al limite de compra; verificar que las pilas pueden apuntar a objetivos distintos,
que no se pierden disparos cuando se agotan los slots y que los supervivientes se
contabilizan correctamente.

El cover save del plan es una reduccion determinista del dano calculado, no una tirada
aleatoria para evitar impactos. La implementacion y los comentarios deben describir la
misma mecanica. Medir el dano total sobre muchas instancias, incluyendo impactos pequenos
que se redondean individualmente, y verificar por separado Guardia, Astartes y una unidad
auxiliar que no debe cambiar.

Salida esperada: combate y transporte funcionales sin afectar unidades ajenas a la
Guardia, salvo el cambio de Astartes que el plan declara intencional.

### Paso 6. Experiencia y promocion

Dar experiencia solo tras una victoria y solo a Guardsmen supervivientes del indice real
de participantes (`obj_ncombat.player_unit_index`). `add_unit_to_battle` agrega ahi las
unidades seleccionadas; usar solo `location_string == battle_loc` incluiria unidades
estacionadas en el lugar que no fueron desplegadas.

Probar muerto, superviviente desplegado, reserva en otra ubicacion y unidad no desplegada
en la misma ubicacion. Confirmar que la promocion afecta solo a Guardsmen elegibles y que
Veteran Guard permanece en Auxilia y en Hirelings.

Salida esperada: XP y promocion siguen exactamente la regla aprobada, sin recompensar por
error a unidades que no participaron.

### Paso 7. Restricciones de equipo

Aplicar la lista blanca de armas a la Guardia y probar las dos ranuras, los objetos de
inicio y los rechazos desde el Armamentarium. No reutilizar un mensaje que indique que el
objeto no esta en stock si el motivo real es que el rol no puede usarlo; usar un resultado
de rechazo apropiado y localizado.

**Correccion incorporada al plan:** el Hellgun debe seguir permitido para Skitarii, que
lo tiene como equipo inicial, y para Veteran Guard; Guardsman basico no puede equiparlo.
La prueba de regresion debe verificar que Skitarii nace con Hellgun.

Salida esperada: las restricciones nuevas afectan solo a los roles previstos y no quitan
equipo existente a otras facciones.

### Paso 8. Retratos, cheats y regresion final

Anadir retratos y herramientas de prueba solo despues de que la creacion, gestion,
combate, XP y equipamiento funcionen. Hacer una pasada de extremo a extremo con grupos
pequenos y grandes; registrar errores de carga de imagen, UI fuera de pantalla y
rendimiento.

Salida esperada: flujo jugable completo y resultados de cada punto de la lista de
verificacion del plan.

## 5. Resultado de la revision y puntos pendientes

1. **JSON de Lasgun:** se corrigio el delimitador de cierre del objeto `attack`.
2. **Hellgun y Skitarii:** el plan permite el arma a Skitarii y Veteran Guard y exige una
   prueba de que el equipo inicial del Skitarii no cambia.
3. **XP inicial:** Guardsman y Guard Sergeant reciben 10 XP al crearse. Con umbral 90 y
   5 XP por victoria, se requieren 16 victorias adicionales, no 18.
4. **Cover save:** es una reduccion determinista por impacto. La decision del 15% para
   Astartes ya esta cerrada y es un cambio global intencional; no depende de reclutar
   Auxilia.
5. **Sargento:** no comanda mecanicamente una escuadra. Es una unidad individual; el ratio
   de uno por diez no crea una asignacion de unidades.
6. **HWT y variedad de armas:** Heavy Weapons Teams y Plasma Guns siguen fuera de la
   primera entrega. Se recomienda separar el diseno del HWT del Guard Squad con vida
   agrupada.
7. **Disposicion:** la propuesta con suelo es historica y no debe implementarse. La
   preferencia vigente es no cobrar disposicion en compras y conservar los requisitos;
   los limites de compra de otras unidades quedan como seguimiento separado.
8. **Informe del fork:** `Sarge.png` existe; el problema documentado es la diferencia de
   mayusculas entre archivo y ruta solicitada.
9. **Consistencia:** el plan ahora aclara las decisiones cerradas, la respuesta sobre el
   sargento y que las diez fases obligatorias son 0-9. Las fases opcionales 10-13 y la
   fase 14 fuera de plan se cuentan aparte.
10. **AGENTS.md y revision de Codex:** al implementar, conservar comentarios solo cuando expliquen por que y
    no anadir guardas defensivas para fallos hipoteticos. La optimizacion de `scr_add_man`
    usa un parametro booleano opcional, sin `is_struct` ni `variable_struct_exists` sobre
    `other_data`. Eliminar comprobaciones de tipo en referencias internas que el flujo ya
    garantiza; conservarlas solo donde hay un caso real documentado, como una consulta de
    arma que devuelve `false` si no encuentra el item. La carga dinamica de retratos debe
    registrar un error si el recurso no existe.

## 6. Criterio para avanzar entre fases

No avanzar a la fase siguiente hasta que:

- el juego compile y arranque con los cambios de la fase actual;
- se completen sus pruebas especificas y las regresiones de sistemas cercanos;
- se revisen los cambios para confirmar que no alteran archivos fuera del alcance;
- el resultado y cualquier limitacion conocida queden anotados en el commit y en el
  registro de cambios indicado por el plan.

Si una prueba falla, corregir la causa en la fase activa antes de continuar. No ampliar el
alcance para ocultar un fallo ni revertir trabajo ajeno a la Auxilia.

## 7. Estado de esta revision

Este documento registra la revision y el enfoque propuesto para comentarios del equipo.
La revision se actualizo contra HEAD `3b1c271af`. Los cambios de esta tarea corrigen
documentacion; no se ha modificado codigo del juego.
