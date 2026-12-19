"""El mapa del código de Alfa (1.4.1): docs/MAPA.md.

Uso:
  python -I tools/mapa.py            escribe docs/MAPA.md
  python -I tools/mapa.py --revisar  no escribe; termina con 1 si MAPA.md está
                                     atrasado o si un archivo .lua no tiene cabecera

Cada archivo de Lua empieza con su cabecera: «-- Alfa - <Módulo>: <qué hace>».
Este mapa junta esas cabeceras por módulo y dice qué pruebas del banco tocan
cada módulo, para saber dónde agregar algo nuevo y dónde buscar un error.
Lo de «Si pasa esto, mira aquí» se escribe a mano abajo (SINTOMAS).
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "docs" / "MAPA.md"
BANCO = RAIZ / "tools" / "banco"

# Si pasa esto, mira aquí. (Escrito a mano: agrega una fila cuando un error
# nuevo te enseñe dónde vivía.)
SINTOMAS = [
    ("No puedo clicar algo del juego, la cámara no gira o la rueda no hace zoom",
     "`/alfa raton` en el juego (dice quién se queda con el clic). Código: `src/Alfa_Nucleo/Kit/Raton.lua` (guardia, `K.SinRaton`, `K.Enganchar`), `Kit/Movible.lua` (Mayús+arrastre).",
     "`prueba_141_raton.lua`, `tools/banco/raton.lua` (barrido del ratón)"),
    ("El volumen o el sonido no me obedece",
     "`src/Alfa_Pesca/Pesca.lua` (deseadas, Aplicar, Restaurar, `/alfa sonido`), `src/Alfa_Comodidades/Sonidos.lua`.",
     "`prueba_140_control.lua`"),
    ("Un error de Lua", "`/alfa errores` (lista y copia). Código: `src/Alfa_Nucleo/Errores.lua`.", "el banco: agrega el caso primero"),
    ("«Alfa_X se ha bloqueado de una acción…»",
     "Una función restringida o protegida en combate: busca la función en `referencia/` (`HasRestrictions`) y pásala por `N.FueraDeCombate` o un botón seguro.",
     "`NOTE(\"ADDON_ACTION_BLOCKED\", ...)` en el banco"),
    ("Un texto cortado o que se sale de su caja", "El Kit (`src/Alfa_Nucleo/Kit/`) y la página del módulo (`Pagina.lua`).",
     "`prueba_letras.lua`, galería (`tools/prueba.py`)"),
    ("Los anuncios grandes (zona, raro, barco)", "`src/Alfa_Nucleo/Kit/Anuncio.lua`, `src/Alfa_Nucleo/Zonas.lua`.", "`prueba_140_anuncios.lua`"),
    ("Los avisos pequeños y Lya diciéndolos", "`src/Alfa_Nucleo/Kit/Ventanas.lua` (`K.Aviso`), `src/Alfa_Nucleo/Momentos.lua`, `src/Alfa_Lya/Cerebro.lua`.",
     "`prueba_138_avisos.lua`, `prueba_139_avisos.lua`"),
    ("Un aviso de Alfa se pierde con el fondo o tapa algo del juego",
     "`src/Alfa_Nucleo/Kit/Ventanas.lua` (la sombra, `K.ContornoAviso`, `K.AVISOS_LUGAR`, `K.AVISOS_TAPAN`).",
     "`prueba_150_ux_avisos.lua`, `galeria150_ux.lua`"),
    ("Tu ficha o el lobo de Hoy que la abre",
     "`src/Alfa_Inicio/Ficha.lua` (`Fi.Pintar`, `Fi.Conocida`), `src/Alfa_Inicio/Inicio.lua` (`P.saludo`, `PintarPista`).",
     "`prueba_142_ficha.lua`, `prueba_150_ux_ficha.lua`"),
    ("La flecha, sus placas o la tarjeta de viaje", "`motor/Alfa/Nav/Arrow.lua`.", "`prueba_139_flecha.lua`"),
    # 1.5.6 (equipo 2): «Limpiar mapa» escondía también el minimapa.
    ("El minimapa no enseña hierbas o minas",
     "`/alfa recoleccion`; `src/Alfa_Mundo/Capas.lua` (el modo limpio es solo del mapa; `CapaActiva(id, \"minimapa\")`, migración 10).",
     "`prueba_156_mapa.lua`"),
    ("Una guía o un paso que no avanza", "`src/Alfa_Rutas/` (Guias, Rastreador, Ruta), paquetes de pasos de `tools/guias.py` (`Alfa_Guias_<facción>_<tramo>`).",
     "`prueba_134_guias.lua`, `prueba_140_misiones.lua`"),
    ("Un ajuste que no se guarda o cambia solo", "`motor/Alfa/UI/Options.lua`, migraciones `N.Migracion` (`src/Alfa_Nucleo/`).",
     "`prueba_ajustes.lua` (3 fases)"),
    ("La pantalla se ve rara tras Dos pantallas", "`src/Alfa_Bienvenida/Escritorio*.lua`, `/alfa pantallas reparar`.", "`prueba_140_pantallas.lua`"),
    ("Va lento o tiene tirones", "`/alfa rendimiento`; `src/Alfa_Nucleo/Reloj.lua` (todo lo que se repite va ahí).",
     "`tools/perfil.py`, `prueba_140_velocidad.lua`"),
    ("Algo en combate o en mazmorra (valores secretos)", "`issecretvalue` primero: `N.Leer`, `N.LeerNumero` (`src/Alfa_Nucleo/Nucleo.lua`).",
     "`prueba_140_secretos.lua`"),
    # 1.5.7 (plano, equipo 2): el plano propio de cada mazmorra y la brújula.
    ("La M dentro de una mazmorra abre una caja vacía o no sale el plano",
     "`src/Alfa_Mazmorras/MapaDentro.lua` (`Md.HayPlano`, `Md.PlanoPropio`); los datos, `AlfaDatos.PlanoMazmorra` (`src/Alfa_Nucleo/DatosPropios.lua`).",
     "`prueba_157_plano.lua`"),
    ("La brújula dice que ya cayeron todos los jefes (o cuenta mal la vuelta)",
     "`src/Alfa_Mazmorras/Brujula.lua` (`Bj.Cuenta`, `Bj.Leer`) y la vuelta, `src/Alfa_Mazmorras/Vuelta.lua` (`Vu.Cuenta`, `Vu.Vencido`).",
     "`prueba_157_mazmorras.lua`, `prueba_157_plano.lua`"),
    ("No salen las entradas de las mazmorras en el mapa", "`src/Alfa_Mazmorras/Capa.lua` (`maps.dungeons`).", "`prueba_157_plano.lua`"),
    # 1.5.7 (integración): tirones al hacer clic: lo que tarda se reparte en tareas.
    ("Un saltito al abrir una ventana o al tocar un botón de Alfa",
     "Lo largo va por tareas repartidas: Rutas `src/Alfa_Rutas/Tareas.lua` (`T.Lanzar`), Comercio `M.Tarea` (`src/Alfa_Comercio/Precios.lua`), el cuadro compartido `N.Tarea` (`src/Alfa_Nucleo/Reloj.lua`).",
     "`prueba_157_integracion.lua`, `analisis156_rendimiento_tirones.lua`"),
    # 1.8.2 (frente 3: pelear y sobrevivir)
    ("Al caer salen varios mensajes, o la tarjeta no dice qué conviene ni trae «Vuelve a tu cuerpo»",
     "`src/Alfa_Combate/Caida.lua` (`Ca.Ver`, `Ca.Consejo`, `AlfaCombate.TarjetaCaida/TarjetaAlCaer`), `src/Alfa_Comodidades/Fantasma.lua` (`Ft.AlCaer`, `Ft.AlCuerpo`), `src/Alfa_Lya/Muerte.lua` y `Cerebro.lua` (callan lo que ya dijo la tarjeta).",
     "`prueba_182_una_tarjeta.lua`, `prueba_142_combate.lua`"),
    ("«Zona peligrosa» llega ya adentro, o no llega",
     "`src/Alfa_Rutas/Peligro.lua` (`Pg.Adelante`, `Pg.MirarAdelante`: lo que tienes por delante cada 2 s), `src/Alfa_Nucleo/Zonas.lua` (`Z.SucesoAdelante`).",
     "`prueba_182_peligro_antes.lua`, `prueba_159_calma_peligro.lua`"),
    ("«Viene uno más» no suena, o suena de más",
     "`src/Alfa_Combate/VieneUno.lua` (`Vu.Mirar`; la sonda `combate.vieneUno` dice si el juego da la amenaza en secreto).",
     "`prueba_182_viene_uno.lua`"),
    ("«Aquí caíste N veces» no sale o sale donde no",
     "`src/Alfa_Mundo/Rastro.lua` (`Ra.CaidasEnCamino`, 7 días en `mundo.caidasSemana`), `src/Alfa_Rutas/Rastreador.lua` (`Rs.AvisoCaidas`).",
     "`prueba_182_donde_caes.lua`, `prueba_179_mapa_caidas.lua`"),
    # 1.8.2 (frente 1: entrar y jugar sin esperas)
    ("Alfa tarda en entrar, o un paquete «tarda» segundos",
     "`tools/leer_juego.py` (la carga: lo de cada paquete sin la espera, y cuánto cuesta cada archivo); `motor/Alfa/Base/Ciclo.lua` (`B.CargarPaquete`: todo paquete pasa por ahí); `tools/juntar.py` (los archivos van juntos al juego; `ALFA_SIN_JUNTAR=1` instala como antes).",
     "`prueba_182_carga_medida.lua`, `prueba_182_entrar_juntos.lua`"),
    ("Un tirón al entrar con las bolsas, tras una pantalla de carga o al abrir la Enciclopedia la primera vez",
     "`src/Alfa_Bolsas/Sugerencias.lua` y `src/Alfa_Comodidades/EspacioBolsas.lua` (por partes), `src/Alfa_Mazmorras/Nombres.lua` (`Nm.AlSalirPorPartes`), `src/Alfa_Rutas/Tareas.lua` (`ceder`: el trozo más largo).",
     "`prueba_182_bolsas_entrar.lua`, `prueba_182_fondo.lua`"),
    ("Lo guardado pesa mucho",
     "`tools/leer_juego.py` (lo que más pesa); `src/Alfa_Comodidades/Limpieza.lua` (la copia de 14 días y su aviso), `src/Alfa_Lya/Historias.lua` (30 días), `src/Alfa_Comercio/Precios.lua` (`PODAR_DIAS`, `TOPE_OBJETOS`).",
     "`prueba_182_guardado.lua`"),
]

AGREGAR = """## Para agregar algo nuevo

1. **El lugar:** el módulo de la tabla de abajo cuyo tema es el tuyo; un archivo nuevo va en su carpeta y en su `.toc`, con su cabecera `-- Alfa - <Módulo>: <qué hace> (versión). toxic3000 / La Jauría. GPL-3.0.`
2. **Sus textos:** en español en el código (`L["..."]`), el inglés en el `Textos.lua` del módulo y los demás idiomas en `textos/<idioma>/Alfa_<versión>.json` (`tools/textos.py estado`).
3. **Sus ajustes:** `A.RegisterDefaults` en el módulo y su fila en la `Pagina.lua` del módulo; si cambia un valor de fábrica, una migración (`N.Migracion`).
4. **Lo que se ve en pantalla:** con el Kit (`src/Alfa_Nucleo/Kit/`). Un marco que no dibuja nada (un ancla) nunca toma el ratón: `K.SinRaton(marco)`. Un gancho a un marco del juego: `K.Enganchar(marco, script, fn)`, nunca `HookScript` directo con scripts del ratón. Que se pueda mover: `K.Movible`.
5. **Lo que se repite:** `N.Cada` / `N.Una` (`src/Alfa_Nucleo/Reloj.lua`); lo que espera al fin del combate, `N.FueraDeCombate`.
6. **Su prueba:** `tools/nueva_version.py` deja la plantilla (`tools/banco/plantilla_prueba.lua`); termina siempre con `RATON_LIMPIO`.
7. **Lya lo presenta:** `AlfaLya.Ensenar({ id, pregunta, respuesta, icono, modulo })`.
"""

CABECERA = re.compile(r"^--\s*(.*)")
LIMPIAR = [
    re.compile(r"\s*\(?toxic3000\s*/\s*La\s*Jaur[ií]a\)?\.?", re.I),
    re.compile(r"\s*GPL-3\.0\.?", re.I),
    re.compile(r"^Alfa\s*-\s*"),
]


def cabecera(ruta: pathlib.Path) -> str | None:
    lineas = ruta.read_text(encoding="utf-8", errors="replace").splitlines()
    partes = []
    for l in lineas[:6]:
        m = CABECERA.match(l)
        if not m:
            break
        t = m.group(1).strip()
        if not t:
            break
        partes.append(t)
    if not partes:
        return None
    texto = " ".join(partes)
    for r in LIMPIAR:
        texto = r.sub("", texto)
    texto = texto.strip(" .")
    # «Módulo: lo que hace» -> lo que hace
    if ":" in texto[:40]:
        texto = texto.split(":", 1)[1].strip()
    if len(texto) > 160:
        texto = texto[:157].rsplit(" ", 1)[0] + "…"
    return texto or None


def carpetas():
    for d in sorted((RAIZ / "src").iterdir()):
        if d.is_dir():
            yield d
    for d in sorted((RAIZ / "motor" / "Alfa").iterdir()):
        if d.is_dir() and d.name != "Media":
            yield d


def archivos(d: pathlib.Path):
    for f in sorted(d.rglob("*.lua")):
        if "Idiomas" in f.parts:
            continue
        yield f


def pruebas_de(modulo: str, textos_pruebas: dict) -> list[str]:
    nombre = modulo.replace("Alfa_", "")
    out = []
    for nombre_prueba, texto in textos_pruebas.items():
        if f'NS_OF("{modulo}")' in texto:
            out.append(nombre_prueba)
    return out


def armar() -> tuple[str, list[str]]:
    sin = []
    textos_pruebas = {p.name: p.read_text(encoding="utf-8", errors="replace") for p in sorted(BANCO.glob("prueba*.lua"))}
    l = ["# El mapa del código de Alfa", "",
         "Generado por `python -I tools/mapa.py` desde la cabecera de cada archivo (no se edita a mano;",
         "lo de «Si pasa esto, mira aquí» vive en `tools/mapa.py`). `tools/prueba.py` revisa que esté al día.", "",
         "## Si pasa esto, mira aquí", "", "| Lo que pasa | Dónde mirar | Su prueba |", "|---|---|---|"]
    for a, b, c in SINTOMAS:
        l.append(f"| {a} | {b} | {c} |")
    l += ["", AGREGAR, "## Los módulos", ""]
    for d in carpetas():
        rel = d.relative_to(RAIZ).as_posix()
        fs = list(archivos(d))
        if not fs:
            continue
        lineas = sum(len(f.read_text(encoding="utf-8", errors="replace").splitlines()) for f in fs)
        modulo = d.name if d.parent.name == "src" else "Alfa"
        pr = pruebas_de(modulo, textos_pruebas) if modulo != "Alfa" else []
        l.append(f"### `{rel}/` — {len(fs)} archivos, {lineas:,} líneas".replace(",", "."))
        if pr:
            muestra = ", ".join(f"`{p}`" for p in pr[-8:])
            l.append(f"Pruebas que lo usan ({len(pr)}): {muestra}{' y más' if len(pr) > 8 else ''}")
        l.append("")
        for f in fs:
            c = cabecera(f)
            if c is None:
                sin.append(f.relative_to(RAIZ).as_posix())
                c = "(sin cabecera)"
            l.append(f"- `{f.relative_to(d).as_posix()}` — {c}")
        l.append("")
    return "\n".join(l) + "\n", sin


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    texto, sin = armar()
    for s in sin:
        print("SIN CABECERA", s)
    if "--revisar" in sys.argv:
        actual = SALIDA.read_text(encoding="utf-8") if SALIDA.exists() else ""
        atrasado = actual != texto
        if atrasado:
            print("MAPA atrasado: corre python -I tools/mapa.py")
        print(f"MAPA: {len(sin)} archivos sin cabecera{', atrasado' if atrasado else ', al día'}")
        return 1 if (sin or atrasado) else 0
    SALIDA.write_text(texto, encoding="utf-8")
    print(f"MAPA: docs/MAPA.md escrito ({len(sin)} archivos sin cabecera)")
    return 1 if sin else 0


if __name__ == "__main__":
    sys.exit(main())
