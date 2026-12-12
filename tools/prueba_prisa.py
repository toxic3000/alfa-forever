"""¿Los topes de tiempo siguen atrapando a un Alfa lento? (1.7.2, punto 49)

Uso (después de tools/build.py; ALFA_DIST elige la carpeta de build):
  python -I tools/prueba_prisa.py             con la PC como esté
  python -I tools/prueba_prisa.py --ocupada   además con otros tantos procesos al tope mientras mide (un minuto)

tools/prueba.py ya no corre solas las escenas que miden milisegundos y repite las que fallan solo por tiempo. Para que
eso no esconda una lentitud de verdad, esto le mete trabajo de más a una copia de Alfa (nunca a la tuya) y pide lo de
siempre: con el trabajo de más, la escena falla y falla otra vez al repetirla; sin él, pasa.

tools/prueba.py corre el primer caso cada vez (el guardián «prisa»).
"""
import os
import pathlib
import shutil
import subprocess
import sys
import tempfile

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import prueba  # noqa: E402

# (la escena, el archivo, antes de qué línea va el trabajo, cuántas vueltas —unos 10 ms por millón—, ¿solo la primera
# vez?, qué es)
CASOS = [
    ("prueba_150_motor_guias.lua", "Alfa_Rutas/MotorPasos.lua", "\tP.estado = P.Estado()\n", 50_000, False, "cada evaluación de la guía hace 0,5 ms de más"),
    ("prueba_150_carga_entrada.lua", "Alfa_Rutas/MotorPasos.lua", "\tP.estado = P.Estado()\n", 40_000_000, True, "entrar al juego hace 400 ms de más"),
    ("prueba_158_buscador.lua", "Alfa/Viaje/Buscador.lua", "\tlocal gasto = P.Reloj() - Ri.t0\n", 600_000, False, "cada cuadro de la flecha hace 6 ms de más"),
]


def _copiar(origen, destino):
    """Los archivos de Lua se copian; las texturas y las letras, que nadie cambia, se enlazan (88 MB menos)."""
    if not origen.endswith(".lua"):
        try:
            os.link(origen, destino)
            return destino
        except OSError:
            pass
    return shutil.copy2(origen, destino)


def lenta(destino: pathlib.Path, archivo: str, ancla: str, vueltas: int, una: bool) -> None:
    """Una copia del build con trabajo de más en ese archivo."""
    shutil.copytree(prueba.DIST, destino, copy_function=_copiar)
    ruta = destino / archivo
    texto = ruta.read_bytes().decode("utf-8").replace("\r\n", "\n")
    if texto.count(ancla) != 1:
        raise SystemExit(f"PRISA: {archivo} cambió y ya no tiene una sola vez «{ancla.strip()}»: ajusta CASOS en tools/prueba_prisa.py")
    trabajo = f"local x = 0 for i = 1, {vueltas} do x = x + i % 7 end"
    if una:
        trabajo = f'if not rawget(_G, "ALFA_PRISA") then rawset(_G, "ALFA_PRISA", true) {trabajo} end'
    ruta.write_bytes(texto.replace(ancla, f"\tdo {trabajo} end\n" + ancla).encode("utf-8"))


def revisar(casos: list, limpias: bool = True) -> tuple:
    """-> (fallas, líneas)"""
    fallas, lineas = [], []
    for escena, archivo, ancla, vueltas, una, que in casos:
        with tempfile.TemporaryDirectory(prefix="alfa_prisa_") as t:
            copia = pathlib.Path(t) / "dist"
            lenta(copia, archivo, ancla, vueltas, una)
            for vez in ("la primera vez", "al repetirla"):
                malas = prueba.malas_de(*prueba.correr(escena, dist=copia))
                if not malas:
                    fallas.append(f"{escena}: pasó aunque {que} ({vez})")
                elif not prueba.por_tiempo(malas):
                    fallas.append(f"{escena}: falló por otra cosa que el tiempo: {malas[0][:200]}")
                else:
                    lineas.append(f"{escena}: {que}: falla {vez} ({prueba._limpia(malas[0])})")
        if limpias:  # (como tools/prueba.py: si solo fue el tiempo, vale la que se repite)
            for vez in range(1 + prueba.VUELTAS_SOLA):
                malas = prueba.malas_de(*prueba.correr(escena))
                if not prueba.por_tiempo(malas):
                    break
            (fallas if malas else lineas).append(f"{escena}: sin el trabajo de más " + (f"falla: {malas[0][:200]}" if malas else f"pasa a la {vez + 1}.ª"))
    return fallas, lineas


def main() -> int:
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")
    ocupan = []
    if "--ocupada" in sys.argv[1:]:
        ocupan = [subprocess.Popen([sys.executable, "-I", "-c", "while True: pass"]) for _ in range(prueba.hilos())]
    try:
        fallas, lineas = revisar(CASOS)
    finally:
        for p in ocupan:
            p.kill()
    for l in lineas + [f"MAL {f}" for f in fallas]:
        print("PRISA", l)
    print(f"PRISA: {len(fallas)} problemas" + (f" (con {len(ocupan)} procesos al tope a la vez)" if ocupan else ""))
    return 1 if fallas else 0


if __name__ == "__main__":
    sys.exit(main())
