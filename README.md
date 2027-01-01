# El Tañador

FPS bíblico en primera persona sobre David: la batalla contra Goliat en el Valle de Ela y su regreso a la vida de pastor cuidando el rebaño.

Hecho con **Godot 4.8** y **GDScript**, pensado para **Android** y con una **vista previa web** en GitHub Pages para probar sin instalar nada. Estilo visual: cartoon semirrealista, con blockout procedural primero y assets CC0/shaders propios después.

![Menú principal de El Tañador](docs/screenshots/hito-0-menu.png)

## Estado actual: Hito 0 completado

Todavía **no es el juego jugable**, es la base técnica y visual:

- Menú principal con selección de capítulos y progreso persistente (`user://progress.cfg`).
- Capítulo II bloqueado hasta completar el Capítulo I, con opción de reiniciar progreso.
- Dioramas 3D de vista previa para **El Valle de Ela** y **La Pradera** (Godot renderer Compatibility / GLES3).
- Flujo real de escenas con fundido: Menú → Valle de Ela → La Pradera → Menú.
- Tests headless, test de navegación de extremo a extremo y CI en GitHub Actions.
- Export web (sin threads, compatible con GitHub Pages) y APK de depuración para Android arm64.

### Qué puedes hacer ahora en la vista previa

1. En el menú, pulsa **El Valle de Ela · Jugar**.
2. En el diorama del valle, pulsa **Simular victoria**: se marca el Capítulo I como completado, se guarda el progreso y se viaja a **La Pradera**.
3. En La Pradera, pulsa **Volver al menú**: el Capítulo II ya aparece como **Jugar** y El Valle de Ela como **Repetir**.
4. Si quieres empezar de cero, pulsa **Reiniciar progreso** en el menú.

| Vista previa del Valle de Ela | Vista previa de La Pradera |
|---|---|
| ![](docs/screenshots/hito-0-valle.png) | ![](docs/screenshots/hito-0-pradera.png) |

## Probar sin instalar nada (web)

La web se publica automáticamente en **GitHub Pages** en cada push a `main`.

1. Sube el proyecto a un repositorio **público** de GitHub (por ejemplo `el-tanador`).
2. En el repositorio: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
3. Haz push a `main` o lanza el workflow **CI** desde la pestaña **Actions**.
4. Abre en Chrome para Android:

   ```text
   https://<tu-usuario>.github.io/el-tanador/
   ```

La primera carga descarga el motor WebAssembly y los recursos; después queda en caché. La exportación web va **sin soporte de hilos** para funcionar en GitHub Pages sin cabeceras especiales. El rendimiento en navegador es solo orientativo: la referencia real es el APK.

## Probar en Android (APK de depuración)

1. Entra en **Actions → CI → última ejecución correcta**.
2. Descarga el artifact **`el-tanador-debug-apk`** (es un `.zip`; dentro está `el-tanador-debug.apk`).
3. Pásalo al móvil o instálalo con `adb install -r el-tanador-debug.apk`.
4. Si lo instalas desde el móvil, permite instalar apps desde esa fuente.

El APK de depuración se firma con `ci/debug.keystore`, una clave **solo para depuración** que se guarda en el repo a propósito: así todas las builds de depuración comparten firma y puedes actualizar sobre la anterior sin desinstalar ni perder el progreso. No es una clave secreta ni sirve para publicar.

> El APK de release se firma con otra clave. Si algún día pasas de depuración a release (o al contrario), desinstala primero la versión anterior.

## Ejecutar en local

Requisitos: [Godot 4.8 estable](https://godotengine.org/download/archive/) (el proyecto no usa C#/.NET).

```bash
# 1. Importar recursos (la primera vez)
godot --headless --path . --import

# 2. Abrir el editor y pulsar F5, o ejecutar directamente:
godot --path .

# 3. Tests unitarios headless
godot --headless --path . res://tests/run_tests.tscn

# 4. Test de navegación de extremo a extremo
godot --headless --path . res://tests/flow_test.tscn
```

En Windows, usa `Godot_v4.8-stable_win64_console.exe` si quieres ver la salida de los tests en la terminal.

## GitHub Actions

El workflow [`.github/workflows/ci.yml`](.github/workflows/ci.yml) se ejecuta en `push` a `main`, en tags `v*`, en pull requests y manualmente.

| Job | Cuándo | Qué hace |
|---|---|---|
| `tests` | Siempre | Instala Godot 4.8, importa el proyecto, ejecuta tests unitarios y el test de flujo. |
| `web-build` | Ramas y PR (no tags) | Exporta la build web sin threads y la sube como artifact (o como artifact de Pages en `main`). |
| `web-deploy` | Push/manual en `main` | Publica la build web en GitHub Pages. Requiere activar Pages con origen **GitHub Actions**. |
| `android-debug` | Ramas y PR (no tags) | Exporta `el-tanador-debug.apk` firmado con `ci/debug.keystore` y lo publica como artifact. |
| `android-release` | Tags `v*` | Exporta un APK de release firmado, lo verifica con `apksigner` y lo adjunta a un GitHub Release junto a su SHA-256. |

Los jobs `web-build` y `android-debug` se ejecutan después de `tests`. La caché de GitHub guarda el editor de Godot y solo las plantillas de exportación necesarias (`web` o `android`).

### Crear un release firmado

El APK de release necesita cuatro secretos en **Settings → Secrets and variables → Actions → New repository secret**:

| Secreto | Contenido |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | El keystore de release codificado en base64. |
| `ANDROID_KEYSTORE_PASSWORD` | Contraseña del keystore. |
| `ANDROID_KEY_ALIAS` | Alias de la clave dentro del keystore. |
| `ANDROID_KEY_PASSWORD` | Contraseña de la clave (con PKCS12 suele ser la misma del keystore). |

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

El workflow `android-release` fija `versionName` y `versionCode` a partir del tag y del número de ejecución, y publica `el-tanador-v0.1.0.apk` y su `.sha256` en **Releases**. El tag debe tener el formato `vMAYOR.MENOR.PARCHE` (por ejemplo `v0.1.0`).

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
  game/valley_of_elah.tscn Diorama del Capítulo I (Hito 0)
  game/pasture.tscn        Diorama del Capítulo II (Hito 0)
scripts/
  core/game_progress.gd    Lógica pura de desbloqueo y progreso (testeable)
  ui/                      Tema, fondo procedural e ilustración vectorial del menú
  game/                    Kit de primitivas y dioramas de vista previa
shaders/menu_backdrop.gdshader  Atardecer procedural del menú
tests/                     Runner headless, tests unitarios y test de flujo
ci/debug.keystore          Clave de depuración estable para los APK debug
.github/                   Workflow de CI y acción compuesta que instala Godot
docs/screenshots/          Capturas de la vista previa del Hito 0
```

## Hoja de ruta

| Hito | Contenido | Estado |
|---|---|---|
| **0. Base y CI** | Menú, navegación, guardado, previews 3D, Pages, APK de depuración y release firmado | Completado |
| **1. Batalla jugable** | FPS en primera persona con la honda, 5 piedras, Goliat con 3 fases, HUD táctil, victoria/derrota y reintento | Siguiente |
| **2. Epílogo y bucle completo** | Transición de victoria, pradera jugable, rebaño, lobo, final y selector de capítulos definitivo | Planificado |
| **3. Pase visual y sonoro** | Assets CC0, animaciones, shaders, VFX, música y SFX; rendimiento en gama media | Planificado |
| **4. Release Android** | Versión `v0.1.0` firmada, QA en dispositivo y checklist de instalación | Planificado |

**Fuera de alcance por ahora:** iOS, AAB/Play Store, multijugador, mundo abierto y compilación de plantillas propias de Godot.

## Limitaciones conocidas del Hito 0

- Los dioramas del valle y la pradera son vistas previas estáticas con cámara oscilante; aún no hay combate, movimiento en primera persona ni rebaño interactivo.
- Todavía no hay audio.
- La vista web va en un solo hilo y puede ir más lenta que el APK nativo; sirve para iterar jugabilidad y UI, no para medir rendimiento final.
- La primera carga web descarga el motor WebAssembly y los recursos; en redes lentas puede tardar unos segundos.
- Si GitHub Pages no está activado con origen **GitHub Actions**, el job `web-deploy` fallará aunque los tests y el APK se generen correctamente.

## Créditos y licencias

Ver [CREDITS.md](CREDITS.md). Las fuentes incluidas (Cinzel e Inter) se distribuyen bajo SIL Open Font License 1.1; sus textos de licencia están en `assets/fonts/`.
