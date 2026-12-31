# Ficha de CurseForge: Laurels

Todo lo que hay que rellenar en CurseForge, listo para copiar.

## 1. Datos del proyecto

| Campo | Valor |
|---|---|
| Nombre | `Laurels – Achievements & Statistics` |
| Juego / tipo | World of Warcraft → Addons |
| Categorías | Achievements (principal), Quests & Leveling, PvP |
| Versión de juego | WoW Forever (Interface 16001) |
| Logo | `docs/img/logo.png` (400×400) |
| Licencia | «Custom License» → WNCL-1.0, con el texto entero de `LICENSE` pegado, nunca un enlace |
| Wiki | `https://campfire.techmarc.es/laurels`  |
| Source | `https://github.com/warcrafted-server/laurels` |
| Issues | las del propio CurseForge |
| Website (Social links) | `https://campfire.techmarc.es` |
| Donaciones | `https://buymeacoffee.com/campfireaddons` |
| Project ID | 1922361 |

## 2. Resumen (Summary)

```
Achievements and Statistics are back: 369 achievements and your character's full record, in two tabs that look like the game's own. Hover to see what counts, get a notice when something you need is near and mark it on your map.
```

## 3. Descripción

En [CURSEFORGE_DESCRIPCION.md](CURSEFORGE_DESCRIPCION.md): se copia y se pega entera.

## 4. Imágenes

Capturas de la 0.10.0, hechas en el juego (31-12-2026):

| Archivo | Qué se ve |
|---|---|
| `docs/img/laurels-0.10.0-logros.png` | El resumen de logros con los últimos progresos (principal) |
| `docs/img/laurels-0.10.0-categoria.png` | Una categoría con un logro abierto y sus requisitos |
| `docs/img/laurels-0.10.0-ir.png` | Logros de mazmorra pendientes, con el botón «Ir» |
| `docs/img/laurels-0.10.0-recuadro.png` | El recuadro del ratón de una criatura que cuenta para un logro |
| `docs/img/laurels-0.10.0-cerca.png` | El aviso de algo que falta y está cerca |
| `docs/img/laurels-0.10.0-raros.png` | Las criaturas raras de una zona |
| `docs/img/laurels-0.10.0-estadisticas.png` | Las estadísticas de un personaje con datos |
| `docs/img/laurels-0.10.0-aviso.png` | El aviso al conseguir un logro |

Cada una tiene su versión en inglés, con `-en` al final.

Con ellas se hacen las láminas de 1280×720 (`herramientas/laminas.py` de `addons-web`).

Galería, en este orden, desde `addons-web/curseforge/laurels/`:

| Archivo | Título |
|---|---|
| `laurels-1.jpg` | `Achievements, sorted by category` |
| `laurels-2.jpg` | `See exactly what is left for each one` |
| `laurels-3.jpg` | `Hover to see which achievement it counts for` |
| `laurels-4.jpg` | `A notice when something you need is near` |
| `laurels-5.jpg` | `One click marks it on your map` |
| `laurels-6.jpg` | `Rare creatures, zone by zone` |
| `laurels-7.jpg` | `Your character's full statistics` |
| `laurels-8.jpg` | `A proper toast when you earn one` |

## 5. Primera subida paso a paso (solo una vez)

1. **Crear el proyecto** en el Author Portal de CurseForge: World of Warcraft → Addons, con los datos de arriba.
2. **Project ID**: aparece en la ficha del proyecto; va en `## X-Curse-Project-ID` del `.toc`.
3. **Clave (`CF_API_KEY`)**: se crea en <https://www.curseforge.com/account/api-tokens> y se guarda en GitHub, en Settings → Secrets and variables → Actions → New repository secret. Nunca va en el repositorio, en un archivo ni en el chat.
4. **Subir a GitHub**, con la aprobación del usuario, y comprobar que las pruebas quedan en verde.
5. **Primera versión**: tag `vX.Y.Z`, cuando se pida; `release.yml` empaqueta y sube a CurseForge y GitHub.
6. **Comprobar** en CurseForge el archivo, la versión de juego y el registro de cambios en los dos idiomas.

## 6. Cada publicación

- El registro de cambios sale de `docs/RELEASE_NOTES.md` (generado desde `docs/notas/`).
- Si la versión cambia algo de lo que cuentan la descripción, el resumen o las capturas, se actualiza este documento en el mismo commit y se pega el texto nuevo en CurseForge.
- Tras publicar, se anota la fecha en `docs/PUBLICACIONES.md`.

## 7. Estado de la ficha

| Elemento | Estado |
|---|---|
| Nombre, categorías, licencia, enlaces | pegados (31-12-2026) |
| Resumen y descripción de la 0.10.0 | pendientes de pegar |
| Logo | hecho |
| Capturas y láminas de la 0.10.0 | hechas (31-12-2026) |
| Galería de la 0.10.0 | pendiente de subir, 8 imágenes |
| Project ID y `CF_API_KEY` | hechos (31-12-2026) |
| Texto de la licencia en CurseForge | pegado entero (31-12-2026) |
