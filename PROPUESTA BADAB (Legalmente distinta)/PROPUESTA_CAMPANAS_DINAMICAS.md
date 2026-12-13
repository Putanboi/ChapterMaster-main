# Propuesta: mecanicas para campanas dinamicas (caso Guerra de Badab)

Documento de trabajo interno. No forma parte del juego ni debe copiarse a `datafiles/`,
`scripts/` u `objects/` como contenido ejecutable. Se conserva en `docs/` como referencia
de diseno.

Fecha de elaboracion: 2026-12-11.
Autor: DeepSeek V4.1 Flash Free.
Estado: propuesta, sin implementacion.
Alcance: mecanicas necesarias para que Chapter Master pueda ejecutar arcos narrativos
complejos y multipartitos, usando la Guerra de Badab como caso de prueba.

---

## 0. Resumen ejecutivo

La Guerra de Badab no se puede recrear con el sistema actual de eventos aleatorios. El
sistema actual sirve para incidentes de uno o pocos turnos, resueltos por funciones
hardcodeadas. Badab necesita lo contrario:

- Actores persistentes con identidad, territorio, flotas y memoria.
- Una guerra como objeto, con varios bandos, fases y objetivos.
- Territorio controlado por actor, no solo por faccion.
- Frentes y asedios de varios turnos.
- Un director de campanas que ejecute datos, no funciones nuevas por evento.
- Decisiones del jugador con plazo, requisitos y consecuencias.
- Simulacion de la guerra cuando el jugador no esta mirando.
- Resolucion y secuelas persistentes.

La propuesta no es reescribir Chapter Master. Es anadir una capa nueva por encima de la
logica actual, manteniendo `eFACTION` como contrato de compatibilidad para batallas,
flotas, AI y sprites.

---

## 1. Diagnostico del sistema actual

### 1.1 Eventos aleatorios

`scripts/scr_random_event/scr_random_event.gml` selecciona un evento de una bolsa
ponderada (`events`, `events_share`, lineas 63-205) y luego ejecuta un `if/else` con un
efecto distinto por evento (lineas 214-732).

Problemas para una campana:

- Cada evento es una funcion o bloque de codigo, no un dato reutilizable.
- No hay estado intermedio: el evento ocurre y termina.
- No hay actores: los efectos hablan de `eFACTION`, no de un capitulo concreto.
- No hay memoria de decisiones anteriores salvo flags sueltos.
- La seleccion es global y no depende del estado de una guerra.

### 1.2 Eventos temporizados

`scripts/scr_event_code/scr_event_code.gml` define `add_event` (linea 1) y
`event_end_turn_action` (linea 35). `add_event` guarda structs con `e_id` y `duration`.
`event_end_turn_action` descuenta duracion y resuelve cada `e_id` con una cadena de
`if (_event.e_id == ...)`.

Problemas:

- El efecto esta hardcodeado en el resolvedor.
- No hay condiciones de disparo, solo duracion.
- No hay fases, ramas ni elecciones.
- Anadir un evento nuevo obliga a tocar el resolvedor central.
- La cola no esta pensada para campanas largas con docenas de eventos relacionados.

### 1.3 Diplomacia y facciones

`scripts/enums/enums.gml` define `eFACTION` con 14 valores fijos. `obj_controller`
inicializa `disposition` como array por faccion (linea 762) y `faction_status` como array
de strings (linea 824), con valores como `"Allied"`, `"Antagonism"` y `"War"`.

Problemas:

- La relacion es bilateral jugador-faccion. No existe una matriz actor-actor.
- Dos capitulos leales comparten `eFACTION.IMPERIUM`; dos secesionistas tambien.
- No hay alianzas, deudas, juramentos, vasallaje ni paz separada.
- `"War"` es un string global, no una guerra con participantes y objetivos.
- La diplomacia no distingue entre "el Imperium como institucion" y "este capitulo".

### 1.4 Territorio

`scripts/scr_star_ownership/scr_star_ownership.gml` calcula el dueno de cada planeta con
`p_owner` y `p_first`, ambos indices de `eFACTION`. El dueno del sistema se decide por
conteo y desempate.

Problemas:

- No se puede representar un planeta controlado por el capitulo X dentro de la faccion
  imperial.
- No hay estado "disputado", "ocupado" o "bloqueado".
- No hay control de rutas warp ni de sistemas, solo de planetas.
- La logica de desempate esta pensada para paz, no para guerra multipartita.

### 1.5 Misiones y problemas

`scripts/PlanetProblem/PlanetProblem.gml` tiene problemas persistentes con temporizador,
incluido `init_war_of_succession` (linea 2141) y `__succession_resolve` (linea 580).
`eP_FEATURES` en `scripts/scr_planetary_feature/scr_planetary_feature.gml` define
caracteristicas persistentes por planeta.

Esto es lo mas cercano a un frente, pero:

- Un problema es local y de un solo planeta.
- No tiene dos bandos con fuerzas y suministro.
- No se conecta con una guerra mayor.
- La resolucion es una tirada, no una campana.

### 1.6 Misiones, quests y audiencias

`scripts/scr_quest/scr_quest.gml` gestiona misiones con nombre, faccion y turno de
caducidad. `scr_audience` y los popups con `choice_func` permiten presentar decisiones.

Problemas:

- La mision no conoce el estado de una guerra.
- La decision no tiene plazo, requisitos ni resultado por defecto.
- No hay negociacion, paz ni cambio de bando.
- La UI de decision no esta separada de la logica de negocio.

### 1.7 Guardado

`obj_controller.serialize` (`objects/obj_controller/Create_0.gml`, linea 1013) guarda
explicitamente `event` (linea 1030) y el resto de campos serializables. El log de eventos
se guarda aparte en `scr_save.gml`.

Problemas:

- No hay esquema para actores, guerras, frentes, campanas ni flags.
- Guardar structs con metodos es fragil; hay que guardar ids y reconstruir.
- No hay version de esquema ni migracion.
- Una campana a medias no se puede reanudar sin guardar su estado runtime.

---

## 2. Principios de diseno

1. El evento no es una funcion: es un dato ejecutado por un director.
2. La faccion no es el actor. `eFACTION` sigue existiendo como bando macro; el actor es
   la entidad politica concreta.
3. La guerra no es un string. Es un objeto con participantes, fases y objetivos.
4. El territorio pertenece a un actor, no solo a una faccion.
5. Toda decision importante tiene plazo, requisitos y consecuencia persistente.
6. La guerra avanza aunque el jugador no este presente.
7. El guardado es parte del diseno, no un paso final.
8. El contenido debe poder anadirse sin tocar el nucleo del juego.
9. Lo que el jugador no ve puede simularse de forma agregada.
10. Ningun sistema nuevo debe romper batallas, flotas ni AI existentes.

---

## 3. Arquitectura objetivo

### 3.1 Capa de actores

Entidad nueva, paralela a `eFACTION`. Un actor puede ser:

- Capitulo Astartes.
- Mundo o gobierno planetario.
- Flota independiente.
- Orden o institucion (Inquisicion, Mechanicus, Ecclesiarquia).
- Coalicion temporal.

Campos minimos:

- Identidad: id, nombre, tipo, tags, progenitor, colores, icono.
- Poder: fuerza abstracta, flotas, reclutamiento, reemplazos.
- Territorio: sistemas y planetas controlados.
- Relaciones: disposicion, tratados, deudas, agravios.
- Memoria: flags, personajes, eventos vividos.
- Estado: activo, derrotado, excomulgado, en exilio.

Regla de compatibilidad: los sistemas viejos siguen leyendo `eFACTION`. El actor declara
su `eFACTION` de referencia para batallas y sprites.

### 3.2 Conflicto

Objeto de primera clase. Campos minimos:

- `conflict_id`, nombre, causa.
- Bandos: lista de actores por lado.
- Objetivos por actor y por bando.
- Fase actual y transiciones.
- Puntuacion de guerra, impulso, attrition, exhaustion.
- Reglas de entrada, salida, cambio de bando y paz separada.
- Condiciones de victoria, rendicion y colapso.

Un conflicto puede existir sin el jugador. La participacion del jugador es un actor mas,
no el eje del sistema.

### 3.3 Frentes y territorio

Separar propiedad de control:

- `p_owner` sigue siendo la faccion de referencia.
- `p_owner_actor` identifica al actor que controla el planeta.
- `p_control_state`: `controlled`, `contested`, `occupied`, `blockaded`, `besieged`,
  `destroyed`.
- `p_supply` y `p_isolation` para asedios y bloqueos.

Un frente (`Front`) conecta un conflicto con un planeta o sistema:

- Atacante, defensor y fuerzas implicadas.
- Fortificacion, suministro, moral.
- Turnos de asedio, relevos, intentos de ruptura.
- Condiciones de rendicion o exterminio.

### 3.4 Director de campanas

Una campana es un dato:

- `CampaignDefinition`: metadatos, condiciones de inicio, fases, triggers, efectos.
- `CampaignInstance`: estado runtime, fase actual, flags, contadores, decisiones
  pendientes.
- `CampaignDirector`: evalua triggers, ejecuta efectos, avanza fases, pausa el turno si
  hay una decision.

El director debe ser el unico punto de entrada para campanas nuevas. `scr_random_event`
queda como sistema legacy de incidentes.

### 3.5 Memoria y flags

Almacen de hechos consultables:

- Ambito global, por actor, por conflicto, por planeta y por campana.
- Claves estables, valores simples (bool, real, string, array de ids).
- Consultas por condicion, no por `if` hardcodeado.
- Guardado y carga obligatorios.
- Limpieza controlada al terminar una campana.

Ejemplos:

- `badab.tithe_refused = true`
- `actor.astral_claws.status = "excommunicated"`
- `planet.badab_primaris.siege_turns = 4`
- `player.sided_with = "secessionists"`

### 3.6 Decisiones

Una decision es un objeto persistente, no un popup instantaneo:

- Titulo, texto, imagen y contexto.
- Opciones con requisitos y efectos.
- Plazo en turnos.
- Resultado por defecto si expira.
- Estado: pendiente, resuelta, expirada.
- Puede pausar el fin de turno o resolverse en segundo plano.

La UI puede seguir usando `scr_audience` y los popups, pero la logica vive en el objeto
de decision.

### 3.7 Simulacion off-screen

Resolucion agregada por turno para actores que no interactuan con el jugador:

- Comparar fuerza, suministro, liderazgo, fortificacion y apoyo local.
- Aplicar attrition a ambos bandos.
- Resolver captura, retirada o estancamiento.
- Generar entradas de log y rumores.
- Mover flotas y cambiar control de planetas.

Solo se materializa una batalla tactical cuando el jugador esta presente o cuando el
evento lo requiere.

### 3.8 Resolucion y secuelas

Al cerrar un conflicto:

- Aplicar consecuencias a actores, planetas y relaciones.
- Disolver, exiliar o purgar capitulos.
- Perder o ganar mundos natales.
- Generar rasgos, reliquias, veteranos y traumas.
- Actualizar disposicion e inteligencia.
- Crear deudas y agravios para futuros arcos.

---

## 4. Modelos de datos propuestos

Los siguientes esquemas son orientativos. No son codigo final ni deben copiarse tal cual.

### 4.1 Actor

```gml
function ChapterActor(_id, _name, _faction) constructor {
    actor_id = _id;
    display_name = _name;
    faction_ref = _faction;
    actor_type = "chapter";
    tags = ["imperial", "astartes"];
    home_system = "";
    home_planet = 0;
    strength = 5;
    fleet = {
        battle_barges: 0,
        strike_cruisers: 0,
        escorts: 0
    };
    relations = {};
    flags = {};
    characters = [];
    alive = true;
}
```

### 4.2 Conflicto

```gml
function Conflict(_id, _name) constructor {
    conflict_id = _id;
    display_name = _name;
    sides = [];
    phase = eCONFLICT_PHASE.TENSION;
    war_score = 0;
    attrition = {};
    objectives = [];
    start_turn = 0;
    active = true;
}
```

### 4.3 Frente

```gml
function Front(_conflict_id, _system, _planet) constructor {
    conflict_id = _conflict_id;
    system_name = _system;
    planet_index = _planet;
    attacker_actor = "";
    defender_actor = "";
    fortification = 0;
    supply_attacker = 100;
    supply_defender = 100;
    siege_turns = 0;
    state = "active";
}
```

### 4.4 Definicion de campana

```gml
{
    campaign_id: "badab_war",
    display_name: "The Badab War",
    start_conditions: [
        { type: "turn_at_least", value: 120 },
        { type: "actor_exists", value: "astral_claws" }
    ],
    phases: [
        {
            phase_id: "tithe_dispute",
            on_enter: [
                { effect: "alert", params: { text: "Badab refuses the tithe." } }
            ],
            triggers: [
                {
                    event: "turn_end",
                    every: 3,
                    conditions: [
                        { type: "flag", key: "badab.tithe_refused", value: true }
                    ],
                    actions: [
                        { effect: "alter_disposition", params: { actor: "astral_claws", value: -10 } }
                    ]
                }
            ],
            exit_conditions: [
                { type: "flag", key: "badab.censure_declared", value: true }
            ]
        }
    ]
}
```

### 4.5 Decision

```gml
{
    decision_id: "badab_choose_side",
    actor_id: "player",
    title: "The Badab Question",
    options: [
        {
            key: "join_loyalists",
            requirements: [{ type: "disposition_at_least", actor: "imperium", value: 40 }],
            effects: [{ effect: "set_flag", params: { key: "player.sided_with", value: "loyalists" } }]
        },
        {
            key: "join_secessionists",
            requirements: [],
            effects: [{ effect: "set_flag", params: { key: "player.sided_with", value: "secessionists" } }]
        },
        {
            key: "stay_neutral",
            requirements: [],
            effects: [{ effect: "set_flag", params: { key: "player.sided_with", value: "neutral" } }]
        }
    ],
    deadline_turns: 3,
    default_option: "stay_neutral"
}
```

### 4.6 Registro de efectos

```gml
effect_registry = {
    alter_disposition: function(_context, _params) { },
    transfer_control: function(_context, _params) { },
    spawn_fleet: function(_context, _params) { },
    start_front: function(_context, _params) { },
    set_flag: function(_context, _params) { },
    add_decision: function(_context, _params) { }
};
```

Cada efecto debe ser idempotente o declarar explicitamente que no lo es. El director
debe poder repetir una fase sin duplicar flotas, flags ni decisiones.

---

## 5. Flujo por turno

1. Inicio de turno.
2. `CampaignDirector` evalua triggers de inicio.
3. Se actualizan conflictos activos: fases, puntuacion, attrition.
4. Se resuelven frentes y asedios.
5. Se ejecuta la simulacion off-screen de actores no presentes.
6. Se generan alertas, rumores y entradas de log.
7. Se presentan decisiones pendientes con plazo.
8. Turno del jugador.
9. Fin de turno: triggers, resolucion de decisiones expiradas, avance de campanas.
10. Guardado automatico si el esquema esta estable.

El orden debe ser determinista y documentado. Un cambio de orden cambia la historia.

---

## 6. Integracion con el codigo actual

### 6.1 Estrategia de adaptador

No reemplazar `eFACTION` de golpe. Crear una capa de actores y un adaptador:

- Los sistemas nuevos leen y escriben actores.
- Los sistemas viejos siguen leyendo `eFACTION`.
- Cada actor declara `faction_ref` para batallas, flotas y sprites.
- Las funciones viejas reciben el actor cuando esta disponible y caen a `eFACTION` cuando
  no.

### 6.2 Eventos

- `scr_random_event.gml` se queda como incidentes sueltos.
- `add_event` se mantiene para compatibilidad.
- Las campanas nuevas usan `CampaignDirector`.
- Los efectos nuevos se registran en `effect_registry`.

### 6.3 Diplomacia

- `disposition` y `faction_status` se mantienen.
- Se anade una matriz actor-actor.
- `alter_disposition` sigue funcionando para facciones.
- Las guerras multipartitas viven en `Conflict`, no en `faction_status`.

### 6.4 Territorio

- `p_owner` se mantiene.
- Se anade `p_owner_actor` y `p_control_state`.
- `scr_star_ownership` sigue calculando el dueno de faccion.
- El control de actor se resuelve en una capa posterior.

### 6.5 Problemas y frentes

- `PlanetProblem` puede seguir para problemas locales.
- Los asedios y frentes van a `Front`.
- Un `Front` puede generar un `PlanetProblem` visible si hace falta.

### 6.6 Guardado

- `obj_controller.serialize` debe incluir `actors`, `conflicts`, `fronts`, `campaigns` y
  `flags`.
- Guardar ids y datos simples, no metodos.
- Reconstruir constructores al cargar.
- Versionar el esquema y escribir migraciones.

---

## 7. Plan de implementacion por fases

### Fase 0: preparacion

- Definir `Actor`, `Conflict`, `Front`, `CampaignDefinition` y `CampaignInstance`.
- Definir esquema de guardado y version.
- Crear el adaptador actor-faccion.
- No cambiar comportamiento visible.

Criterio de aceptacion: el juego arranca, guarda y carga igual que antes.

### Fase 1: director y decisiones

- Implementar `CampaignDirector` con flags y efectos.
- Implementar decisiones con plazo y resultado por defecto.
- Migrar un evento existente como prueba.
- No implementar todavia NPCs ni guerras.

Criterio de aceptacion: una campana de 3 fases se ejecuta, se guarda y se reanuda.

### Fase 2: capitulos NPC

- Crear actores para dos capitulos.
- Darles fuerza, flota, mundo natal y relaciones.
- Implementar simulacion off-screen basica.
- Materializar solo cuando interactuan con el jugador.

Criterio de aceptacion: dos capitulos NPC cambian de fuerza y control sin intervencion
del jugador.

### Fase 3: conflicto y frentes

- Implementar `Conflict` multipartito.
- Implementar control de planeta por actor.
- Implementar asedios de varios turnos.
- Implementar suministro y bloqueo basicos.

Criterio de aceptacion: una guerra de dos bandos cambia el control de al menos un
planeta y genera un asedio resuelto por turnos.

### Fase 4: contenido, UI y secuelas

- UI de guerra: bandos, frentes, objetivos, decisiones pendientes.
- Resolucion y posguerra.
- Herramientas de autor: inspector, flags, forzar fase, validacion.
- Contenido de Badab.

Criterio de aceptacion: el arco de Badab se puede jugar de principio a fin, guardar y
cargar en cualquier fase.

---

## 8. Vertical slice: Acto I de Badab

Objetivo: validar la arquitectura con el minimo contenido posible.

Participantes:

- Astral Claws (secesionista).
- Fire Hawks (leal).
- Jugador (neutral al inicio).

Eventos minimos:

1. El diezmo de Badab se retrasa. Decision: presionar, mediar o ignorar.
2. La Inquisicion pide apoyo. Decision: colaborar, negarse o vender informacion.
3. Un mundo del sector cambia de control. Se crea un frente.
4. El frente se resuelve en 3 a 5 turnos con suministro y refuerzos.
5. La guerra escala o se desactiva segun las decisiones.

Criterios de aceptacion:

- El arco empieza en el turno configurado.
- Los dos capitulos existen como actores.
- El jugador recibe tres decisiones con plazo.
- Ignorar una decision tiene consecuencia.
- Un planeta cambia de control sin batalla tactical del jugador.
- El log cuenta una historia coherente.
- Guardar y cargar en medio del arco conserva todo.
- Los eventos aleatorios existentes no se rompen.

---

## 9. Guardado y versionado

Esquema propuesto:

```gml
{
    schema_version: 2,
    actors: [],
    conflicts: [],
    fronts: [],
    campaigns: [],
    decisions: [],
    flags: {}
}
```

Reglas:

- Guardar ids estables, no referencias a instancias.
- No guardar metodos ni funciones.
- Reconstruir constructores al cargar.
- Migrar saves viejos con valores por defecto explicitos.
- Validar el esquema al cargar y fallar ruidosamente si no coincide.
- Mantener una tabla de migraciones por version.

---

## 10. Herramientas y pipeline de contenido

Sin herramientas, las campanas dinamicas se vuelven inmantenibles.

Minimo:

- Inspector de campana: fase actual, flags, decisiones, conflictos.
- Visor de flags por ambito.
- Boton para forzar trigger o saltar fase.
- Validador de definiciones: ids duplicados, efectos desconocidos, condiciones invalidas.
- Localizacion por claves, no texto incrustado.
- RNG determinista con semilla visible para depurar.

Contenido:

- Las definiciones de campana viven en datos, no en scripts.
- El codigo solo implementa condiciones y efectos genericos.
- Badab se escribe como una campana con fases, no como 800 lineas nuevas.

---

## 11. Riesgos y mitigaciones

### 11.1 Acoplamiento de eFACTION

Riesgo: `eFACTION` esta en batallas, flotas, AI, sprites y diplomacia. Cambiarlo de golpe
rompe el juego.

Mitigacion: capa de actores con adaptador y `faction_ref`. No tocar `eFACTION` hasta que
los sistemas nuevos esten estables.

### 11.2 Compatibilidad de saves

Riesgo: partidas viejas sin actores, conflictos ni flags.

Mitigacion: esquema versionado, migraciones, valores por defecto y pruebas de carga.

### 11.3 Explosion de alcance

Riesgo: Badab completo requiere docenas de actores, fases y eventos.

Mitigacion: vertical slice primero. Simulacion agregada. Contenido por actos.

### 11.4 AI de guerra

Riesgo: una AI que solo sepa declarar `"War"` no sabe elegir bando, negociar ni rendirse.

Mitigacion: reglas simples por objetivos y relaciones. La AI propone, el conflicto
resuelve.

### 11.5 Determinismo

Riesgo: dos partidas con la misma semilla divergen por orden de iteracion o efectos no
idempotentes.

Mitigacion: orden fijo de actualizacion, RNG central, efectos idempotentes, pruebas de
regresion.

### 11.6 Complejidad de autoria

Riesgo: escribir campanas se vuelve programar.

Mitigacion: esquema de datos claro, validador, inspector y ejemplos.

---

## 12. No objetivos

- No reescribir el combate tactical existente.
- No sustituir `eFACTION` en esta fase.
- No simular cada marine NPC.
- No implementar toda la Guerra de Badab de una vez.
- No crear un editor visual de campanas en la primera version.
- No garantizar que todos los eventos aleatorios actuales migren.

---

## 13. Preguntas abiertas

1. Los capitulos NPC usan los JSON de `datafiles/main/chapters` o datos generados?
2. Cuanta logica de roster del jugador se puede compartir con un capitulo NPC?
3. Puede el jugador cambiar de bando a mitad de guerra?
4. Como se representa la geografia del sector y las rutas warp?
5. La guerra es totalmente visible o hay niebla de guerra?
6. Que pasa si el jugador no es imperial o ya esta en guerra con todos?
7. Cuanto contenido de Badab debe ser canon y cuanto generado?
8. Se permite que una campana termine en empate o en catastrofe sin victoria?
9. Como se evita que una campana vieja contamine una partida nueva?
10. Que nivel de detalle necesita el jugador en el log de guerra?

---

## 14. Referencias de codigo

- `scripts/scr_random_event/scr_random_event.gml`: bolsa de eventos y efectos
  hardcodeados.
- `scripts/scr_event_code/scr_event_code.gml`: `add_event`, `event_end_turn_action`,
  resolvedor por `e_id`.
- `scripts/enums/enums.gml`: `eFACTION`, `eEVENT`, `eLUCK`.
- `objects/obj_controller/Create_0.gml`: `disposition`, `faction_status`,
  `faction_leader`, `event`, `serialize`.
- `scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml`: `alter_disposition`,
  `add_diplomacy_option`, evaluacion de opciones.
- `scripts/scr_star_ownership/scr_star_ownership.gml`: `p_owner`, `p_first`, desempate
  por faccion.
- `scripts/PlanetProblem/PlanetProblem.gml`: problemas persistentes,
  `init_war_of_succession`, `__succession_resolve`.
- `scripts/scr_planetary_feature/scr_planetary_feature.gml`: `eP_FEATURES` y features
  persistentes.
- `scripts/scr_quest/scr_quest.gml`: misiones con caducidad.
- `scripts/scr_save/scr_save.gml`: serializacion de controlador y log.

---

## 15. Cierre

La conclusion central es simple: Chapter Master ya tiene piezas utiles (territorio,
problemas persistentes, audiencias, misiones, guardado), pero no tiene el concepto de
actor ni el concepto de guerra. Badab no necesita un evento mas grande; necesita una
capa nueva que permita describir conflictos como datos y resolverlos turno a turno.

El orden recomendado es: actores, conflicto, frentes, director, decision, simulacion,
secuelas. Empezar por el vertical slice del Acto I y no por la guerra completa.

