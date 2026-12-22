"""Dónde está lupa (el juego simulado): la .venv de esta copia o, en un worktree, la de la carpeta principal (1.9.1).

Antes, en un worktree sin .venv, cada escena moría con «No module named 'lupa'» y tools/escena.py terminaba con 0: una prueba
que no corrió contaba como buena.
"""
import os
import pathlib
import sys


def sitio(raiz: pathlib.Path) -> pathlib.Path:
    propio = raiz / ".venv" / "Lib" / "site-packages"
    if propio.is_dir():
        return propio
    git = raiz / ".git"
    if git.is_file():  # worktree: «gitdir: <principal>/.git/worktrees/<nombre>»
        ruta = pathlib.Path(git.read_text(encoding="utf-8").split(":", 1)[1].strip())
        otro = ruta.parent.parent.parent / ".venv" / "Lib" / "site-packages"
        if otro.is_dir():
            return otro
    return propio


def media_maquina() -> None:
    """La mitad de la PC es de Toxic (él juega mientras se prueba): este proceso y los que lance van con prioridad baja y en la
    mitad de arriba de los núcleos. Con ALFA_TODA_LA_PC=1, no."""
    n = os.cpu_count() or 1
    if sys.platform != "win32" or n < 4 or n > 64 or os.environ.get("ALFA_TODA_LA_PC") == "1":
        return
    try:
        import ctypes
        k = ctypes.WinDLL("kernel32", use_last_error=True)
        k.GetCurrentProcess.restype = ctypes.c_void_p
        yo = ctypes.c_void_p(k.GetCurrentProcess())
        k.SetPriorityClass(yo, 0x4000)  # BELOW_NORMAL_PRIORITY_CLASS
        k.SetProcessAffinityMask(yo, ctypes.c_size_t(((1 << n) - 1) ^ ((1 << (n // 2)) - 1)))
    except (OSError, AttributeError):
        pass
