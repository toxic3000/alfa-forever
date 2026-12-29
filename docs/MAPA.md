# El mapa del código de Alfa

Generado por `python -I tools/mapa.py` desde la cabecera de cada archivo (no se edita a mano;
lo de «Si pasa esto, mira aquí» vive en `tools/mapa.py`). `tools/prueba.py` revisa que esté al día.

## Si pasa esto, mira aquí

| Lo que pasa | Dónde mirar | Su prueba |
|---|---|---|
| No puedo clicar algo del juego, la cámara no gira o la rueda no hace zoom | `/alfa raton` en el juego (dice quién se queda con el clic). Código: `src/Alfa_Nucleo/Kit/Raton.lua` (guardia, `K.SinRaton`, `K.Enganchar`), `Kit/Movible.lua` (Mayús+arrastre). | `prueba_141_raton.lua`, `tools/banco/raton.lua` (barrido del ratón) |
| El volumen o el sonido no me obedece | `src/Alfa_Pesca/Pesca.lua` (deseadas, Aplicar, Restaurar, `/alfa sonido`), `src/Alfa_Comodidades/Sonidos.lua`. | `prueba_140_control.lua` |
| Un error de Lua | `/alfa errores` (lista y copia). Código: `src/Alfa_Nucleo/Errores.lua`. | el banco: agrega el caso primero |
| «Alfa_X se ha bloqueado de una acción…» | Una función restringida o protegida en combate: busca la función en `referencia/` (`HasRestrictions`) y pásala por `N.FueraDeCombate` o un botón seguro. | `NOTE("ADDON_ACTION_BLOCKED", ...)` en el banco |
| Un texto cortado o que se sale de su caja | El Kit (`src/Alfa_Nucleo/Kit/`) y la página del módulo (`Pagina.lua`). | `prueba_letras.lua`, galería (`tools/prueba.py`) |
| Los anuncios grandes (zona, raro, barco) | `src/Alfa_Nucleo/Kit/Anuncio.lua`, `src/Alfa_Nucleo/Zonas.lua`. | `prueba_140_anuncios.lua` |
| Los avisos pequeños y Lya diciéndolos | `src/Alfa_Nucleo/Kit/Ventanas.lua` (`K.Aviso`), `src/Alfa_Nucleo/Momentos.lua`, `src/Alfa_Lya/Cerebro.lua`. | `prueba_138_avisos.lua`, `prueba_139_avisos.lua` |
| Un aviso de Alfa se pierde con el fondo o tapa algo del juego | `src/Alfa_Nucleo/Kit/Ventanas.lua` (la sombra, `K.ContornoAviso`, `K.AVISOS_LUGAR`, `K.AVISOS_TAPAN`). | `prueba_150_ux_avisos.lua`, `galeria150_ux.lua` |
| Tu ficha o el lobo de Hoy que la abre | `src/Alfa_Inicio/Ficha.lua` (`Fi.Pintar`, `Fi.Conocida`), `src/Alfa_Inicio/Inicio.lua` (`P.saludo`, `PintarPista`). | `prueba_142_ficha.lua`, `prueba_150_ux_ficha.lua` |
| La flecha, sus placas o la tarjeta de viaje | `motor/Alfa/Nav/Arrow.lua`. | `prueba_139_flecha.lua` |
| El minimapa no enseña hierbas o minas | `/alfa recoleccion`; `src/Alfa_Mundo/Capas.lua` (el modo limpio es solo del mapa; `CapaActiva(id, "minimapa")`, migración 10). | `prueba_156_mapa.lua` |
| Una guía o un paso que no avanza | `src/Alfa_Rutas/` (Guias, Rastreador, Ruta), paquetes de pasos de `tools/guias.py` (`Alfa_Guias_<facción>_<tramo>`). | `prueba_134_guias.lua`, `prueba_140_misiones.lua` |
| Un ajuste que no se guarda o cambia solo | `motor/Alfa/UI/Options.lua`, migraciones `N.Migracion` (`src/Alfa_Nucleo/`). | `prueba_ajustes.lua` (3 fases) |
| La pantalla se ve rara tras Dos pantallas | `src/Alfa_Bienvenida/Escritorio*.lua`, `/alfa pantallas reparar`. | `prueba_140_pantallas.lua` |
| Va lento o tiene tirones | `/alfa rendimiento`; `src/Alfa_Nucleo/Reloj.lua` (todo lo que se repite va ahí). | `tools/perfil.py`, `prueba_140_velocidad.lua` |
| Algo en combate o en mazmorra (valores secretos) | `issecretvalue` primero: `N.Leer`, `N.LeerNumero` (`src/Alfa_Nucleo/Nucleo.lua`). | `prueba_140_secretos.lua` |
| La M dentro de una mazmorra abre una caja vacía o no sale el plano | `src/Alfa_Mazmorras/MapaDentro.lua` (`Md.HayPlano`, `Md.PlanoPropio`); los datos, `AlfaDatos.PlanoMazmorra` (`src/Alfa_Nucleo/DatosPropios.lua`). | `prueba_157_plano.lua` |
| La brújula dice que ya cayeron todos los jefes (o cuenta mal la vuelta) | `src/Alfa_Mazmorras/Brujula.lua` (`Bj.Cuenta`, `Bj.Leer`) y la vuelta, `src/Alfa_Mazmorras/Vuelta.lua` (`Vu.Cuenta`, `Vu.Vencido`). | `prueba_157_mazmorras.lua`, `prueba_157_plano.lua` |
| No salen las entradas de las mazmorras en el mapa | `src/Alfa_Mazmorras/Capa.lua` (`maps.dungeons`). | `prueba_157_plano.lua` |
| Un saltito al abrir una ventana o al tocar un botón de Alfa | Lo largo va por tareas repartidas: Rutas `src/Alfa_Rutas/Tareas.lua` (`T.Lanzar`), Comercio `M.Tarea` (`src/Alfa_Comercio/Precios.lua`), el cuadro compartido `N.Tarea` (`src/Alfa_Nucleo/Reloj.lua`). | `prueba_157_integracion.lua`, `analisis156_rendimiento_tirones.lua` |
| Al caer salen varios mensajes, o la tarjeta no dice qué conviene ni trae «Vuelve a tu cuerpo» | `src/Alfa_Combate/Caida.lua` (`Ca.Ver`, `Ca.Consejo`, `AlfaCombate.TarjetaCaida/TarjetaAlCaer`), `src/Alfa_Comodidades/Fantasma.lua` (`Ft.AlCaer`, `Ft.AlCuerpo`), `src/Alfa_Lya/Muerte.lua` y `Cerebro.lua` (callan lo que ya dijo la tarjeta). | `prueba_182_una_tarjeta.lua`, `prueba_142_combate.lua` |
| «Zona peligrosa» llega ya adentro, o no llega | `src/Alfa_Rutas/Peligro.lua` (`Pg.Adelante`, `Pg.MirarAdelante`: lo que tienes por delante cada 2 s), `src/Alfa_Nucleo/Zonas.lua` (`Z.SucesoAdelante`). | `prueba_182_peligro_antes.lua`, `prueba_159_calma_peligro.lua` |
| «Viene uno más» no suena, o suena de más | `src/Alfa_Combate/VieneUno.lua` (`Vu.Mirar`; la sonda `combate.vieneUno` dice si el juego da la amenaza en secreto). | `prueba_182_viene_uno.lua` |
| «Aquí caíste N veces» no sale o sale donde no | `src/Alfa_Mundo/Rastro.lua` (`Ra.CaidasEnCamino`, 7 días en `mundo.caidasSemana`), `src/Alfa_Rutas/Rastreador.lua` (`Rs.AvisoCaidas`). | `prueba_182_donde_caes.lua`, `prueba_179_mapa_caidas.lua` |
| Alfa tarda en entrar, o un paquete «tarda» segundos | `tools/leer_juego.py` (la carga: lo de cada paquete sin la espera, y cuánto cuesta cada archivo); `motor/Alfa/Base/Ciclo.lua` (`B.CargarPaquete`: todo paquete pasa por ahí); `tools/juntar.py` (los archivos van juntos al juego; `ALFA_SIN_JUNTAR=1` instala como antes). | `prueba_182_carga_medida.lua`, `prueba_182_entrar_juntos.lua` |
| Un tirón al entrar con las bolsas, tras una pantalla de carga o al abrir la Enciclopedia la primera vez | `src/Alfa_Bolsas/Sugerencias.lua` y `src/Alfa_Comodidades/EspacioBolsas.lua` (por partes), `src/Alfa_Mazmorras/Nombres.lua` (`Nm.AlSalirPorPartes`), `src/Alfa_Rutas/Tareas.lua` (`ceder`: el trozo más largo). | `prueba_182_bolsas_entrar.lua`, `prueba_182_fondo.lua` |
| Lo guardado pesa mucho | `tools/leer_juego.py` (lo que más pesa); `src/Alfa_Comodidades/Limpieza.lua` (la copia de 14 días y su aviso), `src/Alfa_Lya/Historias.lua` (30 días), `src/Alfa_Comercio/Precios.lua` (`PODAR_DIAS`, `TOPE_OBJETOS`). | `prueba_182_guardado.lua` |

## Para agregar algo nuevo

1. **El lugar:** el módulo de la tabla de abajo cuyo tema es el tuyo; un archivo nuevo va en su carpeta y en su `.toc`, con su cabecera `-- Alfa - <Módulo>: <qué hace> (versión). toxic3000 / La Jauría. GPL-3.0.`
2. **Sus textos:** en español en el código (`L["..."]`), el inglés en el `Textos.lua` del módulo y los demás idiomas en `textos/<idioma>/Alfa_<versión>.json` (`tools/textos.py estado`).
3. **Sus ajustes:** `A.RegisterDefaults` en el módulo y su fila en la `Pagina.lua` del módulo; si cambia un valor de fábrica, una migración (`N.Migracion`).
4. **Lo que se ve en pantalla:** con el Kit (`src/Alfa_Nucleo/Kit/`). Un marco que no dibuja nada (un ancla) nunca toma el ratón: `K.SinRaton(marco)`. Un gancho a un marco del juego: `K.Enganchar(marco, script, fn)`, nunca `HookScript` directo con scripts del ratón. Que se pueda mover: `K.Movible`.
5. **Lo que se repite:** `N.Cada` / `N.Una` (`src/Alfa_Nucleo/Reloj.lua`); lo que espera al fin del combate, `N.FueraDeCombate`.
6. **Su prueba:** `tools/nueva_version.py` deja la plantilla (`tools/banco/plantilla_prueba.lua`); termina siempre con `RATON_LIMPIO`.
7. **Lya lo presenta:** `AlfaLya.Ensenar({ id, pregunta, respuesta, icono, modulo })`.

## Los módulos

### `src/Alfa_Bienvenida/` — 30 archivos. 18.038 líneas
Pruebas que lo usan (73): `prueba_191_hueco_nucleo_ajustes.lua`, `prueba_191_hueco_nucleo_escritorio.lua`, `prueba_191_paginas_reposo.lua`, `prueba_191_ventana.lua`, `prueba_200_migra.lua`, `prueba_200_perfil_clase.lua`, `prueba_200_perfil_recarga.lua`, `prueba_200_salto.lua` y más

- `Acomodar.lua` — acomodar la pantalla (1.3.1; 1.4.0: todo se mueve)
- `Aprendiz.lua` — el Modo aprendiz (1.3.9)
- `Asistente.lua` — la ventana de configuración
- `Bienvenida.lua` — la configuración de Alfa, las novedades y el aullido
- `Confirmar145.lua` — lo de la ventana y los menús que solo se confirma en el juego (1.4.5, área ux)
- `Diagnostico.lua` — «Revisar Alfa», el diagnóstico (1.2.9)
- `Escritorio.lua` — el Escritorio de Alfa, Alfa en tu segundo monitor (1.3.8)
- `EscritorioAsistente.lua` — el asistente de «Dos pantallas» (1.3.8)
- `EscritorioAuto.lua` — Dos pantallas en un clic (1.3.8)
- `EscritorioEditor.lua` — «Editar escritorio» (1.3.8)
- `EscritorioFondo.lua` — el fondo del Escritorio de Alfa, una noche (1.4.0)
- `EscritorioPagina.lua` — la página «Dos pantallas» en Ajustes (1.3.8)
- `EscritorioPaneles.lua` — los paneles del Escritorio de Alfa (1.3.8)
- `EscritorioReparar.lua` — Dos pantallas deja tu pantalla como estaba (1.4.0)
- `Intro.lua` — la intro, un lobo que aúlla a la luna antes de la configuración, de las notas de una versión nueva o como saludo al entrar
- `Notas.lua` — las notas de una versión nueva
- `Novedades.lua` — lo nuevo de Alfa 1.0
- `Pagina.lua` — la página "Estilo y sonido" en Ajustes
- `Pasos.lua` — lo que pregunta la configuración
- `Perfiles.lua` — tus perfiles y la copia de tus ajustes (1.2.7)
- `PrimeraVez.lua` — la primera vez en cada página (1.3.9)
- `Recorrido.lua` — el recorrido por la ventana de Alfa (1.2.7)
- `Rendimiento.lua` — «Cómo va Alfa», un semáforo por módulo (1.4.3, mejora 14)
- `Reporte.lua` — "Reportar un error, una mejora o un comentario"
- `Respaldos.lua` — tus respaldos y los errores atrapados (1.2.9)
- `Teclas.lua` — tus atajos de Alfa (1.3.0)
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES El español es el idioma principal: aquí solo va su traducción
- `Usados.lua` — «Lo más usado» en Ajustes (1.3.8)
- `Ventana.lua` — la ventana de Alfa, más cómoda (1.3.7)
- `Zen.lua` — el modo Zen (1.3.8)

### `src/Alfa_Bolsas/` — 36 archivos. 15.144 líneas
Pruebas que lo usan (78): `prueba_191_rev_datos.lua`, `prueba_191_ruido.lua`, `prueba_194_banco_oro.lua`, `prueba_194_oro_subasta.lua`, `prueba_198_abrir_banco.lua`, `prueba_198_monton.lua`, `prueba_198_siguiente_bolsa.lua`, `prueba_198_visita.lua` y más

- `Abrir.lua` — lo que se abre y las recetas que ya puedes aprender, marcados en tus bolsas 1.4.0 (diario, 92 y 93); 1.9.1 (35): una marca en el objeto, sin aviso
- `Acomodar.lua` — acomodar con un clic 1.3.0
- `Atajos.lua` — atajos a lo nuevo y a tus mejoras
- `Banco.lua` — depositar rápido y comprar espacio en el banco
- `BancoOro.lua` — el oro que ya tienes en el banco (1.9.4)
- `Barra.lua` — la barra de las bolsas equipadas, en la ventana
- `BolsaNueva.lua` — «Ponte la bolsa» 1.4.0 (diario, 101)
- `Bolsas.lua` — Bolsas
- `Botones.lua` — los botones de objeto y sus marcas
- `Cambio.lua` — cambiar de equipo con un clic 1.3.7
- `Candado.lua` — el candado de objetos 1.3.8
- `Comparar.lua` — comparar con lo que llevas puesto 1.3.0
- `Compat.lua` — Bolsas
- `Conjuntos.lua` — tus conjuntos de equipo 1.3.0
- `Datos.lua` — el registro de lo que lleva cada personaje de la cuenta
- `Guardar.lua` — qué guardar en el banco o para otro personaje 1.2.9
- `Lotes.lua` — mover objetos por lotes, siempre tras un clic
- `Mejora.lua` — «Ponte esto», el equipo nuevo que es mejor 1.2.9
- `Objetos.lua` — lo que se sabe de cada objeto, sus categorías y la búsqueda
- `Ordenar.lua` — ordenar a tu manera 1.3.9
- `Oro.lua` — «Tu oro», el desglose del oro de tus personajes 1.3.7
- `Pagina.lua` — la página "Bolsas" en la ventana de Alfa
- `ParaMisiones.lua` — lo que piden tus misiones y está en tu banco 1.4.0 (diario, 98)
- `Personajes.lua` — la seccion "Personajes" del motor se abre aqui La pagina de Bolsas ya muestra a tus personajes con lo que lleva cada uno, asi que el centro de guias del…
- `Previa.lua` — «Ordenar» con vista previa 1.4.0
- `Ranuras.lua` — el nivel de objeto y la durabilidad sobre cada ranura de tu personaje y de la inspección 1.3.7
- `Reemplazo.lua` — la ventana de Alfa en lugar de las bolsas y el banco de Blizzard
- `Separar.lua` — «Separar»: lo que vale la pena subastar y lo que conviene vender al comerciante, en un clic 1.3.8
- `Sesion.lua` — el oro de esta sesión (1.2.8)
- `Siguiente.lua` — tu siguiente bolsa (1.5.7, C3)
- `Sobra.lua` — «Lo que me sobra» 1.3.9
- `Sugerencias.lua` — qué vender, qué conservar o ir al comerciante cuando las bolsas se empiezan a llenar
- `Textos.lua` — los textos en inglés (el español es el idioma principal y va escrito en el código)
- `Todos.lua` — buscar en las bolsas y bancos de todos tus personajes 1.3.0
- `Uso.lua` — tus bolsas por uso 1.4.3 (52)
- `Ventana.lua` — las ventanas de bolsas y de banco

### `src/Alfa_Builds/` — 27 archivos. 11.628 líneas
Pruebas que lo usan (35): `prueba_191_cubre_datos.lua`, `prueba_191_equipo_basura.lua`, `prueba_191_hueco_grupo_talentos.lua`, `prueba_197_actitud.lua`, `prueba_199_mejor_arma.lua`, `prueba_199_plan_equipo.lua`, `prueba_199_subasta_mejora.lua`, `prueba_199_una_cuenta.lua` y más

- `Arbol.lua` — el árbol de talentos real del juego
- `Avisos.lua` — las ventanas y avisos del motor que toma Talentos
- `Builds/Druid.lua` — Builds del druida
- `Builds/Hunter.lua` — Builds del cazador
- `Builds/Mage.lua` — Builds del mago
- `Builds/Paladin.lua` — Builds del paladín
- `Builds/Priest.lua` — Builds del sacerdote
- `Builds/Rogue.lua` — Builds del pícaro
- `Builds/Shaman.lua` — Builds del chamán
- `Builds/Warlock.lua` — Builds del brujo
- `Builds/Warrior.lua` — Builds del guerrero
- `Builds.lua` — el módulo
- `Compartir.lua` — compartir builds con una cadena de texto
- `Datos.lua` — vocabulario y registro de builds
- `Domar.lua` — «Lo que tu mascota puede aprender» (1.5.7, equipo oficios, C1)
- `Equipo.lua` — equipo meta por ranura
- `Floja.lua` — tu pieza más floja y de dónde sale la siguiente (1.7.2, punto 34)
- `Hechizos.lua` — hechizos nuevos al subir y rangos viejos en tus barras (1.5.0)
- `Inspeccion.lua` — ver el equipo de un compañero (1.3.7,
- `Lienzo.lua` — el árbol de talentos dibujado con el Kit
- `Macros.lua` — macros listas para tu clase (1.8.3, mejora 30)
- `OficioEquipo.lua` — lo que tu oficio te puede hacer (1.7.7, punto 38)
- `Pagina.lua` — la página Talentos, hecha con el Kit
- `Pesos.lua` — pesos de estadísticas de cada build
- `PesosAlfa.lua` — los pesos de estadísticas de Alfa
- `Puntaje.lua` — N.Equipo, el juicio de equipo propio de Alfa
- `Textos.lua` — textos en inglés El español es el idioma principal; esta tabla los traduce al inglés para los clientes que no son esMX ni esES

### `src/Alfa_Combate/` — 31 archivos. 12.018 líneas
Pruebas que lo usan (51): `prueba_197_defiende.lua`, `prueba_197_puedo_avisa.lua`, `prueba_197_quien_tumbo.lua`, `prueba_197_teclas_efectos.lua`, `prueba_197_vida_baja.lua`, `prueba_200_buscador_grupos.lua`, `prueba_200_lecciones.lua`, `prueba_200_teclas_tamanos.lua` y más

- `Actitud.lua` — cambiar de actitud cuando se gana algo (1.9.7, punto 5)
- `Amenaza.lua` — tu amenaza
- `BarrasPropias.lua` — tu recurso y tu lanzamiento, en barras propias (1.9.7)
- `Caida.lua` — «¿Qué me tumbó?», lo que te tumbó al caer (1.4.2)
- `Combate.lua` — Combate
- `Corte.lua` — el aviso para cortar
- `Cuenta.lua` — la cuenta para jalar
- `Cuidar.lua` — «¡Va por tu curandero!» para el tanque (1.4.3, mejora 45)
- `Datos.lua` — habilidades de reacción por clase
- `Defensas.lua` — la rotación también defiende (1.9.7, punto 4)
- `Detalle.lua` — el detalle de un compañero en el medidor
- `Efectos.lua` — tus efectos a la vista
- `Golpe.lua` — barra de golpe
- `Jefes.lua` — temporizadores de jefe sencillos
- `MarcaMision.lua` — marca de misión en las placas de nombre
- `Medidor.lua` — los datos del medidor de daño
- `Pagina.lua` — su página en la ventana de Alfa
- `Panel.lua` — panel de estadísticas
- `Prioridad.lua` — la prioridad propia de Alfa
- `Prioridades.lua` — prioridades propias por clase y especialización
- `PuedoCon.lua` — «¿Puedo con esto?» (1.8.2, mejora 11)
- `Quienes.lua` — quiénes iban por ti en la pelea (1.9.7)
- `Reacciones.lua` — avisos de reacción
- `Recargas.lua` — tus recargas largas
- `Resumen.lua` — el resumen de tu pelea
- `Rotacion.lua` — la ayuda de rotación
- `SalDeAhi.lua` — «¡Sal de ahí!»
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES. El español es el idioma principal: aquí solo va su traducción
- `Ventana.lua` — la ventana del medidor de daño
- `VidaBaja.lua` — con la vida baja, con qué salvarte (1.9.7, punto 6)
- `VieneUno.lua` — «Viene uno más» (1.8.2, mejora 12)

### `src/Alfa_Comercio/` — 46 archivos. 15.517 líneas
Pruebas que lo usan (93): `prueba_198_tus_ventas.lua`, `prueba_198_visita.lua`, `prueba_199_mejor_arma.lua`, `prueba_199_plan_equipo.lua`, `prueba_199_subasta_mejora.lua`, `prueba_200_compras_dobles.lua`, `prueba_200_dia_completo.lua`, `prueba_200_migra.lua` y más

- `AlVender.lua` — qué vender, en el momento (1.7.0, E7)
- `Buscados.lua` — lo de tu lista, barato en la subasta (1.4.0, plan 46;
- `Buzon.lua` — el buzón 1.2.8
- `Comprar.lua` — «¿Qué compro?», una sola lista (1.7.0, E9)
- `Consejo.lua` — qué conviene hacer con cada objeto
- `Datos.lua` — datos fijos del juego
- `Elegir.lua` — «¿Qué oficio elijo?» (1.5.7, equipo oficios, C9)
- `Envios.lua` — mandar a tu alt desde el buzón (1.3.7,
- `Fabricar.lua` — qué fabricar para ganar más oro 1.3.0
- `Forjas.lua` — las forjas y los yunques que ya usaste (1.4.5, plan 12)
- `Gangas.lua` — gangas en la subasta (1.3.7,
- `Grises.lua` — vender los grises y reparar con un clic (1.4.3, plan 51)
- `Lista.lua` — tu lista de compras 1.2.9
- `ListaCuenta.lua` — tu lista de compras con lo de todos tus personajes 1.3.8
- `ListaSola.lua` — la lista de un oficio que se arma sola, tramo a tramo (1.4.3, plan 54)
- `Monton.lua` — el consejo del montón entero (1.9.8)
- `Oficios.lua` — tus oficios de 1 a 300 1.2.9
- `OficiosDatos.lua` — las guías de oficios de 1 a 300 1.2.9
- `OroHora.lua` — tu oro por hora, cazando, recolectando y pescando (1.4.3, plan 60)
- `Pagina.lua` — la página "Comercio"
- `PaginaOficios.lua` — la página «Mis oficios» (1.5.9)
- `Pestanas.lua` — las pestañas de las ventanas del juego (1.4.3)
- `Pila.lua` — Alt+clic compra una pila 1.4.0 (diario, 95)
- `Precios.lua` — precios de la subasta
- `Puerta.lua` — la portada de «Mis oficios», tres preguntas (1.7.0, E6)
- `Recetas.lua` — recetas que conoces y Encantamiento
- `RecetasBuscadas.lua` — la receta que buscas, en la subasta o con un comerciante (1.4.3, plan 55)
- `RecetasManada.lua` — los materiales de una receta que aún no abres (1.4.5, plan 14)
- `RecetasVerde.lua` — la receta que pasa a verde (1.4.0, plan 51;
- `RecetasZona.lua` — las recetas que te faltan cerca de ti 1.3.8
- `Recompra.lua` — lo valioso que vendiste sin querer 1.4.0 (diario, 94)
- `Reponer.lua` — «Siempre a la mano», reponer con un clic en el comerciante (1.4.2)
- `Reventa.lua` — lo que el comerciante vende más barato que la subasta (1.4.2)
- `Semana.lua` — tu semana en la subasta (1.4.0, plan 47;
- `SiguienteGuia.lua` — «Siguiente de mi guía» en la ventana de oficios del juego (1.5.1)
- `Sondas.lua` — las cifras de Forever, confirmadas jugando (1.7.0, E3;
- `Subasta.lua` — escaneo completo de la subasta
- `Subastas.lua` — tus subastas, lo que tienes a la venta (1.4.2)
- `TeMejora.lua` — en la subasta, lo que te mejora y te alcanza (1.9.9)
- `Textos.lua` — textos en inglés El español es el idioma principal: cada clave es el texto en español
- `Tooltip.lua` — el consejo en el cuadro de cada objeto
- `TusVentas.lua` — qué objeto fue cada venta y lo que te suele dejar (1.9.8)
- `Valor.lua` — lo que vale un objeto, una sola cuenta (1.7.0, E1)
- `Vender.lua` — subastar fácil 1.2.9
- `VentanaOficios.lua` — la ventana de oficios de 1 a 300 1.2.9
- `Visita.lua` — tu visita a la subasta, en una lista (1.9.8)

### `src/Alfa_Comodidades/` — 57 archivos. 18.510 líneas
Pruebas que lo usan (50): `prueba_191_cubre_comercio.lua`, `prueba_191_guardado.lua`, `prueba_191_hueco_mundo_comodidades.lua`, `prueba_192_vuelo_y_cursor.lua`, `prueba_197_comida_filo.lua`, `prueba_197_revive_seguro.lua`, `prueba_200_buscador_grupos.lua`, `prueba_200_lecciones.lua` y más

- `Aire.lua` — el aviso de que se te acaba el aire (1.5.0)
- `Barras.lua` — las barras de abajo con el estilo de Alfa
- `BlancoFlecha.lua` — el clic en la flecha también selecciona (1.7.1)
- `Botones.lua` — los botones del paso, con código propio (1.5.0)
- `Calidad.lua` — las comodidades del juego, con código propio (1.4.8)
- `Charla.lua` — tu chat, más a la mano (1.3.7)
- `Chat.lua` — el chat con el estilo de Alfa
- `Comodidades.lua` — Comodidades
- `Compras.lua` — comprar lo que pide el paso y reponer, con código propio (1.5.0)
- `Conexiones.lua` — quién se conecta, con su nivel, su clase y dónde anda (1.4.2)
- `CopiarNombre.lua` — «Copiar el nombre» en el clic derecho de un jugador (1.4.2)
- `Cuadro.lua` — el cuadro de información de las unidades (a quién apunta, rango de hermandad, ocultarlo en combate y verlo con Mayús)
- `Cursor.lua` — el círculo del cursor (1.9.2)
- `Dialogos.lua` — lo que se elige al hablar con un PNJ, con código propio (1.5.0)
- `Empieza.lua` — lo que empieza una misión, en el botón del objeto (1.5.0)
- `EspacioBolsas.lua` — el botón de las bolsas casi llenas (1.5.0)
- `Estilo.lua` — el estilo de Alfa fuera de sus ventanas
- `Experiencia.lua` — tu experiencia, la meta de la guía en la barra y el descanso, con código propio (1.5.0)
- `Fantasma.lua` — «¿Cuerpo o ángel?», con código propio (1.5.0)
- `Flechas.lua` — lo que escribiste antes, con las flechas (1.4.2)
- `Formas.lua` — la barra de una forma que está vacía
- `Ids.lua` — el número (ID) en el cuadro de información (1.3.7)
- `Info.lua` — la barra de información (1.3.7)
- `Juego.lua` — pequeños ajustes del juego (1.4.8)
- `Limpieza.lua` — fuera lo que ya nadie lee, con respaldo antes (1.5.6, L7)
- `MapaVuelo.lua` — el mapa de vuelo, con código propio (1.5.0)
- `Marcas.lua` — marcar un objeto como basura o para guardar (1.4.8)
- `Marcos.lua` — colores de clase en los marcos, los grifos de la barra de acción y la distancia de la cámara
- `Mejoras.lua` — el equipo en el globo, en las bolsas del juego y las piezas que te convienen (1.5.0)
- `Mercader.lua` — vender lo gris y reparar al hablar con un comerciante (1.4.8)
- `Minimapa.lua` — el minimapa (cuadrado, botones de addons ocultos y sin el menú de addons)
- `MinimapaEstilo.lua` — el minimapa con el estilo de Alfa
- `Misiones.lua` — aceptar y entregar misiones
- `MisionesAvisos.lua` — no pierdas lo que una misión pide (1.5.0, oleada 3)
- `MisionesDatos.lua` — lo que tu registro de misiones pide, a la mano (1.5.0, oleada 3)
- `MisionesGlobo.lua` — tus misiones en los globos (1.5.0, oleada 3)
- `MisionesMazmorra.lua` — en una mazmorra, solo sus misiones a la vista (1.5.0)
- `MisionesNivel.lua` — el nivel antes del título de cada misión (1.5.0, oleada 3)
- `MisionesTiempo.lua` — las misiones con tiempo (1.5.0, oleada 3)
- `Montar.lua` — el recordatorio de equitación (1.5.0)
- `Opciones.lua` — los ajustes de las comodidades de la guía y la API para los demás (1.5.0)
- `Pagina.lua` — su página, hecha con el Kit
- `ParaDespues.lua` — lo que la guía te pide más adelante, guardado (1.5.0)
- `Paso.lua` — el paso vivo de la guía, sin el motor (1.5.0)
- `Pedido.lua` — invitar a quien te lo pide por susurro (1.4.2)
- `Pendientes.lua` — te escribieron mientras peleabas (1.4.2)
- `Pestanas.lua` — pestañas del chat con lo que quieras ver (1.7.7, frente P)
- `Peticiones.lua` — lo que te piden otros jugadores (1.4.8)
- `Probador.lua` — el probador (botones de objetos y control de la animación)
- `Recargas.lua` — números en las recargas de tus barras (1.3.7)
- `Recompensas.lua` — las recompensas de misión, con código propio (1.5.0)
- `ReviveAqui.lua` — revive donde no te vuelvan a tumbar (1.9.7)
- `Sonidos.lua` — silenciar sonidos molestos (grupos del juego y una lista propia)
- `TeclaPaso.lua` — la tecla del paso también habla, despoja y acepta (1.5.0)
- `Textos.lua` — los textos en inglés (el español es el idioma principal y va escrito en el código)
- `Vuelo.lua` — la siguiente parada del vuelo
- `VueloReloj.lua` — el cronómetro de vuelo (1.5.0)

### `src/Alfa_Curacion/` — 16 archivos. 8.251 líneas
Pruebas que lo usan (31): `prueba_150_final.lua`, `prueba_151_bugs_visual.lua`, `prueba_155_misiones.lua`, `prueba_156_combate.lua`, `prueba_172_casillas.lua`, `prueba_177_cuadritos.lua`, `prueba_179_errores_cortes.lua`, `prueba_191_hueco_grupo_pelea.lua` y más

- `Asistente.lua` — el asistente de 3 pasos
- `Color.lua` — el color de los marcos
- `Hechizos.lua` — los hechizos, las ranuras del ratón y los preajustes
- `Listos.lua` — «¿Listos?» y los hechizos de apoyo que faltan en el grupo (1.3.7,
- `Mana.lua` — el maná de los curanderos del grupo
- `Mapa.lua` — el mapa del ratón
- `Marcos.lua` — los marcos de grupo y banda
- `Pagina.lua` — su página en la ventana de Alfa
- `Peligro.lua` — quién está en peligro, a la primera mirada
- `Perfiles.lua` — tus mapas de clics guardados (1.3.9)
- `Raton.lua` — el dibujo del ratón (1.3.9)
- `Revivir.lua` — «Faltan por revivir», a quién del grupo levantar al terminar la pelea (1.4.2)
- `SinBuff.lua` — quién no tiene tu hechizo de apoyo, en un ícono (1.4.0, mejora 41)
- `Tamanos.lua` — las medidas de tus marcos según el tamaño del grupo (1.4.0, mejora 40)
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES. El español es el idioma principal: aquí solo va su traducción
- `Tonos.lua` — cada quien su tono dentro de su clase

### `src/Alfa_Datos/` — 10 archivos. 45.431 líneas

- `Botin.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Contenido.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Historia.lua` — armado por tools/datos.py del juego instalado (tools/casc.py: QuestLineXQuest, QuestPOIBlob, QuestPOIPoint); solo ids y coordenadas. No se edita a mano.…
- `Indices.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Mazmorras.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Metas.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Misiones.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Objetos.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `ObjetosMundo.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Pnj.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…

### `src/Alfa_Datos_Botin/` — 4 archivos. 5.118 líneas

- `Botin.lua` — armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Grupos.lua` — armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números
- `Quien.lua` — armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números
- `Zonas.lua` — armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números

### `src/Alfa_Datos_Objetos/` — 3 archivos. 37.969 líneas

- `Catalogo.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Fuentes.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…
- `Indices.lua` — armado por tools/datos.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da el…

### `src/Alfa_Enciclopedia/` — 21 archivos. 14.326 líneas
Pruebas que lo usan (55): `prueba_189_enciclopedia.lua`, `prueba_191_arreglo_vistas.lua`, `prueba_191_cubre_datos.lua`, `prueba_191_ficha.lua`, `prueba_191_hueco_cosas_enciclopedia.lua`, `prueba_191_rev_datos.lua`, `prueba_200_editor_nombres.lua`, `prueba_200_enciclopedia_fin.lua` y más

- `Base.lua` — lo común
- `Blanco.lua` — la ficha corta del PNJ en el globo (1.5.0, R60)
- `BotinJefe.lua` — el botín de una banda o mazmorra, jefe por jefe (1.7.9)
- `BotinZona.lua` — lo que sueltan los enemigos de una zona (1.7.1)
- `Busquedas.lua` — tus búsquedas (1.7.1)
- `Catalogo.lua` — el catálogo de cada tipo, la búsqueda y los filtros
- `Coleccion.lua` — monturas y mascotas
- `Cuadro.lua` — el cuadro de un objeto al pasar el ratón y el menú del clic derecho (1.3.7,
- `Datos.lua` — sus datos, de AlfaDatos y del juego (1.5.0)
- `Fichas.lua` — lo que dice la ficha de cada cosa
- `GloboOrigen.lua` — de dónde sale un objeto y qué montura lleva alguien, en su globo (1.5.0, oleada 3)
- `Indices.lua` — los índices al revés
- `Legado.lua` — guía de los puntos del legado
- `Nombres.lua` — aprender los nombres del juego (1.5.0)
- `ObjetosPrueba.lua` — los objetos de prueba que el juego trae dentro y nadie da (1.7.2, punto 28) Armado por tools/objetos_prueba.py desde las bases de VMaNGOS (GPL-2.0 o…
- `Origen.lua` — cómo se consigue cada objeto y de qué facción es (1.3.8)
- `OtrasFormas.lua` — de dónde sale lo que «fuentes» no dice (1.7.2, punto 29) Armado por tools/objetos_prueba.py desde las bases de VMaNGOS (GPL-2.0 o posterior) y CMaNGOS…
- `Pagina.lua` — su página en la ventana de Alfa, los reemplazos de lo que fue del motor y lo que usan los demás módulos
- `Sabido.lua` — qué objetos son de prueba y qué se sabe de los que «fuentes» no dice (1.7.2, puntos 28 y 29)
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES. El español es el idioma principal: aquí solo va su traducción
- `Ventana.lua` — la ventana

### `src/Alfa_Guias/` — 1 archivos. 69 líneas

- `Catalogo.lua` — el catálogo de las guías de subir de nivel (se lee al entrar; los pasos van a pedido). Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS,…

### `src/Alfa_Guias_Alianza_1/` — 1 archivos. 1.828 líneas

- `Pasos1.lua` — los pasos de las guías de subir de nivel (Alianza, 1-20), parte 1. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior,…

### `src/Alfa_Guias_Alianza_2/` — 1 archivos. 3.572 líneas

- `Pasos1.lua` — los pasos de las guías de subir de nivel (Alianza, 20-40), parte 1. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior,…

### `src/Alfa_Guias_Alianza_3/` — 2 archivos. 4.012 líneas

- `Pasos1.lua` — los pasos de las guías de subir de nivel (Alianza, 40-60), parte 1. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior,…
- `Pasos2.lua` — los pasos de las guías de subir de nivel (Alianza, 40-60), parte 2. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior,…

### `src/Alfa_Guias_Horda_1/` — 1 archivos. 1.600 líneas

- `Pasos1.lua` — los pasos de las guías de subir de nivel (Horda, 1-20), parte 1. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior, y…

### `src/Alfa_Guias_Horda_2/` — 1 archivos. 2.682 líneas

- `Pasos1.lua` — los pasos de las guías de subir de nivel (Horda, 20-40), parte 1. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior, y…

### `src/Alfa_Guias_Horda_3/` — 2 archivos. 3.997 líneas

- `Pasos1.lua` — los pasos de las guías de subir de nivel (Horda, 40-60), parte 1. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior, y…
- `Pasos2.lua` — los pasos de las guías de subir de nivel (Horda, 40-60), parte 2. Armado por tools/guias.py desde los datos propios de Alfa (VMaNGOS, GPL-2.0 o posterior, y…

### `src/Alfa_Idioma/` — 1 archivos. 56 líneas

- `Idioma.lua` — el idioma de Alfa, aunque el juego esté en otro

### `src/Alfa_Inicio/` — 25 archivos. 12.846 líneas
Pruebas que lo usan (72): `prueba_197_su_hora_reparto.lua`, `prueba_199_metas_40_60.lua`, `prueba_199_planes_hoy.lua`, `prueba_200_inicio_numeros.lua`, `prueba_200_lecciones.lua`, `prueba_200_plurales.lua`, `prueba_200_tras60.lua`, `prueba_200_vuelta.lua` y más

- `Acomodo.lua` — cómo se acomoda Hoy (1.3.9)
- `Armas.lua` — tus armas (1.5.7, C2)
- `Avisos.lua` — la tarjeta de aviso
- `AvisosMotor.lua` — los avisos del motor, con el Kit
- `Barras.lua` — lo de Alfa en el cuadro de las barras de experiencia y de reputación del juego -- 1.3.7 (169, 177)
- `Camino.lua` — «Camino al 60» -- 1.2.9
- `Clase.lua` — la tarjeta «Para tu <clase>»
- `Comida.lua` — comida y agua -- 1.2.9
- `Ficha.lua` — tu ficha de cazador (1.4.2)
- `Franja.lua` — la franja de lo nuevo arriba de Hoy (1.5.6)
- `Inicio.lua` — la página «Cómo voy» (Mi personaje) y las piezas de la portada
- `Jugado.lua` — tu tiempo jugado 1.3.7 (191)
- `Listo.lua` — listo para la mazmorra -- 1.2.9
- `Montura.lua` — camino a tu montura (1.4.3, 74)
- `Nivel.lua` — el festejo de nivel (1.4.6)
- `ParaTi.lua` — «Para ti ahora» en Hoy (1.4.3)
- `Portada.lua` — la portada de Alfa (1.5.9)
- `Recordatorios.lua` — los recordatorios
- `Reputacion.lua` — tu reputación al día 1.3.7 (177)
- `Sesion.lua` — la sesión actual y el diario de sesiones
- `Subir.lua` — cuánto te falta para subir de nivel -- 1.3.7
- `Textos.lua` — textos en inglés El español es el idioma principal: aquí solo va su traducción al inglés, para los clientes que no son esMX ni esES (N.Textos)
- `Tiempo.lua` — «¿Cuánto tiempo tienes?», el plan de tu rato de juego -- 1.2.9
- `Tras60.lua` — qué sigue al llegar al 60 (2.0.0)
- `TuHora.lua` — dónde se va su hora (1.9.7)

### `src/Alfa_Lya/` — 49 archivos. 17.407 líneas
Pruebas que lo usan (78): `prueba_190_salto.lua`, `prueba_191_arreglo_resto.lua`, `prueba_191_cubre_datos.lua`, `prueba_191_hueco_nucleo_ajustes.lua`, `prueba_191_hueco_nucleo_lya.lua`, `prueba_200_lecciones.lua`, `prueba_botones.lua`, `prueba_letras.lua` y más

- `Ahora.lua` — Lya según el momento (1.2.9)
- `Animo.lua` — su ánimo, a la vista (1.4.3, 76)
- `Aprende.lua` — Lya aprende (1.2.8)
- `Cerebro.lua` — cuándo habla y qué dice
- `Charla.lua` — la plática de los ratos tranquilos
- `Clase.lua` — Lya te enseña tu clase (1.2.9)
- `Compartir.lua` — tu historia, para Discord (1.4.3, 78)
- `Contrato143.lua` — lo nuevo de la 1.4.3 para los demás módulos. Todo opcional: quien lo use, con guardas (type(fn) == "function")
- `Cumple.lua` — los cumpleaños (1.3.0)
- `Descanso.lua` — tu descanso (1.4.3, 79)
- `Dia.lua` — tu día de caza y lo que festeja (1.2.5)
- `EnGrupo.lua` — las Lyas de tu grupo se saludan (1.3.0)
- `Esencial.lua` — lo esencial en un minuto (1.4.3, 22)
- `Festejos.lua` — Lya festeja lo que logras con Alfa (1.3.8)
- `FinMazmorra.lua` — el fin de la mazmorra (1.2.8)
- `Foco.lua` — el modo foco (1.2.9)
- `Frases.lua` — lo que dice
- `Guia.lua` — «Pregúntale a Lya», la guía de todo Alfa (1.2.4)
- `Hablo.lua` — «¿Te hablo mucho?» (1.8.9, mejora 4)
- `Historias.lua` — las historias de tus misiones y los datos curiosos de cada zona
- `HoraReal.lua` — Lya según tu hora del día (1.3.8)
- `Jefes.lua` — un consejo para cada jefe (1.4.3, 75)
- `Llegada.lua` — un brinco al llegar (1.3.7c)
- `Logros.lua` — tus logros de Alfa (1.4.3, 77)
- `LoNuevo.lua` — lo nuevo para ti (1.4.3, 21)
- `Lore.lua` — datos curiosos de cada zona y lore del mundo
- `LoreMas.lua` — más lore del mundo y más datos de cada zona
- `LoreMisiones.lua` — el lore de tus misiones (1.4.0, 12)
- `Lya.lua` — la loba en pantalla y su globo
- `Mascota.lua` — Lya y tu mascota (1.3.0)
- `Memoria.lua` — lo que ya te contó esta semana (1.4.3, 71)
- `Momentos.lua` — los momentos (1.2.7)
- `Muerte.lua` — cuando caes (1.2.9)
- `Oficios.lua` — Lya y tus oficios (1.2.8)
- `Pagina.lua` — su página en la ventana de Alfa
- `Pausa.lua` — «¿Una pausa?» (1.3.8)
- `Recuerdos.lua` — sus recuerdos y sus días especiales (1.4.0, 12)
- `Retos.lua` — los retos de la semana (1.3.0)
- `Saberes.lua` — lo que sabe de tu gente, tu clase y tus profesiones, y sus consejos de amiga
- `Sugerencias.lua` — los ajustes para tu nivel (1.4.3, 27)
- `SuRitmo.lua` — una frase con tu ritmo al entrar (1.8.3, mejora 26)
- `SuVoz.lua` — tus misiones en su voz (1.3.0)
- `Temporada.lua` — tu temporada con la manada (1.4.0, 11)
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES El español es el idioma principal
- `TuFicha.lua` — Lya comenta tu ficha (1.4.3, 72)
- `TuHistoria.lua` — tu historia (1.2.8)
- `VentanaHistorias.lua` — la ventana Historias
- `VentanaTemporada.lua` — la ventana de tu temporada con la manada (1.4.0, 11)
- `Voz.lua` — su voz y su cuerpo

### `src/Alfa_Manada/` — 51 archivos. 21.484 líneas
Pruebas que lo usan (67): `prueba_182_pedir_grupo.lua`, `prueba_188_bateria_grupo5.lua`, `prueba_189_saludo_reload.lua`, `prueba_190_dia_largo.lua`, `prueba_191_paginas_reposo.lua`, `prueba_191_rev_paginas.lua`, `prueba_191_ruido.lua`, `prueba_insignias.lua` y más

- `Aprende.lua` — lo que Alfa aprende de Forever, compartido con la hermandad (1.4.7)
- `Bienvenida.lua` — la bienvenida a la manada (1.4.0, 52)
- `Botin.lua` — el botín de la manada (1.3.0)
- `Buscador.lua` — «¿Quién hace esta misión?» (1.7.0, frente G: G3 y G6)
- `Callados.lua` — silenciar a un lobo (1.4.0, 56)
- `Canal.lua` — el canal oculto entre los usuarios de Alfa
- `CazanContigo.lua` — la ventana «Cazan contigo» (1.7.0, frente G: G2, G5 y G6)
- `Censo.lua` — los lobos de tu hermandad que usan Alfa (1.3.9)
- `Cerca.lua` — un lobo de la manada anda cerca (1.3.2)
- `Cita.lua` — la cita de la manada (1.2.8)
- `Clan.lua` — los datos del clan que se muestran en su página
- `Companeros.lua` — con quién cazaste (1.4.2)
- `Compartir.lua` — compartir tu plan o tu guía con un lobo (1.3.8)
- `Encargos.lua` — el tablón de encargos, «¿quién me hace esto?» (1.4.3)
- `Ficha.lua` — la ficha de cada lobo (1.3.8)
- `Gente.lua` — quién es quién. Tu grupo o banda (con la API del juego) y los usuarios de Alfa que aceptaron compartir su ubicación (lo que llega por Red.lua). Nada más: ni…
- `Grupo.lua` — tu grupo con Alfa (1.5.0, oleada 3)
- `GrupoBotin.lua` — el botín que le falta a tu grupo (1.5.0, oleada 3)
- `GrupoPanel.lua` — el panel del grupo (1.5.0, oleada 3)
- `Guaridas.lua` — las guaridas (1.2.4)
- `Hazanas.lua` — las hazañas de la manada (1.4.3)
- `Hermandad.lua` — compartir con tu hermandad, con una sola pregunta (1.5.7, P4)
- `Ignorados.lua` — la lista de ignorados de la manada (1.4.3)
- `Insignias.lua` — las insignias de la manada
- `Invitar.lua` — «Invitar al clan» en el menú del clic derecho de un jugador (su retrato, su nombre en el chat, tu grupo o banda, la lista de una comunidad). Se abre con tu…
- `Juntos.lua` — cazar juntos (1.2.7)
- `Llamado.lua` — llamar a la manada (1.2.6)
- `Logros.lua` — los logros de la manada y la semana de la manada (1.2.9)
- `LoQueCompartes.lua` — lo que compartes con la manada y cómo viaja (1.5.0)
- `Manada.lua` — el módulo. Registra la página, los ajustes y el comando /alfa manada, mueve el pulso (grupo, envío de tu posición, marcas del mapa) y publica el contrato…
- `Mapa.lua` — la manada en el mapa del mundo y el minimapa
- `Marcador.lua` — el marcador por bando (1.3.9, pedido de Toxic)
- `Mentor.lua` — el mentor de la manada (1.3.0)
- `Notas.lua` — las notas del lobo (1.2.8)
- `Pagina.lua` — su página en la ventana de Alfa, hecha con el Kit
- `Plano.lua` — cambiar de plano cuando está lleno (1.2.9)
- `QuienTiene.lua` — «¿Quién tiene...?» (1.2.9)
- `QuienVa.lua` — ¿quién va? (1.2.8)
- `Raro.lua` — marcar el raro para todos (1.2.7)
- `Red.lua` — los mensajes entre los Alfa de la manada
- `Reloj.lua` — los raros con reloj (1.2.8)
- `Retrato.lua` — la insignia en el retrato (1.2.2)
- `Rezagados.lua` — nadie se queda atrás (1.4.3)
- `Saludo.lua` — el saludo de la manada (1.2.7)
- `Seguir.lua` — "Seguir" a alguien de la manada con la flecha de Alfa (la del motor: el estilo de la flecha de lobo lo pone la apariencia) y su ruta
- `Semana.lua` — «La manada esta semana», lo que pasó (1.4.3)
- `Tablon.lua` — el tablón de la manada (1.3.0)
- `Textos.lua` — los textos en inglés (el español es el idioma principal y va escrito en el código)
- `Util.lua` — piezas comunes del módulo (nombres, posiciones, distancias, tiempos, susurros e invitaciones)
- `Viajes.lua` — los viajes que Alfa aprende, compartidos con tu hermandad (1.4.9)
- `Vigilar.lua` — «Avisarme cuando se conecte» (1.4.2)

### `src/Alfa_Mazmorras/` — 41 archivos. 23.180 líneas
Pruebas que lo usan (79): `prueba_196_conviene.lua`, `prueba_196_llevar.lua`, `prueba_196_monasterio_partes.lua`, `prueba_196_papel.lua`, `prueba_196_preparame.lua`, `prueba_197_comida_filo.lua`, `prueba_199_una_cuenta.lua`, `prueba_200_tras60.lua` y más

- `Ajustes.lua` — sus ajustes, en Ajustes > Descubrir > Mazmorras
- `AntesDelJefe.lua` — antes de jalar a un jefe (1.4.3, mejoras 42 y 48)
- `Aprender.lua` — Alfa aprende las mazmorras de Forever al jugarlas (1.5.6, F4)
- `Avisos.lua` — los avisos de jefes del propio juego
- `BotinGrupo.lua` — el lector del chat de botín (1.3.7; 1.8.0: todas las líneas de una tirada)
- `BotinJefe.lua` — lo que cae en tus bandas, por jefe (1.7.9)
- `Brujula.lua` — el mapa y la brújula de la mazmorra (1.4.3)
- `Capa.lua` — las entradas de mazmorras en los mapas y el minimapa
- `Consumibles.lua` — lo que te falta tomar antes de un jefe (1.3.7)
- `Contraste.lua` — ¿el plano y tu lugar coinciden? (1.7.2, punto 35)
- `Conviene.lua` — ¿mazmorra o misiones? (1.9.6)
- `Cotejo.lua` — «Prepárame» con su lista de cotejo (1.3.9)
- `Cronometro.lua` — el cronómetro de las mazmorras (1.3.7)
- `Datos.lua` — datos y progreso
- `EnVivo.lua` — la mazmorra en vivo (1.2.9)
- `Intentos.lua` — los intentos contra cada jefe (1.4.2)
- `JefesInvocados.lua` — los jefes que no están puestos desde el principio (1.7.0, M5; Armado por tools/botin.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (): no se…
- `LugaresForever.lua` — dónde están los jefes de las mazmorras de Forever (1.7.8)
- `MapaDentro.lua` — el mapa por dentro (1.3.9)
- `Nombres.lua` — el nombre de cada jefe (1.7.8, mapa)
- `Papel.lua` — voy de tanque o voy de daño (1.9.6)
- `ParaMi.lua` — «¿Qué cae aquí para mí?» (1.4.0, mejora 43)
- `Partes.lua` — las que son varias (1.9.6)
- `Perseguir.lua` — perseguir una pieza de un jefe (1.9.9)
- `Piezas.lua` — las piezas propias de la página, hechas con el Kit
- `PinJefe.lua` — lo que suelta cada jefe y el jefe en 3D, desde su pin del mapa (1.4.6)
- `Plan.lua` — qué misiones de una mazmorra puedes tomar ya y qué le falta a cada una de las demás
- `PlanosJuego.lua` — el plano real de cada mazmorra (datos). GENERADO por tools/planos_juego.py (1.7.8) desde el juego instalado: no se edita a mano. Solo números: el recuadro…
- `Podio.lua` — el podio de la manada (1.4.6)
- `PorPoner.lua` — comida y filo, lo que ya llevas y no traes puesto (1.9.7)
- `Reemplazos.lua` — toma el lugar del diario de mazmorras del motor y de su tarjeta de "mazmorra abierta"
- `Reiniciar.lua` — «Reiniciar la mazmorra» al salir 1.4.0 (diario, 91)
- `Rendir.lua` — lo que te deja cada vuelta (1.9.6)
- `Resumen.lua` — el resumen al terminar una mazmorra (1.3.8)
- `Rotulos.lua` — dónde va cada nombre en el plano (1.7.2, punto 33)
- `TarjetaTirada.lua` — la tarjeta de la tirada, junto a la ventana de tirada del juego (1.8.0)
- `Textos.lua` — textos en inglés El español es el idioma principal: cada texto se escribe en español en el código, dentro de L["..."], y aquí va su traducción al inglés.…
- `Tiradas.lua` — las tiradas del botín, con todos los que tiraron (1.8.0)
- `Vista.lua` — la página en la ventana de Alfa, hecha con el Kit
- `VistaTiradas.lua` — «Tiradas», la lista de lo que se tiró en tu grupo y su detalle (1.8.0)
- `Vuelta.lua` — la vuelta, un solo registro para todo Alfa (1.5.7, P1/P4/P8)

### `src/Alfa_Mazmorras_Consejos/` — 15 archivos. 812 líneas

- `Consejos/CastilloDeColmilloOscuro.lua` — consejos por jefe para principiantes Castillo de Colmillo Oscuro (shadowfang-keep). Formato en LEEME.md
- `Consejos/CavernasDeBrazanegra.lua` — consejos por jefe para principiantes Cavernas de Brazanegra (blackfathom-deeps). Formato en LEEME.md
- `Consejos/CuevasDeLosLamentos.lua` — consejos por jefe para principiantes Cuevas de los Lamentos (wailing-caverns). Formato en LEEME.md
- `Consejos/Gnomeregan.lua` — consejos por jefe para principiantes Gnomeregan (gnomeregan). Formato en LEEME.md
- `Consejos/HoradoRajacieno.lua` — consejos por jefe para principiantes Horado Rajacieno (razorfen-kraul). Formato en LEEME.md
- `Consejos/Maraudon.lua` — consejos por jefe para principiantes Maraudon (maraudon). Formato en LEEME.md. 1.9.6: escrito desde las bases libres del proyecto (docs/LEGAL.md). hz = los…
- `Consejos/MazmorrasDeVentormenta.lua` — consejos por jefe para principiantes Mazmorras de Ventormenta (stormwind-stockade). Formato en LEEME.md
- `Consejos/MinasDeLaMuerte.lua` — consejos por jefe para principiantes Minas de la Muerte (deadmines). Formato en LEEME.md
- `Consejos/MonasterioEscarlata.lua` — consejos por jefe para principiantes Monasterio Escarlata (scarlet-monastery). Formato en LEEME.md
- `Consejos/SimaIgnea.lua` — consejos por jefe para principiantes Sima Ígnea (ragefire-chasm). Formato (también en LEEME.md): [id de PNJ del jefe] = { { "español", "English", rol =…
- `Consejos/TemploSumergido.lua` — consejos por jefe para principiantes El templo de Atal'Hakkar, el Templo Sumergido (sunken-temple). Formato en LEEME.md. 1.9.6: escrito desde las bases…
- `Consejos/Uldaman.lua` — consejos por jefe para principiantes Uldaman (uldaman). Formato en LEEME.md
- `Consejos/ZahurdaRajacieno.lua` — consejos por jefe para principiantes Zahúrda Rajacieno (razorfen-downs). Formato en LEEME.md
- `Consejos/ZulFarrak.lua` — consejos por jefe para principiantes Zul'Farrak (zulfarrak). Formato en LEEME.md. 1.9.6: escrito desde las bases libres del proyecto (docs/LEGAL.md). hz =…
- `Entregar.lua` — se los da a Alfa_Mazmorras al cargar (1.5.0, O57). Va al final del .toc: para entonces cada archivo de Consejos/ ya puso lo suyo en M.Consejos

### `src/Alfa_Mundo/` — 45 archivos. 22.172 líneas
Pruebas que lo usan (91): `prueba_191_partida2.lua`, `prueba_191_rev_flecha.lua`, `prueba_191_rodear.lua`, `prueba_194_caidas_mision.lua`, `prueba_197_revive_seguro.lua`, `prueba_200_atoros.lua`, `prueba_200_guia_abre_ligera.lua`, `prueba_200_lecciones.lua` y más

- `BotonViaje.lua` — el botón del hechizo de viaje bajo la flecha (1.5.0)
- `Buscar.lua` — buscar un lugar por su nombre y la leyenda de las capas (1.3.9, mejora 78)
- `Capas.lua` — un solo control de capas para todo lo que se pinta en los mapas
- `Cerrados.lua` — los tramos que la flecha rodea, en el mapa (1.8.6)
- `ClicMapa.lua` — ir a cualquier lugar con un clic en el mapa (1.5.0)
- `CostaDatos.lua` — la costa del terreno del mapa de Alfa (datos). GENERADO por tools/bordes.py costa (1.5.8): Alfa midió en los mosaicos del minimapa del juego instalado dónde…
- `Datos.lua` — geometría del mapa continuo
- `Descubrir.lua` — lo que te falta en tu zona (1.2.9)
- `Destino.lua` — a dónde vas, en el mapa del juego y el minimapa (1.5.0)
- `DistanciaPines.lua` — a qué distancia está cada pin (1.3.7c)
- `Editor.lua` — la ficha de un marcador, para ponerlo o cambiarlo (Toxic / La Jauría)
- `Emergente.lua` — la base de los paneles que se abren desde un botón (las capas y los marcadores)
- `Entradas.lua` — entradas y salidas
- `Exploracion.lua` — las piezas del mapa, las que ya pisaste y las que no (1.5.0)
- `Horarios.lua` — los horarios de barcos de La Jauría (1.4.0, mejora 37; 1.5.0 con lo de Alfa)
- `InfoMapa.lua` — lo que Alfa agrega al mapa del juego y al minimapa (1.5.0)
- `Ir.lua` — «Llévame» a quien sea, escribiendo su nombre (1.4.0, mejora 39)
- `Lienzo.lua` — el arte del mapa continuo
- `LineaJuego.lua` — la línea de la ruta en el mapa del juego y en el minimapa (1.5.0)
- `MapaJuego.lua` — el control de capas en el mapa del juego y la tecla del mapa
- `Marcadores.lua` — tus marcadores
- `Marcas.lua` — lo que se dibuja encima del mapa continuo (Toxic / La Jauría)
- `MisionesColor.lua` — misiones cercanas por color (1.3.8)
- `MisionesMapa.lua` — tus misiones en el mapa y el minimapa (1.5.0, oleada 3, B7)
- `Mundo.lua` — la página del módulo, sus comandos y su tecla (Toxic / La Jauría)
- `Niveles.lua` — los niveles de cada zona, de los datos de Alfa (1.4.9)
- `NivelesDatos.lua` — armado por tools/niveles.py con los datos de Alfa (src/Alfa_Datos: VMaNGOS, GPL-2.0 o posterior, y CMaNGOS Classic-DB,) y los mapas que Alfa midió en el…
- `PanelCapas.lua` — el panel de capas que abre el botón del mapa (el de Alfa y el del juego)
- `PanelMarcadores.lua` — la lista de tus marcadores
- `Peligros.lua` — los peligros y los raros de tu zona (1.3.0)
- `Pines.lua` — los pines propios de Alfa (1.4.9)
- `PinesViaje.lua` — vuelos, muelles y posadas en el mapa del juego (1.5.0)
- `RarosPines.lua` — los raros y los tesoros en el mapa y el minimapa (1.5.0, oleada 3)
- `Rastro.lua` — tu camino de hoy en el mapa de Alfa (1.3.7c)
- `RejillaDatos.lua` — armado por tools/territorios.py con los mapas que Alfa midió en el juego (/alfa mapas). No se edita a mano. La rejilla de zonas de cada continente (qué zona…
- `RevelarDatos.lua` — las piezas del mapa de cada zona (datos). GENERADO por tools/revelar.py (1.7.2) del juego instalado: 572 piezas de 45 mapas (972 archivos). Solo números: el…
- `Servicios.lua` — tus entrenadores y tus provisiones en el mapa (1.4.0, mejoras 35 y 36)
- `ServiciosDatos.lua` — armado por tools/servicios.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); no se edita a mano. Solo números: id del PNJ, a quién atiende (1…
- `Siguientes.lua` — los pasos que siguen de la guía, numerados (1.5.1)
- `TerrenoDatos.lua` — qué mosaicos del minimapa tiene cada continente (datos). GENERADO desde TerrainWorldMap (MIT, Dramacydal; LICENSE-TerrainWorldMap.txt),…
- `Territorios.lua` — armado por tools/territorios.py con los mapas que Alfa midió en el juego (/alfa mapas). No se edita a mano. Las zonas con máscara de su territorio…
- `Textos.lua` — textos en inglés (el español es el idioma principal)
- `Trayecto.lua` — tu camino en el mapa de Alfa
- `Ventana.lua` — la ventana del mapa continuo
- `VueloCerca.lua` — «Aquí cerca hay un vuelo que no conoces» 1.4.0 (diario, 99)

### `src/Alfa_Nucleo/` — 70 archivos. 44.752 líneas
Pruebas que lo usan (1): `prueba_121.lua`

- `Aprende.lua` — Alfa aprende Forever (1.4.7): quién da y recibe cada misión, dónde están los PNJ y qué sueltan
- `AprendeBotin.lua` — el botín que viste tú, junto con el de tu hermandad (1.7.2, punto 24)
- `Bolsas.lua` — una sola lectura de tus bolsas (1.8.4, extra 1)
- `Comandos.lua` — los comandos de /alfa a la mano (1.4.0, 110 y 111)
- `Confirmar.lua` — lo que cada módulo pide confirmar en el juego (1.4.3, mejora 1)
- `Confirmar190.lua` — lo de la 1.8.2 a la 1.8.9 que solo se ve en el juego, para /alfa confirmar (1.9.0, batería, mejora 4)
- `Cuadros.lua` — el modo ligero solo (2.0.0). toxic3000
- `DatosBotin.lua` — el botín de cada criatura
- `DatosPropios.lua` — los datos propios de Alfa en el juego (1.4.6)
- `Diario.lua` — un solo oído del registro de misiones (1.4.9, mejora O8)
- `Enlaces.lua` — leer los enlaces del juego, los de siempre y los de Forever (1.5.7)
- `Entrada.lua` — la entrada en silencio (1.3.3)
- `Errores.lua` — los errores de Alfa que se atrapan (1.2.9)
- `Eventos.lua` — eventos más baratos (1.3.5)
- `Experiencia.lua` — una sola cuenta de experiencia por hora (1.5.7, P2)
- `Faccion.lua` — la Horda y la Alianza, cada una por su lado (1.3.8)
- `Guardado.lua` — el testigo de guardado y el guardián de lo guardado (1.5.8)
- `Guia.lua` — la guía que sigues, leída del motor de guías propio (1.5.0)
- `Informe.lua` — los datos técnicos del reporte (1.3.9)
- `Inventario.lua` — de qué está hecha su memoria (2.0.0). toxic3000
- `Kit/Anuncio.lua` — el anuncio animado (1.2.7; estilos y turnos, 1.3.7; la franja de cine, 1.4.0)
- `Kit/Armazon.lua` — el armazón de la ventana de Alfa
- `Kit/Ayuda.lua` — «¿Qué es esto?», la ayuda de cada control (1.3.0)
- `Kit/Bando.lua` — la temática por bando (1.3.9, pedido de Toxic)
- `Kit/Barra.lua` — dos piezas del Kit para las páginas sencillas (1.5.9)
- `Kit/Basicos.lua` — piezas básicas
- `Kit/Bloques.lua` — bloques de página
- `Kit/Comun.lua` — lo que la interfaz de Alfa usaba del motor, ahora en el Kit (1.4.8)
- `Kit/Estilos.lua` — elegir el estilo y el acento
- `Kit/Firmas.lua` — la firma de cada módulo (1.3.8)
- `Kit/Formas.lua` — formas del diseño A
- `Kit/Movible.lua` — todo lo de Alfa en pantalla se mueve (1.4.0, n.º 78)
- `Kit/Piel.lua` — la piel de las ventanas de Alfa
- `Kit/Piezas.lua` — las piezas de la ventana de Alfa
- `Kit/Plantillas.lua` — plantillas de página
- `Kit/Raton.lua` — el ratón es del jugador (1.4.1)
- `Kit/Tokens.lua` — tokens del diseño A
- `Kit/Ventanas.lua` — ventanas, diálogos y avisos
- `Lecciones.lua` — los primeros niveles, de la mano (2.0.0)
- `Lecturas.lua` — lecturas comunes de otras áreas de Alfa, sin el motor (1.5.0)
- `Limpia.lua` — la pantalla limpia (1.3.0)
- `Llegadas.lua` — en qué versión llegó cada ajuste (1.4.3, mejora 99)
- `Mando.lua` — Alfa con mando (1.5.0, oleada 3)
- `Mapas.lua` — mide los mapas del juego (1.4.6)
- `Medidas.lua` — lo que midió el juego en cada entrada, guardado (1.5.6, R10)
- `MedidaVersion.lua` — un resumen chico de cada versión, para compararla con la anterior (1.9.4, punto 8)
- `Modo.lua` — Alfa sencillo o completo (1.2.9)
- `Momentos.lua` — los momentos (1.3.7)
- `Nucleo.lua` — Núcleo de los módulos propios
- `Oro.lua` — un solo contador del oro (1.7.0, E2)
- `PedirGrupo.lua` — «Pedir grupo» en un clic (1.8.2, mejora 10)
- `Pista.lua` — las pistas de los gestos (1.5.7, P6)
- `PorVer.lua` — lo que falta por ver, a su hora (1.8.3, mejora 47)
- `Posicion.lua` — tu posición, una vez por cuadro (1.5.6, R8)
- `Raros.lua` — el olfato de raros y tesoros de Alfa (1.5.0, oleada 3)
- `Reloj.lua` — un solo reloj para las tareas de Alfa (1.2.9)
- `Respaldos.lua` — respaldos automáticos de tus ajustes (1.2.9)
- `Revisar.lua` — /alfa revisar (1.4.0)
- `Seguro.lua` — lo nuevo con red (1.4.3, mejoras 8, 23, 25 y 99)
- `Sistema.lua` — los mensajes del sistema, un solo oído para todo Alfa (1.4.3)
- `Sondas194.lua` — preguntas calladas al juego, para lo que viene después (1.9.4, punto 9)
- `SondasJuego.lua` — sondas de solo lectura de la 1.7.7 (las barras de acción y dos dudas del juego)
- `SuHora.lua` — «Su hora», lo que mejor te funciona (1.8.2, mejora 7)
- `Textos.lua` — textos en inglés del Kit para clientes que no son esMX/esES. El español es el idioma principal: aquí solo va su traducción
- `UltimaVez.lua` — «La última vez…» (1.3.8)
- `Unidades.lua` — un solo oído para las unidades que ves (1.5.0, O51)
- `Uso.lua` — qué páginas y botones de Alfa usas (1.7.0, E5; 1.7.1, U1: todas)
- `Viejas.lua` — las piezas viejas de Alfa que alguien dejó en AddOns (1.5.0)
- `Voz.lua` — lo importante, en voz alta (1.4.3, mejora 83)
- `Zonas.lua` — llegar a una zona se siente (1.3.7)

### `src/Alfa_Pesca/` — 25 archivos. 11.180 líneas
Pruebas que lo usan (32): `prueba_173_pesca.lua`, `prueba_178_globos.lua`, `prueba_178_globos_modulos.lua`, `prueba_187_en_su_ventana.lua`, `prueba_191_cubre_pesca.lua`, `prueba_191_hueco_mundo_pesca.lua`, `prueba_191_ruido.lua`, `prueba_200_pesca_datos.lua` y más

- `Aqui.lua` — qué pica aquí y tus mejores lugares (1.4.2)
- `Barra.lua` — la barra de pesca
- `Cocina.lua` — cocina junto al agua
- `Compat.lua` — Pesca
- `Datos.lua` — los datos fijos de la pesca
- `DatosAlfa.lua` — lo que se pesca, de los datos de Alfa (1.5.6, L3)
- `Diario.lua` — el diario de pesca
- `Equipo.lua` — el equipo, los cebos y los juguetes de pesca
- `Estadisticas.lua` — estadísticas y logros
- `Guia.lua` — la guía de pesca
- `Jauria.lua` — la tabla de pescadores de La Jauría
- `MetaDia.lua` — la meta del día (1.4.0, plan 49;
- `Metas.lua` — las metas de pesca
- `Pagina.lua` — su página en la ventana de Alfa
- `Pelear.lua` — «A pelear» / «Volver a mi equipo»
- `Pesca.lua` — Pesca
- `Pescador.lua` — tamaños, récords, tu nivel de pescador y el pez de la semana
- `Previa.lua` — la ventana de antes de pescar
- `Registro.lua` — el registro
- `Temporada.lua` — los eventos y los peces de horario 1.4.3 (plan 59): «aviso de horario y lugar de los peces de evento o temporada»
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES. El español es el idioma principal: aquí solo va su traducción
- `Ventana.lua` — la ventana de pesca
- `VistaCocina.lua` — la pestaña Cocina
- `VistaPescador.lua` — la pestaña Pescador
- `VistaSesiones.lua` — la pestaña Sesiones

### `src/Alfa_Recoleccion/` — 17 archivos. 7.780 líneas
Pruebas que lo usan (38): `prueba_182_carga_medida.lua`, `prueba_183_juntar_camino.lua`, `prueba_187_en_su_ventana.lua`, `prueba_191_arreglo_resto.lua`, `prueba_191_cubre_datos.lua`, `prueba_191_cubre_mundo.lua`, `prueba_191_hueco_mundo_recoleccion.lua`, `prueba_198_veta_botin.lua` y más

- `Avisos.lua` — dos avisos en el momento justo 1.4.0 (diario, 96 y 97)
- `BaseIndice.lua` — el índice de la base de nodos propia (1.5.0)
- `Catalogo.lua` — el catálogo de recursos de Alfa (1.5.0, escrito de cero;,)
- `Desuello.lua` — «Subir Desuello» (1.5.2)
- `Deteccion.lua` — saber qué recolectaste y dónde,)
- `EnElCamino.lua` — juntar en el camino (1.8.3, mejora 18)
- `Junta.lua` — los pasos de guía que piden juntar un mineral o una hierba,). 1.4.0, plan 73 (Toxic: «buscando Mena de estaño a nivel 33 en Los Humedales la flecha me…
- `Llevar.lua` — «Llévame» a un material que se recolecta,). 1.3.9, pedido de Toxic: «Buscando plata me manda a un lugar donde literalmente no hay»
- `Mapa.lua` — los nodos y la ruta en el mapa del mundo,)
- `MapaMundo.lua` — los nodos en el mapa continuo de Alfa_Mundo,). 1.1.8
- `Minimapa.lua` — los nodos en el minimapa,)
- `Nodos.lua` — los nodos, los filtros y el historial,)
- `Pines.lua` — el aspecto de un pin y su cuadro de información,). Lo comparten el mapa del mundo y el minimapa
- `Recoleccion.lua` — nodos, rutas de farmeo e historial
- `Ruta.lua` — la ruta de farmeo,)
- `Subir.lua` — dónde subir tu Minería o tu Herboristería (1.4.2)
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES. El español es el idioma principal y va en el código, dentro de L["..."]

### `src/Alfa_Recoleccion_Nodos/` — 1 archivos. 1.069 líneas

- `BaseAlfa.lua` — los puntos de la base de nodos propia (1.4.7; 1.5.0 a pedido)

### `src/Alfa_Rutas/` — 121 archivos. 61.122 líneas
Pruebas que lo usan (181): `prueba_199_planes_hoy.lua`, `prueba_199_subasta_mejora.lua`, `prueba_199_una_cuenta.lua`, `prueba_200_plurales.lua`, `prueba_botones.lua`, `prueba_humedales.lua`, `prueba_letras.lua`, `prueba_rutas.lua` y más

- `Ajustar.lua` — «Tu ruta» se acomoda sola (1.7.0, R3 y R4)
- `Alarga.lua` — «Este paso se alarga» (1.9.5, punto 6)
- `AlDia.lua` — una guía de nivel sigue al jugador 1.5.6 (G2) «Ponerte al día»; 1.5.9b: ya no se pregunta, va sola
- `AlLado.lua` — sigue una misión y haz las de al lado (1.9.5, punto 2)
- `AlSubir.lua` — las misiones que se abren al subir de nivel (1.4.2)
- `Asistente.lua` — el asistente "¿Qué quieres hacer?"
- `Banda.lua` — la banda de color de los títulos 1.4.0 (70)
- `Barcos.lua` — barcos y zepelines en el mapa, con su cuenta atrás 1.3.0
- `Base.lua` — piezas comunes (ramas, datos guardados, plantillas, exportar e importar)
- `Biblioteca.lua` — la biblioteca de guías
- `Cadena.lua` — la cadena completa de una misión 1.3.0
- `CadenaObjeto.lua` — de un objeto a las misiones que lo dan, con su cadena (1.8.1)
- `Cadenas.lua` — las cadenas de misiones 1.2.7
- `Camino.lua` — elegir el camino cuando una guía termina en varias (Toxic / La Jauría)
- `Cerca.lua` — «Buscar cerca», los lugares que más se buscan
- `CercaBuscar.lua` — el buscador de «Buscar cerca» (1.5.0, oleada 3)
- `CercaMisiones.lua` — «Misiones para ti» en Buscar cerca 1.4.9 (R20)
- `Cerrar.lua` — el plan para cerrar tus misiones ("Liberar"). Toxic / La Jauría
- `CerrarTodo.lua` — «Cerrar mis misiones», de punta a punta 1.3.9
- `Circuito.lua` — el circuito de la zona 1.3.0
- `Ciudad.lua` — una sola parada en la ciudad (1.9.8; antes, 1.4.0, «entrenar y vender» al cerrar misiones)
- `Ciudades.lua` — «Llévame a…» por ciudad (1.4.3, 40)
- `Comprar.lua` — «Comprar lo que falta» en las guías de oficio 1.4.0 (31)
- `Confirmar.lua` — «Confirma en el juego» 1.4.0 (7)
- `Conseguir.lua` — «Un plan para conseguir…» 1.4.3, pedido de Toxic: «Que se hagan planes más personalizados, tipo "quiero conseguir 40 lingotes". Que si el paso 1 es…
- `Contrato.lua` — lo que esta área ofrece a las demás
- `Datos.lua` — lo que Rutas lee de los datos de Alfa y del juego (1.5.0, oleada 3)
- `DeCamino.lua` — lo que queda de camino en un viaje largo (1.9.5, punto 3)
- `DeDonde.lua` — «¿De dónde sale?» de lo que una misión te pide juntar 1.4.9 (R21)
- `Destrabar.lua` — destrabar un oficio que llegó a su tope (1.9.8)
- `Dia40.lua` — el día del 40 en un solo viaje (1.9.4)
- `Diario.lua` — tu registro casi lleno 1.3.9 (27)
- `Disponible.lua` — si una misión se puede tomar ya y, si no, qué falta para tomarla
- `EnBanco.lua` — «Eso ya lo tienes en el banco» (1.4.3, 34)
- `EnCurso.lua` — «Lo que sigues» (1.3.7), todo lo que tienes en curso
- `Entrega.lua` — el PNJ de la entrega, marcado en el minimapa 1.4.0 (29)
- `Entrenador.lua` — «Aprender todo» en el entrenador 1.4.0 (diario, 90)
- `Escalon.lua` — las metas del 40 al 60, después de aprender a montar (1.9.9)
- `Escolta.lua` — «Ojo: es de escolta» o «con tiempo» antes de aceptarla (1.4.3, 32)
- `Fiesta.lua` — la fiesta de hoy (1.5.7, C8)
- `Flecha.lua` — el clic derecho en la flecha, todo lo de la flecha a la mano (1.4.2)
- `Foco.lua` — modo foco en el rastreador 1.2.9
- `ForjasDatos.lua` — las forjas y los yunques de los pueblos. Lo arma tools/forjas.py (VMaNGOS, GPL-2.0 o posterior); no se edita a mano. Solo numeros: continente, x, y del…
- `Grifo.lua` — «Toma el grifo» 1.3.8
- `Grises.lua` — misiones grises que puedes soltar 1.3.0
- `Grupo.lua` — misiones de élite y compartir con tu grupo 1.2.9
- `Guias.lua` — las rutas como guías del motor propio (AlfaGuia, 1.5.0). Cada ruta compilada es una guía «Mis rutas» (categoría "plan"), así que la flecha, los pasos, el…
- `Hacer.lua` — «¿Qué quieres hacer?», el motor (1.5.9)
- `Historial.lua` — tus guías terminadas, con su fecha y su tiempo 1.4.0 (32)
- `Historias.lua` — las historias de Forever (1.5.7, C7)
- `Hogar.lua` — «Piedra de hogar a tiempo» 1.2.8
- `Hora.lua` — «Una hora de caza» y cuánto te falta -- 1.2.7
- `HoyPlan.lua` — cuánto le falta a tu plan y qué toca hoy, en una línea arriba de Planes (1.9.9)
- `Indice.lua` — el índice de misiones de este personaje y las piezas para medirlas (XP, oro estimado, dónde empiezan y terminan, cuánto camino y esfuerzo llevan) y para…
- `IrMision.lua` — «Llévame» a cualquier misión de tu registro y «La misión más cerca» (1.4.2)
- `Legado.lua` — los retos del Legado en tu camino (1.5.7, C6)
- `Ligero.lua` — lo que se sabe sin armar el índice 1.3.2
- `Lineas.lua` — avisos que ahora son UNA línea del recuadro (1.8.5, frente «recuadro»)
- `ListaAviso.lua` — «¡Lista para entregar!», tu misión terminada con la flecha a un clic (1.4.2)
- `Mandados.lua` — vender, reparar y entrenar, cuando de verdad hace falta (1.9.5, punto 7)
- `Maneras.lua` — la mejor manera de conseguir cada cosa (1.5.9)
- `MapaGrupo.lua` — el mapa de misiones de tu grupo 1.3.0
- `MejorarEquipo.lua` — el plan «Mejorar mi equipo» y el oro que no se toca (1.9.9)
- `MetasMapa.lua` — las otras metas del paso de ahora en el mapa (1.5.5)
- `MiNivel.lua` — «Saltar a mi nivel» 1.4.0 (26)
- `MisMisionesZonas.lua` — «Por terminar» de Mis misiones, por zona, por continente o todas juntas
- `Montura.lua` — la flecha «a pie o en montura» (1.4.3, 36)
- `Motor.lua` — el motor de guías propio de Alfa (1.5.0)
- `MotorFlecha.lua` — el motor de guías, la flecha y lo que pasa en el juego (1.5.0)
- `MotorPasos.lua` — el motor de guías, los pasos (1.5.0)
- `Muertes.lua` — «Caíste 2 veces en este paso» (1.8.5, frente «recuadro»)
- `Nivel.lua` — pasos de nivel claros 1.2.9
- `ObjetoMision.lua` — el botón del objeto de misión, más claro 1.3.0
- `Oficios.lua` — las guías de oficios de Alfa 1.3.9, pedido de Toxic: «las guías de profesiones están algo genéricas, por no decir que son de ayuda cero»
- `OficiosComprar.lua` — «Comprar lo que falta» en las guías de oficios de Alfa (1.4.0, plan 31;
- `OficiosCrear.lua` — las guías de oficios de fabricación (Herrería, Alquimia, Sastrería, Peletería, Ingeniería, Encantamiento, Cocina y Primeros auxilios). 1.3.9
- `OficiosDatos.lua` — los hechos de las guías de oficios de Alfa 1.3.9
- `OficiosJuntar.lua` — las guías de oficios de recolección (Minería, Herboristería, Desuello). 1.3.9
- `OficiosPesca.lua` — la guía de Pesca 1-300 (1.5.5, equipo H3). PL21 (docs/notas-1.5.5/analisis-planes.md): «No hay guía de Pesca y Cocina depende de ella»
- `Optimo.lua` — el mejor orden de las paradas (1.7.0, R1)
- `Oro.lua` — «Hacer oro» (1.5.9)
- `Pagina.lua` — la página «Mis misiones» de la ventana de Alfa
- `PaginaPlanes.lua` — la sección Planes de la ventana de Alfa (1.3.7,
- `ParaTi.lua` — «Para ti», una sola cuenta (1.8.1)
- `Peligro.lua` — «Zona peligrosa» 1.2.8
- `Pendientes.lua` — «Tienes misiones aquí» al volver a una zona (1.4.2)
- `Plan.lua` — el planificador. Elige las misiones de cada tramo, las ordena por el camino más corto (Optimo.lua, 1.7.0) y las convierte en pasos de guía
- `Planes.lua` — Mis planes, listas de metas que arma el jugador
- `PorAquiNo.lua` — «Por aquí no», enseñado una vez, cuando hace falta (1.8.6, flecha 1)
- `Posada.lua` — dónde dejar la piedra de hogar (1.9.9, punto 9)
- `Previas.lua` — las misiones que te faltan para llegar a otra (1.7.1)
- `Prometido.lua` — lo que «Tu ruta» y la tanda prometieron contra lo que fue (1.9.4, punto 7)
- `Rastreador.lua` — el rastreador de pasos
- `Rechazos.lua` — planes que no se tiran (1.8.2, mejora 8)
- `Recoger.lua` — dos guías al momento
- `Recompensa.lua` — qué recompensa elegir en cada misión de tu guía 1.4.0 (28)
- `Restablecer.lua` — restablecer una guía y empezar desde un paso 1.3.9 (pedido de Toxic)
- `Rinde.lua` — lo que rinde cada misión de «Tu ruta» (1.7.2, puntos 12 y 13)
- `RutaGrupo.lua` — seguir la ruta de alguien de tu grupo 1.3.3
- `Rutas.lua` — las acciones de tus rutas propias (seguir una, agregarle un objeto) y el comando /alfa rutas
- `SalirZona.lua` — «Antes de irte: tienes misiones por entregar aquí» (1.4.3, 38)
- `Seguida.lua` — la misión que eliges es la que sigues (1.7.1)
- `Senalar.lua` — señalar los objetos de tus misiones (1.4.2)
- `Siguiente.lua` — la siguiente guía, sola 1.2.9
- `SinLugar.lua` — lo que pide una misión y nadie del mapa lo da (1.7.2)
- `Tanda.lua` — la tanda para llegar al siguiente tramo (1.9.3)
- `TandaOro.lua` — el oro de tu tanda (1.9.8, punto 7)
- `Tareas.lua` — trabajo en segundo plano. Leer miles de misiones u objetos de una vez congelaría el juego, así que cada trabajo corre en una corrutina que se reparte en…
- `Textos.lua` — textos en inglés (el español es el idioma principal)
- `Tramos.lua` — los tramos cortos de una guía de nivel (1.9.3)
- `UsoPlanes.lua` — qué botones de Planes usas (1.6.1; 1.7.1, U1: con la cuenta de toda Alfa)
- `VentanaSimple.lua` — una ventana sencilla con una línea de arriba y una lista 1.3.0: la usan las misiones grises, la cadena completa y «Llévame a…»
- `Viaje.lua` — «Llévame a…», de donde estés a donde quieras 1.3.0
- `VistaArbol.lua` — el bloque "Mis rutas" de la página Ruta
- `VistaConseguir.lua` — la ventana «Un plan para conseguir…» 1.4.3. Compacta y movible (la cabecera de K.Ventana), nada en combate
- `VistaMisiones.lua` — el bloque "Tu plan de misiones" de la página Ruta (Toxic / La Jauría)
- `VistaParaTi.lua` — la pestaña «Para ti» de Misiones (1.8.1)
- `VistaPlanes.lua` — Mis planes en pantalla, sus bloques de la página Planes y el editor de un plan
- `Vuelo.lua` — vuelo listo 1.2.9
- `Vuelta.lua` — entregar lo listo 1.2.8; 1.5.9: la ruta es la de «¿Qué quieres hacer?» (Hacer.lua) con solo lo listo
- `VueltaOro.lua` — cómo salió tu vuelta de oro (1.7.1, U3)

### `src/Alfa_Senderos_Este/` — 2 archivos. 339 líneas

- `Mapa0_1.lua` — el mapa a pie de Alfa (mapa 0). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos0_1.lua` — las bajadas del mapa a pie (mapa 0). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Este_2/` — 2 archivos. 314 líneas

- `Mapa0_2.lua` — el mapa a pie de Alfa (mapa 0). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos0_2.lua` — las bajadas del mapa a pie (mapa 0). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Este_3/` — 2 archivos. 276 líneas

- `Mapa0_3.lua` — el mapa a pie de Alfa (mapa 0). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos0_3.lua` — las bajadas del mapa a pie (mapa 0). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Este_4/` — 2 archivos. 286 líneas

- `Mapa0_4.lua` — el mapa a pie de Alfa (mapa 0). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos0_4.lua` — las bajadas del mapa a pie (mapa 0). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Este_Puertas/` — 2 archivos. 1.018 líneas

- `Atajos0.lua` — los atajos del grafo de puertas (con bajadas) (mapa 0). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano
- `Puertas0.lua` — el grafo de puertas del mapa a pie (mapa 0). Lo arma tools/senderos.py empacar (tools/senderos_puertas.py) desde los pedazos del mapa a pie. No se edita a…

### `src/Alfa_Senderos_Kalimdor/` — 2 archivos. 478 líneas

- `Mapa1_1.lua` — el mapa a pie de Alfa (mapa 1). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos1_1.lua` — las bajadas del mapa a pie (mapa 1). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Kalimdor_2/` — 2 archivos. 251 líneas

- `Mapa1_2.lua` — el mapa a pie de Alfa (mapa 1). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos1_2.lua` — las bajadas del mapa a pie (mapa 1). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Kalimdor_3/` — 2 archivos. 301 líneas

- `Mapa1_3.lua` — el mapa a pie de Alfa (mapa 1). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos1_3.lua` — las bajadas del mapa a pie (mapa 1). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Kalimdor_4/` — 2 archivos. 236 líneas

- `Mapa1_4.lua` — el mapa a pie de Alfa (mapa 1). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos1_4.lua` — las bajadas del mapa a pie (mapa 1). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Kalimdor_5/` — 2 archivos. 336 líneas

- `Mapa1_5.lua` — el mapa a pie de Alfa (mapa 1). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos1_5.lua` — las bajadas del mapa a pie (mapa 1). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Kalimdor_Puertas/` — 2 archivos. 1.356 líneas

- `Atajos1.lua` — los atajos del grafo de puertas (con bajadas) (mapa 1). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano
- `Puertas1.lua` — el grafo de puertas del mapa a pie (mapa 1). Lo arma tools/senderos.py empacar (tools/senderos_puertas.py) desde los pedazos del mapa a pie. No se edita a…

### `src/Alfa_Senderos_Zephras/` — 2 archivos. 58 líneas

- `Mapa2991_1.lua` — el mapa a pie de Alfa (mapa 2991). Lo arma tools/senderos.py desde el terreno del juego instalado (alturas, agua, edificios y objetos con los que choca tu…
- `Saltos2991_1.lua` — las bajadas del mapa a pie (mapa 2991). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano

### `src/Alfa_Senderos_Zephras_Puertas/` — 2 archivos. 47 líneas

- `Atajos2991.lua` — los atajos del grafo de puertas (con bajadas) (mapa 2991). Lo arma tools/senderos_saltos.py empacar desde el terreno del juego instalado. No se edita a mano
- `Puertas2991.lua` — el grafo de puertas del mapa a pie (mapa 2991). Lo arma tools/senderos.py empacar (tools/senderos_puertas.py) desde los pedazos del mapa a pie. No se edita…

### `src/Alfa_Viajes/` — 9 archivos. 5.028 líneas

- `Andar.lua` — armado por tools/andar.py (1.5.8) con el mapa a pie de Alfa (Senderos, del terreno del juego instalado; su pendiente y lo que no se pisa usan VMaNGOS y…
- `Caminos.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Elevadores.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Hechizos.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Nodos.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Portales.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Posadas.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Transportes.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…
- `Vuelos.lua` — armado por tools/viajes.py desde VMaNGOS (GPL-2.0 o posterior) y CMaNGOS Classic-DB (); ver LEEME.md. No se edita a mano. Solo números: los nombres los da…

### `src/Alfa_Vista/` — 6 archivos. 2.206 líneas
Pruebas que lo usan (8): `prueba_132_hoy.lua`, `prueba_137_oficios.lua`, `prueba_140_bugs.lua`, `prueba_143_uxa.lua`, `prueba_147_c.lua`, `prueba_150_comodidades.lua`, `prueba_191_arreglo_resto.lua`, `prueba_191_hueco_cosas_vista.lua`

- `Datos.lua` — el catálogo de ajustes y los preajustes
- `Filtros.lua` — los filtros que dibuja Alfa
- `Motor.lua` — leer y escribir las variables del juego
- `Pagina.lua` — su página, los comandos y la API para otros módulos
- `Textos.lua` — textos en inglés para clientes que no son esMX/esES El español es el idioma principal
- `Ventana.lua` — la ventana

### `motor/Alfa/Base/` — 13 archivos. 3.163 líneas

- `Ajustes.lua` — los ajustes de Alfa en AlfaDB.settings (1.4.7)
- `Base.lua` — la base propia de Alfa (1.4.7), sin Polestar
- `Capa.lua` — la capa propia de Alfa y lo que va con ella (1.4.8)
- `Ciclo.lua` — la carga de Alfa y la entrada al juego (1.4.7)
- `Cliente.lua` — lo que Alfa le pregunta al juego (1.4.8)
- `Comandos.lua` — el comando /alfa y sus subcomandos (1.4.7)
- `Eventos.lua` — los eventos del juego, todos por un solo marco oculto (1.4.7)
- `Ganchos.lua` — líneas en los globos y clics en objetos, con un solo gancho al juego (1.4.7)
- `Mensajes.lua` — los mensajes entre las partes de Alfa (1.4.7)
- `Paginas.lua` — el registro de las páginas de la ventana de Alfa (1.4.7)
- `Pedazos.lua` — un trabajo largo, repartido en varios cuadros (1.7.2)
- `Tiempos.lua` — lo que espera un tiempo (1.4.7)
- `Varios.lua` — lo pequeño que todo Alfa comparte (1.4.7)

### `motor/Alfa/Core/` — 1 archivos. 142 líneas

- `Reemplazos.lua` — qué ventanas y avisos del motor toma Alfa

### `motor/Alfa/Interfaz/` — 5 archivos. 1.115 líneas

- `Textos.lua` — Textos de la interfaz propia del motor
- `TextosAjustes.lua` — Textos de la ventana de Alfa y de la interfaz de la guía (1.5.0, oleada 3). Mismo formato que Textos.lua: la clave es el texto en español y aquí va su…
- `TextosCalidad.lua` — Textos de la 1.5.6 «calidad» (equipo 8). Mismo formato que Textos.lua: la clave es el texto en español y aquí va su inglés. Los usan UI/Options.lua (el pie…
- `TextosGuia.lua` — Textos de la interfaz (Guia). Mismo formato que Textos.lua: la clave es el texto en espanol y aqui va su ingles. Se carga despues de Textos.lua (Alfa.toc),…
- `TextosVentanas.lua` — Textos de la interfaz (Ventanas). Mismo formato que Textos.lua: la clave es el texto en espanol y aqui va su ingles. Se carga despues de Textos.lua…

### `motor/Alfa/Maps/` — 1 archivos. 244 líneas

- `MinimapButton.lua` — el lobo del minimapa

### `motor/Alfa/Nav/` — 2 archivos. 3.975 líneas

- `Alerts.lua` — los avisos de transporte (1.5.0, escrito de cero)
- `Arrow.lua` — la flecha que te lleva (motor/Alfa/Nav/Arrow.lua)

### `motor/Alfa/Quests/` — 1 archivos. 680 líneas

- `PartyChat.lua` — tus misiones en el chat

### `motor/Alfa/Rares/` — 1 archivos. 681 líneas

- `Toast.lua` — la tarjeta de un raro

### `motor/Alfa/UI/` — 11 archivos. 6.638 líneas

- `Bienvenida.lua` — cuándo sale la bienvenida
- `Buscador.lua` — el buscador lleva a la Enciclopedia
- `BuscarAjustes.lua` — el buscador de ajustes de la ventana de Alfa
- `GameMenu.lua` — el botón «Alfa» del menú Esc
- `IndiceFilas.lua` — los ajustes de las páginas propias, para el buscador (1.7.2). toxic3000
- `Interfaz.lua` — sus ajustes y quién atiende cada pedido
- `Lanzador.lua` — el botón flotante
- `Mazmorras.lua` — las mazmorras llevan a la página de Alfa
- `Novedades.lua` — lo nuevo de cada versión
- `Options.lua` — La ventana principal de Alfa (docs/INTERFAZ.md). Basada en la ventana de opciones de Polestar (, The Polestar authors); reescrita por Arriba, en el armazon…
- `Teclas.lua` — los atajos de teclado del addon Alfa

### `motor/Alfa/Viaje/` — 20 archivos. 12.545 líneas

- `Aprende.lua` — lo que Alfa aprende del juego al viajar (1.4.9)
- `Atorado.lua` — atorado, otro camino (1.8.0)
- `Buscador.lua` — el buscador de caminos a pie (1.5.8)
- `Comando.lua` — /alfa viaje (1.4.9)
- `Cumple.lua` — el tiempo que promete la flecha contra el que tardas de verdad (1.9.1, mejora 14)
- `Datos.lua` — la red de viaje propia (1.4.9)
- `Fabrica.lua` — los valores de fábrica de la flecha, la ruta y el mapa (1.5.0)
- `LlegadasPie.lua` — a qué piso se llega cuando la altura sola engaña (1.7.2)
- `Piso.lua` — tu piso en el mapa a pie, seguido por continuidad (1.5.8)
- `Puentes.lua` — el destino de la flecha, también en TomTom y en el punto del juego (1.5.0)
- `Puertas.lua` — las puertas entre pedazos del mapa a pie (1.5.8)
- `Recuerda.lua` — los lugares donde te atoras siempre (2.0.0)
- `Ruta.lua` — el buscador de rutas propio (1.4.9)
- `Seguidor.lua` — el seguidor de la flecha (1.5.8)
- `Seguir.lua` — la ruta que sigue la flecha (1.4.9, paquete E)
- `Senderos.lua` — Senderos, el mapa a pie de Alfa (1.5.0)
- `SenderosPartes.lua` — las franjas del mapa a pie (1.5.7)
- `Textos.lua` — los textos de la navegación propia (1.4.9)
- `Velocidad.lua` — una sola velocidad de verdad (1.4.9, C50)
- `Viaje.lua` — la navegación propia de Alfa (1.4.9)

