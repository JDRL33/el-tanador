# El Tañador

FPS bíblico en primera persona sobre David: la batalla contra Goliat en el Valle de Ela y su regreso a la vida de pastor cuidando el rebaño.

Hecho con **Godot 4.8** y **GDScript**, para **Android** y con **vista previa web** en GitHub Pages. Estilo visual: cartoon semirrealista; por ahora los personajes y escenarios son blockout procedural y el pase de arte con assets CC0 llegará en el Hito 3.

![Menú principal de El Tañador](docs/screenshots/menu.png)

## Estado actual: Hito 1 completado — la batalla ya es jugable

**Web (sin instalar nada):** <https://jdrl33.github.io/el-tanador/>
**APK de depuración:** artifact `el-tanador-debug-apk` en [Actions](https://github.com/JDRL33/el-tanador/actions).

| Batalla en escritorio | Batalla con controles táctiles |
|---|---|
| ![](docs/screenshots/hito-1-batalla.png) | ![](docs/screenshots/hito-1-batalla-movil.png) |

| Ataque telegrafiado (embestida) | Victoria y desbloqueo de La Pradera |
|---|---|
| ![](docs/screenshots/hito-1-ataque.png) | ![](docs/screenshots/victoria.png) |

### Qué incluye el Hito 1

- **Capítulo I jugable:** FPS en primera persona con la honda de David en el Valle de Ela.
- **Goliat con 3 fases** según su vitalidad: *Acecho* (100–67), *Furia* (66–34) y *Desesperación* (≤ 33).
- **Ataques telegrafiados** con indicadores en el suelo:
  - **Pisotón / onda expansiva:** círculo naranja alrededor de Goliat.
  - **Barrido de escudo:** golpe circular desplazado hacia delante.
  - **Embestida:** carril naranja en la dirección en la que cargará.
- **Punto débil en la frente:** marcado con un brillo dorado. Un impacto en la frente hace **40 de daño** y aturde a Goliat; los golpes al cuerpo hacen **15** (nunca pueden rematarlo: la vitalidad se queda en 1); el escudo desvía la piedra.
- **Honda con carga y ayuda de puntería:** mantén pulsado para cargar y suelta para lanzar. Si mantienes al menos ~0,5 s y apuntas a la frente dentro del cono de ayuda, la piedra corrige su trayectoria hacia el punto débil. La mira se vuelve dorada cuando el disparo está asegurado.
- **5 piedras lisas:** al agotarlas (o si fallas) puedes volver al **Arroyo**, marcado con un anillo y un haz de luz; al entrar en él recuperas las cinco.
- **Vida, esquiva e invulnerabilidad:** David tiene 100 de vida. La esquiva (o dash) da una ventana breve de invulnerabilidad y tiene enfriamiento. Los ataques de Goliat tienen una ventana de invulnerabilidad tras recibir daño.
- **HUD completo:** barras de vida de David y Goliat, fase, pips de piedras, objetivo, mira con anillo de carga, avisos y botón de menú.
- **Controles táctiles:** joystick virtual, arrastre para mirar, botón HONDA (mantener/soltar) y botón ESQUIVA.
- **Pausa, derrota y reintento:** overlay de pausa, derrota con *Reintentar* y victoria con *Ir a La Pradera* o *Volver al menú*.
- **Victoria:** Goliat cae, se guarda el progreso, se desbloquea el Capítulo II y se muestra el overlay de victoria. *La Pradera* sigue siendo una vista previa hasta el Hito 2.
- **Progreso persistente** en `user://progress.cfg` y botón de reinicio en el menú.

### Cómo se juega

**En Android / pantalla táctil**

| Acción | Control |
|---|---|
| Moverse | Joystick de la izquierda |
| Mirar | Arrastra el dedo por la mitad derecha de la pantalla |
| Cargar y lanzar la honda | Mantén pulsado **HONDA** y suelta |
| Esquivar | **ESQUIVA** |
| Pausa / volver | **MENÚ** o botón Atrás de Android |

**En escritorio / navegador de escritorio**

| Acción | Control |
|---|---|
| Moverse | `WASD` o flechas |
| Mirar | Ratón (haz clic en la escena para capturarlo) |
| Cargar y lanzar la honda | Mantén el clic izquierdo o `Espacio` y suelta |
| Esquivar | `Shift` o clic derecho |
| Pausa | `Esc` o botón **MENÚ** |

**Reglas rápidas:** apunta a la frente de Goliat, carga la honda y suelta. Si te quedas sin piedras, corre al **Arroyo**. Los círculos y carriles naranjas indican dónde va a golpear: sal de ellos o usa la esquiva justo antes del impacto. Cuando Goliat quede por debajo de 66 y de 33 de vitalidad cambiará de fase y atacará más rápido.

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
# 1. Importar recursos (la primera vez)
godot --headless --path . --import

# 2. Abrir el editor y pulsar F5, o ejecutar directamente:
godot --path .

# 3. Tests unitarios headless (lógica, balística, Goliat, HUD y escenas)
godot --headless --path . res://tests/run_tests.tscn

# 4. Test de navegación de extremo a extremo
#    Menú → batalla → victoria → La Pradera → Menú
godot --headless --path . res://tests/flow_test.tscn
```

En Windows, usa `Godot_v4.8-stable_win64_console.exe` si quieres ver la salida de los tests en la terminal.

**Trucos de desarrollo:**

```bash
# Forzar el HUD táctil en escritorio para revisar la interfaz móvil
godot --path . res://scenes/game/valley_of_elah.tscn -- --touch-ui

# Arrancar la batalla sin capturar el ratón (útil para capturas o pruebas)
godot --path . res://scenes/game/valley_of_elah.tscn -- --no-pointer-capture
```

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
project.godot              Configuración de Godot (GL Compatibility, escena principal, autoloads)
export_presets.cfg         Presets Web y Android (APK, arm64-v8a)
icon.svg / assets/         Icono y fuentes OFL (Cinzel e Inter)
autoload/
  game_state.gd            Estado global + guardado en user://progress.cfg
  scene_router.gd          Cambio de escena con fundido y protección de capítulos bloqueados
scenes/
  ui/main_menu.tscn        Menú principal
  game/valley_of_elah.tscn Batalla jugable del Capítulo I
  game/pasture.tscn        Vista previa de La Pradera (Capítulo II, Hito 2)
scripts/
  core/game_progress.gd    Lógica pura de desbloqueo y progreso
  core/ballistics.gd       Balística, conos de puntería y carriles (testeable)
  game/battle.gd           Orquestador de la batalla: piedras, daño, pausa, victoria/derrota
  game/player_controller.gd Controlador FPS, honda, esquiva y viewmodel
  game/goliath.gd          Modelo blockout + IA de 3 fases y ataques
  game/battle_arena.gd     Valle de Ela: entorno, rocas, campamento y arroyo
  game/blockout_kit.gd     Ayudantes de mallas y materiales procedurales
  game/pasture_preview.gd  Diorama de La Pradera (Hito 0, pendiente de sustituir en Hito 2)
  ui/                      Tema, HUD de batalla, joystick, mira, barras, fondo e ilustración del menú
shaders/menu_backdrop.gdshader  Atardecer procedural del menú
tests/                     Runner headless, tests unitarios y test de flujo
ci/debug.keystore          Clave de depuración estable para los APK debug
.github/                   Workflow de CI y acción compuesta que instala Godot
docs/screenshots/          Capturas reales del juego
```

## Hoja de ruta

| Hito | Contenido | Estado |
|---|---|---|
| **0. Base y CI** | Menú, navegación, guardado, previews 3D, Pages, APK de depuración y release firmado | Completado |
| **1. Batalla jugable** | FPS con honda y carga, 5 piedras + arroyo, Goliat con 3 fases, ataques telegrafiados, HUD táctil/escritorio, pausa, derrota, reintento y victoria | Completado |
| **2. Epílogo y bucle completo** | Transición de victoria a La Pradera jugable, rebaño, lobo, final y selector de capítulos definitivo | Siguiente |
| **3. Pase visual y sonoro** | Assets CC0, animaciones, shaders, VFX, música y SFX; rendimiento en gama media | Planificado |
| **4. Release Android** | Versión `v0.1.0` firmada, QA en dispositivo y checklist de instalación | Planificado |

**Fuera de alcance por ahora:** iOS, AAB/Play Store, multijugador, mundo abierto y compilación de plantillas propias de Godot.

## Limitaciones conocidas del Hito 1

- **Sin audio todavía.** Los SFX y la música entran en el Hito 3.
- **Arte blockout:** David, Goliat y el valle están hechos con primitivas y materiales procedurales; el pase de modelos/animaciones/texturas CC0 llega en el Hito 3.
- **La Pradera sigue siendo una vista previa** con botones para volver al menú o ir a la batalla; el epílogo jugable llega en el Hito 2.
- **Web en un solo hilo:** puede ir más lento que el APK nativo; sirve para iterar jugabilidad y UI, no para medir rendimiento final.
- **Primera carga web pesada** (~32 MB de WebAssembly sin comprimir): en redes lentas puede tardar unos segundos.
- **APK de release:** el workflow está listo, pero los secretos de firma aún no están configurados; hasta entonces solo se genera el APK de depuración.
- **Sin guardado de la batalla en curso:** si sales a mitad de una batalla, al volver empiezas desde el principio (solo se guardan capítulos completados).

## Créditos y licencias

Ver [CREDITS.md](CREDITS.md). Las fuentes incluidas (Cinzel e Inter) se distribuyen bajo SIL Open Font License 1.1; sus textos de licencia están en `assets/fonts/`.
