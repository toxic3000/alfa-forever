"""Pruebas de tools/leer_juego.py con archivos guardados de mentira (1.7.2, puntos 47 y 48).

Uso (desde la raíz):
  python -I -X utf8 tools/prueba_leer_juego.py      corre los casos; código 1 si alguno falla

Revisa que el resumen diga los números que hay en el archivo (experiencia y oro por hora, errores de tu versión,
tirones, memoria, días medidos, botones), que ningún nombre de jugador salga escrito, que no escriba nada y que
aguante un archivo vacío, a medio escribir, de otra versión o con campos de otra forma, y las cuentas viejas del
banco (tools/banco/cuentas). tools/prueba.py lo corre (línea LEER_JUEGO.PY).
"""
from __future__ import annotations

import datetime
import pathlib
import re
import shutil
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import leer_juego as lj  # noqa: E402

RAIZ = pathlib.Path(__file__).resolve().parent.parent


def hora(d: int, h: int, m: int = 0) -> int:
    return int(datetime.datetime(2026, 12, d, h, m).timestamp())


def lua(v) -> str:
    """Como escribe el juego sus variables guardadas."""
    if isinstance(v, dict):
        return "{\n" + "".join(f"[{lua(k)}] = {lua(x)},\n" for k, x in v.items()) + "}"
    if isinstance(v, list):
        return "{\n" + "".join(lua(x) + ",\n" for x in v) + "}"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return '"' + v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
    return repr(v)


CUENTA = {
    "medidas": {"entradas": [
        {"v": "1.6.1", "f": "09/12 20:04", "sesion": 3600, "mem": 60000, "memFin": 61000, "tarea": 33.3, "tareaDe": "Alfa_Rutas/Tareas.lua:75",
         "tirones": [{"ms": 281, "s": 128, "de": "Alfa"}], "entrada": {"pk": 214.2}},
        {"v": "1.7.1", "f": "11/12 20:05", "sesion": 5400, "mem": 51200, "memFin": 71680, "tarea": 20, "tareaP": 16.5,
         "tareaDe": "Alfa_Rutas/Tareas.lua «hacer:mirar»", "memA": {"Nucleo": 9216, "Alfa": 6000}, "memFinA": {"Nucleo": 19456, "Alfa": 6100},
         "tirones": [{"ms": 55, "clic": "AlfaOptions", "pag": "rutas"}, {"ms": 39, "q": "tarea x", "qm": 30}], "tironesE": [{"ms": 153, "q": "PLAYER_ENTERING_WORLD #61", "qm": 61}],
         # 1.7.9 (17 y 26): la memoria barata de todos los addons y lo que tardó cada addon en cargar
         "serieL": ["1;81920", "6;83968", "11;86016"], "cargaA": {"Rutas": 1180.6, "Guias": 2400, "Nucleo": 610, "Alfa": 240}}],
        # 1.7.8 (ficha 9): la sonda de secretos de las mazmorras (un lugar con un nombre colado no se escribe)
        "secretosV": "1.7.8", "secretos": [{"d": "Alfa_Nucleo/DatosPropios.lua:3646", "c": 0, "n": 19, "v": "1.7.8"},
                                          {"d": "Alfa_Mazmorras/EnVivo.lua:118", "c": 1, "n": 3, "v": "1.7.8"},
                                          {"d": "Korgan Pieldeoso", "c": 0, "n": 1, "v": "1.7.8"}]},
    "errores": {"lista": [{"msg": "Alfa_X/a.lua:1: viejo", "n": 4, "v": "1.3.7", "t": hora(1, 12)},
                          {"msg": "Alfa_Y/b.lua:9: nuevo con Korgan Pieldeoso", "n": 2, "v": "1.7.1", "t": hora(11, 21)}],
                "bloqueos": [], "silencio": []},
    "confirmar": {"pv": {"comercio.comision": {"e": "si", "d": "Comisión de 5.0 %", "t": hora(11, 20), "v": "1.7.1"}}},
    "inicio": {"ficha": {"Lobezno-Reino Secreto": {"nombre": "Lobezno", "reino": "Reino Secreto", "clase": "WARRIOR", "nivel": 37, "faccion": "Alliance"}}},
    "manada": {"primeraCaza": {"korgan pieldeoso": {"t": 1}}, "companeros": {"Yukita Zol": {"n": 3}}},
    "nucleo": {"uso": {"desde": hora(10, 17), "v": "1.7.0", "entradas": 3, "aperturas": 12, "p": {
        "rutas": {"n": 9, "t": hora(11, 20), "b": {"Ahogar las penas": {"n": 3, "t": hora(11, 20)}, "Entrega de zumo": {"n": 1}, "Entregar lo listo": {"n": 2},
                                                   "Misiones cerca": {"n": 0}}},
        "manada": {"n": 2, "t": hora(11, 20), "b": {"Seguir a Korgan": {"n": 1, "t": hora(11, 20)}, "Korgan Pieldeoso": {"n": 2}, "Abrir mi guarida": {"n": 0}}}}}},
}
PERSONAJE = {
    "inicio": {"camino": {"dias": {"20261209": {"seg": 3600, "xp": 9000}, "20261210": {"seg": 1800, "xp": 2000}, "20261211": {"seg": 7200, "xp": 8000}}},
               "sesiones": [{"inicio": hora(10, 18), "fin": hora(10, 19), "dur": 3600, "ganado": 25000, "misiones": 2, "muertes": 1}],
               "actual": {"inicio": hora(11, 20), "visto": hora(11, 22), "ganado": 30000, "correo": 999999, "misiones": 5, "muertes": 0}},
    "mazmorras": {"historial": [{"quien": "Mistake Lothar", "id": 1}]},
    # (a mano: 12 000 + 8 000 de 25 000 = 80 %, dentro; 6 000 de 20 000 = 30 %, fuera; juntas, 26 000 de 45 000 = 58 %)
    "rutas": {"vueltasOro": [
        {"i": hora(10, 18), "f": hora(10, 19), "seg": 2400, "quieto": 600, "ganado": 12000, "guardado": 8000, "estimado": 25000, "calculo": 50000, "hecha": True, "compara": True, "corte": "hecha"},
        {"i": hora(11, 20), "f": hora(11, 21), "seg": 1800, "ganado": 6000, "guardado": 0, "estimado": 20000, "calculo": 45000, "hecha": True, "compara": True},
        {"i": hora(11, 22), "f": hora(11, 23), "seg": 300, "ganado": 500, "calculo": 45000, "corte": "pestana"},
        {"i": hora(11, 23), "calculo": 45000}]},
}


def correr() -> tuple[list, int]:
    fallas, casos = [], 0
    textos = lj.Textos(RAIZ)
    carpeta = pathlib.Path(tempfile.mkdtemp(prefix="alfa_leer_juego_"))

    def caso(que: str, bien, visto=""):
        nonlocal casos
        casos += 1
        if not bien:
            fallas.append(f"{que}{f' (dice: {str(visto)[:300]})' if visto != '' else ''}")

    def escribir(nombre: str, cuenta, bak=None, cortar: float | None = None, pj=None):
        d = carpeta / nombre
        ruta = d / "SavedVariables" / "Alfa_Nucleo.lua"
        ruta.parent.mkdir(parents=True)
        t = cuenta if isinstance(cuenta, str) else "\nAlfaNucleoDB = " + lua(cuenta) + "\n"
        ruta.write_text(t[:int(len(t) * cortar)] if cortar is not None else t, encoding="utf-8")
        if bak is not None:
            ruta.with_name("Alfa_Nucleo.lua.bak").write_text("\nAlfaNucleoDB = " + lua(bak) + "\n", encoding="utf-8")
        pjs = []
        if pj is not None:
            r = d / "91" / "Lobezno" / "SavedVariables" / "Alfa_Nucleo.lua"
            r.parent.mkdir(parents=True)
            r.write_text("\nAlfaNucleoCharDB = " + lua(pj) + "\n", encoding="utf-8")
            pjs = [r]
        return ruta, pjs

    def leer(ruta, pjs=(), detalle=False):
        try:
            l, ok = lj.informe(ruta, list(pjs), detalle, RAIZ, textos=textos)
            return "\n".join(l), ok
        except Exception as e:  # noqa: BLE001 (tronar es justo lo que no debe pasar)
            fallas.append(f"tronó con {ruta.parent.parent.name}: {type(e).__name__}: {e}")
            return "", None

    try:
        ruta, pjs = escribir("normal", CUENTA, pj=PERSONAJE)
        antes = {p: (p.stat().st_mtime_ns, p.read_bytes()) for p in carpeta.rglob("*") if p.is_file()}
        t, ok = leer(ruta, pjs)
        d, _ = leer(ruta, pjs, True)
        caso("lee lo normal", ok is True and "No se pudo leer" not in t, t)
        for dicho in ("Versión: 1.7.1.", "guerrero 37", "1 con la 1.6.1 (1 h 00 min); 1 con la 1.7.1 (1 h 30 min)",
                      "CON LA 1.7.1: 1 error", "De antes queda 1 (lo último, con la 1.3.7, el 01/12)",
                      "2 tirones guardados", "el más largo, 55 ms (al tocar la ventana de Alfa)", "Trabajo de fondo más largo: 16.5 ms",
                      "de 50.0 a 70.0 MB en 1 h 30 min; casi todo en Nucleo (de 9.0 a 19.0 MB)", "tirón más largo, 281 ms",
                      "11/12: 2 h 00 min · 8 000 de experiencia (4 000 por hora) · ganaste 3 de oro (1 de oro 50 de plata por hora) · 5 misiones, 0 muertes",
                      "10/12: 30 min · 2 000 de experiencia (4 000 por hora) · ganaste 2 de oro 50 de plata (2 de oro 50 de plata por hora)",
                      "SÍ: La comisión de la subasta", "2 días de juego medidos", "entraste 3 veces y abriste Alfa 12",
                      "Mis misiones 9, Mi manada 2", "un renglón de la lista (tus misiones) 4 (Mis misiones)", "un renglón de la lista 2 (Mi manada)",
                      "Entregar lo listo 2 (Mis misiones)",
                      "Vueltas de oro: 4 guardadas, 2 terminadas, 2 sirven para medir el cálculo.",
                      "En esas ganaste 58 % de lo que Alfa calculaba; 1 de 2 a ±30 %.",
                      "10/12 18:00: 40 min (10 min quieto), ganaste 1 de oro 20 de plata y apartaste 80 de plata para la subasta; Alfa calculaba 2 de oro 50 de plata; terminada.",
                      "11/12 22:00: 5 min, ganaste 5 de plata; la cerraste con la X.",
                      "11/12 23:00: sin su final guardado",
                      "Secretos vistos en mazmorras (con la 1.7.8): 3 lugares de Alfa; 2 fuera de pelea",
                      "Alfa_Nucleo/DatosPropios.lua:3646 · fuera de pelea · 19 veces", "Alfa_Mazmorras/EnVivo.lua:118 · en pelea · 3 veces",
                      # 1.7.9 (17, 20 y 26)
                      "Al abrir o tocar Alfa: 1 tirón, 1 sin causa", "en la página «Mis misiones»",
                      "Memoria de todos tus addons (cada 5 min, en la sesión de 1 h 30 min): 3 puntos, de 80.0 a 84.0 MB",
                      "Al entrar al juego (1 vez, 4 addons de Alfa medidos", "lo que más tarda, Guias 2400 ms (hasta 2400), Rutas 1181 ms"):
            caso(f"dice «{dicho}»", dicho in t, t if dicho == "Versión: 1.7.1." else "no lo dice")
        for nombre in ("Korgan", "Pieldeoso", "Yukita", "Mistake", "Lothar", "Lobezno", "Reino Secreto"):
            caso(f"no escribe el nombre «{nombre}»", nombre.lower() not in (t + d).lower(), next((l for l in (t + d).splitlines() if nombre.lower() in l.lower()), ""))
        caso("no escribe nombres de misiones", "Ahogar" not in t + d and "zumo" not in t + d)
        despues = {p: (p.stat().st_mtime_ns, p.read_bytes()) for p in carpeta.rglob("*") if p.is_file()}
        caso("no escribe ni toca ningún archivo", antes == despues)

        t, ok = leer(*escribir("vacio", "", bak=CUENTA))
        caso("vacío: lee la copia y lo dice", ok is True and "está vacío" in t and "leí la copia del juego" in t and "Versión: 1.7.1" in t, t)
        for i, parte in enumerate((0.02, 0.5, 0.97)):
            t, ok = leer(*escribir(f"medio{i}", CUENTA, bak=CUENTA, cortar=parte))
            caso(f"cortado al {parte:.0%}: lee la copia y lo dice", ok is True and "a medio escribir" in t and "leí la copia del juego" in t, t)
        t, ok = leer(*escribir("sincopia", CUENTA, cortar=0.5))
        caso("a medio escribir y sin copia: lo dice y sale con falla", ok is False and "a medio escribir" in t, t)
        t, ok = leer(*escribir("nada", ""))
        caso("vacío y sin copia: lo dice", ok is False and "está vacío" in t, t)
        t, ok = leer(carpeta / "noexiste" / "Alfa_Nucleo.lua")
        caso("sin archivo: lo dice", ok is False and "no existe" in t, t)
        t, ok = leer(*escribir("codigo", "AlfaNucleoDB = os.getenv('USERNAME')"))
        caso("un archivo con código no corre nada", ok is False, t)

        t, ok = leer(*escribir("vieja", {"errores": {"lista": []}, "manada": {}}))
        caso("de una versión vieja: lo que no trae se dice y no truena", ok is True and "Sin medidas guardadas" in t and "Nada contado todavía" in t
             and "No se pudo leer" not in t, t)
        raro = {"errores": "x", "medidas": {"entradas": 5}, "nucleo": {"uso": [1, 2]}, "confirmar": {"pv": [True]}, "aprende": 7, "inicio": {"ficha": [3]},
                "manada": True, "mazmorras": "no", "comercio": 1}
        t, ok = leer(*escribir("futura", raro, pj={"inicio": {"camino": {"dias": [1, {"seg": "mucho"}]}, "sesiones": "x", "actual": 4}, "rutas": 9}))
        caso("con campos de otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.9.8: qué fue cada venta y cuántas dejaron menos de 5 de plata; las de antes y las de la 1.9.8, aparte.
        ventas = [{"t": hora(10, 12), "k": "v", "n": "Cosa", "q": 1, "c": 300}, {"t": hora(10, 13), "k": "v", "n": "Cosa", "q": 1, "c": 900},
                  {"t": hora(20, 12), "k": "v", "n": "Cosa", "id": 7, "q": 9, "c": 2000}, {"t": hora(20, 13), "k": "c", "n": "Otra", "q": 1, "c": 100}]
        t, ok = leer(*escribir("ventas", {"medidas": {"versiones": {"1.9.8": {"n": 1, "s": 60, "t1": hora(19, 1)}}}}, pj={"comercio": {"semana": ventas}}))
        for dicho in ("Ventas en la subasta, 30 días: 3; Alfa sabe qué fueron 1 (33 %) y 1 dejaron menos de 5 de plata (33 %).",
                      "Desde la 1.9.8: 1; Alfa sabe qué fueron 1 (100 %) y 0 dejaron menos de 5 de plata (0 %)."):
            caso(f"dice «{dicho}»", ok is True and dicho in t, t)

        # 1.7.7: la sonda de las barras de acción (SondasJuego.lua).
        barras = {"errores": {"lista": []}, "sondas": {"barras": {"v": "1.7.7", "n": 40, "d": 2, "teclas": 1,
                  "ultima": {"cuando": "14/12 20:10", "esperada": 8, "boton": 7, "forma": 2, "pelea": True, "seguimientoOculto": True},
                  "ultimaTecla": {"cuando": "14/12 20:30", "tecla": "1", "accion": "CLICK AlfaPescaBoton:LeftButton", "de": "ACTIONBUTTON1"}}}}
        t, ok = leer(*escribir("barras", barras))
        for dicho in ("40 cambios mirados, 2 desfases y 1 pelea", "esperaba la página 8, la barra estaba en 7; actitud 2, en pelea, seguimiento del juego escondido",
                      "1 hacía «CLICK AlfaPescaBoton:LeftButton» en vez de ACTIONBUTTON1"):
            caso(f"barras: dice «{dicho}»", dicho in t, t)
        t, ok = leer(*escribir("barrasRaras", {"sondas": {"barras": {"n": "x", "ultima": 3}}}))
        caso("barras con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.7.7 (40): lo que hiciste con las mejoras de equipo (N.Equipo.Anotar).
        equipo = {"nucleo": {"uso": {"p": {"equipo.avisos": {"b": {"ofrecida": {"n": 4}, "puesta": {"n": 1}, "estano": {"n": 2}, "ignorada": {"n": 1}}}}}}}
        t, ok = leer(*escribir("equipo", equipo))
        for dicho in ("4 ofrecidas, 1 puesta, 2 «Esta no», 1 dejada pasar", "te pusiste el 25 %"):
            caso(f"equipo: dice «{dicho}»", dicho in t, t)
        t, ok = leer(*escribir("equipoRaro", {"nucleo": {"uso": {"p": {"equipo.avisos": {"b": {"ofrecida": "x"}}}}}}))
        caso("equipo con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.7.9 (79): por qué no se ofreció cada pieza nueva (N.Equipo.Decidir, builds.decisionEquipo).
        dec = {"builds": {"decisionEquipo": {"n": {"peor": 5, "sindatos": 3, "calma": 1}, "apagada": hora(10, 9),
                                             "l": [{"t": hora(12, 20), "id": 1, "q": "peor"}, {"t": hora(12, 21), "id": 2, "q": "sindatos"}]}}}
        t, ok = leer(*escribir("decision", {"nucleo": {"uso": {"p": {}}}}, pj=dec))
        for dicho in ("Piezas nuevas que llegaron: 9", "peor que lo que llevas 5", "el juego aún no daba sus datos 3",
                      "Ninguna se ofreció; lo que más pasó: peor que lo que llevas", "La última pieza: el juego aún no daba sus datos, 12/12 21:00",
                      "apagada desde el 10/12 09:00"):
            caso(f"decisión de equipo: dice «{dicho}»", dicho in t, t)
        t, ok = leer(*escribir("decisionRara", {"nucleo": {}}, pj={"builds": {"decisionEquipo": {"n": "x", "l": 3, "apagada": "y"}}}))
        caso("decisión de equipo con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.7.9 (36): lo que haces con la flecha (N.Uso, «flecha»), con sus nombres y lo que nunca tocas.
        flecha = {"nucleo": {"uso": {"p": {"flecha": {"n": 0, "b": {"menu": {"n": 3}, "clic": {"n": 7}, "mover": {"n": 0}}}}}}}
        t, ok = leer(*escribir("flecha", flecha))
        for dicho in ("La flecha: 2 de", "Clic en la flecha 7", "Menú de la flecha 3", "Sin tocar: ", "Mover la flecha"):
            caso(f"flecha: dice «{dicho}»", dicho in t, t)
        caso("flecha: no dice las claves", "menu 3" not in t and "clic 7" not in t, t)
        t, ok = leer(*escribir("flechaRara", {"nucleo": {"uso": {"p": {"flecha": {"b": {"menu": "x"}}}}}}))
        caso("flecha con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)
        # 1.8.0 (punto 11): cómo te llevó la flecha, de las medidas de cada sesión
        cam = {"nucleo": {"uso": {"p": {"flecha": {"b": {"menu": {"n": 1}}}}}},
               "medidas": {"entradas": [{"v": "1.8.0", "flecha": {"buscas": 12, "rebuscas": 3, "hallados": 10, "tiempoSuma": 14.0,
                                                                  "tiempoMax": 3.5, "atorado": 2, "atorado20": 1, "atoradoMax": 24,
                                                                  "cierres": 1, "otroPiso": 1, "porAquiNo": 1, "celdas": 9}},
                                        {"v": "1.8.0", "flecha": {"buscas": 3, "hallados": 3, "tiempoSuma": 1.0, "tiempoMax": 0.5}}]}}
        t, ok = leer(*escribir("flechaCamino", cam))
        for dicho in ("Por dónde te lleva (2 sesiones): pidió 15 caminos", "1.2 s en promedio, 3.5 s el peor", "volvió a buscar 3 veces",
                      "Atorado (10 s caminando sin avanzar): 2 veces, 1 de más de 20 s (lo más: 24 s)", "con «Por aquí no» 1", "9 celdas cerradas"):
            caso(f"flecha camino: dice «{dicho}»", dicho in t, t)
        caso("flecha camino sin partes (1.8.0): lo dice", "De ese tiempo: sin partes todavía" in t, t)
        # 1.8.1 (punto 15): el tiempo en partes (esperando el mapa a pie, en pelea, buscando)
        cam["medidas"]["entradas"].append({"v": "1.8.1", "flecha": {"buscas": 5, "hallados": 5, "tiempoSuma": 9.0, "tiempoMax": 7.0,
                                                                   "datosSuma": 6.4, "peleaSuma": 1.0, "buscaSuma": 1.6, "buscaMax": 0.9,
                                                                   "peorDatos": 5.5, "peorPelea": 1.0, "peorBusca": 0.5}})
        t, ok = leer(*escribir("flechaPartes", cam))
        for dicho in ("De ese tiempo (1 sesión con partes): 6.4 s esperando el mapa a pie, 1.0 s en pelea y 1.6 s buscando",
                      "(la búsqueda más larga: 0.9 s)", "El peor, 7.0 s: 5.5 esperando el mapa a pie, 1.0 en pelea y 0.5 buscando"):
            caso(f"flecha partes: dice «{dicho}»", dicho in t, t)
        # 1.8.6 (flecha, 3): de dónde a dónde no hubo camino
        cam["medidas"]["entradas"].append({"v": "1.8.6", "flecha": {"buscas": 4, "sinCamino": 3}, "sinCamino": [
            "1,8793,968,6743,-4695,sinCamino,2", "1,8791,970,6740,-4700,sinCamino,1", "0,-8805,515,-8610,364,lejos,1", "raro", "x,y,z,w,v,u,t"]})
        t, ok = leer(*escribir("flechaSinCaminoLugares", cam))
        for dicho in ("Sin camino a pie (2 lugares", "Kalimdor: de (8793, 968) a (6743, -4695), «sinCamino», 3 veces.",
                      "Reinos del Este: de (-8805, 515) a (-8610, 364), «lejos», 1 vez."):
            caso(f"flecha sin camino: dice «{dicho}»", dicho in t, t)
        caso("flecha sin camino: no truena con lo raro", ok is True and "No se pudo leer" not in t, t)
        t, ok = leer(*escribir("flechaSinCamino", flecha))
        caso("flecha sin medidas de camino: lo dice", "Por dónde te lleva: nada medido todavía" in t, t)
        # 1.9.1 (14): el tiempo prometido contra el real (Alfa.lua del personaje); lo dañado no cuenta
        caso("flecha tiempo sin medir: lo dice", "El tiempo que promete la flecha: nada medido todavía" in t, t)
        ruta, pjs = escribir("flechaTiempo", flecha, pj=PERSONAJE)
        pjs[0].with_name("Alfa.lua").write_text("\nAlfaCharDB = " + lua({"alfaViaje": {"cumple": [
            "pie,100,150,150", "pie,100,120,150", "montado,100,100,160", "x", "pie,0,0,0", 7]}}) + "\n", encoding="utf-8")
        t, ok = leer(ruta, pjs)
        for dicho in ("falló un 20 % en medio en 3 caminatas", "sin corregirse, un 33 %", "tardas 1.50 veces"):
            caso(f"flecha tiempo: dice «{dicho}»", dicho in t, t)
        t, ok = leer(*escribir("flechaCaminoRaro", {"medidas": {"entradas": [{"flecha": "x"}, {"flecha": {"buscas": "y"}}]}}))
        caso("flecha camino con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.7.9 (39): el mapa, por dónde abres Alfa, las búsquedas y los avisos (N.Uso), aparte de las páginas.
        aparte = {"nucleo": {"uso": {"p": {
            "mapa": {"n": 4, "b": {"capas": {"n": 3}, "mas": {"n": 0}, "juego · abierto": {"n": 9}, "capa · raros.zona": {"n": 2, "si": 1, "no": 1}}},
            "entradas": {"b": {"tecla": {"n": 5}, "minimapa": {"n": 2}}},
            "buscadores": {"b": {"ventana": {"n": 3}, "mapa": {"n": 1}}},
            "avisos": {"b": {"bolsas · llenas": {"n": 6, "solo": 5, "x": 1}, "ruta · entregar": {"n": 2, "toco": 2}}}}}}}
        t, ok = leer(*escribir("aparte", aparte))
        for dicho in ("abriste el de Alfa 4 veces y el del juego 9 veces", "Capas de Alfa 3", "raros.zona (prendida 1, apagada 1)",
                      "Sin tocar: ", "Acercar", "la tecla 5, el minimapa 2", "Nunca por: ", "la ventana de Alfa 3, la lupa del mapa 1",
                      "Sin usar: la Enciclopedia", "salieron 8 (2 distintos)", "se fueron solos 5", "bolsas · llenas 5 de 6",
                      "Los que más tocas: ruta · entregar 2 de 2"):
            caso(f"aparte: dice «{dicho}»", dicho in t, t)
        caso("aparte: el mapa y las entradas no salen entre las páginas", "entradas" not in t.split("Páginas que abres:")[-1].split("\n")[0], t)
        t, ok = leer(*escribir("aparteRaro", {"nucleo": {"uso": {"p": {"mapa": {"b": "x"}, "avisos": {"b": {"a": "x"}}, "entradas": 3}}}}))
        caso("aparte con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.7.9 (12, revisión): con la clave «guardado» solo el testigo es aviso del sistema; lo que el juego no puede
        # guardar (una función en lo guardado) es una falla de Alfa y se cuenta entre las fallas.
        caso("testigo de guardado: aviso del sistema", lj.aviso_del_sistema("guardado", "otro (-26228 s)") is True)
        caso("dato que no se guarda: es falla", lj.aviso_del_sistema("guardado", "funcion AlfaNucleoCharDB.x") is False)
        caso("dato que no se guarda (1.7.9): es falla", lj.aviso_del_sistema("guardado.datos", "funcion AlfaNucleoCharDB.x") is False)
        sil = [{"clave": "guardado", "msg": "funcion AlfaNucleoCharDB.x", "n": 1, "v": "1.7.9", "t": hora(14, 10)},
               {"clave": "guardado", "msg": "otro (-26228 s)", "n": 1, "v": "1.7.9", "t": hora(14, 11)}]
        t = "\n".join(lj.parte_errores({"errores": {"silencio": dict(enumerate(sil, 1))}}, "1.7.9", False))  # (lista de Lua: claves 1..n)
        caso("dato que no se guarda: cuenta 1 falla", "CON LA 1.7.9: 1 falla que Alfa atrapó sola." in t, t)
        caso("testigo de guardado: cuenta 1 aviso del sistema", "CON LA 1.7.9: 1 aviso del sistema." in t, t)

        # 1.9.4 (8): esta versión contra la anterior, con lo que guarda Alfa_Nucleo/MedidaVersion.lua.
        act = {"misiones": {"s": 7200, "x": 40000, "c": 20000}, "caza": {"s": 3600, "x": 9000, "c": 0},
               "viaje": {"s": 3600, "x": 0, "c": 0, "vu": 1800, "pi": 1500, "ci": 300}}
        nueva = {"n": 3, "s": 4 * 3600, "act": act, "xm": 49000, "d": 12250, "ca": 2, "ti": 8, "tm": 71, "me": 80 * 1024, "mc": 10 * 1024,
                 "fl": [10, 30, 20], "as": 9, "at": 4, "te": 3, "ta": 2, "sb": 12000}
        vieja = {"n": 5, "s": 5 * 3600, "re": True, "act": {"misiones": {"s": 3600, "x": 10000, "c": 0}}, "caS": 7200, "ca": 4}
        corta = {"n": 1, "s": 1800, "act": {}}

        def fila(texto, que):
            return next((x for x in texto.splitlines() if x.strip().startswith(que)), "")
        t, ok = leer(*escribir("versiones", {"medidas": {"versiones": {"1.9.9": vieja, "1.9.10": nueva, "1.9.1": corta}}}))
        caso("versiones: compara la 1.9.10 con la 1.9.9, no con la 1.9.1", re.search(r"1\.9\.10 +1\.9\.9$", t, re.M) is not None, t)
        for que, dichos in (("en misiones", ("20 000", "10 000")), ("Experiencia que puso", ("25 %", "sin datos")), ("Tiempo en viaje", ("25 %",)),
                            ("de ese viaje", ("vuelo 50 %, camino 42 %, ciudad 8 %",)), ("Caídas por hora", ("0.5 (2)", "2.0 (4)")),
                            ("Tirones por hora", ("2.0; el peor, 71 ms",)), ("Error de la flecha", ("20 % en 3 caminatas", "sin datos")),
                            ("Avisos tocados", ("4 de 9", "sin datos")), ("Tandas", ("2 acabadas de 3", "sin datos")), ("en mazmorra", ("sin datos",))):
            caso(f"versiones: {que}", all(d in fila(t, que) for d in dichos), fila(t, que))
        caso("versiones: con horas de sobra no pide jugar más", "hacen falta 3 h" not in t, t)
        t, ok = leer(*escribir("versionCorta", {"medidas": {"versiones": {"1.9.9": vieja, "1.9.10": corta}}}))
        caso("versiones: con media hora dice que falta jugar", "FALTA JUGAR: con la 1.9.10 hay 30 min y hacen falta 3 h" in t, t)
        caso("versiones: sin caídas son cero, no «sin datos»", "0.0 (0)" in fila(t, "Caídas por hora"), fila(t, "Caídas por hora"))
        # ...y con lo de antes de la 1.9.4: se rearma con las entradas, los días y las caídas, sin repartir un día de dos versiones
        hoy = datetime.datetime.now().replace(hour=12, minute=0, second=0, microsecond=0)
        dia = lambda n: hoy - datetime.timedelta(days=n)  # noqa: E731
        ent = lambda v, t, h: {"v": v, "f": t.strftime("%d/%m %H:%M"), "sesion": h * 3600, "tirones": [{"ms": 60}]}  # noqa: E731
        antes_de = {"medidas": {"entradas": [ent("1.9.0", dia(4), 1), ent("1.9.1", dia(3), 4), ent("1.9.0", dia(2), 1), ent("1.9.1", dia(2), 1)]}}
        pj = {"suhora": {"dias": {dia(4).strftime("%Y%m%d"): {"caza": {"s": 1800, "x": 2000, "c": 0}},
                                  dia(3).strftime("%Y%m%d"): {"caza": {"s": 3600, "x": 9000, "c": 0}},
                                  dia(2).strftime("%Y%m%d"): {"caza": {"s": 3600, "x": 999999, "c": 0}}}},
              "combate": {"caidas": {"l": [{"t": int((dia(3) + datetime.timedelta(minutes=9)).timestamp())}, {"t": int(dia(6).timestamp())}]}}}
        t, ok = leer(*escribir("versionesViejas", antes_de, pj=pj))
        caso("versiones viejas: las rearma y lo dice", ok is True and "se rearmó con sus últimas entradas" in t, t)
        caso("versiones viejas: la caza, sin el día de dos versiones", all(x in fila(t, "en caza") for x in ("9 000", "4 000")), fila(t, "en caza"))
        caso("versiones viejas: las caídas de sus horas", all(x in fila(t, "Caídas por hora") for x in ("0.2 (1)", "0.0 (0)")), fila(t, "Caídas por hora"))
        caso("versiones viejas: la 1.9.0 tiene poco", "FALTA JUGAR: con la 1.9.0 hay 2 h" in t, t)
        t, ok = leer(*escribir("versionesRaras", {"medidas": {"versiones": {"1.9.4": 3, "x": {}, "1.9.5": {"s": "a", "n": 1, "act": [1], "fl": "z"}}}}))
        caso("versiones con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.9.4 (9): las preguntas calladas al juego (Alfa_Nucleo/Sondas194.lua).
        s194 = {"v": "1.9.4", "vida": {"fuera": {"UnitHealth": {"l": 6}}, "pelea": {"UnitHealth": {"s": 5, "l": 1}}}, "curva": {"a": 5, "l": 6},
                "actitud": {"forma": {"l": 5}, "otra": {"si": 1, "ira": 2, "no": 3}}, "chat": {"m": 40, "g": 7, "s": 2, "c": {"BuscarGrupo": {"m": 10, "g": 7}}},
                "bolsa": "componentes"}
        t, ok = leer(*escribir("s194", {"sondas": {"s194": s194}}))
        for dicho in ("fuera de pelea, se leyó 6 de 6; en pelea, se leyó 1 de 6 (en secreto 5)", "el juego la aceptó 5 veces", "falta el ojo",
                      "se leyó 5 de 5", "«se puede» 1, «falta ira» 2, «no se puede» 3", "7 de 40 mensajes (BuscarGrupo 7 de 10); 2 llegaron en secreto",
                      "no dice si cabe una normal"):
            caso(f"preguntas calladas: dice «{dicho}»", dicho in t, t)
        t, ok = leer(*escribir("s194raro", {"sondas": {"s194": {"vida": 3, "curva": "x", "actitud": [1], "chat": {"c": 5}, "bolsa": 9}}}))
        caso("preguntas calladas con otra forma: no truena", ok is True and "No se pudo leer" not in t, t)

        # 1.9.4 (10): lo de la 1.9.3 que falta ver: su meta y el peligro que eligió.
        t, ok = leer(*escribir("meta193", {"nucleo": {}}, pj={"rutas": {"tandaMeta": {"desde": 39, "hasta": 41}, "paratiPeligro": "arriesgado", "prometido": [
            {"t": hora(12, 20), "que": "tanda", "nv": 39, "ps": 3000, "px": 24000, "s": 3600, "x": 30000, "c": 1, "p": 9, "mi": 6, "mh": 6, "h": True},
            {"t": hora(12, 22), "que": "ruta", "nv": 39, "ps": 1200, "s": 600, "x": 500, "c": 0, "p": 4, "sl": 2, "mi": 3, "mh": 1, "h": False}, {"ps": "x"}, 4]}}))
        for dicho in ("Lo que Alfa prometió en 2 rutas (1 acabada)", "tardó 1.20 veces lo prometido y dio 1.25 veces la experiencia",
                      "tanda, nivel 39: prometió 50 min y 24 000 de experiencia; fueron 1 h 00 min y 30 000 de experiencia, 1 caída, 6 de 6 misiones.",
                      "ruta, nivel 39: prometió 20 min; fueron 10 min y 500 de experiencia, 0 caídas, 1 de 3 misiones, saltó 2; la dejó antes."):
            caso(f"lo prometido: dice «{dicho}»", dicho in t, t)
        caso("la meta y el peligro de la 1.9.3", "Su meta: del nivel 39 al 41; peligro elegido: arriesgado." in t, t)

        for c in sorted((RAIZ / "tools" / "banco" / "cuentas").glob("*.lua")):
            t, ok = leer(c)
            caso(f"cuenta vieja {c.stem}", ok is True and "No se pudo leer" not in t, t)
    finally:
        shutil.rmtree(carpeta, ignore_errors=True)
    return fallas, casos


def main() -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    fallas, casos = correr()
    for f in fallas:
        print("LEER_JUEGO.PY", f)
    print(f"LEER_JUEGO.PY: {len(fallas)} fallas en {casos} casos de tools/leer_juego.py")
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())
