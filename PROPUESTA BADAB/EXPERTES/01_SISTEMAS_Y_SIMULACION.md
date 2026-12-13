# Revision de sistemas y simulacion para campanas dinamicas

Fecha: 2026-12-12  
Rol: revision independiente de diseno de sistemas y simulacion  
Documento revisado: `PROPUESTA BADAB (Legalmente distinta)/PROPUESTA_CAMPANAS_DINAMICAS.md`  
Estado recomendado: `RECOMMENDED` para las correcciones de abajo; el orden original de fases queda `REJECTED` como plan de ejecucion

## 1. Dictamen ejecutivo

El diagnostico de la propuesta es correcto en lo esencial. Chapter Master no dispone hoy de un
concepto de actor politico persistente, de una guerra como objeto, de un frente operacional ni de
un director de campanas. Los eventos actuales son incidentes aislados, mientras que Badab exige
que varios actores conserven estado, cambien de bando, negocien y produzcan consecuencias que
sobrevivan a la partida.

Sin embargo, la propuesta original no esta lista para implementarse por fases. Su conclusion
final recomienda "actores, conflicto, frentes, director, decision, simulacion, secuelas", pero
las Fases 1 a 3 separan propiedades que solo funcionan juntas. Un director sin actor no puede
gobernar un territorio; una simulacion de actores sin conflicto no tiene un objetivo claro que
perseguir; un actor no puede cambiar el control de un planeta antes de que exista control por
actor; y un frente no puede actualizarse sin la pertenencia de sus actores a un conflicto.

La recomendacion de este informe es:

1. Aceptar la direccion general: capa politica por encima de la compatibilidad con `eFACTION`.
2. Rechazar el inicio "Phase 3 onward" y la secuencia original de Fases 0 a 4.
3. Construir primero un vertical slice de un solo frente que incluya simultaneamente actor,
   territorio por actor, conflicto multipartido, decision con plazo, consecuencia politica y
   economica minima, resolucion agregada y guardado determinista.
4. Mantener `eFACTION` como contrato de compatibilidad, pero aceptar que hoy tambien es un
   contrato estrategico de territorio y economia. No puede tratarse como una capa puramente
   tactica sin una proyeccion explicita.
5. Dejar la simulacion politica completa, la IA de guerra, varios frentes simultaneos, la
   integracion tactica actor-a-actor y el contenido canonico de Badab para fases posteriores.

El error de mayor riesgo no es el modelo de datos propuesto. Es el orden. Una infraestructura
generica sin una guerra real que lo ejercite puede pasar sus pruebas y aun asi fallar al conectar
captura de territorio, decision del jugador, cambio de bando, economia y persistencia.

## 2. Hallazgos criticos

### 2.1 El alcance "Phase 3 onward" no es una unidad implementable

El README de `PROPUESTA BADAB/README.md` define el trabajo solicitado como "Phase 3 onward".
El numero de fase no describe una dependencia. La Fase 3 necesita elementos que la propuesta
pospone o define de forma insuficiente:

- `Conflict` necesita participantes que sean actores, no solo strings de `eFACTION`.
- El control de planeta por actor necesita una proyeccion compatible con `p_owner`.
- Un frente necesita participantes que pertenezcan a un conflicto.
- La simulacion off-screen necesita objetivos politicos de los actores, no solo fuerza abstracta.
- La decision necesita un actor destinatario y un efecto persistente.

Por tanto, "Phase 3 onward" debe conservarse, pero reinterpretarse como el conjunto de funciones
visibles, no como el orden de construccion. Se debe construir antes el minimo contrato de actor,
relacion, conflicto y turno que esas funciones necesitan.

### 2.2 `eFACTION` no es solo una capa tactica

La propuesta afirma que `eFACTION` puede conservarse para batallas, flotas, AI y sprites. En el
repositorio actual, `eFACTION` tambien gobierna territorio y economia:

- `obj_star.Create_0.gml:39-77` declara `p_owner` y otras propiedades por planeta como indices de
  `eFACTION`.
- `PlanetData.set_new_owner()` en `scripts/scr_PlanetData/scr_PlanetData.gml:255-258` solo puede
  cambiar esa faccion.
- `scr_star_ownership()` en `scripts/scr_star_ownership/scr_star_ownership.gml:2-175` decide el
  dueno del sistema contando planetas por `eFACTION` y tambien modifica la propiedad de planeta.
- `scr_income()` en `scripts/scr_income/scr_income.gml:21-41, 90-123` calcula recursos del jugador
  a partir de `p_owner`.
- `scr_planet_owned_by_group()` en `scripts/scr_system_search_helpers/scr_system_search_helpers.gml:146-156`
  decide grupo politico usando `p_owner`.
- `scripts/EndTurnBattle/EndTurnBattle.gml:234-267` usa `p_owner` y `opponent`, indexado por
  `eFACTION` para preparar el combate.

Por ello, anadir `p_owner_actor` sin definir quien es la fuente de verdad produce dos estados
potencialmente divergentes. La regla recomendada es:

- `p_owner_actor` es la verdad politica a nivel de actor.
- `p_owner` es una proyeccion de compatibilidad, igual a `actor.faction_ref`.
- Toda baja, captura o devolucion de control pasa por un unico adaptador que actualiza ambos.
- Las escrituras legacy directas sobre `p_owner` deben auditarse y pasar por ese adaptador o
  quedar explcitamente exentas.

### 2.3 La propuesta dice separar propiedad y control, pero solo define un actor de control

`PROPUESTA_CAMPANAS_DINAMICAS.md:191-207` propone `p_owner_actor` y `p_control_state`. Eso no
basta para representar ocupacion: un planeta puede ser reconocido a Fire Hawks y estar ocupado
por Astral Claws. Se necesita saber al menos quien ocupa y bajo que condiciones. Para el slice
inicial, el actor ocupante puede vivir en el frente; para el modelo general se recomienda
incorporar `p_controller_actor` o una referencia equivalente.

Tambien falta el equivalente actor de `p_first`. Si un planeta se secessiona y luego se limpia,
el retorno al primer dueno actual solo puede volver a `eFACTION.IMPERIUM`, no al capitulo que
originalmente lo controlaba. `p_first_actor` o una regla de contingencia equivalente es una
dependencia del modelo de territorio.

### 2.4 Un modelo de dos bandos no es multipartito

La propuesta usa `sides` en `Conflict`, y el frente usa un `attacker_actor` y un
`defender_actor`. Eso representa bien un duelo, pero no una guerra de Badab. En una guerra real
puede haber:

- Dos o mas alineamientos.
- Un actor neutral, observador o no alineado.
- Un actor que coopera con un bando en un frente y mantiene relaciones hostiles en otro.
- Un actor que entra, sale, cambia de bando o es expulsado.
- Una institucion que actua por su cuenta sin convertirse en un bando estable.

La estructura minima correcta no es `side_a` y `side_b`. Es un conjunto de alineamientos
identificados y participantes que apuntan a un alineamiento, con estado de participacion
propio. El conflicto debe admitir N alineamientos y participantes no alineados.

### 2.5 Campana y conflicto se duplicarian

La propuesta define fases tanto en `CampaignDefinition` como en `Conflict`, y define
`war_score`, `momentum`, `attrition` y `exhaustion` sin asignar dueno. Si la campana tambien
controla el progreso de la guerra, habra dos maquinas de estado que podran discrepar.

La division recomendada es:

- La campana narrativa decide que crisis intentar, que fases narrativas abrir y que decisiones
  presentar.
- El conflicto es dueno de participantes, alineamientos, objetivos estrategicos, frentes,
  condiciones de victoria y cierre.
- El frente es dueno del estado operacional de una localizacion.
- La decision es duena de una eleccion pendiente y sus consecuencias.
- El registro de eventos es una proyeccion para el jugador, no una fuente de verdad.

Una campana puede crear o hacer referencia a un conflicto. El conflicto no debe conocer la
campana que lo origino para evitar dependencia circular.

### 2.6 El orden de turno propuesto esta incompleto

El flujo de la propuesta resuelve conflictos y frentes antes de simular actores off-screen. Si
"simulacion off-screen" incluye deliberacion, eleccion de objetivos y compromisos, el frente
resuelve con decisiones del turno anterior. El orden correcto es:

1. Resolver expiraciones y hechos ya comprometidos.
2. Evaluar activadores de entrada.
3. Deliberar actores no controlados por el jugador.
4. Actualizar participacion y alineamientos del conflicto.
5. Resolver frentes.
6. Aplicar capturas y otras consecuencias atomicas.
7. Evaluar victoria, paz, colapso y salida de actores.
8. Evaluar activadores de salida y transiciones narrativas.
9. Generar registro y rumores.
10. Recalcular economia afectada.

La aplicacion de capturas debe ser atomica: primero se calcula el resultado; despues se
actualizan todos los campos relacionados. Un error a mitad de una captura no debe dejar un
frente resuelto, un planeta transferido y un actor con recurso ya consumido en estados
incompatibles.

### 2.7 La compatibilidad tactica no resuelve dos capitulos de la misma faccion

La estrategia de no reemplazar `eFACTION` es correcta para una transicion compatible. No
resuelve por si sola un combate entre Astral Claws y Fire Hawks: ambos pueden apuntar a
`eFACTION.IMPERIUM`, y las flotas enemigas actuales guardan un `owner` de faccion, no un
`actor_id` (`objects/obj_en_fleet/Create_0.gml:1-19`). `EndTurnBattle.gml:249-267` tambien
selecciona fuerzas enemigas por `eFACTION`.

Esto no obliga a reescribir el combate en el primer slice. Obliga a declarar el limite:

- En el slice, el frente se resuelve de forma agregada y no se exige un combate tactico entre
  actores de la misma faccion.
- Antes de permitir una batalla tactica actor-a-actor, el contexto de combate debe conservar
  opcionalmente `attacker_actor_id` y `defender_actor_id`, aunque el resto de la logica siga
  usando `faction_ref`.
- Si el producto no necesita que el jugador distinga a ambos capitulos en combate, esa limitacion
  debe ser visible en el diseno, no descubrirla durante la implementacion.

### 2.8 El sistema de decision necesita un modelo nuevo, pero no necesita abandonar la UI actual

`scr_audience()` en `scripts/scr_audience/scr_audience.gml:1-20` encola una audiencia y aplica
cambios inmediatos a relaciones de faccion. `scr_quest()` en
`scripts/scr_quest/scr_quest.gml:1-105` conserva nombre, faccion y fecha de expiracion, pero no
requisitos, opciones, resultado por defecto ni un modelo de opciones persistente.

La UI existente puede seguir mostrando un popup. El estado de la decision debe vivir fuera del
popup. Si el popup es la unica referencia, un guardado durante la decision pierde las opciones
o el plazo. La decision necesita `decision_id`, actor destinatario, opciones, requisitos,
`deadline_turn`, opcion por defecto, estado y efectos pendientes de aplicar.

### 2.9 La propuesta subestima economia y lealtad como dependencias de la simulacion

Un actor que no tiene recursos, deuda, legitimidad ni objetivos no puede negociar de forma
creible. La propuesta actual se concentra en territorio y fuerza, pero un capitulo puede aceptar
apoyo, rechazar una orden, desertar o ceder un objetivo por una obligacion futura.

No hace falta implementar la economia y la lealtad completas para validar la arquitectura. Si
hace falta un minimo con flujo verificable: por ejemplo, una decision consume recursos
abstractos, modifica una relacion y cambia la legitimidad del actor. El slice debe demostrar
esa cadena sin convertirse en un simulador economico general.

## 3. Evidencia del repositorio y consecuencias de diseno

| Subsistema | Evidencia actual | Consecuencia para la propuesta |
| --- | --- | --- |
| Incidentes aleatorios | `scr_random_event.gml:25-209` selecciona por Luck, frecuencia y disponibilidad; `214+` ejecuta ramas hardcodeadas | Es un generador de incidentes, no un director de guerra. Debe quedar en legacy o consumirse como fuente de hechos aislados |
| Eventos temporizados | `scr_event_code.gml:1-20` ordena por duracion; `35-255` resuelve `e_id` con ramas hardcodeadas | No puede representar fases relacionadas, condiciones de entrada ni decisiones con plazo |
| Diplomacia del jugador | `obj_controller/Create_0.gml:751-902` crea arrays por `eFACTION`; `scr_dialogue.gml:52-80` cambia `faction_status`; `scr_diplomacy_helpers.gml:1-66` calcula hostilidad y disposicion | Es una relacion jugador-macro-faccion. Una matriz actor-actor necesita otro modelo, no una extension implicita de estos arrays |
| Territorio | `obj_star/Create_0.gml:39-77`; `PlanetData.set_new_owner()`; `scr_star_ownership()` | `p_owner` es el estado estrategico actual. El control por actor necesita una regla de autoridad y proyeccion |
| Problemas locales | `Problem.gml:21-183` define temporizador, `per_turn` y `resolve`; `PlanetProblem.gml:45-119` conecta combate y UI | Es una tecnologia reutilizable para misiones locales, no un frente multipartido |
| Succession | `PlanetProblem.gml:580-624` resuelve contra corrupcion e influencia Tau | La War of Succession actual no modela dos capitulos rivales |
| Correccion de la fuente | `init_war_of_succession()` esta en `PlanetData.gml:2141-2151`, no en `PlanetProblem.gml` | La referencia de la propuesta debe corregirse antes de usarla como especificacion |
| Fin de turno | `scr_controller_helpers.gml:442-508` incrementa turno, liquida ingreso previo y programa `alarm[5]=6`; `Alarm_5.gml:500-523, 627-633` mezcla eventos, incidentes, research y problemas | No hay un punto unico y documentado donde ejecutar la simulacion politica |
| AI por estrella | `obj_star/Step_0.gml:49-95` ejecuta `scr_enemy_ai_a` a `scr_enemy_ai_e` mediante contadores; `scr_enemy_ai_a.gml:1221` llama `scr_star_ownership()` | La simulacion legacy ocurre de forma asincrona por frames. Un director no puede asumir que ya termino |
| Guardado de estrellas | `obj_star/Create_0.gml:319-363`; `PlanetData.gml:20-39` serializa propiedades `p_` | Un `p_owner_actor` como string ID seria un camino de guardado barato, siempre que se mantenga la convencion `p_` |
| Guardado de controller | `obj_controller/Create_0.gml:1013-1060`; `copy_serializable_fields()` en `scr_serialization_functions.gml:6-53` | Un registro de actores con structs no se guarda de forma generica. Requiere serializacion explicita y reconstruccion |
| Orden de carga | `scr_load.gml:20-160` carga estrellas, luego controller, despues flotas; `obj_star.post_load()` se llama al final | Las estrellas pueden guardar IDs antes de que existan actores. La validacion cruzada debe ocurrir en `post_load` |
| Version de guardado | `scr_save.gml:26-40` guarda `global.game_version`; `scr_load.gml:20-28` solo restaura chapter, seed y datos globales | La version de producto no es un esquema de campaign state con migraciones |
| RNG | `scr_save.gml:39` guarda `random_get_seed()` como `sod`; `scr_load.gml` no restaura ese estado | El estado exacto del generador no esta garantizado. Una simulacion politica necesita estado RNG explicito y persistente |
| Datos de capitulo | `datafiles/main/chapters/chapter_template.json:21-41, 117-126` contiene identidad, fuerza, estabilidad y cooperacion | Parte de la ficha puede reutilizarse, pero el formato esta orientado al capitulo del jugador y no a actores autonomos |
| Combate | `obj_en_fleet/Create_0.gml:1-19` usa `owner` de faccion; `EndTurnBattle.gml:249-267` indexa fuerzas por `eFACTION` | Actor identity no atraviesa hoy el limite tactico |

## 4. Limites del dominio y propiedad del estado

### 4.1 Objetos y responsabilidades

| Objeto | Es dueno de | No debe ser dueno de |
| --- | --- | --- |
| Actor | Identidad, faccion de referencia, estado, capacidad, recursos abstractos, objetivos | Una copia de su territorio; dialogo; resultados de combate |
| Relation | Relacion bilateral duradera: disposicion, confianza, miedo, agravios o deudas | Guerra, bando o decision de UI |
| Alignment | Identidad de un grupo de apoyo dentro de un conflicto | Actores o territorios; el conflicto es su dueno |
| Conflict | Participantes, alineamientos, objetivos, frentes, victoria, entrada y salida | Fases narrativas de una campana; detalles de una decision de UI |
| Front | Estado operacional en una localizacion: fuerzas, suministro, fortificacion, moral, asedio | Puntuacion global de la guerra; dialogo |
| Campaign | Progresion narrativa, activadores, decisiones y consecuencias de alto nivel | Estado tactico o copia de la guerra |
| Decision | Opciones, requisitos, plazo, resultado por defecto y estado | Un popup como unica fuente de verdad |
| Planet control | Actor reconocido, estado de control y ocupacion | Un frente completo o una campana |
| Event log | Vista de hechos para el jugador | Estado autoritativo de la simulacion |

### 4.2 Dependencias permitidas

```text
CampaignDefinition -> CampaignInstance -> Decision
CampaignInstance -------------------> Conflict
Actor <----------------------------- Conflict participant
Actor <-> Actor --------------------> Relation
Conflict ---------------------------> Front
Front -----------------------------> Location control
```

No se permiten dependencias inversas que hagan que un frente conozca la campana, o que una
campana duplique el estado de un frente para saber como va. Las consultas entre objetos se
resuelven por IDs estables.

Los nombres de los objetos son conceptuales y no deben convertirse en nombres de archivo ni
imponer una jerarquia de herencia en GML.

### 4.3 IDs y localizaciones

Los IDs de actor, conflicto, campana, relacion y objetivo deben ser strings autorales estables,
por ejemplo `astral_claws`, `badab_war` o `badab.front.primaris`. No se deben usar UUID
generados al cargar como referencias de authoring.

Un frente necesita una localizacion persistente. `Front.system_name` no es suficiente: los nombres
de estrella se generan y pueden no ser unicos. El modelo necesita un `system_id` estable mas
`planet_index`, o una clave de localizacion canonica equivalente. Si no se introduce esa clave,
un frente guardado puede apuntar a un sistema equivocado tras regenerar nombres o cargar una
partida.

## 5. Modelo de actores

### 5.1 Identidad y capacidad son cosas distintas

Un actor debe poder responder "quien es" sin depender de su poder actual. Los campos minimos
recomendados son:

- `actor_id`: string estable.
- `display_name`: nombre visible.
- `actor_type`: capitulo, institucion, gobierno o coalicion.
- `faction_ref`: `eFACTION` de compatibilidad; no define la identidad politica.
- `status`: activo, derrotado, exiliado, disuelto o equivalente.
- `home_location`: referencia opcional.
- `capability`: fuerza y limites estrategicos.
- `resources`: al menos una dimension economica abstracta.
- `commitments`: obligaciones, deudas o promesas.
- `goals`: prioridades que la IA y la diplomacia pueden consultar.
- `loyalty_state`: al menos una dimension de legitimidad o lealtad en el slice; multidimensional
  en una etapa posterior.
- `knowledge_state`: informacion conocida o rumors, si el slice lo necesita.

No se recomienda guardar `territory` como lista dentro del actor. La lista se deriva de
`p_owner_actor` y de los frentes. Duplicarla crea dos verdades y problemas de guardado.

### 5.2 Flotas y assets no son actores por defecto

La propuesta incluye "flota independiente" como tipo de actor. Eso puede ser valido para una
flota realmente independiente con voluntad politica, pero una flota normal es un recurso de un
actor. El tipo debe exigir un perfil de decision o una relacion de mando; de lo contrario,
crearia miles de actores sin capacidad de deliberar.

### 5.3 El jugador tambien necesita identidad politica

Para que el jugador sea comparable con un capitulo NPC, debe existir un `actor_id` estable,
por ejemplo `player`, aunque su implementacion continue respaldada por `obj_controller`. La
identidad politica no necesita convertirse inmediatamente en una reescritura del jugador. Necesita
poder participar de conflictos, recibir decisiones y tener relaciones con otros actores.

### 5.4 Serializacion de actores

`copy_serializable_fields()` solo copia valores simples y arrays de valores simples. Un array
`actors = [ChapterActor, ...]` seria omitido o produciria una advertencia. El estado guardado debe
contener solo datos simples, y la carga debe reconstruir constructores y metodos.

La forma de bajo costo de guardar `p_owner_actor` es util, pero no resuelve el registro de
actores. Ambos requieren una migracion coordinada: las estrellas pueden cargar IDs antes que el
controller, pero `post_load()` debe validar que cada ID exista y que cada relacion referencie
actores validos.

## 6. Simulacion diplomatica

### 6.1 Tres estados que hoy estan mezclados

La propuesta actual mezcla:

1. Como se sienten dos actores entre si.
2. Si ambos participan en una guerra.
3. Si existe un tratado formal.

Deben ser estados separados:

- `Relation`: opinion y balance bilateral durable.
- `ConflictParticipant`: participacion, bando y compromiso en una guerra concreta.
- `Treaty`: acuerdo formal con partes, terminos, duracion y efectos.

Un actor puede tener una relacion hostil con otro sin estar en el mismo conflicto. Dos actores
pueden estar en un conflicto y mantener una relacion cooperativa por razones tacticas. La paz
separada se modela como tratado; no es un string que reemplaza la guerra.

### 6.2 Direccion y representacion

Una matriz actor-actor puede ser dirigida. La disposicion de A hacia B no necesariamente es la
inversa. Para el slice basta un registro sparse de pares, con al menos:

- `from_actor_id`.
- `to_actor_id`.
- `disposition`.
- `trust` o `leverage` (confianza o influencia negociadora), si la decision lo necesita.
- `status`, solo para el estado de la relacion bilateral, si el dominio lo necesita; guerra y tratado
  siguen siendo objetos separados.

La actual `obj_controller.disposition[eFACTION]` debe seguir siendo la fuente de verdad para la
relacion del jugador con las macro-facciones. Las relaciones actor-actor son otra fuente de verdad
para actores politicos. Una proyeccion puede resumir actores de una macro-faccion para la UI, pero
no debe permitirse que una escritura en la proyeccion altere silenciosamente una relacion entre
actores.

### 6.3 Negociacion autonome

Una IA diplomatica no debe ser un `if` que declara guerra. La propuesta mas pequena que produce
consecuencias creibles es:

1. Cada actor evalua objetivos, capacidad, relaciones, obligaciones y riesgos.
2. Propone una accion compatible con su perfil.
3. Evalua la propuesta del otro actor.
4. Si la acepta, crea o modifica una relacion, un tratado o la participacion de un actor en el
   conflicto.
5. Registra la razon y el resultado como hechos consultables por la campana.

La negociacion puede ser determinista y basada en puntuaciones. No necesita texto generativo para
ser funcional. Los dialogos pueden elegir una presentacion, pero no deben decidir el resultado.

La IA politica completa, con perfiles, personalidad y generacion de argumentos, debe quedar
fuera del primer slice. Sin embargo, el slice debe probar al menos una transicion durable: una
decision cambia la relacion del jugador con un actor y esa relacion altera su participacion en el
conflicto.

## 7. Conflictos multipartidos

### 7.1 Participantes y alineamientos

La forma recomendada es:

- `alignments`: lista de `{alignment_id, name, status}`; el numero es variable.
- `participants`: lista de `{actor_id, alignment_id, status, joined_turn, objectives,
  commitment}`.
- `alignment_id` puede ser vacio o referenciar un alineamiento neutral para un participante no
  alineado.
- `status` del participante permite `active`, `inactive`, `defeated`, `withdrawn` o `expelled`.

Cambiar de bando actualiza la referencia `alignment_id` y deja un evento historico. No se borra
el pasado. Esto evita que una alianza temporal se convierta en una convencion rigida.

### 7.2 Puntuacion de guerra

`war_score` no debe ser una segunda verdad editable. Debe derivarse de eventos verificables:
objetivos capturados, control de localizaciones, frentes resueltos y condiciones de victoria. La
puntuacion puede ser una proyeccion para UI, pero las reglas de victoria deben consumir los mismos
hechos que la puntuacion, o consumir hechos comprometidos de forma independiente y nunca
editados manualmente.

Si se conserva `momentum`, debe ser por alineamiento y derivado de resultados recientes.
`exhaustion` debe pertenecer al actor o alineamiento, con efectos de recuperacion. No conviene
mantener un unico mapa de `attrition` sin indicar a quien pertenece.

### 7.3 Ciclo de vida

El conflicto debe atravesar estados inequivocos:

```text
latent -> active -> suspended -> active -> resolved
                    \-> collapsed
```

`resolved` significa que la guerra ha finalizado segun sus condiciones. Una paz separada no es
automaticamente el mismo estado que una victoria total, pero puede ser uno de sus resultados.
Al cerrar, el conflicto conserva participantes, frentes, hechos y consecuencias; no se borra para
que la memoria de campanas posteriores pueda consultarlo.

## 8. Frentes y territorio

### 8.1 El frente no es el planeta

Un `Front` es una operacion asociada a un conflicto y una localizacion. El planeta guarda el
resultado de control; el frente guarda como se llego a el. Separarlos permite:

- Captura sin perder el historial del asedio.
- Varios conflictos simultaneos en un sector.
- Un actor que continua tentando un frente ya resoluble por otra via.
- Un asedio que termina en retirada, negociacion o destruccion, no solo en captura.

Se recomienda impedir dos frentes activos con el mismo `conflict_id` y localizacion. Si una
localizacion requiere operaciones superpuestas, deben representarse como operaciones subordinadas
o canales de un mismo frente, no como dos resoluciones compitiendo por el mismo campo.

### 8.2 Estado operacional minimo

Cada frente necesita, como minimo:

- `front_id`, `conflict_id` y localizacion estable.
- Participantes por actor y sus contribuciones.
- `attacker_actor_id` y `defender_actor_id` pueden existir como roles, pero no deben excluir
  actores aliados del conjunto.
- `fortification`, `supply_attacker`, `supply_defender` o suministro por actor.
- `morale`, `siege_turns` y estado.
- Resultado y hechos que lo causaron.

La propuesta usa suministro agregado por atacante y defensor. Con tres o mas actores, el
suministro por actor y el total de cada alineamiento son una extension necesaria. Tambien debe
existir una regla clara de bloqueo: un actor sin suministro no puede iniciar una operacion, y un
actor en el bando defensor puede aportar suministro sin convertirse en el defensor principal.

### 8.3 Ownership y control

Regla propuesta:

```text
p_owner_actor = actor_id
p_owner = actor_registry.get(p_owner_actor).faction_ref
p_control_state = controlled | contested | occupied | blockaded | besieged | destroyed
```

`p_owner_actor` necesita un valor definido para mundos legacy o sin actor. Una cadena vacia puede
significar "sin actor especifico, usar p_owner", pero esa excepcion debe ser explicita. No es
recomendable usar `eFACTION.NONE` porque `NONE` ya es un valor de faccion y no identifica por si
solo la causa de la excepcion.

Toda transferencia debe pasar por un adaptador similar a:

```text
set_planet_actor_control(planet, actor_id, control_state)
```

El adaptador actualiza `p_owner_actor`, `p_owner`, caracteristicas de control, frente asociado,
hechos, registro y economia afectada. `PlanetData.set_new_owner()` actualiza hoy solo `p_owner`;
debe permanecer compatible, pero su semantica necesita quedar documentada: o actualiza el actor
cuando existe, o se reserva para transformaciones legacy que luego sincronizan el actor.

### 8.4 Ownership de sistema

`scr_star_ownership()` debe seguir calculando `star.owner` para la UI y los sistemas legacy. La
agregacion por `eFACTION` no puede distinguir dos capitulos imperiales, lo cual es correcto para
una proyeccion macro. El sistema puede conservar, ademas, una proyeccion actor si el producto lo
necesita, pero no debe reemplazar la regla macro actual sin una decision de diseno independiente.

## 9. Simulacion off-screen y frontera tactica

### 9.1 Resolucion agregada

Un frente no visible se resuelve con informacion agregada: fuerza comprometida, suministro,
fortificacion, moral, apoyo local y objetivos. El resultado puede ser captura, retirada,
atrincheramiento, negociacion o destruccion.

La formula debe producir una explicacion, no solo un numero final. Para cada turno conviene
registrar:

- Fuerza y suministro de cada actor.
- Modificadores aplicados.
- Desgaste o cambio de moral.
- Resultado y razon.

Un resultado que solo existe como mutacion de estado no permite que el jugador entienda la
campana ni que un test detecte una regresion.

### 9.2 Cuando el jugador esta presente

La regla mas segura es:

1. Si una fuerza del jugador esta comprometida en un frente, el frente entra en
   `awaiting_tactical_resolution`.
2. La resolucion agregada no se aplica todavia a ese frente.
3. Se materializa el combate con el contexto tactico existente y `faction_ref` para compatibilidad.
4. El resultado del combate se convierte en un hecho estrategico: bajas, moral, retirada o captura.
5. El director consume ese hecho una sola vez y reanuda el frente.

Si el jugador se retira, el frente no debe resolver como si la batalla hubiera ocurrido. Debe
existir un resultado explicito de retirada. Esto evita el doble conteo, un fallo comun cuando se
combaten resolucion agregada y combate tactico en el mismo lugar.

### 9.3 Determinismo y rendimiento

- Iterar actores, conflictos y frentes por IDs ordenados, no por orden de instancias ni por
  `with`.
- No usar el RNG global del juego para la campana sin aislarlo. Un estado RNG propio, serializado
  con la campana, evita alterar la secuencia legacy y permite la reproduccion.
- Guardar el estado RNG de campana. El campo `sod` actual no se restaura en `scr_load.gml`.
- No ejecutar director, conflictos o frentes en eventos `Step` o `Draw`.
- Ejecutar un unico tick por turno y hacer que cada efecto sea idempotente por un event id.
- Medir el slice con una carga significativamente superior a tres actores; el objetivo inicial puede
  ser 50 actores, 10 conflictos y 30 frentes sin degradacion perceptible.

El determinismo no significa que el resultado estrategico deba conservar la misma narrativa si
el jugador toma una decision diferente. Significa que, con el mismo estado, semilla, orden y
entradas, la simulacion produce el mismo resultado.

## 10. Jerarquia de eventos y efectos

### 10.1 Niveles

| Nivel | Responsabilidad | Persistencia | Ejemplo |
| --- | --- | --- | --- |
| Fact o flag | Hecho consultable | Si | `badab.tithe_refused` |
| Decision | Eleccion pendiente | Si, con plazo | Elegir bando |
| Incident | Evento legacy o de azar | Segun mecanismo actual | Evento aleatorio |
| Campaign | Arco narrativo | Definicion e instancia | Acto de Badab |
| Conflict | Guerra multipartida | Si | Guerra de Badab |
| Front | Operacion local | Si | Asedio de Badab Primaris |
| Local problem | Mision o incidente planetario | Si | Succession actual |
| Tactical battle | Resolucion materializada | Resultado comprometido | Combate del jugador |

La jerarquia no significa que todo tenga la misma interfaz. Significa que cada aspecto tiene un
dueno y un ciclo de vida. Un `PlanetProblem` puede generar un hecho que una campana consume, pero
no se convierte en un frente. Un `Front` puede generar un `PlanetProblem` para mostrar una
mision local, pero el estado de guerra permanece en el frente.

### 10.2 Director y registro de efectos

El director debe ser orquestacion, no un nuevo `switch` central. Las definiciones de campana
deben referenciar IDs de condiciones y efectos. Los efectos concretos viven en codigo y se
validan al cargar una definicion.

El `effect_registry` de la propuesta puede funcionar como runtime, con estas reglas:

- Una definicion serializable contiene IDs y parametros simples, no funciones.
- Un efecto declara si es idempotente.
- Cada ejecucion recibe un contexto con IDs, no referencias a structs de runtime.
- Los efectos desconocidos y los parametros invalidos fallan al validar la definicion.
- La campana no invoca `scr_random_event()` para obtener un resultado de fase. Si un incidente
  legacy debe alimentar una campana, el director lo consume como evento de entrada con un event id.

No conviene migrar de inmediato todos los eventos aleatorios. Migrar uno como prueba de efectos
puede ser util, pero no debe convertirse en una dependencia del vertical slice de guerra.

## 11. Orden de implementacion revisado

El orden recomendado no conserva las fases originales como gates independientes.

| Etapa | Objetivo | Incluye | Salida verificable |
| --- | --- | --- | --- |
| 0. Contrato de dominio | Fijar IDs, estado dueno, autoridad, compatibilidad y version | Actor minimo, relacion dispersa, estructuras Conflict/Front, reglas de control y version de esquema | Documento de contrato y validacion de definiciones; sin comportamiento visible |
| 1. Vertical slice "un frente" | Probar el circuito completo | 3 actores, 1 relacion por par relevante, 1 conflicto, 1 frente, 1 decision, 1 recurso abstracto, 1 valor de lealtad, resolucion agregada, registro, serializacion explicita, RNG propio, orden fijo, migracion legacy y validacion de efectos | Todos los criterios AC-01 a AC-16 |
| 2. Robustez del runtime | Hacerlo mantenible y portable | Ampliar migraciones y cobertura de serializacion, endurecer autoracion y preparar soporte de multiples versiones | Guardados de varias versiones; repeticion determinista sostenida; definiciones invalidas rechazadas |
| 3. Diplomacia e IA politica | Permitir relaciones y decisiones autonomas | Relaciones completas, tratados, objetivos, ofertas, alineamiento cambiante, entrada y salida | Actores pueden negociar y cambiar de alineamiento sin tocar el nucleo |
| 4. Escala del conflicto | Aumentar participacion y frentes | Varios alineamientos, varios frentes, proxies, agotamiento, bloqueos, niebla de guerra y consecuencias | Campana de varias decisiones con conflicto de varios bandos |
| 5. Integracion tactica | Materializar al jugador cuando corresponde | IDs de actor opcionales en combate, mapeo de roster y sprites, paso de agregado a tactico | Batalla actor-a-actor sin romper el combate legacy |
| 6. UI y contenido | Exponer y crear Badab | UI de guerra y decision, inspector, validador, Acto I y Badab completo | Badab jugable de principio a fin con puntos de control |

Las Fases 0 y 1 originales son utiles solo como componentes de las etapas 0 y 1 de esta tabla. La
Fase 2 original se divide entre las etapas 1, 3 y 4. La Fase 3 original es el nucleo de la etapa
1, no una etapa tardia. La Fase 4 original se divide entre las etapas 4, 5 y 6.

## 12. Prioridad de mecanicas

### 12.1 Must-have para el vertical slice

- Actor con ID estable, tipo, `faction_ref`, estado, capacidad, recursos abstractos y objetivos.
- Registro de actores con serializacion explicita, consultable por ID y validacion posterior a la carga.
- `p_owner_actor` y estado de control; `p_owner` como proyeccion compatible.
- Conflicto con participantes, alineamientos variables, objetivos y estado.
- Frente con participantes, suministro, fortificacion, estado y localizacion estable.
- Decision persistente con opciones, requisitos, plazo y resultado por defecto.
- Un tick de director por turno, con orden fijo.
- Resolucion agregada explicable.
- Cadena minima de diplomacia, economia y lealtad.
- Efectos idempotentes y registro de eventos como proyeccion.
- Version de esquema, migracion de guardados legacy y fallo ruidoso para versiones desconocidas.
- RNG de campana propio y serializado.
- Adaptador de compatibilidad con `eFACTION`.
- Pruebas de determinismo con reload.

### 12.2 Should-have despues del slice

- Relaciones completas con confianza, miedo, agravios y deudas, y matrices densas de mayor escala.
- Tratados de primera clase, paz separada y duracion.
- IA politica con objetivos, perfiles y ofertas.
- Cambio de bando, proxies, alineamientos no alineados y multiples conflictos.
- Suministro por actor, refuerzos, proxies, bloqueos y comunicacion.
- Ocupacion separada de propiedad.
- Economia estrategica con produccion, consumo, escasez e influencia negociadora.
- Lealtad multidimensional hacia el Imperium, el jugador, el Chapter Master y las instituciones.
- Integracion de niebla de guerra, rumores y conocimiento.
- Varios frentes simultaneos y pruebas de rendimiento.
- Paso al combate tactico con identidad de actor.
- UI de guerra, inspector de flags, validador y herramientas de autoria.

### 12.3 Deferred

- Simular cada marine NPC.
- Simular cada flota y cada ruta warp con detalle tactico.
- Reescritura completa de `eFACTION`, flotas o combate.
- Editor visual completo de campanas.
- Generacion libre de campanas por IA.
- Generacion de dialogo que decida mecanicas.
- Toda la cronologia canonica de Badab.
- Paz y secuencia diplomatica completas antes de validar el slice.
- Simulacion en la nube o local autonoma y tolerante a fallos; el sistema es por turnos y local.

## 13. Vertical slice recomendado: "Una decision, un frente"

### 13.1 Objetivo

Demostrar que una decision politica puede cambiar un actor, un recurso, una relacion y un
conflicto; que un frente agregado puede resolverse en varios turnos; y que todo el estado
sobrevive a un guardado y produce el mismo resultado si se repite.

No es un Acto I completo. Es una prueba de arquitectura con contenido minimo.

### 13.2 Estado inicial

- Actores: `player`, `astral_claws`, `fire_hawks`.
- Localizacion: un sistema y un planeta de prueba con `system_id` estable.
- Propiedad: Fire Hawks reconoce el planeta; Astral Claws opera un frente contra el.
- Conflicto: `badab_test_conflict`, con dos alineamientos y tres participantes. El jugador empieza
  neutral y puede incorporarse a uno de los alineamientos mediante una decision.
- Relaciones: una relacion dispersa entre el jugador y cada NPC, suficiente para que una decision
  tenga un requisito y una consecuencia.
- Frente: `badab_test_front`, con suministro y fortificacion, sin combate tactico.
- Decision: "Elegir bando o permanecer neutral", con plazo de dos turnos y resultado neutral por
  defecto.
- Recurso abstracto: `strategic_supply` o `treasury` por actor.
- Lealtad: un valor simple `legitimacy` o `imperium_standing` por actor para demostrar una
  consecuencia no militar.
- Registro: eventos de decision, negociacion, movimiento de frente y resultado.

### 13.3 Flujo

1. El director detecta que se cumplieron las condiciones de inicio.
2. Crea el conflicto, el frente y la decision.
3. El jugador elige bando, o la decision expira y se aplica el resultado por defecto.
4. La eleccion consume un recurso, modifica la relacion entre el jugador y el NPC y ajusta
   `legitimacy`.
5. El director actualiza la participacion del jugador en el conflicto.
6. El frente resuelve un turno de forma agregada y explica el resultado.
7. Tras un numero acotado de turnos, el frente captura, se retira o queda en atrincheramiento.
8. El director aplica la captura una sola vez, actualiza `p_owner_actor` y `p_owner`, y produce
   consecuencias.
9. El conflicto evalua su condicion de victoria.
10. La campana cierra y el registro cuenta una secuencia coherente.

### 13.4 Criterios de aceptacion

| ID | Criterio verificable |
| --- | --- |
| AC-01 | El slice crea y reconstruye tres actores con IDs estables; ninguna referencia usa el nombre visible como clave |
| AC-02 | El planeta muestra control de Fire Hawks y, tras captura, `p_owner_actor` es Astral Claws y `p_owner` sigue siendo el `faction_ref` esperado |
| AC-03 | Ningun actor se registra como parte de un conflicto solo por `eFACTION`; la pertenencia esta en el conflicto |
| AC-04 | El conflicto admite dos alineamientos, un participante neutral y un cambio de alineamiento del jugador |
| AC-05 | El frente dura entre tres y cinco turnos con reglas deterministas y produce captura, retirada o atrincheramiento |
| AC-06 | Cada turno del frente deja un registro con fuerza, suministro, modificadores, desgaste y razon del resultado |
| AC-07 | La decision conserva opciones, requisitos, plazo y resultado por defecto a traves de una recarga |
| AC-08 | Elegir bando consume recurso, cambia la relacion, cambia la legitimidad y altera la participacion del jugador |
| AC-09 | No se puede expirar la decision dos veces ni aplicar sus efectos dos veces |
| AC-10 | Guardar antes y despues de la decision, y guardar a mitad del frente, restaura el mismo estado logico |
| AC-11 | Dos ejecuciones con la misma semilla, guardado y orden producen el mismo estado final y el mismo registro |
| AC-12 | Un guardado legacy sin estado de campana carga, se migra a un estado sin actores y no altera los eventos aleatorios existentes |
| AC-13 | `scr_random_event(true)`, el fin de turno legacy, los ingresos y el combate existente siguen funcionando antes y despues del slice |
| AC-14 | La captura se refleja una sola vez en `p_owner_actor`, `p_owner`, estado de control, frente y registro; no hay transferencia parcial |
| AC-15 | Una definicion con efecto desconocido, participante inexistente o localizacion invalida falla en validacion, no a mitad de un turno |
| AC-16 | El slice no requiere batalla tactica actor-a-actor; el limite de resolucion agregada queda documentado |

## 14. Dependencias obligatorias

1. **Contrato de autoridad de territorio.** Definir `p_owner_actor`, `p_owner`, actor original,
   ocupacion y adaptador de transferencia. Sin esto, el slice no puede demostrar una captura.
2. **Identidad de localizacion.** Introducir `system_id` estable o clave canonica. Sin esto, un
   `Front` guardado no tiene destino seguro.
3. **Registro de actores serializable.** Implementar guardado/carga explicitos y validacion
   cruzada.
4. **Orden de turno unico.** Definir cuando corre el director respecto de la AI legacy, `Alarm_5`,
   los ingresos, los problemas locales y los eventos aleatorios.
5. **Contrato de conflicto.** IDs de alineamiento, participantes, objetivos, victoria y ciclo de
   vida.
6. **Contrato de relacion.** Definir direccion, claves, modificadores y separacion respecto de
   `faction_status`.
7. **Vocabulario de efectos.** IDs validos, contexto serializable, idempotencia y validacion.
8. **Almacen de decisiones.** Estado persistente separado de la UI y mecanismo de expiracion unico.
9. **Version de esquema y migraciones.** Version del estado de campana, no solo
   `global.game_version`.
10. **Control de aleatoriedad.** Estado RNG de campana persistente y separado del RNG legacy.
11. **Frontera tactica.** Decidir si el slice es solo agregado y cuando se permitira
    actor-a-actor.
12. **Economia y lealtad minimas.** Definir el abstracto suficiente para probar consecuencias, sin
    implementar antes los sistemas completos de otras revisiones.

## 15. Riesgos y mitigaciones

| Riesgo | Fallo concreto | Mitigacion |
| --- | --- | --- |
| Doble fuente de territorio | `p_owner` y `p_owner_actor` muestran actores distintos | Un solo adaptador de escritura; reconciliacion posterior a la carga; pruebas de toda escritura directa |
| La AI legacy pisa capturas | `scr_star_ownership()` o `scr_enemy_ai_a()` restauran `p_owner` en el mismo turno | Regla de precedencia del actor; auditoria de contingencias; el director y la AI legacy no compiten por el campo |
| Fases de campana y conflicto divergen | La puntuacion dice una cosa y la fase otra | Un dueno por campo; puntuacion derivada de hechos; no editable en la UI |
| Dos bandos demasiado estrechos | Neutrales y actores cambiantes no tienen representacion | Alineamientos variables y participantes con estado |
| Doble resolucion tactica | La resolucion agregada ya capturo y luego una batalla restaura el resultado | Estado `awaiting_tactical_resolution`; hecho tactico consumido una vez |
| RNG no reproducible | Una recarga cambia un resultado aunque la semilla global sea igual | RNG de campana serializable; orden fijo; no usar `with` para ordenar |
| Guardados con referencias rotas | Un actor, frente o localizacion no existe al cargar | Validar IDs en `post_load`; migrar legacy conocido; fallar ruidosamente ante un esquema desconocido |
| Crecimiento del registro JSON de actores | Cada actor guarda datos no serializables o duplica estado | Datos simples explicitos; constructores reconstruidos; no guardar metodos |
| Frentes con nombres ambiguos | Un sistema renombrado rompe el conflicto | `system_id` estable; nombre solo para presentacion |
| Actor sin capacidad de decision | La etiqueta "capitulo" crea miles de actores inertes | Perfil de autonomia y tipos de actor; flotas como recursos por defecto |
| UI antes de la verdad | La UI permite editar puntuacion, alineamiento y propiedad de forma inconsistente | La UI solo solicita comandos; el director es el unico escritor del estado estrategico |
| La compatibilidad se erosiona | Cada sistema legacy agrega un caso especial | Centralizar proyecciones en adaptadores; medir y limitar excepciones |
| Alcance de Badab | El equipo empieza por canon, dialogo y mapa antes de validar el circuito | Vertical slice como puerta; contenido canonico despues |
| Precision falsa | Un solo numero de fuerza no permite predecir todos los resultados | Usar dimensiones y resultados explicados; no exponer precision innecesaria |

## 16. Decisiones abiertas y defaults recomendados

| Decision abierta | Default recomendado |
| --- | --- |
| Quien puede ser actor | Capitulos, instituciones, gobiernos y coaliciones con voluntad; las flotas son recursos salvo caso especial |
| Como se representa al jugador | Actor `player` con adaptador a `obj_controller` |
| Direccion de las relaciones | Dirigida; dispersa; las relaciones macro existentes siguen separadas |
| Numero de alineamientos | Variable, con participantes no alineados |
| Propiedad y ocupacion | Actor dueno, estado de control y ocupante separado; actor original separado de faccion original |
| Fuente de `p_owner` | Proyeccion de `p_owner_actor.faction_ref` |
| Fuente de `faction_status` | Estado legacy del jugador; no se usa como participacion de actor |
| Fuente de la puntuacion de guerra | Derivada de objetivos, frentes y hechos; no editable |
| Relacion entre campana y conflicto | La campana narrativa referencia el conflicto; el conflicto no conoce la campana |
| Combate tactico actor-a-actor | Fuera del slice; antes se extiende el contexto tactico |
| Version de esquema | `campaign_schema_version` independiente de `global.game_version` |
| RNG | Estado local de campana, ordenado y persistido |
| Decision al expirar | Se resuelve una vez al inicio del turno, antes de nuevos eventos |
| Economia y lealtad | Dos variables abstractas en el slice; modelos completos despues |
| Niebla de guerra | Despues del circuito principal; no se aplica a eventos legacy sin una regla de visibilidad |

## 17. Conclusion y recomendacion final

La propuesta acierta al identificar que Chapter Master necesita una capa politica persistente y
orientada a datos. Su error principal es tratar esa capa como una secuencia de subsistemas cuando
los subsistemas son un contrato circular: un actor sin territorio no puede tener consecuencias; un
territorio sin actor no tiene dimension politica; un conflicto sin participantes no puede
resolver; un frente sin conflicto no tiene proposito; una decision sin estado persistente no
puede sobrevivir; y una simulacion sin guardado determinista no puede ser probada.

El siguiente trabajo no debe ser la "Fase 3" aislada ni un Badab completo. Debe ser el vertical
slice de un frente descrito en este informe, acompanado de una suite de pruebas de estado,
compatibilidad y determinismo. Si ese slice pasa AC-01 a AC-16, la arquitectura tendra evidencia
suficiente para escalarse hacia diplomacia, IA politica, logistica, economia, frentes multiples y
transicion tactica. Si no pasa, las fases posteriores solo multiplicarian un modelo incompleto.

La decision recomendada para el roadmap es: **RECOMMENDED** para el modelo por actores,
**RECOMMENDED** para conflictos multipartidos con alineamientos variables, **RECOMMENDED** para
frentes separados de `PlanetProblem`, **REJECTED** para el orden original de fases, y
**RECOMMENDED** para un slice de resolucion agregada de un frente como primera entrega.
