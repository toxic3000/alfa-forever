"""1.5.6 (F1, equipo guías): ¿el generador acepta una misión de Forever aprendida en el juego?
En memoria (no escribe nada): mete en los datos dos misiones de Forever como las aprende Alfa
(id >= 30000, el objetivo de matar con id 0 porque Forever no dice a quién) y mira si el plan
del humano las toma y cómo salen en la guía.

Uso: python -I docs/notas-1.5.6/guias/forever156.py"""
import pathlib
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[3]
sys.path.insert(0, str(RAIZ / "tools"))
import guias as G  # noqa: E402

sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
w = G.Mundo()
# quien da y recibe: un PNJ de Villadorada que ya da misiones (823, el de Elwynn)
base = {"nivel": 6, "min": 4, "razas": 0, "clases": 0, "inicio": [823], "fin": [823], "con_objeto": [], "antes": [],
        "antes_una": [], "activa_antes": [], "exclusiva": 0, "area": 12, "oficio": [], "limite": 0, "entrega_obj": [],
        "recompensas": [], "elegir": [], "dinero": 0, "rep": [], "xp": 0, "hechizo": 0}
w.q[90001] = dict(base, objetivos=[1, 0, 8], lugares_obj=[[0, -9100.0, -300.0, 80]])  # con la zona de su objetivo
w.q[90002] = dict(base, objetivos=[1, 0, 8])                                          # sin ella
w.q[90003] = dict(base, objetivos=[1, 0, 8], xp=0)
w.q[90004] = dict(base, objetivos=[1, 0, 8], zonas={"1": [[0, -9000, -250], [0, -9050, -260]]})  # como tools/aprende.py
plan = G.Plan(w, 1, "Human", "A")
for q in (90001, 90002, 90004):
    mi = plan.misiones.get(q)
    print(q, "entra" if mi else "FUERA", "| sin flecha (marca del juego)" if mi and mi.sin_flecha else "",
          "| zona del objetivo:", mi.zonas_obj if mi else None)
j = G.Jugador(plan).jugar()
for q in (90001, 90002, 90004):
    pasos = [G.tokens(a, plan) for a in j.acciones if (a["tipo"] in "AE" and a["num"] == q)
             or (a["tipo"] == "H" and any(x == q for x, _ in a.get("hechos", ())))]
    print(q, "en la ruta:", pasos)
