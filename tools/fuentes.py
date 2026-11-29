"""Baja las bases libres de servidores (VMaNGOS, CMaNGOS) para los datos propios de Alfa.

Uso:
  python -I tools/fuentes.py            baja lo que falte y revisa la firma SHA256
  python -I tools/fuentes.py estado     dice qué hay y si coincide con tools/fuentes.json
  python -I tools/fuentes.py --aceptar  si la base cambió en su repositorio, anota la nueva firma

Queda en fuentes/<base>/mundo.sqlite (fuera de git), con su licencia al lado.
Solo se extrae la base del mundo (nada se ejecuta). Fase 2 de docs/PLAN-SIN-POLESTAR.md.
De estas bases Alfa toma números, lugares y relaciones (ids, coordenadas, quién da
qué misión, qué suelta qué); nunca textos de Blizzard: los nombres los da el juego.
"""
import hashlib
import json
import pathlib
import sys
import urllib.request
import zipfile

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CONF = RAIZ / "tools" / "fuentes.json"
DESTINO = RAIZ / "fuentes"
ARRIBA = "https://github.com/{repo}/releases/download/{etiqueta}/{archivo}"
CRUDO = "https://raw.githubusercontent.com/{repo}/{commit}/{archivo}"


def bajar(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "alfa-build"})
    with urllib.request.urlopen(req, timeout=600) as r:
        return r.read()


def sha(p: pathlib.Path) -> str:
    h = hashlib.sha256()
    with p.open("rb") as f:
        for b in iter(lambda: f.read(1 << 20), b""):
            h.update(b)
    return h.hexdigest()


def una(clave: str, f: dict, aceptar: bool) -> bool:
    d = DESTINO / clave
    z = d / "zip" / f["archivo"]
    z.parent.mkdir(parents=True, exist_ok=True)
    if not z.exists():
        print(f"  bajando {f['archivo']} de {f['repo']}...")
        z.write_bytes(bajar(ARRIBA.format(**f)))
    firma = sha(z)
    if firma != f["sha256"]:
        if not aceptar:
            print(f"  {f['nombre']}: la firma no coincide ({firma[:12]}…); si cambió en su repositorio, corre con --aceptar")
            return False
        f["sha256"] = firma
    base = d / "mundo.sqlite"
    if not base.exists():
        with zipfile.ZipFile(z) as zz:
            with zz.open(f["dentro"]) as src:
                base.write_bytes(src.read())
    for lic in f["licencias"]:
        p = d / lic
        if not p.exists():
            p.write_bytes(bajar(CRUDO.format(repo=f["repo"], commit=f["commit"], archivo=lic)))
    print(f"  {f['nombre']} ({f['licencia']}): {base.relative_to(RAIZ)} {base.stat().st_size // (1 << 20)} MB")
    return True


def main() -> int:
    conf = json.loads(CONF.read_text(encoding="utf-8"))
    args = sys.argv[1:]
    aceptar = "--aceptar" in args
    if "estado" in args:
        for k, f in conf.items():
            if k.startswith("_"):
                continue
            z = DESTINO / k / "zip" / f["archivo"]
            b = DESTINO / k / "mundo.sqlite"
            ok = z.exists() and sha(z) == f["sha256"]
            print(f"  {f['nombre']}: {'bien' if ok else 'falta o cambió'}{'' if b.exists() else ' (sin extraer)'}")
        return 0
    todo = all(una(k, f, aceptar) for k, f in conf.items() if not k.startswith("_"))
    if aceptar:
        CONF.write_text(json.dumps(conf, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("RESULTADO:", "todo bien" if todo else "revisar")
    return 0 if todo else 1


if __name__ == "__main__":
    sys.exit(main())
