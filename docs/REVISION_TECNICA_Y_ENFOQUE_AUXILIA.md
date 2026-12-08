# Revision tecnica y enfoque de implementacion: Auxilia

## 1. Proposito

Este documento de revision acompana a `PLAN_IMPLEMENTACION_AUXILIA.md`; no lo reemplaza
ni lo modifica. Resume una revision tecnica independiente y propone un orden de trabajo
para implementar la Auxilia por fases, con pruebas que permitan detectar regresiones
antes de continuar.

Estado: analisis y enfoque propuesto. No se ha modificado codigo del juego.

## 2. Contexto de revision

- Rama revisada: `Auxilia`.
- HEAD al revisar: `39d75e21ccf1a619e70e5137cb3223c07cc9a00e` (`Parte 3.75`).
- El plan identifica como base `30fe9d09dca685316bbcd106461ef51bbb6a7b6e`.
- La comparacion entre esa base y HEAD no muestra cambios de codigo fuente; los cambios
  existentes son `.gitignore` y archivos PNG. Aun asi, cada fase debe partir del HEAD
  real de la rama y registrar su commit base.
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
de Marines. Para las creaciones en lote, omitir la ordenacion repetida y ejecutarla una
vez al final.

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

Dar experiencia solo tras una victoria y solo a Guardsmen que sobrevivieron y realmente
participaron. Antes de implementar, verificar si el indice de unidades de la batalla
conserva esa lista despues de la limpieza. Usar solo `location_string == battle_loc`
podria incluir unidades estacionadas en el lugar que no fueron desplegadas; si ese caso
es posible, usar la lista de participantes o definir explicitamente que tambien reciben
XP.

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

**Bloqueo previo a la implementacion:** el Hellgun ya es equipo inicial del Skitarii en
`datafiles/data/unit_stats.json`. El gate propuesto en la seccion 13.2 permite el Hellgun
solo a Veteran Guard y, por tanto, puede impedir que Skitarii lo equipe. El permiso debe
conservar el uso actual del Skitarii, ademas de permitirlo al Veteran Guard y denegarlo
al Guardsman normal. Debe haber una prueba explicita de que un Skitarii sigue naciendo con
Hellgun.

Salida esperada: las restricciones nuevas afectan solo a los roles previstos y no quitan
equipo existente a otras facciones.

### Paso 8. Retratos, cheats y regresion final

Anadir retratos y herramientas de prueba solo despues de que la creacion, gestion,
combate, XP y equipamiento funcionen. Hacer una pasada de extremo a extremo con grupos
pequenos y grandes; registrar errores de carga de imagen, UI fuera de pantalla y
rendimiento.

Salida esperada: flujo jugable completo y resultados de cada punto de la lista de
verificacion del plan.

## 5. Aclaraciones que recomiendo incorporar antes de implementar

1. **Hellgun y Skitarii:** corregir la regla para conservar el equipo inicial del Skitarii
   y anadir esa regresion a las pruebas.
2. **XP por participacion:** precisar si la elegibilidad depende de haber sido desplegado
   o solo de estar en la ubicacion de batalla. La verificacion del plan dice
   "disputo el combate", que es mas restrictivo que una comprobacion de ubicacion.
3. **Cover save:** describirlo como reduccion de dano determinista si se mantiene la
   formula propuesta; evitar decir que se "tira" una salvacion.
4. **Sargento:** con la decision actual de no dar ordenes, buffs ni aura, el sargento no
   comanda mecanicamente una escuadra. Es una unidad individual incluida a razon de uno
   por cada diez Guardsmen, no un lider al que el motor asigne hombres.
5. **HWT:** la fase opcional mezcla Heavy Weapons Team y Guard Squad bajo vida agrupada.
   Recomiendo evaluarlos por separado. Un HWT puede ser una sola entidad del roster que
   representa una dotacion y un arma, mientras que Guard Squad representa varias armas
   individuales y requiere modelar su fuerza restante. La dotacion exacta, el arma,
   formacion, coste y reglas de equipo del HWT deben decidirse antes de esa fase.
6. **Variedad de armas:** Plasma Gun y HWT con armas montadas no forman parte del alcance
   base actual. Si se quieren incluir, anadir una fase posterior para composicion de
   armas especiales y otra para HWT, con proporciones, limites y balance definidos.
7. **Consistencia documental:** la seccion 19 se titula "Decisiones abiertas (Ya se
   cerraron)" y aun contiene una frase que dice que ninguna decision bloquea las fases 0
   y 1. Tambien queda una pregunta incrustada sobre el sargento. Limpiar esos textos para
   que el documento sea una especificacion inequivoca.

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

Este documento registra un enfoque propuesto para recibir comentarios del equipo. No es
aprobacion automatica del plan ni autorizacion para implementar sin revisar los puntos
bloqueantes de la seccion 5. No se ha cambiado el plan original ni el codigo del juego.
