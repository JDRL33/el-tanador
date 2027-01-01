# El Tañador

**Modo historia en tercera persona sobre David**, contado por un narrador y ambientado en las Escrituras. Un solo relato lineal, sin selector de capítulos: empieza con David frente a Goliat en el valle de Ela, retrocede a su juventud como pastor en Belén y crecerá después hasta el trono y el ocaso del rey.

Hecho con **Godot 4.8** y **GDScript**, para **Android** y con **vista previa web** en GitHub Pages. La dirección visual es un **estilizado pictórico propio** (shaders *toon*/pintados, modelos procedurales detallados, iluminación cálida y encuadres de cine), no fotorrealismo: los recursos siguen siendo generados por código.

![Menú principal de El Tañador](docs/screenshots/menu.png)

## Estado actual: Hito 2 — vertical slice jugable

**Web (sin instalar nada):** <https://jdrl33.github.io/el-tanador/>
**APK de depuración:** artifact `el-tanador-debug-apk` en [Actions](https://github.com/JDRL33/el-tanador/actions).

| Prólogo · cinemática narrada | Prólogo · combate en tercera persona |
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

### Qué incluye el slice

- **Un solo modo historia**, sin selector de capítulos:
  - **Prólogo · El valle de Ela:** David llega al frente, cinemática de apertura narrada, combate en tercera persona contra Goliat y cinemática de victoria. Un rótulo *«Años antes»* rebobina la historia.
  - **Acto I · La Pradera:** tutorial jugable en Belén. Llama a las tres ovejas y guíalas al redil, apunta con la honda al sello de barro para que emerjan las tablas del puente y liberar al corderito, espanta al lobo con dos hondazos esquivando su embestida, lleva al corderito al redil y recibe la unción de Samuel. Termina con el overlay **Fin de la demo**.
- **Narrador en español** con voz pregrabada y subtítulos siempre visibles. Los textos están adaptados libremente de 1 Samuel 16–17 y nunca se menciona «la Biblia» dentro del juego; la fuente se cita solo en los créditos.
- **Tercera persona estilo acción-aventura:** cámara orbital, movimiento relativo a la cámara, esquiva con invulnerabilidad, honda con carga y ayuda de puntería, interacción contextual.
- **Combate contra Goliat reutilizado del Hito 1:** 3 fases (*Acecho*, *Furia*, *Desesperación*), ataques telegrafiados en el suelo (pisotón/onda expansiva, barrido de escudo y embestida), punto débil en la frente (40 de daño y aturde), cuerpo (15, nunca remata) y escudo (desvía). 5 piedras lisas y recarga en el arroyo.
- **Puzles que alargan sin relleno:** rebaño que sigue a David y entra solo al redil; sello de barro que libera el puente de tablas; lobo que orbita, telegrafía su embestida y huye tras dos impactos.
- **Cinemáticas dentro del motor** con barras de cine, subtítulos, rótulos de título y botón *Mantén para saltar* (o `Espacio`/mantener pulsado).
- **Guardado automático y Continuar:** checkpoints por etapa en `user://story_save.cfg`. El menú muestra *Continuar* si hay partida y *Nueva historia* con confirmación antes de borrarla. Al continuar en la etapa final se vuelve a mostrar el overlay de fin de demo.
- **Pausa, derrota y reintento:** overlay de pausa con *Continuar* / *Volver al menú*; si David cae, *Reintentar* recarga el último checkpoint.
- **Interfaz táctil y de escritorio:** joystick virtual, botones HONDA, ESQUIVA y LLAMAR, y arrastre para mirar en móvil; WASD + ratón en escritorio. La interfaz se adapta y respeta zonas seguras.
- **Audio propio:** música, ambiente y efectos generados por código (`tools/generate_audio.js`), y once líneas de narración sintetizadas con Piper (`tools/generate_narration.js`).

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

- **Prólogo:** apunta a la frente de Goliat, mantén cargada la honda y suelta. Si el punto débil brilla dentro del cono de ayuda, la piedra corrige su trayectoria. Los círculos y carriles naranjas indican dónde va a golpear: sal de ellos o usa la esquiva justo antes del impacto. Si te quedas sin piedras, vuelve al **Arroyo** para recargar las cinco.
- **Acto I:** acércate a las ovejas y pulsa **LLAMAR**; te seguirán hasta el redil. Desde la orilla, apunta al sello de barro y lanza para liberar el puente. Cuando aparezca el lobo, esquiva su embestida (el círculo naranja marca dónde caerá) y aciértale dos veces. Luego llama al corderito y llévalo al redil.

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

# 3. Tests unitarios headless (balística, guardado, escenas, narración)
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
  game/third_person_player.gd Controlador en tercera persona, cámara, honda y esquiva
  game/david_model.gd        Modelo estilizado de David con poses (correr, cargar, arrodillarse)
  game/goliath.gd            Modelo estilizado + IA de 3 fases y ataques
  game/battle_arena.gd       Valle de Ela: entorno, rocas, campamento y arroyo
  game/samuel_model.gd       Modelo de Samuel con cuerno de aceite
  game/sheep.gd / wolf.gd    Rebaño, corderito y lobo
  game/blockout_kit.gd       Mallas y materiales procedurales (incluye toon, agua y unshaded)
  story/prologue.gd          Lógica del Prólogo: cinemáticas, combate, victoria y transición
  story/pasture_act.gd       Lógica del Acto I: etapas 0–4, puzles, lobo y unción
  ui/                        Tema, HUD de historia, joystick, mira, barras e ilustración del menú
shaders/
  stylized.gdshader          Shader toon/pictórico para personajes y entorno
  water.gdshader             Agua animada del arroyo
  menu_backdrop.gdshader     Atardecer procedural del menú
tools/
  generate_audio.js          Sintetizador de música, ambiente y SFX (Node.js)
  generate_narration.js      Genera la narración con Piper (requiere binario y modelo externos)
tests/                       Runner headless, 3 suites unitarias y test de flujo
ci/debug.keystore            Clave de depuración estable para los APK debug
.github/                     Workflow de CI y acción compuesta que instala Godot
docs/screenshots/            Capturas reales del juego
```

## Hoja de ruta

| Hito | Contenido | Estado |
|---|---|---|
| **0. Base y CI** | Menú, navegación, guardado, previews 3D, Pages, APK de depuración y release firmado | Completado |
| **1. Batalla jugable** | FPS con honda y carga, 5 piedras + arroyo, Goliat con 3 fases, ataques telegrafiados, HUD táctil/escritorio, pausa, derrota y victoria | Completado |
| **2. Modo historia (vertical slice)** | Prólogo en tercera persona vs Goliat, rebobinado a Belén, Acto I jugable con rebaño, sello/puente, lobo, unción de Samuel, narrador, guardado/Continuar y Fin de demo | Completado |
| **3. Actos II–III** | El Músico (Saúl y la corte) y El Campeón (David y Goliat como campeón de Israel), con nuevos puzles y cinemáticas | Siguiente |
| **4. Actos IV–VI** | El Fugitivo, El Rey, El Ocaso; mecánicas de lira/música, sigilo, pesos, cerraduras y exploración | Planificado |
| **5. Pase visual y sonoro final** | Más variedad de modelos, animaciones, VFX, texturas y música; rendimiento en gama media | Planificado |
| **6. Release Android** | Versión `v0.1.0` firmada, QA en dispositivo y checklist de instalación | Planificado |

**Fuera de alcance por ahora:** iOS, AAB/Play Store, multijugador, mundo abierto y compilación de plantillas propias de Godot.

## Limitaciones conocidas del Hito 2

- **Vertical slice:** solo están jugables el Prólogo y el Acto I. El Acto II se anuncia en el overlay final.
- **Arte procedural estilizado:** personajes y escenarios están hechos con primitivas y shaders propios; la lectura es *toon*/pintada, no fotorrealista. No hay todavía modelos esculpidos, animaciones por esqueleto ni texturas pintadas a mano.
- **Narración solo en español (México):** voz sintética de Piper; las líneas se generaron sin ajuste de pronunciación bíblica (algunos nombres pueden sonar castellanizados).
- **Web en un solo hilo:** puede ir más lento que el APK nativo; sirve para iterar jugabilidad y UI, no para medir rendimiento final.
- **Primera carga web pesada:** ~32 MB de WebAssembly sin comprimir más los recursos de audio; en redes lentas puede tardar unos segundos.
- **APK de release:** el workflow está listo, pero los secretos de firma aún no están configurados; hasta entonces solo se genera el APK de depuración.
- **WAV sin comprimir:** el audio incluido pesa ~10 MB (6 MB de música/ambiente/SFX y 4 MB de narración); se puede convertir a Ogg/MP3 en un pase posterior.

## Créditos y licencias

Ver [CREDITS.md](CREDITS.md). Las fuentes incluidas (Cinzel e Inter) se distribuyen bajo SIL Open Font License 1.1; sus textos de licencia están en `assets/fonts/`. Los textos narrativos están adaptados de 1 Samuel (Reina-Valera 1909, dominio público).
