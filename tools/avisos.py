"""Avisos de botín sin memoria (1.7.8, guardianes, ficha 7). Lo corre tools/prueba.py (línea AVISOS).

Toxic (14/12, en una mazmorra): «sale un mensaje que dice que algo de lo que tienes se puede abrir ... no para
de mandar esa notificación». Un aviso que nace del botín o de las bolsas (BAG_UPDATE*, CHAT_MSG_LOOT, LOOT_*,
UNIT_INVENTORY_CHANGED) se dispara en cada saqueo: sin memoria se repite mientras matas.

Este guardián busca cada `K.Aviso(` en los archivos que escuchan esos eventos y pide que diga hasta cuándo
sirve o qué suceso es: `suceso =`, `sirve =` (o N.Suceso / N.SirveSi / N.YaSeVio en su función), o que sea
la respuesta a un clic (`pedido = true`). Los que ya estaban van en tools/avisos.json, por archivo, con su
razón (su propia memoria, una sola vez por sesión...): solo falla uno nuevo, como tools/botones.json.

Uso:
  python -I tools/avisos.py               lista los avisos de botín sin memoria (termina con 1 si hay uno nuevo)
  python -I tools/avisos.py --aceptar     guarda las cuentas de hoy en tools/avisos.json (las razones se
                                          conservan; un archivo nuevo entra con «(falta la razón)» y falla
                                          hasta que alguien la escriba)
  python -I tools/avisos.py --prueba      autoprueba: mete un aviso de botín sin memoria en una copia y
                                          revisa que el guardián lo vea (como BANCO_DIA_FUGA_FALSA)
"""
import json
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "tools"))
import trampas  # noqa: E402  (limpiar() y _funciones(): el código sin textos ni comentarios, mismas posiciones)

ACEPTADOS = RAIZ / "tools" / "avisos.json"
BASES = ("src", "motor/Alfa")
EVENTOS = re.compile(r"\b(BAG_UPDATE\w*|CHAT_MSG_LOOT|LOOT_\w+|UNIT_INVENTORY_CHANGED|ITEM_PUSH)\b")
LLAMADA = re.compile(r"\b(?:K|Kit|N\.Kit)\.Aviso\s*\(")
MEMORIA = re.compile(r"\b(?:suceso|sirve)\s*=|\bpedido\s*=\s*true\b|\bN\.(?:Suceso|SirveSi|YaSeVio|Visto)\s*\(|\.suceso\s*=|\.sirve\s*=")
FALTA_RAZON = "(falta la razón)"


def _cierre(limpio: str, i: int) -> int:
    """Desde el «(» en i, dónde se cierra."""
    d = 0
    for k in range(i, len(limpio)):
        c = limpio[k]
        if c == "(":
            d += 1
        elif c == ")":
            d -= 1
            if d == 0:
                return k + 1
    return len(limpio)


def avisos_de(ruta: pathlib.Path, crudo: str | None = None) -> list[tuple[int, bool, str]]:
    """-> [(línea, ¿tiene memoria?, lo que dice)] de cada K.Aviso del archivo."""
    crudo = ruta.read_text(encoding="utf-8", errors="replace") if crudo is None else crudo
    limpio = trampas.limpiar(crudo)
    funciones = trampas._funciones(limpio)
    out = []
    for m in LLAMADA.finditer(limpio):
        fin = _cierre(limpio, m.end() - 1)
        args = limpio[m.end():fin]
        dentro = [f for f in funciones if f[0] <= m.start() < f[1]]
        ini, ffin = max(dentro, key=lambda f: f[0]) if dentro else (0, len(limpio))
        memoria = bool(MEMORIA.search(args))
        if not memoria and re.fullmatch(r"\s*[\w.]+\s*\)?", args):
            # K.Aviso(o): lo que se le puso a `o` en su función
            memoria = bool(MEMORIA.search(limpio[ini:ffin]))
        n = limpio.count("\n", 0, m.start()) + 1
        dice = re.sub(r"\s+", " ", crudo[m.end():min(fin, m.end() + 160)]).strip()
        out.append((n, memoria, dice))
    return out


def revisar() -> dict[str, list[tuple[int, str]]]:
    """-> {archivo: [(línea, lo que dice)]} de los avisos de botín sin memoria."""
    out = {}
    for base in BASES:
        for ruta in sorted((RAIZ / base).rglob("*.lua")):
            rel = ruta.relative_to(RAIZ).as_posix()
            if "/Idiomas/" in rel or ruta.name.startswith("Textos"):
                continue
            crudo = ruta.read_text(encoding="utf-8", errors="replace")
            if not (EVENTOS.search(crudo) and LLAMADA.search(crudo)):
                continue
            sin = [(n, d) for n, mem, d in avisos_de(ruta, crudo) if not mem]
            if sin:
                out[rel] = sin
    return out


def aceptados() -> dict[str, dict]:
    if not ACEPTADOS.exists():
        return {}
    d = json.loads(ACEPTADOS.read_text(encoding="utf-8"))
    return {k: v for k, v in d.items() if not k.startswith("_")}


def lineas_para_prueba() -> tuple[list[str], bool]:
    """-> (lo que imprime tools/prueba.py, ¿falla?)."""
    h, acept = revisar(), aceptados()
    lineas, malo, total = [], False, 0
    for rel, lista in sorted(h.items()):
        total += len(lista)
        a = acept.get(rel) or {}
        tope = int(a.get("n", 0))
        if len(lista) > tope:
            malo = True
            lineas.append(f"AVISO SIN MEMORIA {rel}: {len(lista)} avisos de botín sin suceso ni sirve (aceptados {tope}):")
            lineas += [f"   {rel}:{n}: K.Aviso({d[:110]}" for n, d in lista]
        elif FALTA_RAZON in str(a.get("razon", FALTA_RAZON)):
            malo = True
            lineas.append(f"AVISO SIN MEMORIA {rel}: aceptado sin razón en tools/avisos.json (escribe por qué no se repite)")
    viejos = [rel for rel in acept if rel not in h]
    for rel in viejos:
        lineas.append(f"AVISOS: {rel} ya no tiene avisos de botín sin memoria: quítalo de tools/avisos.json")
    lineas.append(f"AVISOS: {total} avisos de botín sin memoria en {len(h)} archivos "
                  f"({sum(int(v.get('n', 0)) for v in acept.values())} aceptados con su razón)")
    return lineas, malo


def aceptar() -> None:
    h, acept = revisar(), aceptados()
    d = {"_leeme": "Avisos que nacen del botín o de las bolsas sin suceso= ni sirve= (tools/avisos.py): por archivo, "
                   "cuántos y por qué no se repiten. Uno nuevo hace fallar tools/prueba.py (línea AVISOS)."}
    for rel, lista in sorted(h.items()):
        razon = (acept.get(rel) or {}).get("razon") or FALTA_RAZON
        d[rel] = {"n": len(lista), "razon": razon}
    ACEPTADOS.write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
    print(f"AVISOS: {sum(len(v) for v in h.values())} aceptados en {ACEPTADOS.relative_to(RAIZ).as_posix()}")


def autoprueba() -> int:
    """Un aviso de botín sin memoria nuevo en una copia (en memoria) del primer archivo aceptado: debe verse."""
    acept = aceptados()
    if not acept:
        print("AUTOPRUEBA: no hay archivos aceptados para probar")
        return 1
    rel = sorted(acept)[0]
    crudo = (RAIZ / rel).read_text(encoding="utf-8", errors="replace")
    falso = crudo + '\nlocal function falsoBotin() K.Aviso({ titulo = "Botín de prueba", texto = "Se repite" }) end\n'
    antes = [x for x in avisos_de(RAIZ / rel, crudo) if not x[1]]
    despues = [x for x in avisos_de(RAIZ / rel, falso) if not x[1]]
    bien = len(despues) == len(antes) + 1
    con = falso.replace('texto = "Se repite"', 'texto = "Se repite", suceso = "falso:1"')
    bien2 = len([x for x in avisos_de(RAIZ / rel, con) if not x[1]]) == len(antes)
    print(f"AUTOPRUEBA: {rel}: sin memoria {len(antes)} -> {len(despues)} con uno falso ({'lo ve' if bien else 'NO lo ve'}); "
          f"con suceso= {'no cuenta' if bien2 else 'CUENTA'}")
    return 0 if bien and bien2 else 1


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    if "--aceptar" in sys.argv:
        aceptar()
        return 0
    if "--prueba" in sys.argv:
        return autoprueba()
    for rel, lista in sorted(revisar().items()):
        for n, d in lista:
            print(f"SIN MEMORIA {rel}:{n}: K.Aviso({d[:120]}")
    lineas, malo = lineas_para_prueba()
    for x in lineas:
        if not x.startswith("   "):
            print(x)
    return 1 if malo else 0


if __name__ == "__main__":
    sys.exit(main())
