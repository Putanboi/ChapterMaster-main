# Plan de implementacion: Carta de Cruzada (licencia de cruzada del Imperium)

## 0. Ficha del documento

| Campo | Valor |
|---|---|
| Estado | Propuesta revisada. Sin implementar. Documento de discusion. |
| Alcance | La licencia "License: Crusade" del comercio con el Imperium (faccion 2) y su conversion en una orden militar real, con una clasificacion automatica del objetivo: asalto o defensa |
| Base | Rama actual, HEAD `f5424a529` ("Parte 2.5") |
| Documentos relacionados | `docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md` (trabajo en curso de las escuadras de la Auxilia) |
| Fuera de alcance | Reclamar el boton "Demand", el override de probabilidad de las escuadras, la conquista de planetas por flotas del Imperium en general, la IA de la Tau, el sistema de la cruzada del jugador (`PlayerFleetProblem`) |
| Convenciones | `docs/CODE_STYLE.md`, `docs/GML_REFERENCE.md` |

### 0.1 Decisiones cerradas en este plan

| # | Decision | Resolucion | Justificacion |
|---|---|---|---|
| C1 | Que hace la licencia | Levantar una fuerza real y darle una orden, no solo redirigir flotas que ya existen | El efecto actual depende de que haya una flota imperial ociosa cerca, que es la excepcion y no la norma |
| C2 | Doctrina | Dos: asalto (contraofensiva) y defensa, **clasificadas automaticamente** segun el objetivo, no elegidas por el jugador | El jugador elige **donde**, no **como**. La eleccion de como seria una decision del jugador que el codigo no puede honrar sin UI nueva |
| C3 | Cuanto se levanta | Flota nueva creada en la forja imperial mas cercana, con tamano proporcional al sector y topado | Que el Imperio "se digne a armar" algo es el objetivo del encargo |
| C4 | Que recibe el jugador | En asalto: diezmo en requisition. En defensa: stats defensivas del planeta y PDF entrenado | Hoy el jugador paga ~4.000 requisition y no recibe nada a cambio |
| C5 | Precio | Se queda en 1500 de valor relativo | Decision del autor: el valor de la licencia lo da el efecto, no el precio |
| C6 | Duracion | 24 turnos, la misma que tiene hoy el marcador `obj_crusade` | No se cambia la duracion que ya tiene el objeto |
| C7 | Coste para el Imperio | La flota se lleva la mitad del Guard de su planeta natal y esta fuera 24 turnos | Sin coste para el Imperio, la licencia no seria un trueque sino una donation |
| C8 | Modelo de datos | La carta **no** vive en `obj_crusade`. El estado de la carta vive en `obj_controller`; `obj_crusade` baja a ser un marcador visual sin identidad propia | `obj_crusade` lo usan hoy tres sistemas (licencia, Excommunicatus Traitorus, ruta de la Tau) y la regla de "un marcador por owner" los mata entre si |
| C9 | Persistencia | La carta se serializa como vars simples en `obj_controller`; el objetivo se identifica por **nombre de estrella** y la flota por **uid**; el marcador se reconstruye al cargar | `obj_crusade` no se guarda hoy. Los ids de instancia no son estables entre partidas, asi que un id guardado apuntaria a otra estrella |
| C10 | Objetivo exacto | El objetivo es una estrella, y dentro de ella un planeta concreto, elegido por regla determinista; la conquista se detecta por `p_owner` y por ausencia de enemigos en el planeta | El asalto termina cuando se conquista un planeta, no cuando llega la flota. Sin esto, el estado de "cruzada cumplida" no es definible |
| C11 | Bonos defensivos | **Permanentes y de una sola vez**, aplicados cuando la flota llega al sistema | Revertir un bono al final de la cruzada exige restar una cantidad que otros sistemas tambien mueven (`p_defenses` sube solo en el monasterio y baja en combate) |
| C12 | Confirmacion | Antes de confirmar la colocacion se muestra al jugador la estrella objetivo y la doctrina resultante | Si la doctrina es automatica, el jugador tiene que poder ver que ha caido en la rama que quiere |
| C13 | Dependencias | El arreglo del override de las escuadras y la decision sobre la ruta del "Demand" son **prerrequisitos**, no advertencias | Sin el override arreglado, el precio real de la licencia es 0. Sin la decision del "Demand", la licencia puede quedar sin proposito |
| C14 | Correcciones baratas | Hay un grupo de arreglos de una o dos lineas que **no dependen** del rediseno y que se pueden aplicar por separado: ver apartado 3.9 | Arreglan bugs que hacen que la licencia no funcione o que haga justo lo contrario de lo que el jugador paga, sin tocar el modelo de la carta |
| C15 | El jugador nunca es objetivo | La cruzada del Imperio **nunca** ataca un sistema del jugador, ni con la mecanica nueva ni con la legacy | Hoy la flota imperial que responde a la cruzada puede marchar contra los sistemas del propio jugador, porque `eFACTION.PLAYER` no esta en la lista de ignorados |
| C16 | Guardias garantizados | La flota de cruzada lleva un minimo de Guard Imperial, con independencia de los Guardsmen del planeta natal | Hoy la flota solo carga guardia si el planeta natal tiene mas de 500 Guardsmen; si no, parte con 0 y la invasion no hace nada |

### 0.2 Hallazgos previos que este plan toca

| Hallazgo | Estado | Como lo trata este plan |
|---|---|---|
| La licencia no produce efecto sin flotas imperiales ociosas | Abierto | C1 y C3: la fuerza se levanta, no se espera |
| El circulo no decide el objetivo: la estrella se elige por proximidad a la flota, y el radio 128 solo acota el area de busqueda | Abierto | Fase 2: el objetivo lo elige el jugador y se elige por nombre de estrella |
| El jugador no recibe nada por la licencia | Abierto | C4 |
| El boton "Demand" no hace nada: `scr_demand()` no tiene call sites | Abierto, bloqueante B2 | Apartado 7.3 |
| El override de probabilidad de las escuadras anula la probabilidad de cualquier otro trato | Abierto, bloqueante B1 | Apartado 7.2 |
| `obj_crusade` lo usa tambien el Excommunicatus y se matan entre si | Abierto | C8 y C9: identidades separadas |
| `obj_crusade` no se serializa | Abierto | C9: la carta vive en `obj_controller` y se rehidrata |
| La compra de la licencia se pierde si en la misma sesion se compra la licencia de reparacion | Abierto | C14: correccion barata del apartado 3.9 |
| La flota que responde a la cruzada puede marchar contra los sistemas del jugador | Abierto | C15: el jugador nunca es objetivo |
| El "Gene Seed" que ofrece el jugador no cuenta para la probabilidad del trueque | Abierto | Trampa 17: la etiqueta no coincide con la que se comprueba |
| El "Info Chip" se cuenta dos veces para la probabilidad | Abierto | Trampa 18: la rama de Mechanicus esta fuera de sitio |
| El IOU se ofrece con un maximo de `trade_info` (chips) en vez de los favores disponibles | Abierto | Trampa 19 |

### 0.3 Bloqueantes

Ninguna fase empieza hasta que esten cerrados los dos bloqueantes.

| # | Bloqueante | Por que bloquea | Quien lo cierra |
|---|---|---|---|
| B1 | Override de probabilidad de las escuadras (`scripts/scr_trade/scr_trade.gml:726-792`) | Con el override actual, pedir una escuadra en el mismo trueque fuerza `deal_chance = 100` y anula el precio de la licencia. El valor de 1500 no significaria nada | `docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md` |
| B2 | Ruta del "Demand" (`scripts/scr_demand/scr_demand.gml`) | Da la misma cruzada **gratis** (solo disposicion y turnos ignorados). Hay que decidir si se arregla, y si entonces que papel juega la licencia de pago | Decision del autor (P9) |

## 1. Estado de partida

### 1.1 Que hace hoy la licencia (cadena completa)

| Paso | Fichero | Que ocurre |
|---|---|---|
| 1 | `scripts/scr_trade/scr_trade.gml:8` | Valor de la licencia: 1500 de valor de comercio relativo |
| 2 | `scripts/scr_trade/scr_trade.gml:445` | El boton solo existe en el bloque del Imperium (`case 2` del `switch (diplomacy_faction)`) |
| 3 | `scripts/scr_trade/scr_trade.gml:88-90` | Al aceptar el trueque: `obj_controller.liscensing = 2` |
| 4 | `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:81-91` | Al salir de la diplomacia: se crea un `obj_crusade` en la posicion del raton con `placing = true` y se hace zoom |
| 5 | `objects/obj_crusade/Step_0.gml:5-10` | Mientras se coloca, el marcador sigue al raton |
| 6 | `objects/obj_crusade/Mouse_50.gml:1-27` | Al hacer clic: el marcador queda fijo, `show = false`, se vuelve al zoom normal y se regresa a la diplomacia |
| 7 | `scripts/scr_fleet_functions/scr_fleet_functions.gml:1140-1306` | `fleet_respond_crusade()`: cada turno, redirige flotas imperiales ociosas hacia la estrella enemiga mas cercana |
| 8 | `scripts/scr_fleet_functions/scr_fleet_functions.gml:1242-1247` | Al decidir el objetivo, la flota se lleva la mitad de los Guard de los planetas imperiales con mas de 500 Guardsmen |
| 9 | `objects/obj_crusade/Alarm_0.gml:1-19` | Al acabarse la duracion (24 turnos, tick en `scripts/scr_controller_helpers/scr_controller_helpers.gml:485-487`): las naves del owner dentro del radio vuelven a casa y sale el aviso "Imperial Crusade ends." |

### 1.2 Por que la licencia no hace nada en la practica

Tres motivos, todos en `fleet_respond_crusade` (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1140-1159`):

1. **Filtros demasiado duros.** La flota candidata tiene que ser `navy`, estar orbitando, `trade_goods == ""`, `action == ""` y `guardsmen_unloaded == 0`. La Marina Imperial suele estar cazando al jugador, reclutando Guard o en la forja, asi que normalmente ninguna flota cumple el filtro.
2. **No hay objetivo del jugador.** El jugador coloca el marcador, pero el codigo decide el objetivo con un truco de desplazamiento: todas las estrellas fuera del radio del marcador se empujan `y -= 20000` (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1173-1174`), de modo que `instance_nearest` solo devuelve las que estan dentro. Luego `ns = instance_nearest(x, y, obj_star)` (`:1216`) coge **la estrella mas cercana a la flota**, no la mas cercana al marcador. Y de esa unica estrella se exige que este a distancia `40..800` de la flota (`:1218-1219`, `:1229`). Dos consecuencias: (a) si el jugador coloca el circulo lejos de donde hay flotas, no hay ninguna dentro del rango y no pasa nada; (b) el circulo no decide el objetivo, solo acota el area donde se busca, y la prioridad la tiene la proximidad a la flota.
3. **No hay contraprestacion.** El jugador no recibe ni un requisition, ni una unidad, ni una mejora. Lo unico que se mueve es la flota del Imperio, y con su cerebro normal: puede fusionarse, ir a reclutar o volver a la forja antes de llegar.
4. **Lo que hace puede ser atacarte.** La lista de sistemas que la cruzada no puede tomar es `[IMPERIUM, MECHANICUS, INQUISITION, ECCLESIARCHY]` (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1220-1225`). **`eFACTION.PLAYER` no esta en ella**, asi que un sistema tuyo es un objetivo valido. La flota que responde a la cruzada puede marchar contra tu homeworld, despues de haberse llevado la mitad de los Guard de su planeta natal (`:1242-1247`).
5. **La guardia puede no existir.** La flota solo carga Guard si el planeta del que sale tiene **mas de 500 Guardsmen** (`:1242-1247`). Con menos, parte con cero y la invasion no hace nada: la descarga (`scr_navy_unload_guard`) no tiene nada que bajar a tierra.
6. **El `alarm[5]` no es el desembarco.** `fleet_respond_crusade` pone `alarm[5] = 2` en la flota (`:1251`), pero ese alarm es solo el temporizador de animacion de movimiento (`objects/obj_en_fleet/Alarm_5.gml`). El desembarco de guardia lo hace la IA normal de la Marina (`scr_navy_planet_action`, `scripts/scr_imperial_navy_functions/scr_imperial_navy_functions.gml:625-764`) cuando la flota llega y no tiene accion pendiente.
7. **La fuerza enemiga se calcula y se tira.** `enemu` (`:1176-1214`) acumula la guarnicion de Tyranids, Tau y las flotas xenos presentes, y nunca se consulta para decidir. El unico criterio de objetivo es la distancia y el `p_owner`.

### 1.3 La matematica del trueque (por que 1500 son ~4.000 requisition)

`scripts/scr_trade/scr_trade.gml`:

- `their_worth = 100 + suma de los valores demandados` (`:624-655`). Con la licencia: 100 + 1500 = 1600.
- `my_worth = suma de lo que se ofrece` (`:657-713`): 1 por requisition, 20 por geneseed (Imperium), 80 por info chip, 900 por fragmento STC.
- Para el Imperium: `dif_penalty = 0.4` y `penalty = 5` (`:732-734`). El Imperio valora lo tuyo a 0.4 puntos por punto.
- `deal_chance = 95 - (their_worth - my_worth * 0.4)` (`:758`).
- El resultado se usa de verdad como probabilidad: `attempt_rand <= deal_chance` con `roll_dice_chapter(1, 100, "high")` (`:313-315`). El nombre de la etiqueta ("Moderate Chance", "Unrefusable") sale de `clamp(floor(deal_chance / 20), 0, 6)` (`:779`) y va **desfasado** respecto a la probabilidad real.

| Chance | `my_worth` necesario | Equivalente en requisition |
|---|---|---|
| 50% (Moderate Chance) | 3888 | 3888 |
| 80% (Very Likely) | 4463 | 4463 |
| 100% (Unrefusable) | 4013 | 4013 |

Con `income_base = 32` por turno (`scripts/scr_income/scr_income.gml:5`), 3900 requisition son del orden de 100 turnos de toda la economia. Eso es "el chorro de plata" que se gasta el jugador.

**Aviso: estos numeros son el peor caso.** Con los bugs 17-19, el unico bien que el jugador puede ofrecer de verdad para subir la probabilidad son el **requisition** y los **fragmentos STC**. El geneseed vale cero, el IOU vale cero y el info chip vale 160 en vez de 80. En la practica, pagar la licencia en geneseed o en IOU **no reduce el coste en requisition**. Si se arreglan los bugs 17-19, la tabla cambia y hay que rehacerla.

### 1.4 Comparativa con el resto del comercio del Imperium

| Articulo | Valor | Efecto real | Coste en requisition al 50% |
|---|---|---|---|
| License: Crusade | 1500 | Ninguno para el jugador | 3888 |
| License: Repair | 750 | Curacion completa de la flota al turno siguiente (`objects/obj_controller/Step_0.gml:398-419`) | 2013 |
| Requisition | 1 por unidad | 1 requisition por cada 2.6 que entregas (llega por flota de comercio) | 2638 por 1000 recibidos |
| Recruiting Planet | 4000 (2000 con disposicion 70) | Reclutar una vez en un mundo foreign (`objects/obj_star_select/Draw_64.gml:345-355`) | 10138 (5138) |
| Guard Squad (cambio en curso) | 2.5 por escuadra | 10 guardias + 1 sargento, con override de probabilidad | 3 por escuadra |

## 2. Objetivo y reglas del sistema

1. La licencia de cruzada es una **orden militar**, no un adorno.
2. La licencia **levanta una fuerza nueva** si no hay ninguna disponible. No depende de que el Imperio tenga una flota ociosa.
3. El jugador **elige el objetivo** colocando el marcador. El area elegida es la que cuenta.
4. El sistema **clasifica automaticamente** el objetivo en una de dos doctrinas y **muestra el resultado antes de confirmar**:
   - **Asalto**: contraofensiva contra un sistema enemigo.
   - **Defensa**: guarnicion de un sistema tuyo o amenazado.
5. El jugador **siempre recibe algo** por su dinero: diezmo en asalto, defensa en el sistema en defensa.
6. El Imperio **paga un coste**: la mitad de los Guard de su planeta natal y 24 turnos fuera de casa.
7. La cruzada **termina**: cuando el objetivo se cumple, cuando se acaba el plazo, o cuando la flota se destruye.
8. La carta **sobrevive al guardado**: el estado se serializa y se rehidrata al cargar.

## 3. Modelo de la Carta de Cruzada

### 3.0 Separacion de modelos: la carta no es el marcador

Hoy `obj_crusade` representa tres cosas distintas a la vez:

| Uso | Donde | Identidad actual |
|---|---|---|
| Licencia de cruzada (Imperium) | `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:83` | `owner = diplomacy`, radio 128, duracion 24 |
| Excommunicatus Traitorus | `objects/obj_controller/Alarm_8.gml:12-17` | `owner = IMPERIUM` (por defecto), radio 64, duracion 9999 |
| Ruta de la Tau / Demand de la Tau | `scripts/scr_demand/scr_demand.gml:269` | `owner = ORK` |

Y `objects/obj_crusade/Alarm_1.gml:1-9` mata los marcadores del mismo owner, asi que la licencia y el Excommunicatus se cancelan entre si. Ademas `Alarm_1` toca `obj_controller.combat` como efecto lateral.

Reparto propuesto:

| Pieza | Responsabilidad | Donde vive el estado |
|---|---|---|
| Carta de cruzada (nueva) | Doctrina, objetivo, flota, turnos, diezmo | `obj_controller`, vars simples |
| Marcador (sigue siendo `obj_crusade`) | Solo el circulo que se ve en el mapa | Su propio Create, mas un `marker_kind` |
| Excommunicatus | Su propio marcador, con su propia regla de unicidad | `obj_crusade` con `marker_kind = "excommunicatus"` |

Consecuencias:

- `obj_crusade` deja de tener "una instancia por owner". Esa regla pasa a estar en el sistema de la carta: **una carta activa por faccion**, comprobada en `obj_controller`, no en el objeto.
- El marcador de la carta se reconstruye al cargar (C9). El marcador del Excommunicatus se reconstruye tambien, o se acepta que se pierda (es una decision menor, P11).
- `fleet_respond_crusade` y la rama de la Tau en `objects/obj_en_fleet/Alarm_1.gml:53-104` se quedan con los marcadores que no son de la carta. La rama de la Tau sigue funcionando con su marker tal cual.

### 3.1 Estado de la carta (vars en `obj_controller`)

Todas simples (numero, string, bool), para que `copy_serializable_fields` las guarde sin tocar nada.

| Variable | Tipo | Para que |
|---|---|---|
| `crusade_charter_active` | bool | Hay una carta en curso |
| `crusade_charter_doctrine` | string | "assault" o "defence" |
| `crusade_charter_target_name` | string | Nombre de la estrella objetivo |
| `crusade_charter_target_planet` | real | Numero de planeta objetivo dentro de la estrella |
| `crusade_charter_fleet_uid` | string | `uid` de la flota de cruzada |
| `crusade_charter_turns_left` | real | Turnos restantes |
| `crusade_charter_tithe` | real | Requisition pendiente de entregar |
| `crusade_charter_markers` | array de string | Nombres de estrella con marcador visible |

La flota lleva ademas, en `obj_en_fleet`, `crusade_doctrine`, `crusade_target_name` y `crusade_turns_left`, que se serializan solos por el mismo mecanismo (`objects/obj_en_fleet/Create_0.gml:91-117`).

### 3.2 Eleccion del objetivo y clasificacion de la doctrina

Al hacer clic, el marcador calcula la estrella mas cercana a su posicion (`instance_nearest` sobre `obj_star`).

| Situacion de la estrella bajo el marcador | Doctrina | Objetivo |
|---|---|---|
| Enemiga del Imperio (Orks, Tau, Tyranids, Chaos, hereticos, Necrons) | Asalto | Esa estrella |
| Del jugador o del Imperio, o con guarnicion xenos | Defensa | Esa estrella |
| Sin estrella debajo (espacio vacio) | Pendiente (P1) | Pendiente (P1) |

Nota: el marcador vive en coordenadas de sala (`mouse_x`, `mouse_y` en `scr_ui_diplomacy.gml:83`), que son las mismas que usan las estrellas, asi que el calculo del objetivo no necesita conversion de camara.

**Previsualizacion (C12).** Mientras el marcador esta en modo colocacion, `objects/obj_crusade/Draw_0.gml` escribe el nombre de la estrella objetivo y la doctrina ("ASSAULT: <estrella>" o "DEFENCE: <estrella>"). El clic confirma. Si el objetivo no es valido, el texto avisa y el clic no confirma.

### 3.3 El planeta objetivo (C10)

Dentro de la estrella objetivo hay que elegir un planeta concreto. Regla determinista, sin azar:

1. Se listan los planetas con enemigos del Imperio: `planet_imperial_base_enemies(planet, star) > 0` (`scripts/scr_ground_ai_helpers/scr_ground_ai_helpers.gml:9-17`).
2. De esos, se elige el que mas fuerza enemiga tenga.
3. Empate: el de mayor poblacion (`p_population`).
4. Empate: el de menor numero de planeta.

Si la estrella no tiene ningun planeta con enemigos del Imperio, **no hay carta que emitir**: la colocacion se rechaza con un aviso. Esto evita cartas vacias.

**Re-objetivo.** Si el planeta objetivo cambia de manos antes de que llegue la flota (otra faccion lo toma), en el siguiente turno de la flota se reevalua la regla con los enemigos actuales:

- Si queda algun planeta enemigo en la misma estrella, se reobjetiva a ese.
- Si no queda ninguno, la cruzada termina sin diezmo y la flota vuelve a casa.

### 3.4 Doctrina asalto (contraofensiva)

1. **Levantada.** Se crea una flota nueva en la forja imperial mas cercana al objetivo (o, si no hay ninguna, en el sistema imperial mas cercano), con el patron de `build_new_navy_fleet` (`scripts/scr_imperial_navy_functions/scr_imperial_navy_functions.gml:104-130`). La flota sale con un **minimo de Guard Imperial** (C16), para que la invasion no dependa de los Guardsmen del planeta natal. Ese minimo se resuelve en P2.
2. **Dimension.** Proporcional a la fuerza imperial del sector (`sector_imperial_fleet_strength`, `scripts/scr_fleet_functions/scr_fleet_functions.gml:596-616`), con suelo y techo. Formula exacta en P2.
3. **Orden.** La flota va directa al objetivo. Mientras la cruzada este activa, su cerebro normal se salta: no recluta, no se fusiona, no vuelve a la forja, no caza al jugador.
4. **Nunca contra el jugador (C15).** El objetivo lo elige el jugador y solo puede ser un sistema enemigo del Imperio o un sistema propio para la doctrina de defensa. En la doctrina de asalto, un sistema del jugador **nunca** es objetivo. El bloque legacy `fleet_respond_crusade` tambien queda blindado con A3.
5. **Combate naval.** El combate entre flotas de IA lo resuelve `scr_enemy_ai_e` (`scripts/scr_enemy_ai_e/scr_enemy_ai_e.gml:102-154`) por comparacion de fuerzas. No hace falta tocarlo.
6. **Asalto del planeta.** Al llegar, descarga Guard Imperial con `scr_navy_unload_guard` (`scripts/scr_imperial_navy_functions/scr_imperial_navy_functions.gml:611-622`) sobre el planeta objetivo.
7. **Conquista.** La IA de planeta (`scripts/scr_enemy_ai_a/scr_enemy_ai_a.gml`) decide el resultado del combate de fuerzas en el planeta. La conquista se detecta con estas dos condiciones a la vez:
   - `p_owner[planeta] == eFACTION.IMPERIUM`
   - `planet_imperial_base_enemies(planeta, estrella) == 0`
8. **Objetivo cumplido.** Se paga el diezmo, la flota vuelve a casa y la carta se cierra.
9. **Contingente para el jugador (P12).** La Guardia que se descarga al planeta queda ahi como `p_guardsmen` del Imperio, o se convierte en Guard Imperial que el jugador puede reclutar en ese sistema. Es la pieza que hace visible la sinergia con la Auxilia. Forma exacta en P12.

### 3.5 Doctrina defensa

1. **Levantada.** Igual que en asalto, pero la flota no va a conquistar: se queda orbitando el sistema objetivo.
2. **Cobertura.** Mientras este ahi:
   - La flota pelea a las flotas xenos que lleguen (combate IA existente).
   - Cubre las peticiones de socorro `p_halp` del sistema (`scripts/scr_enemy_ai_d/scr_enemy_ai_d.gml:17-73`).
3. **Contrapartida en el planeta (C11).** Cuando la flota llega al sistema, el planeta objetivo recibe **una sola vez**:
   - `p_defenses += 20`
   - `p_silo += 5`
   - `p_pdf += 500`

   Estos tres valores **no se revierten** cuando termina la cruzada. Son una mejora permanente del sistema, comprada con la licencia. La razon esta en la trampa 9 del apartado 6: `p_defenses` sube solo cada turno en el monasterio (`scripts/scr_enemy_ai_e/scr_enemy_ai_e.gml:616-628`) y baja en combate (`objects/obj_ncombat/Alarm_5.gml:825`), asi que un "deshacer" al final de la cruzada seria imposible de hacer bien.

   Si el autor quiere que sean temporales, es la decision P10 y hay que anadir el registro de lo aplicado para poder revertirlo.

### 3.6 El diezmo (contrapartada del asalto)

Cuando la flota conquista el objetivo, el Imperio paga al jugador:

- Una flota de comercio con la carga, siguiendo el patron de `setup_ai_trade_fleet` (`scripts/scr_trade_dep/scr_trade_dep.gml:47-66`) y `cargo_data.player_goods` (`scripts/scr_trade/scr_trade.gml:214-226`). `scr_trade_dep` (`:2-45`) entrega el requisition al llegar.
- Aviso al jugador con `scr_alert` y entrada en el registro de eventos.
- Cantidad y forma en P3.

Si la cruzada no conquista nada en 24 turnos, no hay diezmo y la flota vuelve a casa.

### 3.6 bis Sinergia con la Auxilia (P12)

Claude propuso conectar la licencia de cruzada con el trabajo de las escuadras de la Auxilia: que la cruzada aporte contingentes de Guardia Imperial al sector, de modo que su efecto se vea en las fuerzas auxiliares del jugador y no solo en flotas que el jugador no controla.

La idea tiene sentido de juego: la licencia seria una via de **suministro de infanteria**, que es justo lo que le falta al jugador cuando usa Auxilia. Pero hay que separarlo del resto:

- La conexion **no tiene que ser parte de la licencia**. Se puede resolver como que la Cruzada conquista un sistema y deja alla Guard Imperial (`p_guardsmen`) que el jugador ya puede reclutar con su propio reclutador de Guard, o que la Cruzada autoriza reclutar Guard en los sistemas donde pasa.
- **No se ha encontrado en el codigo actual un mecanismo de "Guard Imperial disponible para el jugador".** El Guard del Imperio vive en `p_guardsmen` de planetas del Imperio, y el jugador recluta desde sus propios sistemas. No hay un puente entre los dos. Si se quiere la sinergia de verdad, hay que construir ese puente, y eso **es trabajo de la Auxilia**, no de la licencia.
- La cifra de Guard que deja la cruzada ya sale de la flota (`guardsmen`, `p_guardsmen`). Lo que no sale de serie es que ese Guard acabe en manos del jugador.

**Decision recomendada:** P12 es una pregunta para el plan de la Auxilia, no para este. Aqui se deja **anotada** la conexion, y la Cruzada se limita a dejar Guard Imperial en los sistemas que conquista (que es lo que ya hace la mecanica de invasion). Si en el futuro se construye el puente, la licencia sera su fuente natural de Guard.

### 3.7 Fin de la cruzada

| Situacion | Resultado |
|---|---|
| Objetivo conquistado | Diezmo, la flota vuelve a casa, la carta se cierra, el marcador desaparece |
| Plazo agotado (24 turnos) | Sin diezmo, la flota vuelve a casa, aviso "Imperial Crusade ends." |
| Flota destruida | La cruzada termina, sin diezmo |
| Objetivo invalido al emitir (P1) | No se emite carta, se avisa |

### 3.8 Persistencia (C9)

**Como guarda el juego.** `scripts/scr_save/scr_save.gml` serializa estrellas (`:46-50`), flotas del jugador (`:58-62`), flotas enemigas (`:67-71`), `obj_controller` (`:78`) y `obj_ini` (`:85`). **`obj_crusade` no se serializa.** Tanto `obj_controller.serialize()` (`objects/obj_controller/Create_0.gml:1013-1060`) como `obj_en_fleet.serialize()` (`objects/obj_en_fleet/Create_0.gml:91-117`) usan `copy_serializable_fields`, que copia automaticamente los campos simples (numero, string, bool) y **descarta** los structs (avisa por log).

**Consecuencia 1: el estado de la carta va en vars simples de `obj_controller`.** Se guardan y se cargan sin tocar el serializador. Un struct como `crusade_charter = {...}` habria que serializarlo a mano.

**Consecuencia 2: los ids de instancia no valen.** Al cargar, las estrellas y las flotas se recrean con ids nuevos (`scripts/scr_load/scr_load.gml:35-41` y `:131-140`). Por eso:
- El objetivo se guarda por **nombre de estrella** (`name`), que ya se serializa en `obj_star` (`objects/obj_star/Create_0.gml:361`), y se resuelve con `find_star_by_name` (`scripts/scr_system_search_helpers/scr_system_search_helpers.gml:279-292`).
- La flota se guarda por **uid** (`uid = scr_uuid_generate()`, `objects/obj_en_fleet/Create_0.gml:28`), que ya se serializa y se resuelve con `get_fleet_uid` (`scripts/scr_fleet_functions/scr_fleet_functions.gml:110-119`).

**Consecuencia 3: rehidratacion.** Al cargar hay que volver a enlazar la carta con su estrella y su flota, y reconstruir el marcador. El sitio natural es despues de cargar las flotas enemigas, junto al `recalculate_fleet_presence()` de `scripts/scr_load/scr_load.gml:143`, o en el `post_load()` que ya se llama para cada estrella (`scripts/scr_load/scr_load.gml:158-160`).

**Consecuencia 4: si la rehidratacion falla** (la estrella ya no existe, la flota no aparece), la carta se cierra sin diezmo y se avisa. Es el unico caso en el que hace falta un guard, porque el estado viene de un fichero externo.

### 3.9 Correcciones baratas (independientes del rediseno)

C14. Este grupo se puede aplicar **sin** la Carta de Cruzada, tal cual esta el codigo hoy. Son la via rapida para que la licencia haga algo, y ademas limpian bugs que el rediseno dejaria en el aire si no se tocan.

| # | Correccion | Fichero | Que arregla |
|---|---|---|---|
| A1 | La condicion de la licencia no debe depender de `repair_ships` | `scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:81` | Hoy el bloque que crea el marcador exige `(liscensing == 2) && (repair_ships == 0)`. Si en la misma sesion se compran la licencia de reparacion y la de cruzada, el marcador **no se crea** y `liscensing` no se reinicia a 0, con lo que el estado se filtra a una sesion posterior de diplomacia (y con la faccion quesea que este en ese momento). La reparacion y la cruzada son dos licencias independientes y no deberian condicionarse |
| A2 | Aviso de inicio de cruzada | `objects/obj_crusade/Mouse_50.gml` | El aviso de fin existe (`objects/obj_crusade/Alarm_0.gml:13-17`) pero no el de inicio. El jugador no tiene ninguna senal de que ha comprado algo |
| A3 | El jugador no es objetivo valido | `scripts/scr_fleet_functions/scr_fleet_functions.gml:1220-1225` | Anadir `eFACTION.PLAYER` a `to_ignore`, o comprobar la relacion con el jugador antes de fijar el objetivo. Hoy la cruzada puede marchar contra los sistemas del propio jugador |
| A4 | Guardias minimos en la flota | `scripts/scr_fleet_functions/scr_fleet_functions.gml:1242-1247` | Hoy la flota solo carga Guard si el planeta natal tiene mas de 500 Guardsmen. Con un minimo, la invasion tiene troops aunque el planeta este vacio |
| A5 | Levantar o redirigir una flota al colocar el circulo | `objects/obj_crusade/Mouse_50.gml` | Hoy no hay ninguna flota que responda: solo se redirigen las que ya estan ociosas y orbitando cerca. Con la correccion completa (Fase 3) esto se resuelve, pero A5 deja la licencia con efecto aunque la carta no se implemente |

A5 es el unico de los cinco que tiene coste de implementacion real (crear o mover una flota). A1 a A4 son cambios de una o dos lineas.

Nota: A3 y A4 se vuelven innecesarios cuando la Carta de Cruzada este en marcha, porque la flota de crusade la elige el jugador y lleva sus propias tropas. Aun asi, **conviene aplicarlos igualmente**: el bloque legacy `fleet_respond_crusade` sigue vivo para la ruta de la Tau y para cualquier otra llamada, y A3 protege al jugador mientras tanto.

### 3.10 Correcciones baratas del calculo de valor (no son de la cruzada, pero la condicionan)

Estas cuatro no tocan la cruzada, pero **deciden lo que cuesta de verdad la licencia** y por tanto si el precio de 1500 (C5) tiene sentido. Van en `scripts/scr_trade/scr_trade.gml` y conviene hacerlas **antes** de tocar el valor de la licencia.

| # | Correccion | Linea | Que arregla |
|---|---|---|---|
| V1 | Igualar la etiqueta del geneseed | `:511` y `:666` | Se crea la opcion como `"Gene Seed"` y se comprueba como `"Gene-Seed"`. Con la cadena unificada, el geneseed pasa a contar 20 por unidad frente al Imperium |
| V2 | Sacar el `+80` de info chip de fuera de la rama | `:676-683` | Hoy un chip vale 180 contra Mechanicus y 160 contra los demas. El comentario "// 20% bonus" sugiere 100 y 80 |
| V3 | Corregir el maximo del IOU | `:522` | Se ofrece con `trade_info` (chips) de maximo, cuando lo que se gasta es un favor de faccion. El maximo correcto es `get_faction_favour(diplomacy_faction)` (`scripts/scr_chapter_master/scr_chapter_master.gml:41-43`) |
| V4 | Hacer que el IOU cuente en `my_worth` | `:657-713` | El IOU tiene un valor en `relative_trade_values` (`:32`, valor 1) pero no se comprueba en `calculate_player_trade_value`, asi que no sube la probabilidad |

V3 y V4 hacen que P13 ("se permite pagar con otros medios") tenga respuesta real. Sin ellas, la unica forma de pagar la licencia que mueve la aguja es el requisition.

**Efecto sobre el plan:** con V1 a V4 aplicadas, el mismo trueque se puede hacer con una mezcla de geneseed, chips y IOU, y el coste en requisition baja. La tabla del apartado 1.3 hay que rehacerla con esos valores. La decision de C5 (1500) se puede volver a mirar con la tabla buena delante.

## 4. Fases de implementacion

Ninguna fase empieza hasta que se cierren los bloqueantes B1 y B2 y las preguntas del apartado 7.

### Fase 0: bloqueantes

- B1: cerrar el override de probabilidad en el plan de escuadras.
- B2: decidir el papel de la ruta del "Demand" (P9).
- V1 a V4 (apartado 3.10): antes de tocar el valor de la licencia, porque sin ellos no se puede saber lo que cuesta.

### Fase 0 bis: correcciones baratas de la licencia (A1 a A5)

Aplicables de forma independiente, sin la Carta de Cruzada. Dejan la licencia con un efecto real, aunque sea provisional:

- A1 (`scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:81`), A2 (`objects/obj_crusade/Mouse_50.gml`), A3 y A4 (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1220-1247`).
- A5 (`objects/obj_crusade/Mouse_50.gml`): levantar o redirigir una flota al colocar el circulo. Es el que mas se parece a la Fase 3 y el que mas trabajo cuesta.

Esta fase es la via rapida: con A1 a A5, la licencia deja de ser un no-op sin tocar el modelo de datos, sin persistencia y sin doctrinas.

### Fase 1: separacion de modelos y persistencia

- `objects/obj_crusade/Create_0.gml`: anadir `marker_kind` ("charter", "excommunicatus", "legacy") y quitar la dependencia de "un marcador por owner".
- `objects/obj_crusade/Alarm_1.gml`: reescribir. Hoy mata por owner y toca `obj_controller.combat`. La unicidad de la carta pasa a `obj_controller`.
- `objects/obj_controller/Create_0.gml`: vars de la carta (apartado 3.1). Se serializan solas.
- `scripts/scr_load/scr_load.gml`: rehidratacion (enlazar estrella por nombre y flota por uid, reconstruir marcador).
- `objects/obj_controller/Alarm_8.gml`: el marcador del Excommunicatus pasa a `marker_kind = "excommunicatus"`.

### Fase 2: objetivo y clasificacion

- `objects/obj_crusade/Mouse_50.gml`: calcular estrella bajo el marcador, clasificar doctrina, validar y fijar el objetivo.
- `objects/obj_crusade/Draw_0.gml`: previsualizacion (estrella y doctrina) y radio coherente con el alcance real.
- `scripts/scr_crusade/scr_crusade.gml` (nuevo): `crusade_classify_target`, `crusade_resolve_target_planet`, `crusade_charter_issue`, `crusade_charter_close`.

### Fase 3: levantada y doctrina de la flota

- `objects/obj_en_fleet/Create_0.gml`: variables de cruzada en la flota.
- `objects/obj_en_fleet/Alarm_1.gml`: si `crusade_turns_left > 0`, ejecutar la doctrina y salir, para que el cerebro normal no deshaga la orden.
- `scripts/scr_imperial_navy_functions/scr_imperial_navy_functions.gml`: saltar la IA normal de la Marina (`navy_orbiting_planet_end_turn_action`, `:2-84`) mientras la cruzada este activa.
- `scripts/scr_fleet_functions/scr_fleet_functions.gml`: blindar `fleet_respond_crusade` para que no toque flotas con cruzada activa ni marcadores de carta.
- Creacion de la flota con `create_enemy_fleet` (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1400-1406`) y envio con `set_fleet_movement` (`:231-276`).

### Fase 4: contrapartida al jugador

- `scripts/scr_crusade/scr_crusade.gml`: `crusade_deliver_tithe` con `setup_ai_trade_fleet` y `cargo_data.player_goods`.
- `scripts/scr_imperial_navy_functions/scr_imperial_navy_functions.gml`: descarga de Guard sobre el planeta objetivo y stats defensivas en la doctrina de defensa.

### Fase 5: limpieza

- `scripts/scr_enemy_ai_c/scr_enemy_ai_c.gml:388-396`: la IA de Tau usa `obj_crusade.radius` para no expandirse. Hay que decidir que pasa con esa regla (P7).
- `scripts/scr_trade/scr_trade.gml`: el valor se queda en 1500 (C5).

## 5. Inventario de ficheros a tocar

| # | Fichero | Cambio | Fase |
|---|---|---|---|
| 1 | `objects/obj_crusade/Create_0.gml` | `marker_kind`; el marcador deja de tener identidad por owner | 1 |
| 2 | `objects/obj_crusade/Alarm_1.gml` | Reescribir: no mata por owner, no toca `obj_controller.combat` | 1 |
| 3 | `objects/obj_crusade/Mouse_50.gml` | Fijar objetivo y doctrina al colocar el marcador | 2 |
| 4 | `objects/obj_crusade/Draw_0.gml` | Previsualizacion de estrella y doctrina; radio coherente | 2 |
| 5 | `objects/obj_controller/Create_0.gml` | Vars de la carta (se serializan solas) | 1 |
| 6 | `objects/obj_controller/Alarm_8.gml` | El marcador del Excommunicatus pasa a `marker_kind` propio | 1 |
| 7 | `scripts/scr_load/scr_load.gml` | Rehidratacion de la carta al cargar | 1 |
| 8 | `scripts/scr_crusade/scr_crusade.gml` (nuevo) | Sistema de la carta: clasificacion, objetivo, levantada, doctrina, diezmo, cierre | 2, 3, 4 |
| 9 | `objects/obj_en_fleet/Create_0.gml` | Variables de cruzada en la flota | 3 |
| 10 | `objects/obj_en_fleet/Alarm_1.gml` | La doctrina manda sobre la IA normal | 3 |
| 11 | `scripts/scr_fleet_functions/scr_fleet_functions.gml` | Blindar `fleet_respond_crusade` | 3 |
| 12 | `scripts/scr_imperial_navy_functions/scr_imperial_navy_functions.gml` | Saltar la IA normal en cruzada; descarga de Guard; stats de defensa | 3, 4 |
| 13 | `scripts/scr_enemy_ai_c/scr_enemy_ai_c.gml` | Regla de expansion de la Tau frente al marcador | 5 |
| 14 | `scripts/scr_trade/scr_trade.gml` | V1 a V4: etiqueta del geneseed, doble conteo del info chip, maximo del IOU, IOU en `my_worth` | 0 |
| 15 | `scripts/scr_trade/scr_trade.gml` | B1: override de probabilidad de las escuadras (se decide en el plan de escuadras) | 0 |

Ficheros que **no** se tocan:

- `scripts/scr_trade/scr_trade.gml`, en su parte de compra: el valor de la licencia se queda en 1500 (C5) y el flujo de compra ya funciona. Si se toca, es solo por V1 a V4 y por B1, que no son de la cruzada.
- `scripts/scr_enemy_ai_e/scr_enemy_ai_e.gml`: el combate naval entre IA ya resuelve el enfrentamiento de flotas.
- `scripts/scr_enemy_ai_d/scr_enemy_ai_d.gml`: el sistema de socorro `p_halp` ya existe, la flota de cruzada lo cubre.
- `scripts/scr_trade_dep/scr_trade_dep.gml`: `scr_trade_dep` ya sabe entregar `requisition`.
- `scripts/SystemProblem/SystemProblem.gml` y `scripts/PlayerFleetProblem/PlayerFleetProblem.gml`: son la cruzada del jugador (evento aleatorio) y no tienen relacion con esta licencia.

## 6. Trampas del sistema

Estas trampas estan verificadas leyendo el codigo. Ninguna lanza error: fallan en silencio.

1. **`obj_crusade` esta compartido.** El Excommunicatus Traitorus crea un `obj_crusade` con `owner = IMPERIUM`, `radius = 64` y `duration = 9999` (`objects/obj_controller/Alarm_8.gml:10-17`). `Alarm_1` destruye los marcadores del mismo owner, asi que hoy una carta de cruzada y el Excommunicatus se matan entre si.
2. **`liscensing` esta sobrevalorado.** El mismo flag vale 2 (cruzada), 5 (licencia de reclutamiento, informacion util) y 0 (nada). Solo el 2 tiene consumidor (`scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:81`). El 5 solo cambia el texto del dialogo (`scripts/scr_dialogue/scr_dialogue.gml:739-743`).
3. **El nombre esta mal escrito en todo el proyecto.** `liscensing`, no `licensing`. Buscar "licensing" no devuelve nada.
4. **La ruta del "Demand" esta desconectada.** `scr_demand()` no tiene call sites en el repo. Antes del refactor de diplomacia se llamaba desde `objects/obj_controller/Mouse_50.gml` (commit `74c6a5f4d`). Hoy las opciones "Demand Requisition" y "Demand Military Assistance" se anaden sin `goto` ni `choice_func` (`scripts/scr_dialogue/scr_dialogue.gml:967-968`) y `evaluate_chosen_diplomacy_option` (`scripts/scr_diplomacy_helpers/scr_diplomacy_helpers.gml:230-246`) no hace nada con ellas. Esa ruta daba la misma cruzada **gratis** (`scripts/scr_demand/scr_demand.gml:108-118`), a cambio de disposicion y turnos ignorados.
5. **El override de las escuadras anula la probabilidad de cualquier otro trato.** Con el cambio en curso, `calculate_deal_chance` (`scripts/scr_trade/scr_trade.gml:759-777`) hace esto: si se demanda al menos una "Guard Squad", **ignora la formula general** y pone `deal_chance = 100` si el requisition ofrecido cubre `ceil(_guard_num * GUARD_SQUAD_VALUE)`, o `0` si no. En HEAD habia dos guardas (`_other_demand` y `_other_offer`) que evitaban el override si el trueque incluia cualquier otra cosa; el cambio en curso las ha quitado. Con la licencia de cruzada en el mismo trueque, el precio se rompe: basta con ofrecer 3 requisition por escuadra y la licencia sale gratis. Es el bloqueante B1.
6. **El filtro de `fleet_respond_crusade` excluye casi toda la Marina.** `navy`, `trade_goods == ""`, `action == ""`, `guardsmen_unloaded == 0` y `orbiting.owner <= ECCLESIARCHY`.
7. **La conquista de un planeta no la decide la flota.** La descarga de Guard es `scr_navy_unload_guard`; el cambio de `p_owner` lo resuelve despues la IA de planeta (`scripts/scr_enemy_ai_a/scr_enemy_ai_a.gml`). El marcador de "objetivo cumplido" hay que sacarlo de ahi, no de la llegada de la flota.
8. **El turno del marcador.** La duracion baja una unidad por turno desde `scripts/scr_controller_helpers/scr_controller_helpers.gml:485-487`, no desde el propio objeto.
9. **`p_defenses` lo mueven varios sistemas.** Sube solo cada turno en el monasterio (`scripts/scr_enemy_ai_e/scr_enemy_ai_e.gml:616-628`) y baja cuando se pierde en combate (`objects/obj_ncombat/Alarm_5.gml:825`). Por eso el bono defensivo es de una sola vez y no se revierte (C11).
10. **Los ids de instancia no sobreviven a la carga.** Las estrellas y las flotas se recrean al cargar (`scripts/scr_load/scr_load.gml:35-41`, `:131-140`). Un id guardado apunta a otra cosa.
11. **Los structs no se serializan.** `copy_serializable_fields` (`scripts/scr_serialization_functions/scr_serialization_functions.gml:6-53`) copia solo numeros, strings, bools y arrays de simples. Un struct de la carta habria que serializarlo a mano.
12. **La rama de la Tau en `obj_en_fleet/Alarm_1.gml:53-104` usa `obj_crusade` de forma directa.** Si `obj_crusade` cambia de semantica, esa rama hay que revisarla en la misma fase.
13. **La compra de la cruzada se pierde si tambien compras la de reparacion.** El bloque que crea el marcador exige `(liscensing == 2) && (repair_ships == 0)` (`scripts/scr_ui_diplomacy/scr_ui_diplomacy.gml:81`), y el `liscensing = 0` esta **dentro** de ese bloque (`:87`). Con las dos licencias en el mismo trueque, el marcador no se crea y `liscensing` se queda en 2: el estado se filtra a la siguiente sesion de diplomacia, con la faccion que este en ese momento. Es la correccion A1.
14. **El jugador es un objetivo valido de la cruzada.** `to_ignore` en `scripts/scr_fleet_functions/scr_fleet_functions.gml:1220-1225` no incluye `eFACTION.PLAYER`. La flota que responde a la cruzada puede marchar contra los sistemas del propio jugador. Es la correccion A3.
15. **La guardia de la cruzada es condicional.** La flota solo carga Guard si el planeta natal tiene mas de 500 Guardsmen (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1242-1247`). Sin ellos, la invasion no baja troops a tierra. Es la correccion A4.
16. **`alarm[5]` no es el desembarco.** `fleet_respond_crusade` lo usa como temporizador de animacion (`scripts/scr_fleet_functions/scr_fleet_functions.gml:1251`, `objects/obj_en_fleet/Alarm_5.gml`). El desembarco lo decide la IA normal de la Marina (`scr_navy_planet_action`). Buscar el efecto de la cruzada en el `alarm[5]` es buscar en el sitio equivocado.
17. **El "Gene Seed" del jugador no cuenta para la probabilidad.** La etiqueta con la que se crea la opcion es `"Gene Seed"` (`scripts/scr_trade/scr_trade.gml:511`) y la que se comprueba en `calculate_player_trade_value` es `"Gene-Seed"` (`:666`). Las dos cadenas no coinciden, asi que **el geneseed que el jugador ofrece vale cero** en el calculo de probabilidad. El jugador puede ofrecer 100 geneseed y no le sube ni un punto el chances. Solo afecta a la probabilidad: el geneseed se consume igual si el trueque sale (`obj_controller.gene_seed -= _opt.number`, `:184`).
18. **El "Info Chip" se cuenta dos veces.** En `calculate_player_trade_value` (`:676-683`) la rama de Mechanicus suma 100 y la de los demas suma 80, pero **despues** hay un `my_worth += _opt.number * 80;` fuera de la rama. El resultado es 180 por chip contra Mechanicus y 160 contra los demas, cuando el comentario "// 20% bonus" sugiere 100 y 80. Ninguno de los dos valores es el que dice el codigo.
19. **El IOU se ofrece con un maximo equivocado.** `new_offer_option(, "IOU", "favour", trade_info)` (`:522`) usa `trade_info` (los info chips que tiene el jugador) como maximo, cuando lo que se gasta es un favor de faccion (`edit_faction_favour(diplomacy_faction, -_opt.number)`, `:210`). El maximo correcto seria `get_faction_favour(diplomacy_faction)` (`scripts/scr_chapter_master/scr_chapter_master.gml:41-43`). El IOU tampoco cuenta en `my_worth`, asi que hoy no sirve ni como pago ni como palanca.
20. **La fuerza enemiga se calcula y se tira.** `fleet_respond_crusade` (:1176-1214) monta `enemu` con la guarnicion de Tyranids, Tau y las flotas xenos presentes, y **nunca lo usa** para decidir nada. El objetivo se elige solo porximity y por `p_owner`.
21. **La busqueda del objetivo usa desplazamiento de coordenadas, no filtros.** Las estrellas fuera del circulo se empujan `y -= 20000` (:1173-1174) y luego se restauran con `y += 20000` (:1263-1272, :1287-1296). Los marcadores de otros owners tambien se desplazan (`:1163-1167`). Es un truco fragile: cualquier `exit` entre el desplazamiento y la restauracion deja estrellas o marcadores **fuera del mapa**, y hay bloques `exit` intermedios. La rama de la Tau en `objects/obj_en_fleet/Alarm_1.gml:53-104` usa el mismo truco con `x -= 40000`. La reescritura de la Fase 2 debe reemplazar esto por un filtro real, no arrastrarlo.

## 7. Preguntas abiertas

### 7.1 Diseno pendiente

| # | Pregunta | Opciones |
|---|---|---|
| P1 | Que pasa si el jugador coloca el marcador en espacio vacio, sin estrella debajo | a) bulanear: buscar la estrella enemiga mas cercana (como hoy, con el desplazamiento `y -= 20000`). b) No hacer nada y avisar. c) Colocar el objetivo en la estrella mas cercana de cualquier tipo |
| P2 | Como se dimensiona la flota de cruzada | a) 10% de `sector_imperial_fleet_strength` con suelo 1 capital + 1 escolta y techo 2 capital + 6 fragatas + 10 escoltas. b) Escala fija (2 capital + 4 fragatas + 8 escoltas). c) Proporcional al valor de la licencia y al numero de planets enemigos del objetivo |
| P3 | Que paga el diezmo y cuanto | a) 500 de requisition + 25 por guarnicion xenos destruida, tope 2000. b) Un porcentaje del valor de la licencia. c) Requisition + geneseed. d) Un artefacto menor si el objetivo era un sistema con artefacto |
| P4 | Que da la doctrina de defensa | a) `+20 p_defenses`, `+5 p_silo` y `p_pdf += 500` (lo que propone C11). b) Solo la presencia de la flota y la cobertura de `p_halp`. c) Que la flota sea transitable para el jugador (guarnicion compartida) |
| P5 | Se puede cancelar una carta en curso | a) No. b) Si, desde la diplomacia, cobrando parte del precio |
| P6 | Se pueden comprar varias licencias a la vez | a) No, una carta activa por faccion. b) Si, con varias flotas y varios marcadores |
| P7 | Que hace la IA de Tau con el marcador nuevo | a) Se mantiene la regla de no expandirse cerca. b) La regla se elimina, porque un marcador ya no significa "habra guerra aqui" |
| P8 | Con el efecto nuevo, 1500 es todavia barato para el Imperio | Decision del autor: se deja en 1500 (C5). Conviene revisar en partida si la licencia se compra sola o en combo con otras compras |
| P9 | Que papel juega la ruta del "Demand" si se reconecta | Bloqueante B2. Ver apartado 7.3 |
| P10 | Los bonos defensivos, permanentes o temporales | a) Permanentes y de una sola vez (C11, recomendado). b) Temporales mientras la flota este ahi, con registro de lo aplicado para revertirlo |
| P11 | El marcador del Excommunicatus, se conserva al cargar | a) Si, se reconstruye tambien. b) No, se pierde y se vuelve a pedir en el siguiente Excommunicatus |
| P12 | Sinergia con la Auxilia: la cruzada aporta contingentes de Guardia Imperial al sector | a) La flota de cruzada lleva un contingente de Guardia que se queda en el sistema conquistado (`p_guardsmen`). b) La cruzada autoriza reclutar Guard en los sistemas donde pasa. c) No hacer nada; la licencia se queda sin efecto sobre las tropas del jugador |
| P13 | Se permite pagar la licencia con otros medios | a) Solo con requisition, como hoy. b) Permitir tambien info chips o IOU. Nota: hoy el IOU ya se puede ofrecer (`scripts/scr_trade/scr_trade.gml:521-523`) pero **no cuenta** en `my_worth` (`calculate_player_trade_value`, `:657-713`), asi que no sirve ni como pago ni como palanca de probabilidad. Con V1 a V4 (apartado 3.10) las tres opciones pasan a funcionar de verdad |

### 7.2 Bloqueante B1: override de las escuadras

Mientras no se cierre, el precio real de la licencia es 0 en cuanto el trueque incluye una escuadra. La mecanica exacta esta en `scripts/scr_trade/scr_trade.gml:759-777` y la trampa 5.

Opciones, de menos a mas invasivas:

- (a) **Restaurar los guardas de HEAD.** El override solo se aplica si el trueque es **solo** requisition contra escuadras, sin ninguna otra demanda ni otra oferta que no sea requisition. Es lo que hacia HEAD, y es lo que mantiene el valor de 1500 intacto. Lo que se pierde es la posibilidad de mezclar escuadras con otras compras.
- (b) **Acotar el override a la parte de la pantalla que corresponde.** El override decide la probabilidad solo de las escuadras y el resto se calcula por la formula general, combinando ambos resultados.
- (c) **Aplicar el override solo cuando no hay licencias en el trueque.** Es un caso particular de (a) que deja pasar las licencias pero bloquea otras mezclas.

Es una decision del plan de escuadras (`docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md`), pero condiciona el valor de C5. Recomendacion: (a), porque es el estado conocido y separa las dos mecanicas.

### 7.3 Bloqueante B2: la ruta del "Demand"

Si se reconecta `scr_demand()`, el jugador puede exigir la cruzada gratis (coste: disposicion -8/-10/-15 y 3/6/9 turnos ignorados, segun relacion). Opciones: (a) el "Demand" da la cruzada gratis y la licencia se queda como la version de pago con el diezmo y el objetivo elegido; (b) el "Demand" da otra cosa (por ejemplo, requisicion) y la licencia es la unica via a la cruzada; (c) no se reconecta el "Demand" y la licencia es la unica via. Decision del autor (P9).

## 8. Criterios de aceptacion

El sistema esta terminado cuando:

1. Comprar la licencia y colocar el marcador levanta una flota imperial **sin** depender de que hubiera flotas ociosas previas.
2. La estrella bajo el marcador es el objetivo, y la doctrina se clasifica automaticamente y se muestra antes de confirmar.
3. En asalto, un planeta enemigo del objetivo pasa a control imperial y el jugador recibe el diezmo.
4. En defensa, el sistema objetivo recibe el bono defensivo y la flota cubre el sistema durante la duracion de la carta.
5. La carta sobrevive a un guardado y una carga con estado coherente: objetivo resuelto por nombre, flota enlazada por uid, marcador reconstruido, turnos restantes iguales.
6. El marcador de la carta y el del Excommunicatus pueden coexistir y ninguno se destruye.
7. La probabilidad del trueque de la licencia no depende de que se compre otra cosa a la vez (B1 cerrado).
8. La licencia no se puede comprar dos veces para la misma faccion mientras hay una carta activa.
9. Los ficheros tocados pasan la validacion estatica (ASCII, sin simbolos prohibidos, `git diff --check` limpio) y los flujos completos se han leido de arriba abajo.
10. Comprar la licencia de reparacion y la de cruzada en la misma sesion no hace perder ninguna de las dos (A1).
11. Ninguna flotaestimperial movida por una cruzada ataca un sistema del jugador (A3 y C15).
12. El geneseed, los info chips y el IOU que ofrece el jugador cuentan para la probabilidad del trueque (V1 a V4).
13. La tabla de coste de la licencia del apartado 1.3 esta rehecha con los valores de `my_worth` ya corregidos.

## 9. Escenarios de prueba

No hay GameMaker ni Igor en este entorno, asi que la validacion es estatica y manual. Estos escenarios estan pensados para reproducirlos dentro del juego cuando se implemente.

| # | Escenario | Preparacion | Resultado esperado | Que comprobar |
|---|---|---|---|---|
| T1 | Flota destruida antes de llegar | Licencia, marcador sobre sistema enemigo, se destruye la flota de cruzada en ruta | La carta se cierra, sin diezmo, aviso al jugador | `crusade_charter_active == 0`; `crusade_charter_fleet_uid` vacio; no se genera flota de comercio |
| T2 | El planeta lo conquista otra faccion | Marcador sobre un sistema con dos planetas enemigos; otra faccion toma el planeta objetivo antes de que llegue la flota | La cruzada no paga diezmo; la flota reobjetiva al siguiente planeta enemigo de la misma estrella; si no hay, vuelve a casa | `p_owner[planeta]` no es IMPERIUM y no hay entrega de diezmo |
| T3 | Sin Guard en la forja | El objetivo no tiene forja cercana, o la forja no tiene Guard | La flota se levanta con el minimo de P2 o se avisa de que no hay fuerzas y la carta no se emite | Aviso al jugador y estado coherente de la carta |
| T4 | Guardar y cargar con carta activa | Carta emitida, flota en ruta, guardar, cargar | La carta sigue activa, la flota conserva `crusade_turns_left` y `crusade_doctrine`, el objetivo se resuelve por nombre de estrella y el marcador se reconstruye | Rehidratacion en `scripts/scr_load/scr_load.gml`; la flota de cruzada no vuelve a la IA normal sin rumbo |
| T5 | Carta y Excommunicatus a la vez | Carta del Imperium activa y se dispara el Excommunicatus Traitorus | Ambos coexisten; ninguno se destruye; el Excommunicatus conserva su duracion de 9999 | `Alarm_1` reescrito; los dos marcadores existen |
| T6 | Carta del Imperium y marker de la Tau | Marker de la Tau (ruta Demand) mas carta del Imperium | Ambos conviven; la IA de la Tau sigue usando su marker | `marker_kind` distingue los dos; la rama de la Tau de `obj_en_fleet/Alarm_1.gml` sigue activa |
| T7 | Trueque con escuadra y licencia | Compra 1 escuadra y la licencia en el mismo trueque | Con B1 cerrado, la probabilidad se calcula sobre el conjunto y la licencia no sale gratis | `deal_chance` correcto en pantalla |
| T8 | Licencia comprada dos veces | Carta activa y el jugador vuelve a la diplomacia a comprar otra | La segunda compra se rechaza o se encola, segun P6 | `crusade_charter_active` y aviso al jugador |
| T9 | Objetivo invalido | Marcador en espacio vacio o sobre un sistema sin enemigos | La colocacion se rechaza con aviso y no se emite carta | Estado de la carta intacto |
| T10 | Reparacion y cruzada en la misma sesion | En un trueque con el Imperio se piden "License: Repair" y "License: Crusade" a la vez | Se aplican las dos: la flota se repara y la cruzada se emite con su marcador | `repair_ships == true` y `liscensing == 0` tras reiniciar; el marcador existe |
| T11 | La cruzada no ataca al jugador | Marca un sistema enemigo junto a un sistema del jugador y deja que la flota responda | La flota va al sistema enemigo, nunca al del jugador | El objetivo elegido no tiene `p_owner` con `eFACTION.PLAYER` |
| T12 | Aviso de inicio | Coloca el marcador | Sale el aviso de inicio de cruzada y, al terminar, el de fin | Los dos `scr_alert` con la imagen "crusade" |
| T13 | El geneseed sube la probabilidad | Trueque con el Imperio: ofrece 10 geneseed y compara el `deal_chance` antes y despues | El `deal_chance` sube 200 (10 x 20 para el Imperium) | `calculate_player_trade_value` con la etiqueta unificada (V1) |
| T14 | El info chip no se cuenta dos veces | Trueque con el Imperio: ofrece 1 info chip | El `deal_chance` sube 80, no 160 ni 180 | `calculate_player_trade_value` (V2) |
| T15 | El IOU tiene maximo correcto | Trueque con el Imperium: el jugador tiene 1 favor y 5 info chips | La opcion IOU permite 1, no 5 | `get_faction_favour(diplomacy_faction)` como maximo (V3) |
| T16 | El IOU sube la probabilidad | Trueque con el Imperio: ofrece 1 IOU | El `deal_chance` sube 1 | `calculate_player_trade_value` contempla "IOU" (V4) |

## 10. Riesgos

| Riesgo | Impacto | Mitigacion |
|---|---|---|
| La flota de cruzada se queda sin orden y se pierde en la IA normal | La licencia vuelve a no hacer nada | La doctrina se comprueba al principio del turno de la flota y sale de la IA normal mientras dure |
| La IA de planeta no confirma la conquista | El diezmo nunca se paga | El estado de conquista se comprueba contra `p_owner` y contra la ausencia de enemigos en el planeta, no contra la llegada de la flota |
| La carta se rompe al guardar o cargar | El jugador pierde 4.000 requisition | Estado en vars simples de `obj_controller`, referencias estables por nombre y uid, rehidratacion explicita y escenario T4 |
| La flota de crusade choca con el Excommunicatus u otra carta | Se cancela una carta por error | Identidades separadas por `marker_kind` y unicidad gestionada en `obj_controller` (Fase 1) |
| La licencia compra una conquista facil | Se rompe el equilibrio de la guerra en el sector | Dimensionar la flota con el suelo y techo de P2, y dejar el tope de 24 turnos |
| El override de las escuadras hace la licencia gratis | El comercio con el Imperium pierde todo sentido | Bloqueante B1 |
| El cambio toca el camino compartido de flotas de IA | Regresion en la Marina Imperial | La rama de cruzada solo afecta a flotas con `crusade_turns_left > 0`; el resto de la Marina no cambia de camino |
| El bono defensivo permanente acumula con el crecimiento natural del monasterio | La defensa del jugador se dispara | Los valores de P4 se eligen contra el techo de `p_defenses` (225) y el crecimiento natural (+1 por turno) |
| Arreglar V1 a V4 baja el coste real de la licencia | El precio de 1500 queda por debajo de lo que se calculo | Rehacer la tabla del apartado 1.3 antes de confirmar C5, y revisar C5 con la tabla buena delante |
| El desplazamiento `y -= 20000` deja estrellas fuera del mapa | El mapa se queda sin estrellas visibles | La reescritura de la Fase 2 sustituye el truco por un filtro real (trampa 21) |
| Un `exit` intermedio en la reescritura deja el estado a medias | La carta se pierde o la flota queda huerfana | La rehidratacion (C9) comprueba la coherencia al cargar y cierra la carta si falta la estrella o la flota |

## 11. Fuera de alcance

- La ruta del "Demand" y el `scr_demand()` muerto. Se documenta, no se arregla aqui.
- El override de probabilidad de las escuadras (B1). Va en `docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md`. Aqui solo se documenta su efecto sobre la licencia.
- Las correcciones V1 a V4 del calculo de valor. Se documentan porque condicionan el precio de la licencia, pero son un arreglo general del comercio y no de la cruzada. Van en el mismo fichero y serian un cambio aparte.
- La cruzada del jugador por evento aleatorio (`SystemProblem.__great_crusade_*` y `PlayerFleetProblem.__great_crusade_*`). Es otro sistema y no se conecta a esta licencia.
- La conquista de planetas por flotas del Imperium como regla general. Solo se toca el caso de la flota de cruzada.
- La IA de la Tau mas alla de la regla de expansion que usa el radio del marcador.
- La localization. Los textos nuevos habran que anadirlos a `datafiles/lang/en.json` y `datafiles/lang/zh.json` cuando la mecanica este cerrada.

## 12. Registro

Todo cambio de este plan se anota en `AQUI VAN LOS CAMBIOS.txt` con el formato del proyecto: modelo de IA, ficheros modificados, por que, para que, fecha y hora local.

## 13. Estado posterior a la implementacion

Pendiente. El documento esta en fase de discusion: no hay cambios en el codigo. La validacion cuando se implemente sera estatica (no hay GameMaker ni Igor en este entorno), con las mismas comprobaciones que usa `docs/PLAN_IMPLEMENTACION_ESCUADRAS_AUXILIA.md`: JSON valido, ASCII, sin simbolos prohibidos, lectura completa de los flujos tocados y `git diff --check` limpio.
