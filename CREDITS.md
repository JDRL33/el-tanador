# Créditos y licencias — El Tañador

## Motor

- **Godot Engine 4.8** — MIT License — https://godotengine.org/license

## Tipografías

- **Cinzel** (Natanael Gama / NDISCOVER) — SIL Open Font License 1.1.
  Archivo: `assets/fonts/Cinzel.ttf` · Licencia: `assets/fonts/OFL-Cinzel.txt`.
- **Inter** (Rasmus Andersson) — SIL Open Font License 1.1.
  Archivo: `assets/fonts/Inter.ttf` · Licencia: `assets/fonts/OFL-Inter.txt`.

## Arte y sonido

Estado en el Hito 1:

- **Icono, fondo procedural del menú e ilustración vectorial de David y Goliat:** creación propia del proyecto (código y SVG).
- **Batalla del Valle de Ela:** arena, rocas, campamento filisteo, arroyo, David (vista en primera persona con honda) y Goliat están generados por código con primitivas y materiales procedurales de Godot; son un blockout temporal.
- **Vista previa de La Pradera:** diorama blockout con ovejas, árboles y flores generado por código; se sustituirá por el epílogo jugable en el Hito 2.
- **Audio:** aún no incluido; los efectos y la música se incorporarán en el Hito 3.

En los hitos siguientes se incorporarán modelos, texturas, animaciones y audio **CC0** (por ejemplo Poly Haven, ambientCG, Kenney o Quaternius). Cada recurso añadido se registrará aquí con su autor, origen y licencia antes de entrar al repositorio.

## Clave de depuración

- `ci/debug.keystore` es una clave PKCS12 **exclusivamente de depuración** (alias `androiddebugkey`, contraseña `android`). No protege ningún contenido sensible ni debe usarse para publicar. Se versiona para que todas las builds de depuración del CI compartan firma y puedan instalarse como actualización.
