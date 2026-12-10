"""Publica las novedades de Alfa en el canal de Discord de La Jauría con el bot
Jesus GPT (el mismo de ToxicHost).

Uso:
  python -I tools/anunciar.py activo [--vista]       Alfa ya está activo (la 1.0.0)
  python -I tools/anunciar.py version 1.1.0 [--vista] Salió una versión: su póster (tools/cartel.py)
  python -I tools/anunciar.py curseforge [--vista]   CurseForge ya aprobó Alfa: el enlace

--vista enseña el aviso sin publicarlo (el póster queda en paquetes/anuncio-<versión>.png, o una imagen por tarjeta,
anuncio-<versión>-1.png ..., si el JSON es del formato 2); --vista con «version» no lee anunciar_local.json ni usa la red.
--editar ID corrige un aviso ya publicado; --borrar ID publica el nuevo y borra el anterior.
Cada imagen lleva su texto alternativo (para quien no la ve): el formato 2 lo dice por tarjeta («alt») o lo arma
cartel.py con el título y el subtítulo.

Lee tools/anunciar_local.json (no se sube a git):
  {"bot": "C:/.../toxichost/dist_package/data/discord.json", "canal": "<id del canal>",
   "ayuda": "<id del canal donde reportar fallas>"}
El token del bot se queda en el archivo de ToxicHost; aquí solo se lee para publicar.
Nunca menciona a nadie (sin @everyone).
"""
import json
import pathlib
import sys
import time
import urllib.request
import uuid

RAIZ = pathlib.Path(__file__).resolve().parent.parent
LOCAL = RAIZ / "tools" / "anunciar_local.json"
REPO = "https://github.com/toxic3000/alfa-forever"
INSTALADOR = f"{REPO}/releases/latest/download/Instalar-Alfa.exe"
DONAR = "https://www.paypal.com/donate/?hosted_button_id=7J5BYWH9DVT9C"
CURSEFORGE = "https://www.curseforge.com/wow/addons/alfa-forever"
LOGO = "https://raw.githubusercontent.com/toxic3000/alfa-forever/main/curseforge/avatar.png"
VERDE = 0x8BE04E
API = "https://discord.com/api/v10"


def _multiparte(datos, imagenes):
    """El mensaje con sus imágenes adentro (una o varias, hasta 10), como lo pide Discord (multipart/form-data).
    La imagen n va como files[n] y su texto alternativo en datos["attachments"][n]."""
    if isinstance(imagenes, pathlib.Path):
        imagenes = [imagenes]
    raya = "alfa" + uuid.uuid4().hex
    partes = (f'--{raya}\r\nContent-Disposition: form-data; name="payload_json"\r\n'
              f'Content-Type: application/json\r\n\r\n').encode() + json.dumps(datos).encode("utf-8")
    for n, imagen in enumerate(imagenes):
        partes += (f'\r\n--{raya}\r\nContent-Disposition: form-data; name="files[{n}]"; filename="{imagen.name}"\r\n'
                   f'Content-Type: image/png\r\n\r\n').encode() + imagen.read_bytes()
    return partes + f"\r\n--{raya}--\r\n".encode(), f"multipart/form-data; boundary={raya}"


def _api(token, metodo, ruta, datos=None, imagen=None):
    cuerpo, clase = json.dumps(datos).encode("utf-8") if datos is not None else None, "application/json"
    if imagen:
        cuerpo, clase = _multiparte(datos, imagen)
    req = urllib.request.Request(API + ruta, method=metodo, data=cuerpo,
                                 headers={"Authorization": "Bot " + token, "Content-Type": clase,
                                          "User-Agent": f"DiscordBot ({REPO}, 1.0)"})
    with urllib.request.urlopen(req, timeout=60) as r:
        return json.load(r)


def _instalar():
    return {"name": "📥 Instálalo o actualízalo",
            "value": f"Descarga **[Instalar-Alfa.exe]({INSTALADOR})** y ábrelo: encuentra tu WoW y lo pone solo.\n"
                     "Si Windows avisa: *Más información* → *Ejecutar de todas formas*.", "inline": False}


def _falla(ayuda):
    """Dónde reportar: el canal "ayuda" de anunciar_local.json (mencionar un canal no notifica a nadie)."""
    donde = f"<#{ayuda}>" if ayuda else "el Discord de La Jauría"
    return {"name": "🐛 ¿Algo falla?", "value": f"Escríbenos en {donde} o usa `/alfa reportar` en el juego. ¡Gracias!", "inline": True}


def tarjeta(tipo: str, version: str, ayuda=None) -> dict:
    if tipo == "activo":
        embed = {
            "title": f"🐺 ¡Alfa {version} ya está activo!",
            "url": f"{REPO}/releases/tag/v{version}",
            "description": "El addon de la manada para WoW Forever ya se puede instalar: guías, ruta, mapa, "
                           "bolsas, talentos, enciclopedia, mazmorras y La Jauría, todo en uno.\n"
                           "Hecho por **toxic3000**.",
            "fields": [_instalar(),
                       {"name": "🎮 En el juego", "value": "Escribe `/alfa`", "inline": True},
                       {"name": "🔄 Para actualizar", "value": "Abre otra vez el instalador", "inline": True},
                       _falla(ayuda),
                       {"name": "📦 Dónde está",
                        "value": f"En **[CurseForge]({CURSEFORGE})** (ya aprobado) y en "
                                 f"**[GitHub]({REPO}/releases/latest)**.",
                        "inline": False}],
        }
    elif tipo == "curseforge":
        embed = {
            "title": "🎉 ¡Alfa ya está en CurseForge!",
            "url": CURSEFORGE,
            "description": f"CurseForge aprobó Alfa y la **{version}** ya se puede bajar desde ahí:\n**{CURSEFORGE}**\n\n"
                           "Con la app de CurseForge se instala con un clic y te avisa sola cuando sale una versión nueva. "
                           "Gracias a todos los que lo están probando. 🐺",
            "fields": [{"name": "📥 Sin la app", "value": f"El **[instalador]({INSTALADOR})** sigue funcionando igual.",
                        "inline": True},
                       _falla(ayuda)],
        }
    else:
        raise ValueError(tipo)
    embed.update(color=VERDE, thumbnail={"url": LOGO},
                 timestamp=time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()))
    return embed


def botones(version: str, tipo: str = "version") -> list:
    """Botones de enlace (no necesitan que el bot escuche clics). Donar va solo aquí, en Discord,
    nunca dentro del juego (regla 5 de Blizzard, docs/REGLAS-BLIZZARD.md)."""
    def enlace(texto, url, emoji):
        return {"type": 2, "style": 5, "label": texto, "url": url, "emoji": {"name": emoji}}
    if tipo == "curseforge":
        return [{"type": 1, "components": [
            enlace("Ver en CurseForge", CURSEFORGE, "🔥"),
            enlace("Instalar sin la app", INSTALADOR, "📥"),
            enlace("Donar con PayPal", DONAR, "💛"),
        ]}]
    return [{"type": 1, "components": [
        enlace("Instalar Alfa", INSTALADOR, "📥"),
        enlace("CurseForge", CURSEFORGE, "🔥"),
        enlace("Novedades", f"{REPO}/releases/tag/v{version}", "📜"),
        enlace("Donar", DONAR, "💛"),
    ]}]


def aviso_version(version: str):
    """El aviso de una versión: una línea, el póster (o sus tarjetas) y los botones. Devuelve (mensaje, imágenes)."""
    sys.path.insert(0, str(RAIZ / "tools"))  # con python -I la carpeta no viene sola
    import cartel
    imagenes, alts = cartel.imagenes(version), cartel.textos_alt(version)
    if len(imagenes) != len(alts) or not 1 <= len(imagenes) <= 10:
        raise SystemExit(f"El anuncio de la {version} tiene {len(imagenes)} imágenes y {len(alts)} textos alternativos")
    # embeds y attachments van siempre: así --editar también quita la tarjeta o las imágenes de antes
    return {"content": f"🐺 **Alfa {version} ya está aquí.**", "embeds": [],
            "attachments": [{"id": n, "filename": im.name, "description": alt[:1024]}
                            for n, (im, alt) in enumerate(zip(imagenes, alts))],
            "allowed_mentions": {"parse": []}, "components": botones(version)}, imagenes


def main(argv) -> int:
    if not argv or argv[0] not in ("activo", "version", "curseforge"):
        print(__doc__)
        return 1
    tipo = argv[0]
    cfg_alfa = json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))
    version = argv[1] if tipo in ("version", "activo") and len(argv) > 1 and not argv[1].startswith("--") else cfg_alfa["version"]
    cuerpo = imagen = embed = None
    if tipo == "version":
        cuerpo, imagen = aviso_version(version)
        if "--vista" in argv:   # sin leer anunciar_local.json ni tocar la red
            sys.stdout.reconfigure(encoding="utf-8")
            print(json.dumps(cuerpo, ensure_ascii=False, indent=2))
            for im in imagen:
                print(f"Imagen: {im}")
            return 0
    local = json.loads(LOCAL.read_text(encoding="utf-8"))
    if tipo != "version":
        embed = tarjeta(tipo, version, local.get("ayuda"))
    bot = json.loads(pathlib.Path(local["bot"]).read_text(encoding="utf-8"))
    token, canal = bot["token"], str(local["canal"])
    if embed and bot.get("guild_id"):  # el pie con el nombre y el icono del servidor, como las tarjetas de ToxicHost
        g = _api(token, "GET", f"/guilds/{bot['guild_id']}")
        pie = {"text": f"{g['name']} · Alfa {version}"}
        if g.get("icon"):
            pie["icon_url"] = f"https://cdn.discordapp.com/icons/{g['id']}/{g['icon']}.png"
        embed["footer"] = pie
    if "--vista" in argv:
        sys.stdout.reconfigure(encoding="utf-8")
        print(json.dumps(embed, ensure_ascii=False, indent=2))
        return 0
    cuerpo = cuerpo or {"embeds": [embed], "allowed_mentions": {"parse": []}, "components": botones(version, tipo)}
    if "--editar" in argv:  # corrige un aviso ya publicado en vez de mandar otro
        mid = argv[argv.index("--editar") + 1]
        msg = _api(token, "PATCH", f"/channels/{canal}/messages/{mid}", cuerpo, imagen)
        print(f"Editado en el canal {canal}: mensaje {msg['id']}")
    else:
        msg = _api(token, "POST", f"/channels/{canal}/messages", cuerpo, imagen)
        print(f"Publicado en el canal {canal}: mensaje {msg['id']}")
        if "--borrar" in argv:  # reemplaza un aviso anterior: se borra después de publicar el nuevo
            viejo = argv[argv.index("--borrar") + 1]
            req = urllib.request.Request(f"{API}/channels/{canal}/messages/{viejo}", method="DELETE",
                                         headers={"Authorization": "Bot " + token, "User-Agent": f"DiscordBot ({REPO}, 1.0)"})
            urllib.request.urlopen(req, timeout=20).close()
            print(f"Borrado el aviso anterior {viejo}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
