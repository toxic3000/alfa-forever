"""Load Alfa's engine (dist-ventanas) in a mocked client and drive the hub:
the guide selector, Lookup and the dungeon journal. Prints every Lua error."""
import os
import pathlib
import re
import sys

import lupa.lua51 as lua51

HERE = pathlib.Path(__file__).resolve().parent
DIST = pathlib.Path(sys.argv[1]).resolve()
# 1.8.2 (mejora 2): BANCO_JUNTADO=1 corre con los archivos de cada addon juntos en uno, como van al juego
# (tools/juntar.py): una copia de DIST en una carpeta temporal, que se borra al terminar.
if os.environ.get("BANCO_JUNTADO") not in (None, "", "0"):
    import atexit
    import shutil
    import tempfile
    sys.path.insert(0, str(HERE.parent))
    import juntar
    _JUNTOS = pathlib.Path(tempfile.mkdtemp(prefix="alfa_banco_juntos_"))
    juntar.juntar(DIST, _JUNTOS)
    DIST = _JUNTOS
    atexit.register(shutil.rmtree, _JUNTOS, True)
ADDONS = sys.argv[2].split(",") if len(sys.argv) > 2 else ["Alfa"]
SCRIPT = (HERE / (sys.argv[3] if len(sys.argv) > 3 else "drive.lua")).read_text(encoding="utf-8")


def files_of(folder: pathlib.Path) -> list:
    toc = next(folder.glob("*.toc"))
    out = []

    def from_xml(xml: pathlib.Path):
        text = re.sub(r"<!--.*?-->", "", xml.read_text(encoding="utf-8", errors="replace"), flags=re.S)
        for rel in re.findall(r'<(?:Script|Include)\s+file="([^"]+)"', text):
            p = xml.parent / rel.replace("\\", "/")
            from_xml(p) if p.suffix.lower() == ".xml" else out.append(p)

    for line in toc.read_text(encoding="utf-8", errors="replace").replace("\r\n", "\n").split("\n"):
        l = line.strip()
        if not l or l.startswith("#"):
            continue
        p = folder / l.replace("\\", "/")
        from_xml(p) if p.suffix.lower() == ".xml" else out.append(p)
    return out


def toc_meta(folder: pathlib.Path) -> dict:
    toc = next(folder.glob("*.toc"))
    meta = {}
    for line in toc.read_text(encoding="utf-8", errors="replace").splitlines():
        m = re.match(r"##\s*([^:]+):\s*(.*)", line)
        if m:
            meta[m.group(1).strip()] = m.group(2).strip()
    return meta


def reloj_de_trabajo():
    """1.7.2 (punto 49): el reloj del banco mide lo que este proceso TRABAJA, no lo que espera su turno.
    -> fn() -> segundos, o None si aquí no se puede (entonces sigue el de siempre).

    Los topes («el peor cuadro, 16 ms») se medían con el reloj de la pared: con un juego abierto u otras
    escenas a la vez, Windows quita el procesador a media cuenta y la espera se cobraba a Alfa. Los ciclos del
    hilo (QueryThreadCycleTime) solo corren mientras el hilo corre, y entre la frecuencia fija del contador dan
    los mismos milisegundos que la pared con la PC libre: los topes son los mismos y, si Alfa hace más trabajo,
    suben igual. BANCO_RELOJ=pared: el de antes."""
    if os.environ.get("BANCO_RELOJ") == "pared":
        return None
    import time
    if os.name != "nt":
        return getattr(time, "thread_time", None)
    try:
        import ctypes
        import winreg
        k = ctypes.windll.kernel32
        k.GetCurrentThread.restype = ctypes.c_void_p
        k.QueryThreadCycleTime.argtypes = [ctypes.c_void_p, ctypes.POINTER(ctypes.c_ulonglong)]
        hilo, n = k.GetCurrentThread(), ctypes.c_ulonglong()
        donde, leer = ctypes.byref(n), k.QueryThreadCycleTime
        if not leer(hilo, donde):
            return None
        with winreg.OpenKey(winreg.HKEY_LOCAL_MACHINE, r"HARDWARE\DESCRIPTION\System\CentralProcessor\0") as c:
            por_segundo = float(winreg.QueryValueEx(c, "~MHz")[0]) * 1e6
        # La frecuencia de verdad: el tramo de 1 ms que nadie interrumpió (los interrumpidos dan menos).
        for _ in range(8):
            leer(hilo, donde)
            c0, t0 = n.value, time.perf_counter()
            while time.perf_counter() - t0 < 0.001:
                pass
            leer(hilo, donde)
            por_segundo = max(por_segundo, (n.value - c0) / (time.perf_counter() - t0))
    except (OSError, AttributeError, ImportError):
        return None
    # BANCO_RELOJ_X=2 (1.7.3): el reloj al doble, para ver los topes de «N ms por cuadro» como en el juego (que tarda ~2 veces más)
    factor = float(os.environ.get("BANCO_RELOJ_X") or 1) / por_segundo

    def reloj():
        leer(hilo, donde)
        return n.value * factor
    return reloj


def main_una() -> int:
    lua = lua51.LuaRuntime(unpack_returned_tuples=True)
    reloj = reloj_de_trabajo()
    if reloj:
        lua.globals().os.clock = reloj  # (antes de mock.lua: PERFIL_RELOJ y debugprofilestop salen de aquí)
    named = lua.eval("function(src, name) local f, e = loadstring(src, '@' .. name) if not f then error(e) end return f() end")
    # 1.7.9 (candado): BANCO_ATASCO_S=n: si la escena pasa de n segundos, dice UNA vez en qué línea va («ATASCO: ...») y sigue;
    # tools/prueba.py lo enseña al cortarla. El gancho va en cada corrutina (en Lua 5.1 cada una tiene el suyo).
    atasco = float(os.environ.get("BANCO_ATASCO_S") or 0)
    if atasco > 0:
        import time as _reloj
        fin = _reloj.time() + atasco
        lua.eval("""function(paso, decir)
          local sethook, traza, dicho = debug.sethook, debug.traceback, false
          local function gancho()
            if not dicho and paso() then dicho = true; decir(traza("", 2)) end
          end
          sethook(gancho, "", 5000000)
          local crear = coroutine.create
          coroutine.create = function(fn) local co = crear(fn); if not dicho then sethook(co, gancho, "", 5000000) end return co end
        end""")(lambda: _reloj.time() > fin,
                lambda t: print("ATASCO: " + " < ".join(x.strip() for x in str(t).splitlines()[1:] if x.strip() and "stack traceback" not in x)[:1500], flush=True))
    # 1.9.0 (batería): BANCO_COBERTURA=<archivo.json> anota qué líneas de cada archivo de Alfa corrieron (gancho de líneas de Lua,
    # también en cada corrutina) y al terminar las guarda ahí, juntándolas con lo que ya hubiera (varias escenas, un solo archivo).
    # Es lento (de 3 a 6 veces): solo lo prende tools/bateria.py y tools/cobertura.py. Reemplaza al gancho del ATASCO.
    if os.environ.get("BANCO_COBERTURA"):
        lua.eval("""function()
          local sethook, getinfo = debug.sethook, debug.getinfo
          COBERTURA = {}
          local C = COBERTURA
          -- 1.9.1 (45): se recuerda de qué archivo es cada función (preguntar el texto en cada línea era lo caro).
          local de = setmetatable({}, { __mode = "k" })
          local function gancho(_, linea)
            local f = getinfo(2, "f").func
            local t = de[f]
            if t == nil then
              local s = getinfo(2, "S").source
              t = false
              if s and s:sub(2, 5) == "Alfa" then t = C[s] if not t then t = {} C[s] = t end end
              de[f] = t
            end
            if t then t[linea] = true end
          end
          sethook(gancho, "l")
          local crear = coroutine.create
          coroutine.create = function(fn) local co = crear(fn); sethook(co, gancho, "l"); return co end
        end""")()
    named((HERE / "mock.lua").read_text(encoding="utf-8"), "mock.lua")
    named((HERE / "api.lua").read_text(encoding="utf-8"), "api.lua")
    named((HERE / "dump.lua").read_text(encoding="utf-8"), "dump.lua")
    named((HERE / "raton.lua").read_text(encoding="utf-8"), "raton.lua")  # 1.4.1: el barrido del ratón
    named((HERE / "nunca.lua").read_text(encoding="utf-8"), "nunca.lua")  # 1.8.3 (48): lo que nunca debe pasar
    named((HERE / "comun.lua").read_text(encoding="utf-8"), "comun.lua")  # 1.4.1: PASO, REVISA, PRUEBA_ENTRAR...
    # 1.7.7 (B-3): el chat del juego (ventanas, FCF_*, filtros, menú de la pestaña); solo se prende con BANCO_CHAT=1.
    if (HERE / "chat.lua").exists():
        named((HERE / "chat.lua").read_text(encoding="utf-8"), "chat.lua")
    # 1.7.7 (B-5, frente G): la banda (clases, GUID y grupos por unidad); los 9 colores de clase de verdad solo con BANCO_CLASES=1.
    if (HERE / "banda.lua").exists():
        named((HERE / "banda.lua").read_text(encoding="utf-8"), "banda.lua")
    g = lua.globals()
    # 1.5.0 (barrido tras el juego real): el juego fiel (fiel.lua, docs/notas-1.5.0/banco-vs-juego.md).
    # Con BANCO_FIEL=1, antes de cargarlo, los mapas medidos en el juego y los anchos de las letras.
    if (HERE / "fiel.lua").exists():
        if os.environ.get("BANCO_FIEL") not in (None, "", "0"):
            sys.path.insert(0, str(HERE))
            import fiel_datos
            fiel_datos.datos_fieles(lua, g, DIST)
        named((HERE / "fiel.lua").read_text(encoding="utf-8"), "fiel.lua")
    for name in ADDONS:
        folder = DIST / name
        meta = lua.table()
        for k, v in toc_meta(folder).items():
            meta[k] = v
        g.ADDON_META[name] = meta
    load = g.LOAD_FILE
    # 1.7.8 (guardianes, ficha 2): BANCO_COMPARA_SECRETOS=1 cambia `a ~= ""` y compañía por __CMP (api.lua),
    # que truena con un secreto como el juego (tools/banco/compara.py). Sin ella, el código va tal cual.
    if os.environ.get("BANCO_COMPARA_SECRETOS") not in (None, "", "0"):
        sys.path.insert(0, str(HERE))
        import compara
        comparar = compara.reescribir_bytes
    else:
        def comparar(src):
            return src
    g.PERFIL_ON = bool(os.environ.get("BANCO_PERFIL"))
    if g.PERFIL_ON:
        import time
        g.PERFIL_RELOJ = reloj or time.perf_counter
    # 1.4.0: las tablas y funciones del banco, tomadas una vez (una carga a
    # pedido desde una corrutina va por BANCO_CARGAR de api.lua: ver abajo).
    LOADED, META, NS_OF, FIRE_EVENT = g.LOADED, g.ADDON_META, g.NS_OF, g.FIRE_EVENT

    def load_addon(name):
        folder = DIST / name
        if LOADED[name]:
            return True
        if not folder.is_dir():
            return False
        if not META[name]:
            meta = lua.table()
            for k, v in toc_meta(folder).items():
                meta[k] = v
            META[name] = meta
        LOADED[name] = True
        ns = NS_OF(name)
        for f in files_of(folder):
            src = f.read_bytes()
            if src[:3] == bytes([0xEF, 0xBB, 0xBF]):
                src = src[3:]
            load(str(f.relative_to(DIST)), comparar(src), name, ns)
        # 1.5.8 (banco, analisis-guardado.md C): como el juego, las variables guardadas de ESTE addon
        # llegan después de sus archivos y antes de su ADDON_LOADED.
        if pendientes[0] is not None:
            poner_guardadas(name)
        FIRE_EVENT("ADDON_LOADED", name)
        return True

    # 1.5.8 (banco): las variables guardadas como el juego. pendientes[0] = lo leído de BANCO_GUARDADAS
    # (sin tocar _G); nacidas = las que un archivo creó mientras cargaba su addon (con su traza).
    pendientes = [None]
    nacidas = {}
    # Una variable guardada que un archivo crea mientras carga y que el juego luego reemplaza por lo
    # guardado: lo que se escribió en la de antes se pierde. Aceptadas (con razón):
    NACEN_ACEPTADAS = {
        # Arrow.PL.poner() lee nav.placasPos al cargar (motor/Alfa/Nav/Arrow.lua) y la base hace una
        # AlfaDB provisional (Base/Ajustes.lua); B.EsLaHecha la distingue y Arrow:OnSettings la vuelve a leer.
        "AlfaDB": "la AlfaDB provisional de Base/Ajustes.lua (solo lectura, B.EsLaHecha)",
    }

    def poner_guardadas(name):
        meta = META[name]
        for campo in ("SavedVariables", "SavedVariablesPerCharacter"):
            for n in str((meta[campo] if meta else None) or "").split(","):
                n = n.strip()
                if not n:
                    continue
                antes = lua_rawget(g, n)
                if antes is not None and n in nacidas and n not in NACEN_ACEPTADAS:
                    print("ERROR GUARDADA NACE: %s nace mientras cargan los archivos de %s y el juego la reemplaza por "
                          "lo guardado (lo que se escriba en la de antes se pierde): %s" % (n, name, nacidas[n][:600]))
                v = pendientes[0][n]
                if v is not None:
                    lua_rawset(g, n, v)

    lua_rawget = lua.eval("rawget")
    lua_rawset = lua.eval("rawset")

    g.PY_LOAD_ADDON = load_addon

    # 1.4.0 (revisión): las carpetas que están en el dist aunque no se carguen
    # (los paquetes a pedido): existen y están encendidas, como en el juego.
    # -> "" si no existe; "1" si es a pedido; "0" si no.
    def addon_exists(name):
        folder = DIST / str(name)
        if not folder.is_dir() or not any(folder.glob("*.toc")):
            return ""
        return "1" if toc_meta(folder).get("LoadOnDemand", "") == "1" else "0"

    g.PY_ADDON_EXISTS = addon_exists

    # 1.4.0: lo mismo, sin tocar Lua desde Python (para cargar desde una
    # corrutina: ver BANCO_CARGAR en api.lua). -> bytes: los metadatos del toc
    # (clave\x01valor, separados con \x02), y cada archivo como
    # <largo>:<ruta><largo>:<fuente> (la fuente del Codex trae cualquier byte).
    # b"" si no existe.
    def addon_files(name):
        folder = DIST / name
        if not folder.is_dir():
            return b""
        meta = b"\x02".join(k.encode("utf-8") + b"\x01" + v.encode("utf-8") for k, v in toc_meta(folder).items())
        out = [str(len(meta)).encode() + b":" + meta]
        for f in files_of(folder):
            src = f.read_bytes()
            if src[:3] == bytes([0xEF, 0xBB, 0xBF]):
                src = src[3:]
            src = comparar(src)
            ruta = str(f.relative_to(DIST)).encode("utf-8")
            out.append(str(len(ruta)).encode() + b":" + ruta + str(len(src)).encode() + b":" + src)
        return b"".join(out)

    g.PY_ADDON_FILES = addon_files
    # Variables guardadas entre dos corridas (prueba_ajustes.lua, 1.1.9): con
    # BANCO_GUARDADAS, se cargan y se escriben al final, como al salir o con /reload.
    # 1.5.8 (banco, analisis-guardado.md C): como el juego, las de cada addon llegan después de
    # SUS archivos y antes de su ADDON_LOADED (antes: todas antes de cargar nada). Una variable
    # guardada que nace mientras cargan los archivos sale como ERROR GUARDADA NACE (salvo las
    # aceptadas). BANCO_GUARDADAS_ANTES=1: el orden de antes (para comparar).
    guardadas = os.environ.get("BANCO_GUARDADAS")
    nombres_guardados = []
    for name in ADDONS:
        meta = META[name]
        for campo in ("SavedVariables", "SavedVariablesPerCharacter"):
            for n in str((meta[campo] if meta else None) or "").split(","):
                if n.strip():
                    nombres_guardados.append(n.strip())
    if guardadas and pathlib.Path(guardadas).exists():
        # (el archivo se corre en el juego simulado, como siempre: casos137c mete ahí código que corre antes
        # de los addons, BANCO_CASO y sus ganchos; luego las variables guardadas se apartan hasta su addon)
        named(pathlib.Path(guardadas).read_text(encoding="utf-8"), "guardadas.lua")
        if os.environ.get("BANCO_GUARDADAS_ANTES") in (None, "", "0"):
            pend = lua.table()
            for n in nombres_guardados:
                v = lua_rawget(g, n)
                if v is not None:
                    pend[n] = v
                    lua_rawset(g, n, None)
            pendientes[0] = pend
    if pendientes[0] is not None:
        # (quién crea una variable guardada mientras cargan los archivos: su traza)
        mira = lua.table()
        for n in nombres_guardados:
            mira[n] = True
        anotar_nacida = lambda n, traza: nacidas.__setitem__(str(n), str(traza))
        lua.eval('''function(mira, anotar)
          local mt = getmetatable(_G) or {}
          local previo = mt.__newindex
          mt.__newindex = function(t, k, v)
            if mira[k] then
              mira[k] = nil
              anotar(k, (debug.traceback("", 2):gsub("\\n%s*", " | ")))
            end
            if previo then return previo(t, k, v) end
            rawset(t, k, v)
          end
          setmetatable(_G, mt)
        end''')(mira, anotar_nacida)
    for name in ADDONS:
        load_addon(name)
    # 1.5.0 (oleada 3, D): sin Polestar en el build, las escenas viejas encuentran su «Alfa» en lo propio.
    if not (DIST / "Alfa_Codex").is_dir() and (HERE / "puente_sin_polestar.lua").exists():
        named((HERE / "puente_sin_polestar.lua").read_text(encoding="utf-8"), "puente_sin_polestar.lua")
    # 1.5.0 (paquete 5): lo que las pruebas viejas le ponen al Nav del motor, también a N.Viaje.
    if (HERE / "puente150.lua").exists():
        named((HERE / "puente150.lua").read_text(encoding="utf-8"), "puente150.lua")
    # 1.5.0 (oleada 3, B): los marcos de los mapas para N.Cliente (los de tools/mapas.json si
    # existe; si no, unos inventados para el banco, marcados como tales: tools/banco/marcos.lua).
    if (HERE / "marcos.lua").exists():
        mapas_json = HERE.parent / "mapas.json"
        if mapas_json.exists():
            import json
            marcos = json.loads(mapas_json.read_text(encoding="utf-8")).get("marcos") or {}
            t = lua.table()
            for k, m in marcos.items():
                if all(x in m for x in ("c", "top", "bottom", "left", "right")):
                    t[int(k)] = lua.table(**{x: m[x] for x in ("c", "top", "bottom", "left", "right")})
            g.BANCO_MAPAS_MARCOS = t
        named((HERE / "marcos.lua").read_text(encoding="utf-8"), "marcos.lua")
    # 1.5.0 (oleada 3, C): lo que las pruebas viejas de Rutas le ponen al motor, también a lo propio.
    if (HERE / "puente150_rutas.lua").exists():
        named((HERE / "puente150_rutas.lua").read_text(encoding="utf-8"), "puente150_rutas.lua")
    # 1.5.0 (C73): la vuelta de esta corrida (BANCO_RECARGA), para la escena.

    g.BANCO_FASE_RECARGA = int(os.environ.get("BANCO_VUELTA") or 0)
    g.BANCO_VUELTAS = int(os.environ.get("BANCO_RECARGA") or 0)
    named(SCRIPT, 'drive.lua')
    if guardadas:
        # Como al salir o con /reload: el juego avisa antes de escribir lo guardado.
        if os.environ.get("BANCO_RECARGA"):
            FIRE_EVENT("PLAYER_LOGOUT")
        nombres = []
        for name in ADDONS:
            meta = g.ADDON_META[name]
            for campo in ("SavedVariables", "SavedVariablesPerCharacter"):
                for n in str((meta[campo] if meta else None) or "").split(","):
                    if n.strip():
                        nombres.append(n.strip())
        # 1.5.8 (banco, analisis-guardado.md B): lo que el juego no puede guardar (una función, un
        # marco o un valor secreto (userdata), un ciclo, una clave que no es texto ni número, NaN o
        # infinito) ya no se tira callado: sale como ERROR GUARDADO NO SERIALIZABLE con su ruta.
        volcar = lua.eval('''function(nombres)
          local out, visto, malos = {}, {}, {}
          local function mal(ruta, que) if #malos < 40 then malos[#malos + 1] = ruta .. " (" .. que .. ")" end end
          local function val(v, sangria, ruta)
            local t = type(v)
            if t == "string" then return string.format("%q", v) end
            if t == "boolean" then return tostring(v) end
            if t == "number" then
              if v ~= v or v == math.huge or v == -math.huge then mal(ruta, "número " .. tostring(v)) return "nil" end
              return tostring(v)
            end
            if t ~= "table" then mal(ruta, t) return "nil" end
            if visto[v] then mal(ruta, "ciclo") return "nil" end
            visto[v] = true
            local partes = {}
            for k, x in pairs(v) do
              local tk = type(k)
              local sub = ruta .. "." .. tostring(k)
              if tk == "string" or (tk == "number" and k == k and k ~= math.huge and k ~= -math.huge) then
                local tx = type(x)
                if tx == "function" or tx == "userdata" or tx == "thread" then
                  mal(sub, tx)
                else
                  local clave = tk == "string" and string.format("[%q]", k) or ("[" .. tostring(k) .. "]")
                  partes[#partes + 1] = sangria .. "  " .. clave .. " = " .. val(x, sangria .. "  ", sub) .. ","
                end
              else
                mal(sub, "clave " .. tk)
              end
            end
            visto[v] = nil
            return "{\\n" .. table.concat(partes, "\\n") .. "\\n" .. sangria .. "}"
          end
          for i = 1, #nombres do
            local n = nombres[i]
            if rawget(_G, n) ~= nil then out[#out + 1] = n .. " = " .. val(rawget(_G, n), "", n) end
          end
          return table.concat(out, "\\n"), malos
        end''')
        tabla = lua.table()
        for i, n in enumerate(nombres, 1):
            tabla[i] = n
        texto, malos = volcar(tabla)
        pathlib.Path(guardadas).write_text(texto, encoding="utf-8")
        for i in range(1, len(malos) + 1):
            print("ERROR GUARDADO NO SERIALIZABLE %s" % malos[i])
    snaps = g.SNAPSHOTS
    if snaps:
        sys.path.insert(0, str(HERE))
        import render
        fonts = DIST / "Alfa" / "Media" / "Fonts"
        # 1.3.9: BANCO_CAPTURAS=<carpeta> deja las capturas ahí (tools/regresion.py).
        destino = pathlib.Path(os.environ["BANCO_CAPTURAS"]) if os.environ.get("BANCO_CAPTURAS") else HERE
        destino.mkdir(parents=True, exist_ok=True)
        g.SNAP_UTF8()  # 1.4.1: los textos con bytes rotos, como ERROR
        # 1.7.0 (A4, carteles): BANCO_FOTO_ESCALA=2 pinta más grande (de fábrica 1,25, como siempre);
        # BANCO_FOTO_BOTONES=1 deja foto-<captura>.json con la versión, los números de versión que dice
        # y dónde quedó cada botón en la imagen (tools/cartel.py pone ahí su globo; tools/galeria.py
        # sabe qué capturas son viejas).
        escala_foto = float(os.environ.get("BANCO_FOTO_ESCALA") or 1.25)
        foto_meta = bool(os.environ.get("BANCO_FOTO_BOTONES"))
        version_build = ""
        if foto_meta:
            import re as _re
            toc = DIST / "Alfa" / "Alfa.toc"
            mv = _re.search(r"##\s*Version:\s*(\S+)", toc.read_text(encoding="utf-8", errors="replace")) if toc.exists() else None
            version_build = mv.group(1) if mv else ""
        for name, snap in snaps.items():
            entries = [dict(e.items()) for e in snap.entries.values()]
            rect = (snap.l, snap.b, snap.w, snap.h)
            out = destino / ("shot-%s.png" % name)
            render.render(entries, rect, out, fonts, escala_foto)
            if foto_meta:
                import json as _json
                import re as _re
                import time as _time
                l0, b0, w0, h0 = rect
                botones = []
                lista = g.FOTO_BOTONES(snap.entries)
                for bt in (lista.values() if lista else []):
                    x0 = (bt.l - l0) * escala_foto
                    y0 = (b0 + h0 - (bt.b + bt.h)) * escala_foto
                    texto = _re.sub(r"\|c[0-9a-fA-F]{8}|\|r|\|T[^|]*\|t|\|A[^|]*\|a", "", str(bt.texto or "")).strip()
                    botones.append({"nombre": bt.nombre, "texto": texto or None, "uso": bt.uso,
                                    "caja": [round(x0), round(y0), round(x0 + bt.w * escala_foto), round(y0 + bt.h * escala_foto)]})
                textos = " ".join(str(e.get("text") or "") for e in entries if e.get("kind") == "FontString")
                versiones = sorted(set(_re.findall(r"(?<![\d.])(\d+\.\d+\.\d+)(?![\d.])", textos)))
                (destino / ("foto-%s.json" % name)).write_text(_json.dumps({
                    "captura": out.name, "escena": pathlib.Path(sys.argv[3]).name if len(sys.argv) > 3 else "",
                    "version": version_build, "fecha": _time.strftime("%Y-%m-%d %H:%M"), "escala": escala_foto,
                    "tamano": [round(w0 * escala_foto), round(h0 * escala_foto)], "versiones_en_texto": versiones,
                    "botones": botones}, ensure_ascii=False, indent=1), encoding="utf-8")
            if os.environ.get('BANCO_VOLCAR'):
                import json
                (destino / ('shot-%s.json' % name)).write_text(json.dumps({"rect": rect, "entries": [{k: (dict(v.items()) if hasattr(v, 'items') else v) for k, v in e.items()} for e in entries]} if os.environ.get("BANCO_CAPTURAS") else [{k: (dict(v.items()) if hasattr(v, 'items') else v) for k, v in e.items()} for e in entries], default=str), encoding='utf-8')
            print("PNG", out)
        for vista, texto, por in render.CORTES:
            print("CORTADO %s (%s): %s" % (vista, por, texto))
        if render.CORTES:
            print("cortados:", len(render.CORTES))
        for vista, texto in render.SALEN:
            print("SALE %s: %s" % (vista, texto))
    errs = list(g.ERRORS.values())
    seen = {}
    for e in errs:
        k = str(e).split("\n")[0]
        seen[k] = seen.get(k, 0) + 1
    shown = set()
    for e in errs:
        k = str(e).split("\n")[0]
        if k in shown:
            continue
        shown.add(k)
        print("ERROR x%d %s" % (seen[k], e))
    print("errors:", len(errs))
    # 1.9.0 (batería): la cobertura de líneas de esta corrida, juntada con la de las otras (BANCO_COBERTURA=<archivo.json>)
    if os.environ.get("BANCO_COBERTURA"):
        try:
            import json as _json
            ruta = pathlib.Path(os.environ["BANCO_COBERTURA"])
            antes = _json.loads(ruta.read_text(encoding="utf-8")) if ruta.exists() else {}
            tabla = lua_rawget(g, "COBERTURA")
            for fuente, lineas in (tabla.items() if tabla is not None else []):
                clave = str(fuente).lstrip("@").replace("\\", "/")
                viejas = set(antes.get(clave, []))
                viejas.update(int(k) for k in lineas.keys())
                antes[clave] = sorted(viejas)
            ruta.write_text(_json.dumps(antes), encoding="utf-8", newline="\n")
        except Exception as e:  # noqa: BLE001 (la cobertura nunca tumba una escena)
            print("COBERTURA: no se pudo guardar:", e)
    return 1 if errs else 0


def main() -> int:
    """1.5.0 (C73): BANCO_RECARGA=n corre la escena n veces en procesos de Lua
    nuevos, con las variables guardadas de la vuelta anterior (como un /reload:
    PLAYER_LOGOUT, se escribe lo guardado, se cargan otra vez todos los módulos).
    La escena sabe en qué vuelta va por BANCO_FASE_RECARGA (1..n). Sin ella, una vez."""
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    try:
        vueltas = int(os.environ.get("BANCO_RECARGA") or 0)
    except ValueError:
        vueltas = 0
    if vueltas <= 1:
        return main_una()
    import tempfile
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_recarga_"))
    archivo = carpeta / "guardadas.lua"
    antes = {k: os.environ.get(k) for k in ("BANCO_GUARDADAS", "BANCO_VUELTA")}
    malo = 0
    try:
        os.environ["BANCO_GUARDADAS"] = str(archivo)
        for vuelta in range(1, vueltas + 1):
            os.environ["BANCO_VUELTA"] = str(vuelta)
            print("BANCO_RECARGA: vuelta %d de %d" % (vuelta, vueltas))
            malo = main_una() or malo
    finally:
        for k, v in antes.items():
            if v is None:
                os.environ.pop(k, None)
            else:
                os.environ[k] = v
        import shutil
        shutil.rmtree(carpeta, ignore_errors=True)
    return malo


if __name__ == "__main__":
    sys.exit(main())
