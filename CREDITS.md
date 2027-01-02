# Créditos y licencias — El Tañador

## Motor

- **Godot Engine 4.8** — MIT License — https://godotengine.org/license

## Tipografías

- **Cinzel** (Natanael Gama / NDISCOVER) — SIL Open Font License 1.1.
  Archivo: `assets/fonts/Cinzel.ttf` · Licencia: `assets/fonts/OFL-Cinzel.txt`.
- **Inter** (Rasmus Andersson) — SIL Open Font License 1.1.
  Archivo: `assets/fonts/Inter.ttf` · Licencia: `assets/fonts/OFL-Inter.txt`.

## Textos narrativos

- Los textos del narrador (Prólogo, victoria y unción de Samuel) son **adaptaciones libres de 1 Samuel, capítulos 16 y 17**, hechas para este proyecto a partir de la traducción **Reina-Valera 1909**, de dominio público. Las citas bíblicas solo aparecen en los créditos y en la documentación; dentro del juego el narrador no menciona «la Biblia».

## Arte

- **Icono, fondo procedural del menú, ilustración vectorial de David y Goliat y rótulos:** creación propia del proyecto (código, SVG y shaders).
- **Personajes y escenarios 3D (Hito 3):** David, Goliat, Samuel, las ovejas, el corderito, el lobo, el valle de Ela, La Pradera, el arroyo, el puente, el redil y el campamento están **esculpidos por código** con `scripts/game/sculpt_kit.gd` y `scripts/game/world_props.gd` (volúmenes de loft, arcos, tubos, esferas deformadas, mechones de pelo, pliegues de tela y motivos decorativos) y animados proceduralmente. No se han usado modelos, texturas, animaciones ni ilustraciones de terceros en esta entrega.
- **Shaders propios:** `shaders/stylized.gdshader` (toon con bandas, rim cálido/frío, patrones y brillo), `shaders/stylized_cloth.gdshader` (tela a doble cara), `shaders/outline.gdshader` (contorno de tinta), `shaders/water.gdshader` (arroyo animado con corriente, espuma y destellos), `shaders/vignette.gdshader` (viñeta) y `shaders/menu_backdrop.gdshader`.
- **Estilo:** estilizado pictórico/*toon* deliberado, no fotorrealista. Los recursos externos (CC0 u otros) se registrarán aquí con autor, origen y licencia antes de entrar al repositorio.

## Audio

- **Música, ambiente y efectos de sonido** (`audio/music/`, `audio/ambient/`, `audio/sfx/`): composición y síntesis procedurales propias, generadas íntegramente por `tools/generate_audio.js`. No contienen muestras de terceros.
- **Narración** (`audio/narration/`): once líneas de voz sintetizada con **Piper** (https://github.com/rhasspy/piper, MIT) usando el modelo de voz **es_MX-claude-high** del repositorio **rhasspy/piper-voices** (https://huggingface.co/rhasspy/piper-voices):
  - Repositorio de voces: licencia MIT.
  - Modelo `es_MX-claude-high`: es-MX, un hablante, calidad alta; según su *model card*, el conjunto de datos de entrenamiento (`Piper-TTS-Spanish`) se publica bajo Apache-2.0.
  - Los archivos WAV distribuidos son el resultado de la síntesis; ni el binario de Piper ni el modelo se incluyen en el repositorio. La voz es sintética.
  - El texto narrado es la adaptación propia descrita arriba.

## Herramientas de desarrollo

- Node.js se usa solo para regenerar audio (`tools/generate_audio.js`) y narración (`tools/generate_narration.js`); no es necesario para ejecutar el juego.

## Clave de depuración

- `ci/debug.keystore` es una clave PKCS12 **exclusivamente de depuración** (alias `androiddebugkey`, contraseña `android`). No protege ningún contenido sensible ni debe usarse para publicar. Se versiona para que todas las builds de depuración del CI compartan firma y puedan instalarse como actualización.
