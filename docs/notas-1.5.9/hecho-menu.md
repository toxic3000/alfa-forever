# Lo hecho por «menu» (1.5.9; lo cerró el coordinador)

- **Menú de seis nombres** (`motor/Alfa/UI/Options.lua`, `SECCIONES`): Inicio, Misiones, Oficios y oro, Mi personaje, Mapa,
  Manada; abajo Avisos y Ajustes. Las claves de página son las de siempre (enlaces, /alfa y el buscador siguen igual);
  `nombres` dice cómo se llama cada página en el menú. «Mapa» abre el mapa (`O.AbrirMapaAlfa`; en pelea, su página).
- **Portada** (`src/Alfa_Inicio/Portada.lua`): la franja del lobo intacta, «Sigue tu guía», las casillas de
  `AlfaRuta.Hacer`, «Llévame a…» y hasta dos renglones de lo urgente. Lo demás de Hoy vive en Mi personaje > Cómo voy (`dia`).
- **Mis oficios** (`src/Alfa_Comercio/PaginaOficios.lua`, página `oficios`) y **Mis misiones** (`Rutas/Pagina.lua`).
- **Buscador**: `O.Accion({ clave, texto, icono, boton, palabras, hacer, si })`: lo que se puede HACER sale primero y Enter lo hace.
- **Clic derecho del lobo**: ocho renglones (`O.MenuItems`), sin listas dentro de listas.
- **Sencillo** trae el menú completo: solo esconde ajustes (`N.AVANZADAS`).
- Piezas nuevas del Kit: `K.Barra` y `K.Casillas` (`Kit/Barra.lua`).
- Pruebas: `prueba_159_menu_{ajustes,portada,ventana}`; capturas con `galeria159_menu.lua` (`shot-159-menu-final-*.png`).
