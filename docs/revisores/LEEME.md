# Hojas para revisar las traducciones de Alfa

Una hoja por lengua con los textos de la serie 1.4 (unos 2 000 cada una). Se abren con Excel, Google Sheets o LibreOffice.

| Hoja | Lengua |
|---|---|
| `deDE-1.4.csv` | Deutsch |
| `frFR-1.4.csv` | Français |
| `ptBR-1.4.csv` | Português (Brasil) |
| `ruRU-1.4.csv` | Русский |
| `koKR-1.4.csv` | 한국어 |
| `zhCN-1.4.csv` | 简体中文 |
| `zhTW-1.4.csv` | 繁體中文 |

## Para Toxic (cómo repartirlas)

1. Pega en el Discord de La Jauría el mensaje de abajo con la hoja de esa lengua adjunta. Mejor una persona por lengua.
2. Cuando te la devuelvan: `.venv/Scripts/python -I tools/revisores.py importar deDE hoja.csv`, luego `tools/textos.py estado` y `tools/textos.py generar` (todo el proceso en `docs/IDIOMAS.md`, «Revisión por gente nativa»).
3. Con su permiso, su nombre va en el CHANGELOG («Gracias a … por revisar el alemán»).
4. Para armarlas de nuevo con lo último: `.venv/Scripts/python -I tools/revisores.py exportar deDE,frFR,ptBR,ruRU,koKR,zhCN,zhTW --solo Alfa_1.4 --carpeta docs/revisores --nombre 1.4`.

## Mensaje para quien revisa (en inglés, para todas las lenguas)

> Hi! Alfa is a free addon for WoW Forever made by La Jauría. Its translations were made by an AI, and we'd love a native speaker who plays WoW in your language to check them.
>
> Open the attached sheet. Each row has the Spanish text, the English text, the **current translation** and where it shows up in the addon.
> - If the current translation is fine, leave **corrección** empty.
> - If not, write the right one in **corrección**.
> - Keep exactly what's between `%` (like `%s`, `%d`, `%.1f`), color codes from `|c` to `|r`, icons from `|T` to `|t` and line breaks: same ones, same order.
> - Use the names the game uses in your language (zones, spells, items). Lya is a friendly she-wolf who talks warmly; buttons should be short.
> - Any doubt goes in **nota**.
>
> Send the sheet back here on Discord (or as a GitHub issue). With your permission, your name goes in the changelog. Thank you!
