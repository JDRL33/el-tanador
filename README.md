# El Tañador

**Modo historia en tercera persona sobre David**, contado por un narrador y ambientado en las Escrituras. Un solo relato lineal, sin selector de capítulos: empieza con David frente a Goliat en el valle de Ela, retrocede a su juventud como pastor en Belén y crecerá después hasta el trono y el ocaso del rey.

Hecho con **Godot 4.8** y **GDScript**, para **Android** y con **vista previa web** en GitHub Pages. La dirección visual es un **estilizado pictórico propio** con modelos 3D esculpidos por código: volúmenes continuos con loft, tubos y esferas deformadas, shaders *toon* con contorno de tinta, telas a doble cara, agua animada, viñeta cinematográfica y mapas con vegetación instanciada, nubes y campamentos. No usa modelos, texturas ni animaciones de terceros.

![Menú principal de El Tañador](docs/screenshots/menu.png)

## Estado actual: Hito 3 — pase visual, animaciones y duelo de un solo tiro

**Web (sin instalar nada):** <https://jdrl33.github.io/el-tanador/>
**APK de depuración:** artifact `el-tanador-debug-apk` en [Actions](https://github.com/JDRL33/el-tanador/actions).

| Prólogo · cinemática narrada | Prólogo · Goliat descubre su frente |
|---|---|
| ![](docs/screenshots/prologo-cinematica.png) | ![](docs/screenshots/prologo-combate.png) |

| Prólogo · controles táctiles | Acto I · el rebaño y el redil |
|---|---|
| ![](docs/screenshots/prologo-combate-movil.png) | ![](docs/screenshots/acto1-rebano.png) |

| Acto I · el sello de barro y el puente | Acto I · el lobo ronda el rebaño |
|---|---|
| ![](docs/screenshots/acto1-sello.png) | ![](docs/screenshots/acto1-lobo.png) |

| Acto I · la unción de Samuel | Fin de la demo |
|---|---|
| ![](docs/screenshots/acto1-uncion.png) | ![](docs/screenshots/fin-demo.png) |

### Qué incluye

- **Un solo modo historia**, sin selector de capítulos:
  - **Prólogo · El valle de Ela:** cinemática de apertura narrada y **duelo de un solo tiro** contra Goliat en tercera persona. Cinemática de victoria y rótulo *«Años antes»*.
  - **Acto I · La Pradera:** tutorial jugable en Belén. Llama a las tres ovejas y guíalas al redil, rompe el sello de barro con la honda para que emerjan las tablas del puente y liberar al corderito, espanta al lobo con dos hondazos esquivando su embestida, lleva al corderito al redil y recibe la unción de Samuel. Termina con el overlay **Fin de la demo**.
- **Duelo contra Goliat: un solo tiro, alta dificultad.**
  - Un único hondazo en la **frente descubierta** derriba a Goliat, por mucha vitalidad que le quede en la barra. La coraza, el escudo y su guardia desvían cualquier piedra sin hacer daño.
  - Goliat mantiene la guardia alta mientras persigue, prepara y ejecuta sus ataques; la **frente solo queda expuesta al recuperarse** de una cadena completa de ataques (con un breve margen de 0,15 s para piedras ya en vuelo). El brillo dorado de su frente, la pose (se tambalea con el pecho abierto), el texto de objetivo y un campanilleo avisan de la ventana.
  - **Tres fases por tiempo** (a los 15 s y a los 32 s): *Acecho*, *Furia* y *Desesperación*. Cada fase acelera su avance, acorta telégrafos y ventanas y aumenta la probabilidad de **combos encadenados** (hasta tres ataques seguidos; entre golpes de combo no hay ventana).
  - La honda exige **carga al máximo** (72 % o más) y un **cono de puntería reducido** (6° escritorio / 9° táctil) para fijar la frente; si la piedra sale floja o con la guardia alta, no se guía. 5 piedras por intento y recarga en el arroyo.
  - Si David cae, *Reintentar* recarga el último checkpoint.
- **Narrador en español** con voz pregrabada y subtítulos siempre visibles. Textos adaptados libremente de 1 Samuel 16–17; nunca se menciona «la Biblia» dentro del juego.
- **Personajes 3D esculpidos por código:**
  - **David:** cabeza modelada (mandíbula, pómulos, cuencas, nariz, labios, orejas, cejas, ojos con iris y brillo), melena de mechones moldeados, cinta de terracota con nudo y colas, túnica de lino con pliegues y pliegues de capa, manto oliva abierto con ribete dorado y broche, correajes, hebilla, bolsa y madeja de honda, brazales y sandalias-bota. Esqueleto procedural con **rodillas y codos articulados**.
  - **Goliat:** coraza muscular de bronce con placas pectorales y abdominales segmentadas, hombreras con pinchos, falda de tiras (pteruges), tabardo carmesí, capa con pliegues, **escudo solar** con relieve y remaches, lanza con hoja de hierro y borlas, yelmo con carrillera, guardia nasal, medallón en la frente y penacho de crin.
  - **Samuel:** rostro anciano con ojos y cejas pobladas, barba y cabellera largas en mechones, manto índigo con bordes dorados, estola sacerdotal, fajín con borlas, báculo con cayado y **cuerno de aceite** con abrazaderas de oro.
  - **Ovejas y corderito:** borregos de lana formados por nubes de mechones, patas con caña y pezuñas, rostros oscuros con ojos y orejas, colgantes y cencerro; el corderito lleva cinta roja y cascabel.
  - **Lobo:** cuerpo y hocico esculpidos, orejas articuladas, mandíbula que se abre al gruñir y embestir, ojos ámbar, cola con penacho y pelaje en capas.
- **Animaciones mejoradas:**
  - David: ciclo de carrera con flexión de rodillas y codos, inclinación y balanceo de torso, respiración en reposo, postura de carga con honda describiendo círculos, lanzamiento con seguimiento, esquiva agachada, llamada con mano al oído y **arrodillarse** con rodilla en tierra para la unción.
  - Goliat: andar pesado con balanceo, guardia alta, telegrafiado de pisotón/zarpazo/embestida, recuperación tambaleante, embestida y caída.
  - Samuel: balanceo al caminar, respiración, cabeceo y subida del cuerno en dos tiempos. Lobo: trote con orejas y mandíbula, gruñido tembloroso, salto y huida. Ovejas: trote alterno, pastoreo y saltito.
- **Mapas rediseñados:**
  - **La Pradera:** arroyo de verdad corriendo de norte a sur (no un estanque) con corriente animada, espuma en las orillas, piedras escalonadas, juncos y espadañas, orillas de barro y piedras; puente de tablas con barandillas de cuerda que emerge del cauce; redil de piedra seca con remates, portón de madera de listones, farolillo, refugio de paja, balas de heno y comedero; robles, álamos y olivos esculpidos; arbustos, rocas, nubes, hierba y flores instanciadas; polen flotante.
  - **El valle de Ela:** dunas y cordilleras encadenadas al atardecer, nubes, boulders tallados, hierba seca y arbustos; campamento con tiendas cónicas a rayas con faldones y vientos, estandartes con tela ondeante, picas y hogueras con luz cálida; arroyo con juncos, piedras y remanso.
- **Audio propio:** música, ambiente y 22 efectos generados por código (`tools/generate_audio.js`), y once líneas de narración sintetizadas con Piper (`tools/generate_narration.js`).
- **Guardado automático y Continuar:** checkpoints por etapa en `user://story_save.cfg`; *Nueva historia* pide confirmación; *Continuar* restaura el último checkpoint. Pausa y derrota con *Reintentar*.
- **Interfaz táctil y de escritorio:** joystick virtual, botones HONDA, ESQUIVA y LLAMAR, arrastre para mirar; WASD + ratón en escritorio. Retícula con anillo de carga que se vuelve dorada al fijar la frente expuesta.

### Cómo se juega

**En Android / pantalla táctil**

| Acción | Control |
|---|---|
| Moverse | Joystick de la izquierda |
| Mirar | Arrastra el dedo por la mitad derecha de la pantalla |
| Cargar y lanzar la honda | Mantén pulsado **HONDA**, apunta y suelta |
| Esquivar | **ESQUIVA** |
| Llamar al rebaño / interactuar | Botón contextual **LLAMAR** |
| Saltar cinemática | Mantén pulsado **Mantén para saltar** |
| Pausa / volver | **MENÚ** o botón Atrás de Android |

**En escritorio / navegador de escritorio**

| Acción | Control |
|---|---|
| Moverse | `WASD` o flechas |
| Mirar | Ratón (haz clic en la escena para capturarlo) |
| Cargar y lanzar la honda | Mantén el clic izquierdo o `Espacio` y suelta |
| Esquivar | `Shift` o clic derecho |
| Llamar al rebaño / interactuar | `E` |
| Saltar cinemática | Mantén `Espacio` o pulsa el botón en pantalla |
| Pausa | `Esc` o botón **MENÚ** |

**Reglas rápidas**

- **Prólogo:** Goliat protege su frente. Esquiva sus ataques (círculos y carriles naranjas en el suelo) y, cuando se tambalee con la frente brillando, mantén la honda hasta que la mira se vuelva dorada, apunta a la frente y suelta. **Un solo impacto certero lo derriba.** Si se te va el tiro o la guardia se cierra, la piedra se pierde; con 0 piedras vuelve al **Arroyo** (aro celeste) para recargar. A partir de los 15 s y los 32 s Goliat entra en fase 2 y 3: más rápido y con combos.
- **Acto I:** acércate a las ovejas y pulsa **LLAMAR**; te seguirán hasta el redil. Desde la orilla oeste, apunta al sello de barro del poste y lanza para liberar el puente. Cuando aparezca el lobo, esquiva su embestida (el círculo naranja marca dónde caerá) y aciértale dos veces. Luego llama al corderito y llévalo al redil.

## Probar sin instalar nada (web)

La web se publica automáticamente en **GitHub Pages** en cada push a `main`:

**https://jdrl33.github.io/el-tanador/**

- En el móvil se activan solos los controles táctiles; en escritorio se usan teclado y ratón.
- La exportación web va **sin soporte de hilos** (single-threaded) para funcionar en GitHub Pages sin cabeceras COOP/COEP.
- La primera carga descarga el motor WebAssembly (~32 MB sin comprimir) y los recursos; después queda en caché. El rendimiento en navegador es orientativo: la referencia real es el APK.
- Repositorio público → GitHub Pages gratuito. Si el repositorio pasara a privado, habría que publicar la build web en otro hosting (Cloudflare Pages, itch.io…).

## Probar en Android (APK de depuración)

1. Entra en **Actions → CI → última ejecución correcta**.
2. Descarga el artifact **`el-tanador-debug-apk`** (es un `.zip`; dentro está `el-tanador-debug.apk`).
3. Pásalo al móvil o instálalo con `adb install -r el-tanador-debug.apk`.
4. Si lo instalas desde el móvil, permite instalar apps desde esa fuente.

El APK de depuración se firma con `ci/debug.keystore`, una clave **solo para depuración** que se guarda en el repo a propósito: todas las builds de depuración comparten firma, así que puedes actualizar sobre la anterior sin desinstalar ni perder el progreso. No es una clave secreta ni sirve para publicar.

> El APK de release se firma con otra clave. Si pasas de depuración a release (o al contrario), desinstala primero la versión anterior.

## Ejecutar en local

Requisitos: [Godot 4.8 estable](https://godotengine.org/download/archive/) (el proyecto no usa C#/.NET).

```bash
# 1. Importar recursos (la primera vez; también importa los WAV de audio/)
godot --headless --path . --import

# 2. Abrir el editor y pulsar F5, o ejecutar directamente:
godot --path .

# 3. Tests unitarios headless (balística, guardado, escenas, duelo de Goliat, narración)
godot --headless --path . res://tests/run_tests.tscn

# 4. Test de navegación de extremo a extremo
#    Menú → Prólogo → Acto I → unción → Fin de demo → Menú → Continuar → Menú
godot --headless --path . res://tests/flow_test.tscn
```

En Windows, usa `Godot_v4.8-stable_win64_console.exe` si quieres ver la salida de los tests en la terminal.

**Trucos de desarrollo:**

```bash
# Forzar la interfaz táctil en escritorio (escritorio → móvil)
godot --path . res://scenes/story/act1_pasture.tscn -- --touch-ui

# Arrancar sin capturar el ratón (útil para capturas o pruebas)
godot --path . res://scenes/story/prologue.tscn -- --no-pointer-capture

# Regenerar música, ambiente y efectos (Node.js 18+; sin dependencias)
node tools/generate_audio.js

# Regenerar la narración (requiere Piper y el modelo es_MX-claude-high, no incluidos en el repo)
node tools/generate_narration.js /ruta/a/piper.exe /ruta/a/es_MX-claude-high.onnx audio/narration
```

Si cambias los textos narrados, actualiza también las duraciones de `OPENING_LINES`, `VICTORY_LINES` y `ANOINTING_LINES`: el test `test_narrator_lines_have_voice_audio` comprueba que cada línea tenga su WAV y que dure al menos lo que la voz.

## GitHub Actions

El workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) se ejecuta en `push` a `main`, tags `v*`, pull requests y manualmente.

| Job | Cuándo | Qué hace |
|---|---|---|
| `tests` | Siempre | Instala Godot 4.8, importa el proyecto, ejecuta los tests unitarios y el test de flujo. |
| `web-build` | Ramas y PR (no tags) | Exporta la build web sin threads y la sube como artifact (o como artifact de Pages en `main`). |
| `web-deploy` | Push/manual en `main` | Publica la build web en GitHub Pages. Requiere Pages con origen **GitHub Actions**. |
| `android-debug` | Ramas y PR (no tags) | Exporta `el-tanador-debug.apk` firmado con `ci/debug.keystore` y lo publica como artifact. |
| `android-release` | Tags `v*` | Exporta un APK de release firmado, lo verifica con `apksigner` y lo adjunta a un GitHub Release junto a su SHA-256. |

`web-build` y `android-debug` se ejecutan después de `tests`. La caché de GitHub guarda el editor de Godot y solo las plantillas de exportación necesarias (`web` o `android`). `web-deploy` usa el entorno `github-pages`.

### Crear un release firmado

El APK de release necesita cuatro secretos en **Settings → Secrets and variables → Actions → New repository secret**:

| Secreto | Contenido |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | Keystore de release codificado en base64. |
| `ANDROID_KEYSTORE_PASSWORD` | Contraseña del keystore. |
| `ANDROID_KEY_ALIAS` | Alias de la clave dentro del keystore. |
| `ANDROID_KEY_PASSWORD` | Contraseña de la clave (debe coincidir con la del keystore: Godot firma con una sola contraseña). |

Genera el keystore una sola vez y guárdalo fuera del repositorio:

```bash
keytool -genkeypair -v -keystore el-tanador-release.keystore \
  -alias eltanador -keyalg RSA -keysize 2048 -validity 10000
```

Codifícalo:

```bash
# Git Bash / Linux / macOS
base64 -w 0 el-tanador-release.keystore > el-tanador-release.keystore.b64
```

```powershell
# PowerShell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("el-tanador-release.keystore")) |
  Set-Content el-tanador-release.keystore.b64
```

Copia el contenido de `.b64` en el secreto `ANDROID_KEYSTORE_BASE64`. **Nunca** subas el keystore ni el `.b64` al repositorio (están en `.gitignore`).

Después publica un tag:

```bash
git tag v0.1.0
git push origin v0.1.0
```

El job `android-release` fija `versionName` y `versionCode` a partir del tag y del número de ejecución, y publica `el-tanador-v0.1.0.apk` y su `.sha256` en **Releases**. El tag debe tener el formato `vMAYOR.MENOR.PARCHE` (por ejemplo `v0.1.0`).

## Estructura del proyecto

```text
project.godot                Configuración de Godot (GL Compatibility, escena principal, autoloads)
export_presets.cfg           Presets Web y Android (APK, arm64-v8a)
icon.svg / assets/           Icono y fuentes OFL (Cinzel e Inter)
audio/
  music/ ambient/ sfx/       Audio generado por tools/generate_audio.js
  narration/                 Once líneas de narración (Piper es_MX-claude-high)
autoload/
  story_state.gd             Estado de la historia, checkpoints y guardado en user://story_save.cfg
  scene_router.gd            Menú ↔ Prólogo ↔ Acto I con fundidos y reinicio de escena
  audio_manager.gd           Música, ambiente, SFX y narración
scenes/
  ui/main_menu.tscn          Menú principal (Continuar / Nueva historia / Créditos)
  story/prologue.tscn        Prólogo jugable en tercera persona
  story/act1_pasture.tscn    Acto I · La Pradera
scripts/
  core/ballistics.gd         Balística, conos de puntería y carriles (testeable)
  core/cinematic_director.gd Cámara de cinemáticas, subtítulos, voz y salto
  game/sculpt_kit.gd         Kit de escultura procedural: loft, arcos, tubos, esferas deformadas
  game/world_props.gd        Árboles, arbustos, rocas, juncos, hierba/flores instanciadas, nubes y polen
  game/third_person_player.gd Controlador en tercera persona, cámara, honda y esquiva
  game/david_model.gd        David esculpido con esqueleto procedural (rodillas, codos, cabeza)
  game/goliath.gd            Goliat esculpido + duelo de un solo tiro (fases, guardia, combos)
  game/battle_arena.gd       Valle de Ela: dunas, rocas, campamento, estandartes y arroyo
  game/samuel_model.gd       Samuel esculpido con manto, barba y cuerno de aceite
  game/sheep.gd / wolf.gd    Rebaño, corderito y lobo esculpidos y animados
  game/blockout_kit.gd       Mallas y materiales procedurales (toon, tela, contorno, agua, unshaded)
  story/prologue.gd          Prólogo: cinemáticas, duelo, victoria y transición
  story/pasture_act.gd       Acto I: etapas 0–4, arroyo, puente, lobo y unción
  ui/                        Tema, HUD de historia, joystick, mira, barras e ilustración del menú
shaders/
  stylized.gdshader          Shader toon/pictórico (bandas, rim cálido/frío, patrones, brillo)
  stylized_cloth.gdshader    Variante a doble cara para capas y mantos
  outline.gdshader           Contorno de tinta (casco invertido) como next_pass
  water.gdshader             Arroyo animado con corriente, espuma y destellos
  vignette.gdshader          Viñeta cinematográfica bajo el HUD
  menu_backdrop.gdshader     Atardecer procedural del menú
tools/
  generate_audio.js          Sintetizador de música, ambiente y SFX (Node.js)
  generate_narration.js      Genera la narración con Piper (requiere binario y modelo externos)
tests/                       Runner headless, 3 suites unitarias (23 pruebas) y test de flujo
ci/debug.keystore            Clave de depuración estable para los APK debug
.github/                     Workflow de CI y acción compuesta que instala Godot
docs/screenshots/            Capturas reales del juego
```

## Hoja de ruta

| Hito | Contenido | Estado |
|---|---|---|
| **0. Base y CI** | Menú, navegación, guardado, previews 3D, Pages, APK de depuración y release firmado | Completado |
| **1. Batalla jugable** | FPS con honda y carga, 5 piedras + arroyo, Goliat con 3 fases, ataques telegrafiados, HUD táctil/escritorio, pausa, derrota y victoria | Completado |
| **2. Modo historia (vertical slice)** | Prólogo en tercera persona, Acto I jugable con rebaño, sello/puente, lobo, unción de Samuel, narrador, guardado/Continuar y Fin de demo | Completado |
| **3. Pase visual, animaciones y duelo** | Modelos esculpidos de David, Goliat, Samuel, ovejas y lobo; mapas rediseñados con arroyo real, campamento y vegetación; shaders de contorno/tela/agua/viñeta; animaciones articuladas; Goliat de un solo tiro con 3 fases, guardia y combos | Completado |
| **4. Actos II–III** | El Músico (Saúl y la corte) y El Campeón (David y Goliat como campeón de Israel), con nuevos puzles y cinemáticas | Siguiente |
| **5. Actos IV–VI** | El Fugitivo, El Rey, El Ocaso; mecánicas de lira/música, sigilo, pesos, cerraduras y exploración | Planificado |
| **6. Pase visual y sonoro final** | Más variedad de personajes y ropajes, animaciones faciales, VFX, texturas pintadas y rendimiento en gama media | Planificado |
| **7. Release Android** | Versión `v0.1.0` firmada, QA en dispositivo y checklist de instalación | Planificado |

**Fuera de alcance por ahora:** iOS, AAB/Play Store, multijugador, mundo abierto y compilación de plantillas propias de Godot.

## Limitaciones conocidas del Hito 3

- **Vertical slice:** solo están jugables el Prólogo y el Acto I. El Acto II se anuncia en el overlay final.
- **Arte procedural estilizado:** los modelos se generan y esculpen por código (loft, tubos, esferas deformadas) con shaders *toon*, contorno de tinta y tela a doble cara. El resultado es un estilizado pictórico con personalidad, **no** fotorrealismo con modelos esculpidos a mano, texturas PBR pintadas ni animación por esqueleto importado. Las animaciones son procedurales (articulaciones de rodilla, codo, cabeza, torso y accesorios).
- **Legibilidad del arroyo:** el agua y la espuma usan un shader procedural sin reflejos reales ni interacción física con el personaje; el puente es visual (el movimiento no tiene colisión física).
- **Narración solo en español (México):** voz sintética de Piper; las líneas se generaron sin ajuste de pronunciación bíblica.
- **Web en un solo hilo:** puede ir más lento que el APK nativo; sirve para iterar jugabilidad y UI, no para medir rendimiento final.
- **Primera carga web pesada:** ~32 MB de WebAssembly sin comprimir más los recursos de audio; en redes lentas puede tardar unos segundos.
- **APK de release:** el workflow está listo, pero los secretos de firma aún no están configurados; hasta entonces solo se genera el APK de depuración.
- **WAV sin comprimir:** el audio incluido pesa ~10 MB (6 MB de música/ambiente/SFX y 4 MB de narración); se puede convertir a Ogg/MP3 en un pase posterior.

## Créditos y licencias

Ver [CREDITS.md](CREDITS.md). Las fuentes incluidas (Cinzel e Inter) se distribuyen bajo SIL Open Font License 1.1; sus textos de licencia están en `assets/fonts/`. Los textos narrativos están adaptados de 1 Samuel (Reina-Valera 1909, dominio público).
