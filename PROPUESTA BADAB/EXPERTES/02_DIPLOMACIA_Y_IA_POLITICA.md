# Revision de diplomacia e IA politica para Chapter Master

Fecha: 2026-12-12  
Rol: revision independiente de diplomacia e IA politica  
Documentos revisados: `PROPUESTA BADAB/README.md`,
`PROPUESTA BADAB (Legalmente distinta)/PROPUESTA_CAMPANAS_DINAMICAS.md`,
`PROPUESTA BADAB/EXPERTES/01_SISTEMAS_Y_SIMULACION.md`,
`PROPUESTA BADAB/SYSTEMS/` y el codigo actual del repositorio  
Estado recomendado: `RECOMMENDED` para el modelo por actores y el motor de negociacion;
`REJECTED` para el uso de `disposition[]` como verdad diplomatica y para `faction_status = "War"`
como estado de guerra

## 1. Dictamen ejecutivo

El diagnostico de la propuesta DeepSeek es correcto en lo esencial: Chapter Master no puede
representar dos Capitulos imperiales que se relacionan de forma distinta, una institucion que
reconoce a un Capitulo y otra que no, un gobernador que negocia por su cuenta, una deuda entre
actores, una paz bilateral ni una IA que cambie de bando por una decision politica. El problema
no se resuelve anadiendo mas ramas a `scripts/scr_dialogue/scr_dialogue.gml`. Se necesita una capa
de actores y una simulacion diplomatica persistente, con el dialogo como presentacion de sus
resultados.

La recomendacion central es:

1. Usar un unico motor de diplomacia para el jugador, Capitulos NPC, instituciones, gobiernos,
   gobernadores y otros actores. El motor es comun; el perfil, los objetivos, la autoridad y las
   acciones disponibles varyan por tipo de actor.
2. Conservar `disposition[]` y `faction_status[]` como contrato legacy durante la transicion,
   pero no permitir que decidan la nueva simulacion. `disposition` puede ser una proyeccion de la
   opinion; `faction_status = "War"` no puede seguir siendo la verdad de una guerra.
3. Sustituir la relacion escalar por una relacion dirigida y multidimensional. `opinion` sirve
   como resumen y compatibilidad; confianza, miedo, respeto, afinidad, hostilidad, tension,
   reconocimiento, legitimidad, deuda y obligacion tienen semanticas distintas.
4. Dar a cada actor una agenda de objetivos y una intencion actual. La IA no "reacciona a
   disposicion": persigue objetivos, evalua terminos, negocia y escoge como cumplir esos
   objetivos.
5. Representar ofertas, solicitudes, demandas, amenazas, contraofertas y pactos como objetos
   persistentes con plazos, terminos, evaluacion y consecuencias idempotentes.
6. Separar opinion, guerra, tratado, obligacion, reconocimiento y alineamiento en conflicto.
   Una relacion hostil no implica guerra. Una guerra no se termina con una cadena global. Un
   tratado de paz solo obliga a sus partes.
7. Modelar legitimidad como reconocimiento de una autoridad sobre un dominio, no como otra
   opinion. Modelar lealtad institucional como relacion dirigida con una institucion, no
   reutilizar sin cambios el valor legacy `loyalty`.
8. Migrar mediante un adaptador, una representacion de compatibilidad para las audiencias
   actuales y una proyeccion controlada. El slice debe demostrar una negociacion actor-a-actor
   antes de que aparezcan muchos Capitulos NPC o una UI nueva completa.

La propuesta original subrepresenta la diplomacia. Define `relations = {}` como campo de actor
y menciona deudas y agravios solo como consecuencias de un conflicto, pero no define como se
evaluan una oferta, una amenaza, una contraoferta, la legitimidad, el honor, la reputacion, el
cambio de lealtad ni una paz entre partes. Tampoco define un objeto de negociacion: sus
decisiones de campana solo permiten elegir un bando y la simulacion fuera de pantalla se ocupa
de resolucion militar. Una negociacion debe ser un objeto politico que puede iniciar, suspender,
fallar, ser revelada o producir un tratado incluso sin campana activa.

## 2. Alcance y evidencia en el repositorio

| Area | Evidencia actual | Consecuencia diplomatica |
| --- | --- | --- |
| Identidad politica | `scripts/enums/enums.gml:1-17` fija 13 bandos con nombre, mas `NONE` y `_COUNT` | No distingue Capitulo, institucion, gobernador ni liderazgo |
| Relacion del jugador | `objects/obj_controller/Create_0.gml:751-902` crea arrays por `eFACTION` | Toda relacion durable es jugador-macro-faccion |
| Resumen de relacion | `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml:1-39` reduce `disposition` a amigo/neutro/hostil | No distingue por que obedecer, confiar o temer a un actor |
| Modificacion de relacion | `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml:41-65`; unas 53 llamadas a `alter_disposition` y unas 160 escrituras directas encontradas en el repositorio | Un cambio politico no tiene causa, direccion ni memoria |
| Estado de guerra | `objects/obj_controller/Create_0.gml:824-866` usa cadenas `Allied`, `Antagonism`, `War` | La guerra no tiene participantes, causas ni paz bilateral |
| Dialogo | `scripts/scr_dialogue/scr_dialogue.gml` tiene 3606 lineas y una gran cadena `if diplo_keyphrase` | Texto, reglas, guerra, economia y efectos estan acoplados |
| Opciones de dialogo | `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml:93-104` crea botones; `evaluate_chosen_diplomacy_option` ejecuta `goto` o `choice_func` | No existe propuesta persistente ni contraoferta |
| Opciones inertes | `scripts/scr_dialogue/scr_dialogue.gml:535-539` ofrece `Threaten`, `Bribe` y `Plausible Excuse` sin `goto` ni `choice_func` | Amenazas, sobornos y excusas no tienen reglas mecanicas |
| Alianza | `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:215-228` ofrece `Propose Alliance`, pero el flujo generico no implementa un tratado | Una alianza no es un estado diplomatico persistente |
| Demanda | `scripts/scr_demand/scr_demand.gml:49-468` usa `resistance` y dados por faccion | El resultado depende de excepciones codificadas, no de objetivos o legitimidad |
| Audiencias | `scripts/scr_audience/scr_audience.gml:1-20` encola `{faction, topic, audience_data}` y ademas cambia `disposition`, el estado y otros arrays de inmediato | El efecto ocurre antes de que el jugador vea o responda la audiencia |
| Audiencias persistentes | `objects/obj_turn_end/Alarm_1.gml:1-37` consume una pila en memoria | Una pila de audiencias con structs no es serializable por el serializador legacy actual |
| Misiones | `scripts/scr_quest/scr_quest.gml:1-105` usa tres arrays paralelos, el nombre visible como ID y un switch por nombre | No puede representar una obligacion bilateral, opciones o un actor destinatario |
| Limites de misiones | `scripts/scr_quest/scr_quest.gml:8-27` usa 30 espacios; `objects/obj_controller/Create_0.gml:611-614` reserva 60; `objects/obj_controller/Alarm_5.gml:451-466` recorre 40 | El contrato de misiones ya tiene limites inconsistentes |
| Lealtad legacy | `objects/obj_controller/Create_0.gml:606-609, 1232-1234`; `scripts/scr_loyalty/scr_loyalty.gml:1-164` | `loyalty` es un agregado hibrido de posicion, sospecha y causas nombradas; no es lealtad politica multidimensional |
| UI | `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:283-417` muestra ocho botones fijos por `eFACTION` | No hay ficha de actor, reposicion, historial ni panel de tratados |
| Serializacion | `scripts/scr_serialization_functions/scr_serialization_functions.gml:6-53` solo copia primitivos y arrays de primitivos | Un registro de actores, relaciones, propuestas y tratados necesita serializacion explicita |

La propia UI confirma el problema: el jugador ve una barra calculada desde
`disposition[eFACTION] / 200`, no una relacion. El dialogo puede usar la misma disposicion para
describir amistad, exigir una tregua y decidir una guerra. Eso demuestra que la medida resume
contexto, pero no representa las decisiones politicas que el juego necesita.

## 3. Critique de la propuesta DeepSeek

### 3.1 Lo que la propuesta acierta

- La faccion no debe ser el actor. Un Capitulo, una institucion y un gobernador necesitan IDs
  estables.
- La guerra debe ser un objeto y no una cadena de estado.
- `eFACTION` debe permanecer como contrato tactico durante la transicion.
- La decision con plazo debe vivir fuera de la ventana emergente.
- La simulacion fuera de pantalla necesita actores persistentes, no solo flotas.
- Los tratados, deudas y agravios deben ser memoria durable.

### 3.2 Lo que queda sin especificar

| Area | deficit en la propuesta | impacto |
| --- | --- | --- |
| Actor | `relations = {}` no tiene esquema, direccion ni semantica | No se puede escribir una IA coherente |
| Instituciones | Solo aparecen como tipo de actor | No hay mando, mandato, reconocimiento ni conflicto entre instituciones |
| Gobernadores | No aparecen como caso especifico | No pueden negociar autoridad local, recoger legitimidad ni una secession ambiciosa |
| Relacion | Solo `disposition`, `treaties`, `deudas`, `agravios` | No distingue miedo, confianza, respeto, afinidad, honor o reputacion |
| Objetivos | Se recomienda que el actor tenga `goals`, pero no hay esquema ni algoritmo | La IA sigue sin saber que perseguir |
| Ofertas | No existe una propuesta como objeto | Una decision no puede ser contraofertada, recordada ni dedicada |
| Peticiones | No hay terminos con otorgante, receptor, condicion o vencimiento | No se pueden crear obligaciones exactas |
| Amenazas | `Conflict` puede empezar, pero no hay credibilidad, linea roja o consecuencia | Amenazar es un evento, no una politica |
| Contraofertas | No hay generacion de contraofertas | Una negociacion solo puede aceptarse o rechazarse |
| Legitimidad | No aparece como mecanismo de reconocimiento | No se define quien reconoce a quien, sobre que dominio ni con que efecto |
| Confianza | Solo existe la disposicion general | No puede distinguirse la confianza en promesas del parecido o de la capacidad de presion |
| Miedo | No aparece como dimension propia | La coaccion y la sumision no pueden modelarse |
| Deuda | Se menciona como relacion o consecuencia, sin esquema | No se sabe deudor, acreedor, vencimiento, condicion ni consecuencia por incumplimiento |
| Obligacion | No tiene un registro propio frente a deuda y tratado | No se puede distinguir promesa, juramento, servicio futuro y penalizacion |
| Honor | No aparece | Un actor ligado al honor puede rechazar una oferta rentable |
| Reputacion | No aparece | La misma accion puede ser virtuosa entre pares y sospechosa para la Inquisicion |
| Lealtad politica | Solo se menciona cambio de bando en el conflicto | No se define lealtad institucional, reconocimiento ni apoyo interno |
| Paz | Se nombra `paz separada`, pero no hay estructura | No se puede terminar un conflicto sin cerrar todos los estados |
| Conocimiento | No hay estado epistemico | La IA usa informacion que el actor no conoce |
| UI | Solo hay decisiones y UI de guerra | No hay ficha de actor, editor de terminos, registro de tratados ni vista de memoria |
| Migracion | Dice "disposition y faction_status se mantienen" | No dice cual sistema escribe, cual lee ni como se evita la divergencia |
| IA | La simulacion compara fuerza, suministros, liderazgo y apoyo local | No hay politica autonomica de objetivos, restricciones, memoria ni explicacion |

### 3.3 Correccion respecto de la revision de sistemas

La revision `01_SISTEMAS_Y_SIMULACION.md` mejora correctamente la propuesta al:

- Separar `Relation`, `ConflictParticipant` y `Treaty`.
- Exigir N alignments y participantes no alineados.
- Rechazar el orden original de fases.
- Recomendar deliberacion antes de resolver frentes.
- Mantener `eFACTION` como proyeccion tactica, no como identidad politica.

Este informe mantiene esas conclusiones y agrega cuatro requisitos:

1. `trust` y `leverage` no deben ser el mismo campo. El poder de presion es capacidad, coste, precio o
   coercibilidad; la confianza es una creencia sobre el cumplimiento de promesas.
2. `debt` y `obligation` no deben ser numeros de una relacion. Son registros de deuda con IDs, partes,
   vencimiento y consecuencias.
3. `legitimacy` no debe ser una dimension social. Es reconocimiento de una pretension sobre un
   dominio. La relacion puede guardar una proyeccion de reconocimiento, pero la pretension es la
   verdad.
4. Una negociacion debe ser una sesion persistente de propuestas, no un unico registro con
   `proposal` y `counteroffer`. El historial, las rondas, las contraofertas y los terminos
   aceptados necesitan IDs propios.

## 4. Arquitectura recomendada

### 4.1 Un motor comun, politicas por tipo

Debe existir un solo motor de evaluacion y negociacion. No un motor para Capitulos y otro para
instituciones. La diferencia debe estar en los datos y las politicas.

| Tipo de actor | Responsabilidad politica | Estrategias iniciales |
| --- | --- | --- |
| `player_chapter` | Capitulo del jugador, con adaptador a `obj_controller` | Expone objetivos; sus propuestas las evalua el mismo motor |
| `chapter` | Capitulo autonomo con memoria, capacidad, objetivos y apoyo | negociar, buscar patron, formar coalicion, amenazar, buscar autonomia, separarse |
| `institution` | Autoridad del Imperium, Mechanicus, Inquisition, Ecclesiarchy u otra | exigir, reconocer, sancionar, investigar, negociar, delegar |
| `government` | Gobierno planetario o faccion local | negociar impuestos, buscar proteccion, reconocer patron, disputar control |
| `governor` | Oficial con jurisdiccion local y mandato | buscar autonomia, conservar cargo, negociar con Capitulos, buscar investidura |
| `warband` | Agrupacion militar externa o emergente | incursionar, servir a un patron, desertar, aceptar proteccion |
| `coalition` | Grupo temporal con una finalidad y obligaciones de sus miembros | coordinar, exigir contribucion, disolverse |
| `fleet` | Flota independiente con voluntad | solo si tiene un patrocinador o un perfil de decision explicito |

El Capitulo del jugador se registra como actor para que relaciones, obligaciones y tratados
tengan una identidad estable. Sin embargo, aceptar, rechazar o contraofertar sigue siendo una
decision explicita del usuario. El motor puede validar autoridad, recursos y terminos, pero no
debe simular una aceptacion del jugador ni ocultarla tras una puntuacion.

Una institucion no debe ser un megaactor que contiene a todos los Capitulos y luego compite
contra ellos. Las instituciones imperiales deben ser actores separados, con relaciones separadas
y una jerarquia de autoridad modelada con mandatos y pretensiones. Un "Imperium" contenedor puede
existir como coalicion o actor abstracto para compatibilidad, pero no debe absorber la
voluntad del Mechanicus, la Inquisition, la Ecclesiarchy o los Capitulos individuales.

### 4.2 Actor politico

El actor tiene identidad y capacidad, pero no debe copiar territorio, guerra ni relaciones.

```gml
{
    actor_id: "player",
    display_name: "The Player Chapter",
    actor_type: "player_chapter",
    faction_ref: eFACTION.PLAYER,
    status: "active",
    legal_status_ids: [],
    parent_authority_actor_id: "",
    acting_for_actor_id: "",
    jurisdiction_ids: [],
    capability_profile_id: "chapter_player",
    behavior_profile_id: "imperial_astartes",
    goal_ids: [],
    current_intent_id: "",
    allegiance_state_ids: [],
}
```

Campos y reglas:

- `actor_id`: cadena estable y autoral. No se usa el nombre visible como clave.
- `actor_type`: determina capacidades y politicas, no solo la presentacion.
- `faction_ref`: proyeccion legacy para batalla, sprite y flota. No define la posesion politica.
- `legal_status_ids`: estados formales registrados y delimitados por la autoridad que los
  concede. Un resumen como `imperial_subject` es solo una proyeccion legacy, no un estado global.
- `parent_authority_actor_id`: relacion administrativa, no necesariamente mando automatico.
- `acting_for_actor_id`: permite que un gobernador o enviado hable por una institucion solo si tiene
  mandato.
- `capability_profile_id`: datos de fuerza, suministros, economia y coercibilidad. El territorio se
  deriva de los propietarios; no se duplica en el actor.
- `behavior_profile_id`: preferencias y restricciones. No incluye funciones serializadas.
- `goal_ids`: agenda persistente. No es un campo de texto.
- `allegiance_state_ids`: lealtad y apoyo hacia un patron, una institucion o un lider concreto.

Un lider no necesita ser siempre un actor completo. Para una institucion, el titular del cargo
puede ser un registro:

```gml
{
    office_holder_id: "inquisitor_ordos_01",
    office: "inquisitor_lord",
    institution_actor_id: "inquisition",
    valid_from_turn: 88,
    valid_to_turn: -1,
}
```

Si un lider negocia, tiene un `Mandate` que limita su autoridad:

```gml
{
    mandate_id: "mandate_017",
    agent_actor_id: "inquisitor_ordos_01",
    principal_actor_id: "inquisition",
    jurisdiction_ids: ["badab_primaris"],
    allowed_action_ids: ["request_support", "threaten_investigation", "offer_pardon"],
    starts_turn: 88,
    ends_turn: 92,
    revocable: true,
}
```

### 4.3 Objetivos e intenciones

Una relacion no decide el comportamiento. El actor decide mediante sus objetivos.

```gml
{
    goal_id: "astral_claws.secure_recognition",
    actor_id: "astral_claws",
    goal_type: "secure_recognition",
    priority: 85,
    urgency: 60,
    target_actor_ids: ["imperium_sector_command"],
    target_location_ids: [],
    progress: 20,
    deadline_turn: 140,
    acceptable_cost: 55,
    success_condition_ids: ["autonomy_recognized"],
    failure_condition_ids: ["recognition_refused", "actor_destroyed"],
    status: "active",
}
```

```gml
{
    intent_id: "intent_031",
    actor_id: "astral_claws",
    goal_id: "astral_claws.secure_recognition",
    strategy: "coalition_and_pressure",
    target_actor_ids: ["fire_hawks", "player"],
    success_condition_ids: ["coalition_formed", "imperium_pressure_succeeded"],
    failure_condition_ids: ["coalition_collapsed", "actor_destroyed"],
    risk_tolerance: 70,
    acceptable_cost: 50,
    secrecy: "mixed",
    created_turn: 112,
    expires_turn: 124,
    status: "active",
}
```

`goal_type` es un ID registrado. `strategy` combina una accion politica con un objetivo. Los
perfiles pueden restringir las estrategias disponibles. Un actor no debe ofrecer una intencion
valida si no tiene capacidad, informacion o autoridad para ejecutarla.

### 4.4 Disposicion escalar frente a relacion multidimensional

El escalar debe permanecer como proyeccion, no como modelo de decision.

| Dimension | Rango recomendado | Significado | Consecuencia |
| --- | --- | --- | --- |
| `opinion` | -100 a 100 | Balance general del actor A sobre B como socio | Resumen y compatibilidad con `disposition` |
| `trust` | 0 a 100 | Credibilidad percibida de B para cumplir compromisos | Reduce el riesgo percibido al aceptar sus promesas |
| `fear` | 0 a 100 | Percepcion de que B puede y quiere daniar A | Habilita la coaccion; puede daniar la legitimidad y la confianza |
| `respect` | -100 a 100 | Estimacion de la capacidad, disciplina y honor de B | Afecta las preferencias y la disposicion a negociar |
| `affinity` | -100 a 100 | Cercania personal, ideologica o de causa | Explica simpatia que no es confianza |
| `hostility` | 0 a 100 | Intensidad actual del deseo activo de daniar | Alimenta amenazas, represalias y escalamiento |
| `tension` | 0 a 100 | Probabilidad de escalamiento | Hace un rechazo costoso en una crisis |

`stance` no se almacena como verdad. Se deriva de `opinion`, `hostility`, `tension`, los tratados y
los conflictos activos. La categoria de UI puede ser `allied`, `cooperative`, `cordial`, `neutral`, `strained`,
`rival`, `hostile` o `at_war`.

El poder de presion o `leverage` tampoco es una dimension de relacion. Se deriva de la capacidad
ejecutable de B sobre A, su costo, la legitimidad de B, la vulnerabilidad de A, el tiempo
disponible y el costo politico de complied. A puede temer a B sin que B tenga mucho poder: por
ejemplo, si B es debil, iracundo o improbable que cumpla su propia amenaza.

```gml
{
    from_actor_id: "player",
    to_actor_id: "astral_claws",
    opinion: 15,
    trust: 25,
    fear: 70,
    respect: 65,
    affinity: -10,
    hostility: 45,
    tension: 60,
    confidence: {
        opinion: 100,
        trust: 40,
        fear: 80,
        respect: 90,
        affinity: 30,
        hostility: 70,
        tension: 60
    },
    last_interaction_turn: 111,
    last_interaction_id: "negotiation_028",
    last_change_fact_ids: ["fact.tithe_dispute"]
}
```

La relacion es dirigida. A puede temer a B mientras B respeta a A. Cada actor mantiene su
valoracion privada. Un registro no necesita copias inversas, salvo que el diseno elija guardar en
cache una vista publica.

La confianza en una dimension desconocida debe tener `confidence` 0. Un 0 en `trust` con
`confidence` 0 no significa "desconfianza total": significa "no se conoce". La migracion no debe
inventar confianzas a partir de `disposition`.

#### Hechos y cambios causales

La relacion es una valoracion derivada, no un registro de eventos. Cada cambio debe apuntar a
hechos durables e inmutables:

```gml
{
    fact_id: "fact.tithe_dispute",
    fact_type: "tithe_refused",
    subject_actor_id: "astral_claws",
    object_actor_id: "imperium_sector_command",
    location_id: "badab_primaris",
    occurred_turn: 112,
    visibility: "public",
    verification_confidence: 100,
    source_actor_ids: [],
    parent_fact_ids: [],
    refutes_fact_ids: []
}
```

Reglas:

- Un hecho no se reescribe; una correccion genera otro hecho que lo refuta.
- Un hecho secreto solo es visible para los actores autorizados y nunca se usa como
  conocimiento publico por accidente.
- Una actualizacion de relacion, reputacion, reconocimiento o agravio registra sus causas.
- La UI y el registro explican el cambio mediante hechos, no mediante un numero interno.

La certeza epistemica pertenece a cada observador, no al hecho global:

```gml
{
    knowledge_entry_id: "knowledge_142",
    holder_actor_id: "astral_claws",
    fact_id: "fact.tithe_dispute",
    epistemic_status: "suspected",
    confidence: 60,
    learned_turn: 113,
    source_actor_ids: ["fire_hawks"]
}
```

`epistemic_status` puede ser `known`, `suspected` o `refuted`; lo desconocido se representa por la
ausencia de una entrada. Un actor nunca hereda automaticamente el conocimiento de otro. La
visibilidad del hecho decide quien puede descubrirlo; la entrada de conocimiento registra cuanto
lo acepta y por que lo aprendio.

Ejemplos que demuestran por que falla el escalar:

- Opinion 70, confianza 20, miedo 80: un aliado util pero no confiable.
- Opinion -50, confianza 80, miedo 70: un rival creible, asi que no se desafia.
- Opinion 20, reconocimiento 90: una institucion que puede dar una orden legal util.
- Opinion -20, afinidad 80: un actor que no aprueba la guerra pero comparte la causa.
- Opinion 40, sin deuda pendiente, honor 90: rechaza una oferta rentable por evitar insultos.
- Opinion 40, deuda material alta, honor 20: acepta por necesidad aunque el acuerdo sea humillante.

### 4.5 Legitimidad, autoridad y reconocimiento

La legitimidad no es "lealtad" ni "opinion". Es el derecho reconocido para ejercer una autoridad
sobre un dominio o tipo de decision.

```gml
{
    claim_id: "claim_astral_autonomy",
    claimant_actor_id: "astral_claws",
    authority_kind: "self_governance",
    jurisdiction_ids: ["badab_primaris"],
    scope: "chapter_internal",
    justification_key: "claim.local_charter",
    status: "contested",
    valid_from_turn: 112,
    valid_to_turn: -1
}
```

```gml
{
    recognition_id: "recognition_041",
    observer_actor_id: "imperium_sector_command",
    claim_id: "claim_astral_autonomy",
    stance: "contested",
    value: -40,
    confidence: 100,
    reason_fact_id: "fact.tithe_dispute"
}
```

El estado legal debe quedar ligado a la autoridad y al dominio que lo concede:

```gml
{
    legal_status_id: "legal_status_012",
    actor_id: "astral_claws",
    authority_actor_id: "imperium_sector_command",
    jurisdiction_ids: ["badab_primaris"],
    status: "imperial_subject",
    recognition_id: "",
    valid_from_turn: 88,
    valid_to_turn: -1
}
```

Una institucion puede reconocer la autoridad industrial de un Capitulo sin reconocer su
autonomia politica. Por eso el estado legal no puede ser un unico enum global del actor.

Efectos de reconocimiento:

- Una institucion cuya autoridad es reconocida puede emitir ordenes con mayor legitimidad.
- Un Capitulo que no reconoce a una institucion aun puede ser coaccionado, pero la
  obediencia tiene un coste mayor.
- El reconocimiento puede ser especifico: el Mechanicus puede reconocer la autoridad industrial
  mientras la Inquisition rechaza la pretension politica.
- Un gobernador puede buscar investidura de una institucion mientras otra apoya a un rival.

La relacion puede mantener una proyeccion `recognized_authority_score` para consultas rapidas, pero
la pretension y el reconocimiento son la fuente de verdad. La proyeccion debe poder reconstruirse.

### 4.6 Lealtad institucional, sospecha, honor y reputacion

#### Lealtad institucional

La lealtad es dirigida hacia una institucion, orden o lider. No debe ser un valor global.

```gml
{
    allegiance_state_id: "allegiance_009",
    actor_id: "astral_claws",
    target_actor_id: "imperium_sector_command",
    institutional_loyalty: 35,
    support_for_declared_path: 55,
    confidence: 100,
    last_cause_fact_id: "fact.refused_crusade"
}
```

`support_for_declared_path` representa la cohesion interna o el apoyo de los subgrupos relevantes. Un
Capitulo puede tener alta lealtad institucional y baja cohesion, o ser secessionista y cohesivo.

#### Sospecha

La sospecha es una creencia dirigida sobre la herejia, la corrupcion o la deslealtad de otro actor.
No es lealtad, opinion ni una relacion de afinidad.

```gml
{
    suspicion_state_id: "suspicion_027",
    holder_actor_id: "inquisition",
    subject_actor_id: "player",
    hidden_value: 35,
    public_value: 10,
    confidence: 90,
    evidence_fact_ids: ["fact.player_held_badab_primaris"],
    status: "active"
}
```

`hidden_value` es la creencia privada de quien sospecha. `public_value` es la version publicada por
las organizaciones con autoridad para hacerla. Las dos deben divergir de forma deliberada cuando
existan pruebas que todavia no sean publicas, no por un error de sincronizacion. La sospecha
activa puede activar inspecciones, exigir pruebas o funcionar como reputacion de herejia ante
una audiencia.

#### Honor

El honor es un perfil de preferencias y restricciones, no un medidor de bueno o malo.

```gml
{
    behavior_profile_id: "astral_claws_honorbound",
    oath_weight: 90,
    truthfulness_weight: 65,
    public_honor_weight: 80,
    pragmatism_weight: 25,
    aggression_weight: 70,
    retaliation_weight: 85,
    risk_tolerance: 60
}
```

Un actor `honor_bound` puede rechazar un termino que humilla a su Capitulo, aunque el valor
material sea positivo. Debe poder reparar el acuerdo con una disculpa, una restitucion o un
endoso publico.

#### Reputacion

La reputacion es la creencia publica sobre un sujeto ante una audiencia y en un dominio. No es global.

```gml
{
    reputation_id: "reputation_055",
    subject_actor_id: "player",
    audience_actor_id: "astral_claws",
    domain: "battlefield_reliability",
    value: 65,
    confidence: 80,
    evidence_fact_ids: ["fact.player_held_badab_primaris"],
    updated_turn: 114
}
```

Dominios iniciales: `military_competence`, `honor`, `faith`, `obedience`, `pragmatism`,
`xeno_contact`, `heresy_risk` y `political_reliability`. Una accion puede mejorar la reputacion
entre Capitulos pares y empeorar la sospecha en la Inquisition.

#### Compatibilidad con `loyalty` legacy

El valor actual `obj_controller.loyalty` mezcla al menos:

- Posicion institucional por el trato con el Imperium.
- Sospecha de herejia o evasion de inspecciones.
- Causas nombradas como `Refusing to Crusade`, `Lost Standard` o `Crossing the Inquisition`.
- Una diferencia entre valor oculto y mostrado (`loyalty_hidden` frente a `loyalty`).

No debe mapearse uno a uno a la nueva lealtad institucional. La migracion debe conservar el valor
legacy y convertirlo gradualmente mediante causas auditadas. Las entradas `loyal_num` pueden
alimentar causas de sospecha o agravios, pero no confianza ni deuda generica.

### 4.7 Ofertas, peticiones, demandas, amenazas y contraofertas

Una propuesta debe tener terminos dirigidos y evaluables. Un termino indica exactamente quien da,
quien recibe y que obtiene.

```gml
{
    term_id: "term_022",
    term_type: "troop_commitment",
    giver_actor_id: "player",
    receiver_actor_id: "astral_claws",
    amount: 2,
    unit: "battle_companies",
    target_id: "badab_primaris",
    condition_ids: ["condition.hold_system_12_turns"],
    starts_turn: 115,
    ends_turn: 127,
    one_time: false,
    priority: 70,
    obligation_template_id: "obligation.troop_support"
}
```

Tipos de termino iniciales:

- `resource_transfer`.
- `troop_commitment`.
- `fleet_commitment`.
- `territory_access`.
- `territory_recognition`.
- `formal_recognition`.
- `non_aggression`.
- `mutual_defence`.
- `guarantee`.
- `joint_operation`.
- `trade_concession`.
- `tribute_or_tithe`.
- `information`.
- `public_endorsement`.
- `safe_passage`.
- `prisoner_release`.
- `blood_debt`.
- `apology`.
- `forgiveness`.
- `command_restriction`.
- `authority_recognition`.

La propuesta y la sesion deben ser registros separados:

```gml
{
    negotiation_id: "negotiation_028",
    initiator_actor_id: "astral_claws",
    target_actor_id: "player",
    channel: "sealed_envoy",
    topic: "mutual_defence",
    status: "active",
    opened_turn: 112,
    deadline_turn: 116,
    round: 2,
    max_rounds: 4,
    proposal_ids: ["proposal_018", "proposal_019", "proposal_020", "proposal_021"],
    current_proposal_id: "proposal_021",
    considered_fact_ids: ["fact.tithe_dispute", "fact.badab_front_threatened"],
    secrecy: "mixed",
    resolution_fact_id: ""
}
```

```gml
{
    proposal_id: "proposal_020",
    negotiation_id: "negotiation_028",
    proposer_actor_id: "player",
    target_actor_id: "astral_claws",
    action_type: "offer",
    parent_proposal_id: "proposal_019",
    term_ids: ["term_022", "term_023"],
    proposer_goal_id: "player.stabilize_badab_front",
    proposer_intent_id: "intent_player_007",
    red_line: "",
    threat_term_ids: [],
    deadline_turn: 116,
    status: "superseded",
    created_turn: 113,
    evaluation_snapshot_id: "evaluation_020"
}
```

La evaluacion debe ser una instantanea persistente, no un valor temporal que solo exista durante
la llamada:

```gml
{
    evaluation_snapshot_id: "evaluation_020",
    proposal_id: "proposal_020",
    evaluator_actor_id: "astral_claws",
    evaluator_goal_id: "astral_claws.secure_recognition",
    evaluator_intent_id: "intent_031",
    considered_fact_ids: ["fact.tithe_dispute", "fact.badab_front_threatened"],
    knowledge_entry_ids: ["knowledge_142", "knowledge_143"],
    utility_components: {
        goal_fit: 80,
        material_value: 60,
        recognition_fit: 40,
        obligation_credit: 0,
        affinity_fit: 60,
        respect_fit: 80,
        threat_pressure: 0,
        concession_cost: 30,
        retaliation_risk: 10,
        reputation_loss: 5
    },
    total_utility: 45,
    result: "counter",
    reason_code_ids: ["reason.insufficient_recognition", "reason.honor_constraint"],
    created_turn: 113
}
```

`considered_fact_ids` y `knowledge_entry_ids` fijan la epistemologia usada por la decision. Las razones
deben ser publicables en forma general y los componentes exactos quedan para el inspector de
desarrollo. En este ejemplo, `proposal_021` seria la contraoferta de Astral Claws al jugador:
tendria `proposer_actor_id = "astral_claws"`, `target_actor_id = "player"`,
`parent_proposal_id = "proposal_020"` y su propia instantanea de evaluacion. Nunca sobrescribe la
propuesta anterior.

Valores iniciales de `action_type`:

- `offer`: transferencia o beneficio no reciproco.
- `request`: peticion, posiblemente con intercambio.
- `demand`: condicion de cumplimiento con fecha limite.
- `threat`: consecuencia si no se cumple una condicion.
- `counter`: propuesta modificada que responde a otra.
- `guarantee`: promesa condicional de apoyo.
- `apologize`: intento de reparar un agravio.
- `forgive`: condonacion de una deuda, obligacion o agravio.
- `withdraw`: retiro formal de una propuesta.

Estados iniciales de una propuesta: `pending`, `superseded`, `accepted`, `rejected`, `expired` y
`withdrawn`.

Una amenaza necesita como minimo:

- `red_line`.
- `deadline_turn`.
- `threat_term_ids` o un ID de consecuencia registrado.
- Capacidad visible para el objetivo.
- Consecuencia clara si no se cumple la condicion.

La credibilidad no se guarda como una opinion subjetiva. Se calcula a partir de la capacidad, la
vulnerabilidad, las pruebas, la reputacion y las amenazas anteriores cumplidas. Una amenaza no
creible puede hacer que el actor pierda respeto o gane confianza al descubrir un farol.

### 4.8 Deudas y obligaciones

Las deudas y las obligaciones no son dimensiones de una relacion. Son compromisos durables con
partes, estado y consecuencias propias; una deuda material es una clase de obligacion.

```gml
{
    obligation_id: "obligation_031",
    debtor_actor_id: "player",
    creditor_actor_id: "astral_claws",
    obligation_type: "troop_support",
    value: 2,
    unit: "battle_companies",
    source_proposal_id: "proposal_020",
    source_term_id: "term_022",
    created_turn: 115,
    due_turn: 127,
    condition_ids: ["condition.hold_system_12_turns"],
    status: "active",
    priority: 80,
    breach_consequence_ids: ["consequence.terminate_defence_pact"],
    transferable: false
}
```

Estados: `active`, `fulfilled`, `breached`, `disputed`, `waived`, `expired`.

Reglas:

- Un termino que promete una accion futura crea una obligacion al aceptar el acuerdo.
- Un termino de una sola vez que transfiere recursos se cumple de inmediato y no crea una
  obligacion futura, salvo que tenga una parte recurrente.
- Cumplir mejora la confianza, el honor y la reputacion ante las audiencias relevantes.
- Incumplir reduce la confianza, crea un agravio y puede romper tratados.
- Reclamar una obligacion antigua puede aceptarse como cooperacion o percibirse como humillacion.
  `honor` y `affinity` deben poder modificarlo.
- Una deuda puede renegociarse, transferirse o perdonarse mediante una propuesta.

Una deuda material usa `obligation_type = "debt_material"` y exige valor, unidad y vencimiento.
Un juramento o servicio puede ser una obligacion sin cantidad liquidable. Ambos pueden compartir
el registro base, pero no deben compartir una dimension escalar ni un unico efecto de
incumplimiento.

### 4.9 Reclamos y agravios

Un agravio es una memoria durable de un dano o una afrenta, vividos por un actor. No es un
hecho universal: el mismo incidente puede ser grave para una institucion y irrelevante para
otra audiencia.

```gml
{
    grievance_id: "grievance_018",
    holder_actor_id: "astral_claws",
    subject_actor_id: "imperium_sector_command",
    category: "tithe_refusal",
    cause_fact_id: "fact.tithe_dispute",
    severity: 70,
    confidence: 100,
    publicness: "public",
    status: "active",
    created_turn: 112,
    last_updated_turn: 115,
    resolution_cause_fact_id: "",
    repaired_by_term_ids: []
}
```

Estados recomendados: `active`, `acknowledged`, `repaired`, `forgiven`, `expired`.

Reglas:

- Un agravio reduce la confianza o la reputacion segun el actor y la audiencia, pero no implica
  automaticamente hostilidad o guerra.
- Reconocer el hecho impide multiplicar cepas del mismo agravio, pero no repara el dano.
- Reparar, resarcir, disculparse o perdonar actualiza el registro y sus consecuencias.
- Reclamar un agravio puede mejorar la utilidad de una propuesta si el receptor lo reconoce.
- Un agravio privado no debe convertirse en un hecho publico; sus consecuencias solo son
  visibles para el actor y las audiencias autorizadas.

### 4.10 Tratados y paz

`Treaty` es un objeto de primera clase.

```gml
{
    treaty_id: "treaty_014",
    treaty_type: "peace",
    parties: [
        {actor_id: "player", role: "signatory"},
        {actor_id: "astral_claws", role: "signatory"}
    ],
    term_ids: ["term_031", "term_032"],
    related_conflict_ids: ["conflict_badab"],
    status: "active",
    starts_turn: 132,
    ends_turn: -1,
    duration_turns: -1,
    breach_condition_ids: ["condition.resume_hostilities"],
    breach_consequence_ids: ["consequence.restore_war", "consequence.reputation_loss"],
    witness_actor_ids: ["fire_hawks"]
}
```

Tipos iniciales: `peace`, `armistice`, `non_aggression`, `alliance`, `mutual_defence`,
`tribute`, `vassalage`, `access`, `defer_war`, `joint_operation`.

Reglas:

- La paz es bilateral o multipartita segun las partes explicitas. No termina las guerras con terceros.
- `accept_peace` debe crear un tratado, actualizar los participantes del conflicto y registrar un hecho.
- Romper un tratado de paz puede crear un conflicto nuevo o reactivar el anterior segun los datos.
- Una alianza o vasallaje crea obligaciones activas y condiciones de reconocimiento.
- Un tratado no equivale a `faction_status = "Allied"`.

### 4.11 Cambio de lealtad politica

Hay tres alineamientos distintos que no deben combinarse:

1. `legal_status_ids`: estados formales concedidos por autoridades concretas, por ejemplo sujeto
   imperial o secessionista.
2. `allegiance_state`: lealtad y apoyo hacia un patron o una institucion.
3. `ConflictParticipant.alignment_id`: bando practico en un conflicto concreto.

Un Capitulo puede abandonar el bando Imperial en una guerra sin dejar de ser legalmente Imperial. Puede
ser formalmente autonomo mientras combate para una institucion Imperial. Puede reconocer al Imperium
pero preferir al jugador en una disputa local.

Proceso para cambiar la lealtad politica:

1. Un objetivo, agravio, derrota u obligacion nombrados cambian la urgencia o el apoyo.
2. El actor declara una nueva linea. La declaracion puede ser reconocida o no reconocida.
3. Las obligaciones activas se cumplen, se disputan o se incumplen.
4. Se reevaluan los tratados.
5. Se actualizan el reconocimiento, la lealtad, la confianza, la reputacion y los agravios.
6. La participacion en conflictos cambia de forma independiente.
7. Se registra un hecho durable y una explicacion explicita.

No debe existir un control oculto que convierta instantaneamente a un Capitulo leal en secessionista.
Cada `legal_status` puede ser explicito porque existe un acto legal, pero `effective_autonomy` debe
derivarse del apoyo, la capacidad, el reconocimiento, las obligaciones y los agravios.
`effective_autonomy` es una proyeccion reconstruible, no un control editable ni una segunda verdad.

## 5. Flujo de evaluacion de una propuesta

### 5.1 Flujo unico

El mismo flujo de evaluacion se usa para un Capitulo NPC, una institucion y un gobernador.
Cuando el destinatario es un actor NPC, el motor evalua la propuesta y puede producir una
contraoferta. Cuando el destinatario es el jugador, el motor explica la propuesta y sus
restricciones, pero la aceptacion, el rechazo o la contraoferta son una decision explicita del
usuario. Si el jugador contraoferta, esa nueva propuesta pasa por el mismo evaluador del NPC.

1. **Percepcion:** reunir solo los hechos conocidos por el actor que evalua. Incluir rumores con menor
   confianza.
2. **Contexto:** leer la relacion, la reputacion, el reconocimiento, el estado legal, las obligaciones
   activas, los agravios, los tratados, los conflictos y la capacidad.
3. **Ajuste a objetivos:** determinar que objetivos activos avanza o bloquea la propuesta.
4. **Restricciones obligatorias:** rechazar si al actor le falta autoridad, capacidad, recursos,
   legitimidad o conocimiento para cumplir los terminos.
5. **Valoracion de terminos:** valorar cada termino en el contexto actual del objetivo, no a un
   precio global fijo.
6. **Modificadores relacionales:** aplicar confianza, miedo, respeto, afinidad, hostilidad, tension,
   reconocimiento, precedente y concesiones a terceros.
7. **Restricciones de honor y legitimidad:** aplicar vetos obligatorios o penalizaciones ponderadas
   definidos por los perfiles de comportamiento y autoridad.
8. **Seleccion del resultado:** aceptar, aceptar con condiciones, contraofertar, rechazar, aplazar o
   malinterpretar.
9. **Resolucion atomica:** crear obligaciones, transferir recursos, crear o terminar tratados,
   actualizar la participacion en conflictos y escribir hechos exactamente una vez.
10. **Explicacion:** guardar una razon politica para el registro, la UI y las pruebas sin exponer la
    puntuacion interna al jugador.

### 5.2 Utilidad de aceptacion

Una formula inicial util para prototipos es:

```text
accept_utility = 0.30 * goal_fit
               + 0.25 * material_value
               + 0.10 * recognition_fit
               + 0.10 * obligation_credit
               + 0.10 * affinity_fit
               + 0.05 * respect_fit
               + threat_pressure
               - 0.20 * concession_cost
               - 0.15 * retaliation_risk
               - 0.10 * reputation_loss
```

Todos los componentes se normalizan de 0 a 100 y el resultado ponderado se limita al rango
-100 a 100. Los perfiles pueden cambiar los pesos. `obligation_credit` solo es positivo cuando el
actor evaluador se beneficia de crear o cumplir esa obligacion; ofrecer un servicio futuro
es un coste. El miedo no debe sumar a una oferta ordinaria; solo a una amenaza o un ultimatum.
La confianza debe reducir `retaliation_risk` y el riesgo de que una promesa no se cumpla, no
solo porque el actor resulte agradable.

Valores iniciales por defecto:

- `accept_utility >= 80`: aceptar.
- `60..79`: contraofertar si la brecha puede cerrarse.
- `40..59`: aplazar, aceptar de forma condicional o rechazar segun la presion.
- `< 40`: rechazar.

Estos umbrales son valores de ajuste, no una verdad de dominio. La decision real debe usar
valores de reserva de cada actor. Las pruebas deben comprobar que distintos perfiles pueden
producir resultados distintos con los mismos terminos.

### 5.3 Restricciones obligatorias

Un termino no se evalua solo por utilidad. Algunos casos deben estar bloqueados:

- Un gobernador no puede aceptar un tratado en nombre de una institucion sin mandato.
- Un Capitulo sin recursos no puede prometer una fuerza que no tiene.
- Un actor `honor_bound` puede vetar una sumision humillante y publica que viola su juramento.
- Un actor no puede prometer no atacar a alguien contra el que ya tiene una obligacion activa
  incompatible.
- Un actor no puede hacer una promesa para la que no tiene autoridad.
- Un termino que exige reconocimiento no puede evaluarse igual en un actor que ya reconoce y
  otro que lo rechaza.

### 5.4 Generacion de contraofertas

1. Encontrar la mayor brecha por componente entre la utilidad de la propuesta para el actor
   evaluador y su valor de reserva, o la restriccion obligatoria que la propuesta incumple.
2. Cambiar uno o dos terminos en lugar de reescribir toda la propuesta.
3. Preferir terminos que cierren la brecha sin violar las restricciones obligatorias.
4. Mostrar la contraoferta como sustancia politica, por ejemplo "dos companias de batalla
   adicionales" o "reconocimiento formal de la autonomia", no como modificadores numericos.
5. Conservar el vinculo con la propuesta padre y la ronda de negociacion.
6. Detenerse tras el maximo de rondas configurado. El resultado final es rechazar, aplazar o cambiar de tema.
7. Permitir al jugador aceptar, rechazar o modificar la contraoferta.

Una contraoferta debe satisfacer las restricciones del actor evaluador y no quedar por debajo de
su valor de reserva. Tambien debe mejorar la utilidad del proponente original o, como minimo,
no empeorar su alternativa de cierre. Subir la utilidad no basta si la propuesta sigue violando
una restriccion de honor, autoridad o legitimidad. Si no existe una contraoferta limitada y
razonable, la negociacion termina.

### 5.5 Amenazas

La credibilidad debe calcularse en el momento de la evaluacion:

```text
threat_credibility = 0.30 * executable_capability
                    + 0.20 * target_vulnerability
                    + 0.15 * observed_evidence
                    + 0.15 * target_attention
                    + 0.20 * reputation_for_honesty
```

Cada componente se normaliza de 0 a 100. Antes de aplicar la puntuacion, la evaluacion exige un
minimo de capacidad ejecutable y evidencia; la reputacion sola no vuelve creible una amenaza
que no puede aplicarse. El valor se recalcula con el contexto actual y no se guarda como
opinion subjetiva.

El efecto de una amenaza no es solo el miedo. Una amenaza creible puede producir obediencia a corto
plazo mientras crea un agravio, reduce la confianza y dania la legitimidad. Una amenaza contra
instituciones sagradas o civiles tiene un mayor coste de legitimidad. Una amenaza que no se
ejecuta dania la reputacion y hace menos creibles las amenazas futuras.

## 6. Politica de decision de la IA politica

### 6.1 Ciclo de deliberacion

Cada actor NPC delibera en un punto definido del turno, antes de resolver los conflictos:

1. Actualizar los hechos conocidos y la confianza de las valoraciones.
2. Actualizar los objetivos, la urgencia y el progreso.
3. Seleccionar el objetivo activo de mayor valor.
4. Generar estrategias viables para ese objetivo.
5. Puntuar cada estrategia segun ajuste al objetivo, beneficio esperado, coste, relacion,
   legitimidad, miedo, honor, cohesion, precedente y riesgo de escalamiento.
6. Seleccionar una accion; el desempate usa un RNG local sembrado y reproducible, acotado a un
   conjunto pequeno de acciones politicamente equivalentes.
7. Si la accion requiere otro actor, crear una propuesta o decision.
8. Si la accion cambia la participacion en conflictos o el estado legal, confirmar el hecho y
   la consecuencia pertinentes.
9. Registrar la estrategia elegida y su justificacion.

El bucle de deliberacion debe iterar los actores por ID estable. No debe usar el orden de
`with` ni la secuencia global del RNG.

### 6.2 Puntuacion de acciones candidatas

```text
action_score = 0.35 * goal_fit
             + 0.25 * expected_benefit
             - 0.20 * expected_cost
             + 0.10 * relation_modifier
             + 0.10 * legitimacy_modifier
             - 0.15 * escalation_risk
             + 0.05 * precedent_modifier
```

La puntuacion selecciona una accion. Los componentes y modificadores se normalizan al rango
-100 a 100 y la suma final se limita a ese intervalo. El evaluador de negociacion decide por
separado si se acepta una propuesta. Son dos preguntas distintas y no deben combinarse.

### 6.3 Seleccion de estrategia segun la presion politica

| Presion u objetivo | Accion preferente |
| --- | --- |
| La institucion necesita el diezmo o la autoridad | exigir, sancionar, negociar reconocimiento |
| El Capitulo no puede pagar pero quiere autonomia | negociar reconocimiento, buscar patron, aplazar el diezmo |
| El Capitulo tiene confianza militar y poca legitimidad | formar coalicion, amenazar escalamiento, declarar autonomia |
| El actor es mas debil y esta amenazado | pedir apoyo, ofrecer alianza, buscar paz, aceptar terminos costosos |
| La faccion esta dividida internamente | negociar en privado, reformarse, hacer concesiones, reprimir |
| El actor tiene un agravio nombrado | disculparse, restituir, perdonar, dar un endoso publico |
| El actor posee una obligacion valiosa | cumplir, renegociar o usarla como palanca |
| El actor necesita legitimidad | servicio publico, honor visible, endoso, ritual o reconocimiento |
| El actor es celoso | proteger el dominio sagrado, castigar la herejia, evitar compromisos oportunistas |
| El actor es pragmatico | intercambiar valor, conservar capacidad, evitar una guerra simbolica costosa |

### 6.4 Comportamiento de las instituciones

Una institucion puede representarse como un actor con departamentos internos solo si sus objetivos y
autoridad son coherentes. El Mechanicus, la Inquisition, la Ecclesiarchy y el mando sectorial no
deben compartir una sola disposicion. Su comportamiento puede compartir politicas, pero
necesitan objetivos, relaciones, reconocimiento y capacidades separados.

Las politicas institucionales pueden:

- Emitir un ultimatum mediante una decision.
- Delegar un enviado con un mandato limitado.
- Reconocer a un Capitulo o gobernador.
- Revocar una carta o investigar.
- Negociar recursos o apoyo.
- Amenazar con investigacion, excomunion o fuerza.
- Aceptar una paz separada de la guerra de otra institucion.

### 6.5 Comportamiento de los Capitulos

Un Capitulo NPC debe:

- Evaluar objetivos de diezmo, suministros, bajas, autonomia y legitimidad.
- Pedir un beneficio concreto, no una ayuda generica.
- Preferir una concesion barata antes que una guerra costosa.
- Buscar patronos externos cuando su legitimidad es baja.
- Usar la fuerza cuando tiene capacidad, apoyo interno y un objetivo debil.
- Recordar rechazos, retrasos, traiciones y promesas cumplidas.
- Poder reconciliarse, reformarse o dividirse, no solo separarse.
- Cambiar de bando en un conflicto por un motivo ligado a sus objetivos y relaciones.

### 6.6 Comportamiento de los gobernadores

Un gobernador no es un Capitulo en miniatura. Sus principales recursos son la legitimidad local, los
ingresos fiscales, el apoyo de la poblacion, las fortificaciones, el patronazgo y el acceso a un
patron. Sus objetivos utiles incluyen conservar el cargo, cobrar el diezmo, evitar una purga,
obtener investidura, desviar la atencion Imperial y asegurar la proteccion de un Capitulo.

Un gobernador puede:

- Cambiar proteccion o alivio fiscal por una guarnicion de un Capitulo.
- Buscar reconocimiento de una institucion frente a otra.
- Aceptar la autonomia cuando el apoyo local supera el control Imperial.
- Romper con una institucion si otro patron ofrece proteccion.
- Reclamar una deuda o un estado formal mediante el mismo motor de negociacion.

### 6.7 Conocimiento e incertidumbre

La IA debe usar solo hechos que sus propias entradas de conocimiento permitan considerar. Cada
dimension de la relacion tiene una confianza. Una propuesta puede citar hechos divulgables, pero
esa cita no concede conocimiento al evaluador. Los rumores se incluyen como sospechas con menor
confianza. Un canal sellado puede filtrarse, crear un hecho publico y actualizar las entradas de
conocimiento afectadas. La UI no debe mostrar un porcentaje exacto de aceptacion si al jugador le
falta el conocimiento relevante.

## 7. Implicaciones para la UI

### 7.1 Pantalla principal

Los ocho botones fijos por `eFACTION` actuales pueden conservarse como vista de compatibilidad,
pero la nueva UI necesita una lista o ficha de actor:

- Capitulo, institucion, gobernador, gobierno u otro tipo.
- Referencia de faccion y afiliacion.
- Estado legal conocido.
- Postura actual conocida.
- Estado de los conflictos y tratados activos.
- Ultima interaccion y negociacion pendiente.
- Estado de descubrimiento: desconocido, rumoreado, identificado o conocido.

### 7.2 Ficha de actor

Una ficha util debe mostrar:

- Postura publica y categorias conocidas de la valoracion.
- Confianza, miedo, respeto, afinidad, hostilidad y tension solo con el grado de certeza
  conocido por el jugador.
- Obligaciones y deudas activas en ambas direcciones.
- Tratados, agravios y reputacion segun la audiencia pertinente.
- Pretensiones de reconocimiento y quienes las impugnan.
- Objetivos conocidos, pero no necesariamente la intencion secreta del actor.

Los valores exactos deben verse en un inspector de desarrollo. La UI para el jugador debe usar
bandas cualitativas, porque `trust 37` implica una precision que la simulacion no tiene.

### 7.3 Negociacion

La UI de negociacion debe permitir:

- Ofertas, peticiones, demandas, amenazas, garantias, disculpas y perdones.
- Composicion de varios terminos.
- Identificacion clara del otorgante, receptor, cantidad, condicion, duracion y vencimiento de
  cada termino.
- Revision de una contraoferta.
- Consecuencia del vencimiento.
- Una exposicion general del obstaculo percibido, por ejemplo "El Capitulo ve poco honor en
  renunciar al mando".
- Confirmacion de que una amenaza se consideraria creible, sin exponer su formula.

Los botones actuales `Threaten`, `Bribe` y `Plausible Excuse` deben llamar a acciones reales de
propuesta o eliminarse de la UI generica. No pueden seguir siendo solo decorativos.

### 7.4 Registro politico

Una vista independiente debe listar:

- Tratados y sus partes.
- Obligaciones vencidas, pendientes y disputadas.
- Agravios y sus causas.
- Reputacion y sospecha por audiencia.
- Estado formal y pretensiones de reconocimiento.

Esta vista evita que la UI insinua que una sola etiqueta `War` contiene toda la verdad
diplomatica.

### 7.5 Autoria de dialogos

El dialogo autoral debe seguir existiendo para escenas especiales, personalidad y tono. Sin embargo:

- La simulacion determina la aceptacion, el rechazo, la contraoferta y las consecuencias.
- El dialogo selecciona la presentacion de un resultado ya resuelto.
- El contenido autoral no puede anular silenciosamente el resultado.
- El nuevo dialogo generico no debe ampliar `scripts/scr_dialogue/scr_dialogue.gml`; debe llamar al servicio de
  negociacion y mostrar su resultado.

## 8. Migracion y compatibilidad

### 8.1 Propiedad del estado durante la migracion

| Estado | Autoridad en las fases 0-2 | Autoridad final |
| --- | --- | --- |
| `disposition[eFACTION]` | El array legacy sigue siendo la autoridad para las relaciones jugador-macro | Proyeccion de `opinion` entre el jugador y el actor de compatibilidad |
| `faction_status[eFACTION]` | El array legacy sigue siendo la autoridad para el codigo legacy | Proyeccion de compatibilidad de conflictos y tratados activos; nunca es canonica |
| Relacion entre actores | Nuevo registro, usado por los actores nuevos | Autoridad para la diplomacia entre actores |
| `loyalty` | Valor actual de `obj_controller` | Adaptador temporal que preserva causas de sospecha y posicion; no se convierte por mapeo directo en lealtad institucional |
| Misiones | Array actual y switch codificado | Decision u obligacion persistentes para nuevas tareas politicas |
| Audiencias | Pila actual y `scr_dialogue` | Decision o negociacion persistentes para audiencias de actores |
| Guerra | Cadena actual y comportamiento de las flotas | Conflicto y participantes; el estado legacy es solo una proyeccion |

### 8.2 Migracion inicial

Crear un actor `player` estable y actores de compatibilidad para los interlocutores diplomaticos actuales.
No se debe identificar al mando sectorial con todo el Imperium. Un mapeo util es:

| Valor legacy | Actor de compatibilidad nuevo | Notas |
| --- | --- | --- |
| `eFACTION.PLAYER` | `player` | Adaptador de `obj_controller` |
| `eFACTION.IMPERIUM` | `legacy_imperium_sector_command` | Representa solo la autoridad sectorial actual |
| `eFACTION.MECHANICUS` | `legacy_mechanicus_magister` | El contenido futuro puede separar los Magos locales de la autoridad superior |
| `eFACTION.INQUISITION` | `legacy_inquisition_lord` | El contenido futuro puede separar Ordos e inquisidores |
| `eFACTION.ECCLESIARCHY` | `legacy_ecclesiarchy_prioress` | El contenido futuro puede separar las ordenes y la autoridad local |
| Otras macro facciones | Un actor de compatibilidad por faccion | Sustituible despues por actores detallados |

Mapear solo `disposition` a `opinion`. Establecer la confianza de las dimensiones desconocidas
en 0. Conservar `known`, `ignore`, `turns_ignored`, `annoyed` y `faction_defeated` en metadatos
legacy hasta migrar esos conceptos de forma deliberada.

### 8.3 Migracion de `faction_status`

No convertir `Allied` en un tratado de alianza ni `War` en una guerra global sin
participantes.

Existen dos opciones seguras:

1. Durante la migracion inicial, conservar `faction_status` como estado legacy y adjuntar nuevos
   conflictos de actores solo cuando se conocen los participantes reales.
2. Para cada guerra legacy jugador-faccion, crear un conflicto de compatibilidad con el jugador
   y el actor de compatibilidad como participantes. Esto conserva el comportamiento de juego y
   permite migrar despues a Capitulos reales.

La segunda opcion es preferible cuando la nueva API de conflictos puede construirse antes de
cargar las partidas antiguas. Debe ser determinista y no duplicar una guerra cuando la rama
legacy tambien establece la cadena.

### 8.4 Reglas del adaptador

- Todas las nuevas escrituras diplomaticas pasan por un unico servicio. Este actualiza el estado
  nuevo y, cuando corresponde, la proyeccion legacy controlada.
- Las escrituras directas a `disposition[]` y `faction_status[]` deben inventariarse. Deben llamar
  al adaptador o quedar exentas de forma explicita.
- `alter_disposition(faction, value)` puede permanecer como envoltorio de compatibilidad que ademas
  emita un evento de relacion nombrado para el actor mapeado. No debe crear silenciosamente una
  segunda verdad.
- `scr_audience(faction, topic)` debe permanecer para escenas legacy. Una variante nueva con
  `actor_id` debe crear una decision o negociacion persistente. Las consecuencias politicas deben
  aplicarse al resolver, no al encolar la audiencia.
- `scr_quest` no debe usarse para nuevas obligaciones politicas. Las tareas nuevas usan registros de
  decision u obligacion. Las misiones legacy permanecen sin cambios hasta migrarlas.

### 8.5 Guardado y carga

El registro politico no puede guardarse como un array de structs en un campo del controller y dejar
su serializacion en manos de `copy_serializable_fields()`. Debe anadirse una serializacion
explicita:

- `serialize_diplomacy_state()` escribe cada registro como una tabla plana o un array simple de
  campos primitivos, con IDs estables; nunca serializa structs como estado vivo.
- `deserialize_diplomacy_state()` reconstruye los constructores e indices.
- `diplomacy_schema_version` es independiente de `global.game_version`; cada formato legacy tiene
  una ruta de migracion explicita y probada.
- No se guardan metodos, instancias ni referencias de ejecucion.
- Las referencias cruzadas se validan despues de cargar todas las partes.
- Las versiones desconocidas del esquema producen un error explicito.
- Las partidas legacy se migran de forma explicita con valores por defecto documentados.

Una partida debe restaurar la identidad de los actores, las relaciones dirigidas y su confianza,
los objetivos, las intenciones, el reconocimiento, las obligaciones, los tratados, las propuestas,
el historial de negociacion, la reputacion, los hechos, las entradas de conocimiento y las
decisiones pendientes.

### 8.6 Migracion por fases

1. **Contrato:** IDs de actor, semantica de las relaciones, hechos, conocimiento por actor,
   serializacion propia y adaptador. Sin cambios visibles de comportamiento.
2. **Una negociacion:** jugador, un Capitulo NPC y una institucion. El NPC propone un termino
   concreto; el jugador puede aceptar, rechazar o contraofertar; se crean una obligacion y un
   tratado.
3. **Puente legacy:** representar las audiencias de las macro facciones como negociaciones legacy
   guiadas por el dialogo actual. Convertir los resultados seleccionados en eventos de actor.
4. **Autonomia:** anadir objetivos NPC, legitimidad, agravios, cambios de lealtad politica y paz bilateral.
5. **Cambio de UI:** reemplazar la pantalla fija de facciones por fichas de actores y un registro de
   negociaciones.
6. **Retirar proyecciones:** eliminar las escrituras legacy directas solo despues de que las
   pruebas de paridad y migracion de partidas pasen.

Esto sigue la correccion de dependencias de `01_SISTEMAS_Y_SIMULACION.md`: la diplomacia no es
una fase tardia posterior a la guerra. Una prueba minima de negociacion pertenece al slice
vertical; la simulacion politica completa viene despues de que funcione el contrato basico.

## 9. Modos de fallo y mitigaciones

| Modo de fallo | Sintoma concreto | Mitigacion |
| --- | --- | --- |
| Colapso escalar | Un actor con opinion alta acepta cualquier orden o rechaza cualquier concession | Usar una valoracion multidimensional y una evaluacion por objetivos |
| El miedo se vuelve obediencia | Todos se rinden de inmediato | El miedo modifica la presion de una amenaza, no todas las decisiones; se mantienen restricciones de honor y legitimidad |
| El miedo se confunde con poder de presion | Un actor debil obliga solo porque el objetivo lo teme | Separar `leverage` de la relacion y exigir capacidad, evidencia y credibilidad antes de aplicar la amenaza |
| La confianza se vuelve afeccion | Un favor hace que un actor confie en un enemigo | Mantener separadas la confianza y la afinidad |
| La reputacion se vuelve verdad global | Todas las instituciones ven la misma reputacion | Guardar la reputacion por audiencia y dominio |
| La legitimidad se convierte en puntuacion de obediencia | El reconocimiento controla directamente las unidades | El reconocimiento afecta legitimidad, apoyo y coste; la capacidad sigue separada |
| Imperium monolitico | Mechanicus e Inquisition actuan como uno | Separar actores y politicas institucionales |
| Exceso de actores | Cada flota y cada marine se convierte en negociador | Solo deliberan los actores con autoridad y un perfil de decision |
| IA sin objetivos | Un NPC cambia de idea sin motivo | Los objetivos y las intenciones son entradas obligatorias |
| Ordenacion opaca de objetivos | El mismo actor toma decisiones contradictorias | Persistir la justificacion y usar un desempate determinista |
| Spam de ofertas | Un NPC envia la misma peticion cada turno | Periodos de espera, historial, terminos cambiados y progreso fallido del objetivo |
| Contraofertas infinitas | La negociacion nunca termina | Limite obligatorio de rondas y resultado final explicito |
| Diplomacia aleatoria oculta | El jugador no puede entender un resultado | Usar utilidad determinista y un desempate con RNG local sembrado, pequeno y acotado |
| Spam de amenazas | La coaccion siempre es optima | Incorporar costes de confianza, legitimidad, reputacion y represalia |
| Inmunidad al farol | Cualquier amenaza funciona | La capacidad, la vulnerabilidad y las pruebas determinan la credibilidad |
| Avalancha de deudas | Una obligacion incumplida genera decenas de penalizaciones | Una obligacion consolidada por termino aceptado y consecuencias explicitas |
| Confusion entre deudas | La deuda material y el juramento se comportan igual | Separar los tipos de obligacion y sus politicas de consecuencia |
| Duplicacion de promesas | Recargar crea tropas, deudas o tratados dos veces | IDs de operacion durables y efectos idempotentes |
| Salto de lealtad | Un actor cambia de bando sin coste | Activar el cambio mediante objetivos, apoyo, legitimidad, obligaciones y tratados |
| Confusion entre alineamientos | Cambiar de bando cambia la lealtad legal | Separar estado legal, estado de lealtad y alineacion en conflictos |
| Paz global | La paz con un actor termina todas las guerras | Las partes de cada tratado son explicitas |
| El dialogo decide la mecanica | Una rama textual omite la simulacion | La simulacion se resuelve primero; el dialogo presenta el resultado |
| Divergencia legacy | La relacion del actor y `disposition` no coinciden | Un adaptador, proyecciones controladas y pruebas de reconciliacion |
| Efecto secundario de la audiencia | `disposition` cambia antes de que el jugador responda | La nueva audiencia crea una decision; los efectos se aplican al resolver |
| Audiencia pendiente perdida al guardar | El serializador omite la pila de registros struct | Serializacion explicita del estado politico |
| Sobrecarga numerica en la UI | El jugador ve precision falsa y formulas ocultas | Bandas cualitativas; valores exactos solo en el inspector |
| Fuga de conocimiento | La IA reacciona a hechos secretos | Confianza y visibilidad de hechos en la evaluacion |
| Ruptura del determinismo | La misma partida y las mismas decisiones divergen | Orden de IDs estable, RNG local y estado serializable |
| Expansion de alcance | Todo el contenido de Badab bloquea la validacion del nucleo | Una negociacion generica y tres actores antes de escalar el contenido |

## 10. Criterios de aceptacion

| ID | Criterio |
| --- | --- |
| DIP-AC-01 | El juego crea `player`, un actor Capitulo, un actor institucion y un actor gobernador con IDs estables y distintos valores de `actor_type` |
| DIP-AC-02 | Dos Capitulos con el mismo `faction_ref` tienen relaciones, objetivos, estado legal y reputacion distintos |
| DIP-AC-03 | Una relacion es dirigida y puede contener valores distintos en cada direccion |
| DIP-AC-04 | Confianza, miedo, respeto, afinidad, hostilidad y tension se pueden inspeccionar y serializar de forma independiente |
| DIP-AC-05 | Un valor 0 con confianza 0 se trata como desconocido, no como un cero confirmado |
| DIP-AC-06 | `disposition[eFACTION]` sigue funcionando para los llamadores legacy y solo se actualiza mediante el adaptador controlado o codigo legacy exento de forma explicita |
| DIP-AC-07 | `faction_status = "War"` por si solo nunca crea ni resuelve un nuevo conflicto entre varios actores |
| DIP-AC-08 | Un actor puede solicitar un compromiso concreto y el jugador puede aceptarlo, rechazarlo o contraofertarlo |
| DIP-AC-09 | Una contraoferta conserva el vinculo con su propuesta padre y puede cerrar la brecha politica identificada sin recompensas numericas arbitrarias |
| DIP-AC-10 | Aceptar una propuesta crea exactamente una obligacion por cada compromiso futuro y aplica las transferencias de una sola vez exactamente una vez |
| DIP-AC-11 | Recargar antes y despues de aceptar no duplica obligaciones, transferencias, tratados ni efectos de reputacion |
| DIP-AC-12 | El vencimiento de una propuesta se procesa una sola vez y aplica el resultado por defecto configurado |
| DIP-AC-13 | Una amenaza con credibilidad insuficiente, incluso si el objetivo tiene un miedo alto, se rechaza y no produce obediencia magica |
| DIP-AC-14 | Una amenaza creible puede producir obediencia mientras crea un agravio persistente o un coste de legitimidad |
| DIP-AC-15 | Un actor `honor_bound` puede rechazar un termino humillante rentable y acepta una contraoferta reparadora |
| DIP-AC-16 | Una confianza alta y un miedo alto con la misma `opinion` producen resultados de aceptacion distintos en escenarios disenados |
| DIP-AC-17 | Una accion publica puede mejorar la reputacion entre Capitulos pares y empeorar la sospecha en la Inquisition sin modificar por si sola la lealtad institucional |
| DIP-AC-18 | Una institucion reconoce la pretension de un Capitulo sobre un dominio y la impugna sobre otro |
| DIP-AC-19 | Un gobernador sin un mandato valido no puede obligar a la institucion mediante un tratado |
| DIP-AC-20 | Un tratado de paz termina las hostilidades solo para sus partes explicitas mientras otro conflicto continua |
| DIP-AC-21 | Romper un tratado cambia la confianza futura, crea un agravio y puede activar la represalia configurada |
| DIP-AC-22 | Un Capitulo NPC cambia su alineacion en un conflicto sin cambiar automaticamente su estado legal ni su lealtad institucional |
| DIP-AC-23 | Un Capitulo puede pasar legalmente a secessionista sin perder la cohesion y puede separarse sin convertirse en un actor del Caos |
| DIP-AC-24 | El jugador no puede comandar un Capitulo NPC solo porque ambos tienen `faction_ref = eFACTION.IMPERIUM` |
| DIP-AC-25 | La IA usa solo hechos presentes en las entradas de conocimiento del actor y registra una justificacion politica no secreta para su accion |
| DIP-AC-26 | Dos ejecuciones con el mismo estado, semilla, orden y decisiones del jugador producen las mismas propuestas, resultados y registro |
| DIP-AC-27 | Una partida legacy sin estado politico carga, migra a actores de compatibilidad y conserva el comportamiento diplomatico legacy actual |
| DIP-AC-28 | Una decision o negociacion pendiente de un actor sobrevive al guardado y la carga con terminos, estado, vencimiento e historial intactos |
| DIP-AC-29 | La UI para el jugador explica una oferta fallida en terminos politicos generales sin exponer la probabilidad bruta de aceptacion |
| DIP-AC-30 | Los eventos aleatorios, los ingresos y el comportamiento de flotas y batallas actuales no cambian durante las primeras fases de migracion |
| DIP-AC-31 | Cada estado legal esta delimitado por una autoridad y una jurisdiccion; no existe un unico estado legal global por actor |

## 11. Observaciones sobre los documentos `SYSTEMS` existentes

Los documentos de `PROPUESTA BADAB/SYSTEMS` son una base util, pero deben recibir estas
correcciones antes de convertirse en contrato de implementacion:

1. `SYSTEMS/DIPLOMACIA.md` usa un solo registro `Negotiation` con proposal y counteroffer. Se
   recomienda separar `Negotiation`, `Proposal` y `Term` para conservar historial, rondas y
   ramificaciones.
2. `SYSTEMS/DIPLOMACIA.md` lista fear, debt, legitimacy y obligation como modifiers, pero no
   define sus fuentes de verdad. Fear y trust pertenecen a Relation; debt y obligation
   pertenecen a registros independientes; legitimacy pertenece a Recognition.
3. `SYSTEMS/ACTORS_Y_RELACIONES.md` guarda debt y obligation como numeros de Relation. Esto no
   admite varias deudas, vencimientos, consecuencias por incumplimiento ni cumplimiento parcial.
4. `SYSTEMS/ACTORS_Y_RELACIONES.md` propone `assets` dentro del actor. El territorio debe derivarse
   de `p_owner_actor` y los frentes para evitar una doble verdad, como ya advierte la revision de
   sistemas.
5. `SYSTEMS/LEALTAD.md` mapea `obj_controller.loyalty` a lealtad institucional. El valor actual
   es hibrido y contiene causas de sospecha. Debe conservarse como legacy y dividirse mediante
   causas auditadas, no con un mapeo uno a uno.
6. `SYSTEMS/CAPITULOS_AUTONOMOS.md` separa correctamente estado legal, alineamiento, cohesion,
   pretension de legitimidad y gobierno propio. La implementacion debe mantener esa separacion y
   no usar alineamiento como sinonimo de lealtad politica.
7. `SYSTEMS/CAMPANAS_Y_DECISIONES.md` ya define decisiones persistentes. Una negociacion con
   contraofertas necesita su propio registro, pero puede usar el mismo registro de efectos y la
   misma disciplina de IDs de operacion.

## 12. Orden de dependencias recomendado

| Fase | Dependencia politica | Resultado verificable |
| --- | --- | --- |
| A | Identidad y tipo de actor, autoridad, hechos, conocimiento por actor, dimensiones relacionales, confianza y serializacion | El registro sobrevive al guardado y la carga sin cambios visibles de comportamiento |
| B | Objetivo, intencion, propuesta, termino, negociacion, evaluador, contraoferta y una obligacion | Una peticion del NPC puede aceptarse, rechazarse o contraofertarse |
| C | Reconocimiento, agravio, reputacion y tratado | Un intercambio de paz o legitimidad persiste y tiene consecuencias |
| D | Autonomia de Capitulos NPC, cambios de lealtad politica y participacion bilateral en conflictos | Los Capitulos NPC cambian de bando por razones politicas explicables |
| E | Politicas institucionales y de gobernador | Los actores locales e Imperiales negocian mediante el mismo motor |
| F | UI del jugador y herramientas de contenido | La ficha de actor, el editor de negociaciones y el registro de tratados sustituyen la presentacion unicamente macro |

El orden de fases original de la propuesta fuente no puede usarse como orden de dependencias.
La revision `01_SISTEMAS_Y_SIMULACION.md` demuestra que separa componentes que solo funcionan
juntos. El contrato politico minimo debe estar presente en el primer slice vertical, al menos
como una negociacion durable y serializable.

## 13. Recomendacion final

`RECOMMENDED`: un motor de diplomacia reutilizable sobre actores politicos persistentes, con un modelo
comun de relacion multidimensional, IA guiada por objetivos, propuestas y contraofertas
persistentes, obligaciones y tratados dirigidos, legitimidad basada en reconocimiento y reputacion
especifica de cada observador.

`RECOMMENDED`: mantener `eFACTION`, `disposition[]` y `faction_status[]` como contratos de compatibilidad
explicitos durante la migracion, pero asignar un unico propietario a cada nueva verdad politica.

`RECOMMENDED`: convertir el dialogo en una capa de presentacion. Una escena autoral especial puede
enmarcar el resultado, pero no debe decidirlo ni omitir las consecuencias.

`REJECTED`: usar una disposicion escalar como unico modelo de decision diplomatica.

`REJECTED`: usar un actor Imperial monolitico que posea todos los Capitulos e instituciones.

`REJECTED`: usar `faction_status = "War"` como estado canonico de conflicto.

`REJECTED`: implementar la diplomacia anadiendo mas ramas a `scripts/scr_dialogue/scr_dialogue.gml`
sin un modelo persistente de actores, propuestas y consecuencias.

La prueba minima de que esta arquitectura es solida no es una gran campana de Badab. Es un
Capitulo NPC con un objetivo concreto, una negociacion del jugador con una contraoferta, una
obligacion, un cambio de reconocimiento y un tratado, todo recargable y determinista. Si ese slice
vertical no funciona, anadir Capitulos autonomos o mas instituciones solo multiplicara un modelo
incoherente.
