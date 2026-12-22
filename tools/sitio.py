"""Dónde está lupa (el juego simulado): la .venv de esta copia o, en un worktree, la de la carpeta principal (1.9.1).

Antes, en un worktree sin .venv, cada escena moría con «No module named 'lupa'» y tools/escena.py terminaba con 0: una prueba
que no corrió contaba como buena.
"""
import pathlib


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
