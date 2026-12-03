# -*- coding: utf-8 -*-
"""Prueba diferencial del guardado (análisis 1.5.8): la misma escena, con las mismas
variables guardadas de entrada, en el banco de siempre y en el banco que las carga
como el juego (run_fiel.py). Lo que sale distinto en el archivo guardado es lo que en
el juego se perdería (o se escribiría en una tabla huérfana).

Uso (desde la raíz, con un build en ALFA_DIST):
  ALFA_DIST=dist158-guardado .venv/Scripts/python -I docs/notas-1.5.8/guardado/fiel.py ESCENA [ESCENA2]
ESCENA arma la cuenta (primera sesión); ESCENA2 (de fábrica, la misma) es la sesión
que se compara. Deja todo en %TEMP%/alfa158_fiel/.
"""
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

RAIZ = pathlib.Path(__file__).resolve().parents[3]
SITE = RAIZ / ".venv" / "Lib" / "site-packages"
DIST = pathlib.Path(os.environ.get("ALFA_DIST") or RAIZ / "dist")
if not DIST.is_absolute():
    DIST = RAIZ / DIST
AQUI = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ / "tools"))
import prueba  # noqa: E402

# Alfa_Idioma primero: en el juego carga antes que Alfa (OptionalDeps).
MODULOS = prueba.MODULOS.replace("Alfa,Alfa_Idioma,", "Alfa_Idioma,Alfa,")


def correr(escena, guardadas, fiel):
    runner = AQUI / "run_fiel.py" if fiel else RAIZ / "tools" / "banco" / "run.py"
    codigo = ("import sys, runpy; sys.path.insert(0, %r); sys.argv = ['run.py', %r, %r, %r]; "
              "runpy.run_path(%r, run_name='__main__')" % (str(SITE), str(DIST), MODULOS, escena, str(runner)))
    entorno = {**os.environ, **prueba.entorno_de(escena), "PYTHONIOENCODING": "utf-8", "BANCO_GUARDADAS": str(guardadas)}
    r = subprocess.run([sys.executable, "-u", "-c", codigo], cwd=RAIZ, capture_output=True, timeout=900, env=entorno)
    return r.stdout.decode("utf-8", "replace").splitlines()


def hojas(ruta):
    from lupa import LuaRuntime
    lua = LuaRuntime()
    f = lua.eval("""function(s) local env = {} local fn = loadstring and loadstring(s) or load(s, 'g', 't', env)
      if setfenv then setfenv(fn, env) end fn() local out = {}
      local function rec(v, p, h) if type(v) ~= 'table' then out[#out+1] = p return end
        if h > 6 then out[#out+1] = p .. '/…' return end
        local hay = false
        for k, x in pairs(v) do hay = true rec(x, p .. '.' .. tostring(k), h + 1) end
        if not hay then out[#out+1] = p .. ' {}' end end
      for k, v in pairs(env) do rec(v, k, 1) end return out end""")
    t = f(pathlib.Path(ruta).read_text(encoding="utf-8"))
    return set(t[i] for i in range(1, len(t) + 1))


def main():
    escena = sys.argv[1]
    escena2 = sys.argv[2] if len(sys.argv) > 2 else escena
    base = pathlib.Path(tempfile.gettempdir()) / "alfa158_fiel"
    base.mkdir(exist_ok=True)
    a = base / "cuenta.lua"
    if a.exists():
        a.unlink()
    print("1) primera sesión (arma la cuenta):", escena)
    salida = correr(escena, a, False)
    print("   ", [l for l in salida if l.startswith("errors")][-1:] or salida[-3:])
    if not a.exists():
        print("no se escribió la cuenta")
        return 1
    corridas = {}
    for nombre, fiel in (("banco", False), ("banco2", False), ("fiel", True)):
        p = base / ("%s.lua" % nombre)
        shutil.copy(a, p)
        s = correr(escena2, p, fiel)
        corridas[nombre] = p
        for l in s:
            if l.startswith("FIEL:") or l.startswith("ERROR") or l.startswith("FALLA EN"):
                print("   [%s] %s" % (nombre, l[:300]))
        print("2) segunda sesión, %s: %s" % (nombre, ([l for l in s if l.startswith("errors")][-1:] or s[-2:])))
    hb, hb2, hf = hojas(corridas["banco"]), hojas(corridas["banco2"]), hojas(corridas["fiel"])
    ruido = hb ^ hb2
    print("ruido entre dos corridas iguales del banco: %d hojas" % len(ruido))
    solo_banco = sorted((hb - hf) - ruido)
    solo_fiel = sorted((hf - hb) - ruido)
    print("== en el banco de siempre SÍ, como el juego NO (%d):" % len(solo_banco))
    for x in solo_banco[:80]:
        print("   -", x)
    print("== como el juego SÍ, en el banco NO (%d):" % len(solo_fiel))
    for x in solo_fiel[:80]:
        print("   +", x)
    return 0


if __name__ == "__main__":
    sys.exit(main())
