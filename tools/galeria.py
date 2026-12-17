"""Arma las imágenes de la galería de CurseForge (curseforge/galeria/).

Uso:
  python -I tools/build.py
  .venv/Scripts/python -I tools/banco/run.py dist <módulos> galeria.lua   (dibuja tools/banco/shot-*.png)
  .venv/Scripts/python -I tools/galeria.py

1.7.0 (A4/A5):
  python -I tools/galeria.py --revisar              qué imágenes de la galería son viejas: las publicadas antes de
                                                    la 1.7.0 (sin versión conocida), las de otra versión y las que
                                                    dicen otra versión en sus textos. Termina con 1 si hay alguna.
  python -I tools/galeria.py --repintar [esc,...]   vuelve a pintar las capturas con las escenas de ESCENAS (todas o
                                                    las nombradas) contra ALFA_DIST (o dist/) en
                                                    paquetes/galeria-capturas, con dónde quedó cada botón y su versión
                                                    (foto-*.json); NO toca la galería: deja hojas de «antes / ahora» en
                                                    paquetes/galeria-comparar para verlas antes de publicar (una escena
                                                    vieja puede pintar peor que la imagen publicada)
  python -I tools/galeria.py --capturas paquetes/galeria-capturas [--solo 1,25 | --sin 5,12]
                                                    arma la galería con lo repintado (--solo: solo esos números;
                                                    --sin: todas menos esas, que se quedan como están)
  python -I tools/galeria.py --estilo dorado|verde  la galería con el estilo de los carteles: fondo del juego
                                                    (marca/fondos), título con serifa y el lobo de Alfa abajo
  --capturas DIR   lee (y repinta en) otra carpeta en vez de tools/banco (también GALERIA_CAPTURAS)
  --salida DIR     escribe la galería en otra carpeta (para probar sin tocar curseforge/galeria)
Lo que se publicó, de qué captura y de qué versión salió, queda en tools/galeria.json.
Las vistas salen del banco (tools/banco/): el código real de Alfa dibujado
sobre el cliente simulado, con las texturas propias de Alfa. Lo que es arte
del juego (íconos de objetos, retratos de mazmorras) se ve como una ficha
sobria, porque el simulador no lo tiene. En cuanto haya capturas del juego,
van en curseforge/capturas/ y este script las enmarca igual (ver CAPTURAS).
"""
import json
import os
import pathlib
import re
import sys
import time

from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAIZ = pathlib.Path(__file__).resolve().parent.parent
BANCO = RAIZ / "tools" / "banco"
FUENTES = RAIZ / "dist" / "Alfa" / "Media" / "Fonts"
MARCA = RAIZ / "marca" / "Alfa" / "Media" / "UI"
SALIDA = RAIZ / "curseforge" / "galeria"
CAPTURAS = RAIZ / "curseforge" / "capturas"
# 1.7.0 (A4): de dónde salen las capturas del banco (tools/banco, u otra carpeta) y qué se publicó de qué versión
ORIGEN = pathlib.Path(os.environ.get("GALERIA_CAPTURAS") or BANCO)
REGISTRO = RAIZ / "tools" / "galeria.json"
# las escenas que pintan las vistas de la galería (con lo que cada una necesita para pintar)
ESCENAS = [
    ("galeria.lua", {}),
    ("galeria110.lua", {}),
    ("galeria120.lua", {}),
    ("galeria136.lua", {}),
    ("galeria137.lua", {}),
    ("galeria138.lua", {}),
    ("prueba_138_pesca.lua", {}),
    ("prueba_138_avisos.lua", {"BANCO_FOTOS": "1"}),
    ("prueba_138_candado.lua", {}),
    ("prueba_138_curacion.lua", {}),
    ("prueba_138_enciclopedia.lua", {"BANCO_FOTOS": "1"}),
    ("prueba_139_interfaz.lua", {"BANCO_FOTOS": "1"}),
    ("prueba_140_ventana.lua", {"BANCO_FOTOS": "1", "BANCO_ETAPA": "galeria"}),
    ("prueba_140_social.lua", {"BANCO_FOTOS": "1"}),
    ("prueba_140_mundo.lua", {}),
    ("galeria140_pantallas.lua", {}),
    ("galeria142.lua", {}),
    ("galeria143.lua", {}),
    ("prueba_146_podio.lua", {}),
    ("prueba_146_mapa_botin.lua", {}),
    ("galeria150_ux.lua", {"BANCO_SUFIJO": "despues"}),
    ("manual.lua", {}),
    ("galeria159_menu.lua", {"BANCO_159_MANUAL": "1"}),
    ("galeria170_recuadro.lua", {}),
    ("galeria171.lua", {}),
]

ANCHO, ALTO = 1600, 1000# capturas de la galería que una escena pinta con otro nombre
ALIAS = {
    "shot-138-pantallas.png": "shot-138-aventura.png",
    "shot-140-pantallas.png": "shot-pantallas-despues-escritorio-aventura.png",
    "shot-150-avisos.png": "shot-150-avisos-pasto-despues.png",
    "shot-159-manual-rastreador.png": "shot-170-recuadro-guia.png",   # 1.7.0: el recuadro nuevo
    "shot-v-enciclopedia.png": "shot-171-zona.png",   # 1.7.1: lo que cae en tu zona
}

FONDO = (16, 20, 18)
PANEL = (24, 32, 27)
ACENTO = (139, 224, 78)
TEXTO = (232, 238, 230)
TENUE = (150, 165, 150)

# (archivo del banco, título, línea en español, línea en inglés)
VISTAS = [
    # 1.5.9: las «159-manual» salen de tools/banco/galeria159_menu.lua con BANCO_159_MANUAL=1
    ("shot-159-manual-inicio.png", "¿Qué quieres hacer?", "Sigue tu guía, o marca una cosa o varias y Alfa arma una sola ruta.",
     "Follow your guide, or tick one thing or several and Alfa builds a single route."),
    ("shot-v-asistente.png", "Dos clics y Alfa te lleva", "Elige subir de nivel, profesiones, oro o mazmorras y Alfa arma el plan.",
     "Pick leveling, professions, gold or dungeons and Alfa builds the plan."),
    ("shot-159-manual-rutas.png", "Mis misiones", "Lo que llevas, lo que ya puedes entregar y una vuelta que lo entrega todo.",
     "What you carry, what's ready and one run that turns it all in."),
    ("shot-v-biblioteca.png", "Biblioteca de guías", "La recomendada para tu nivel y zona, y todas las demás.",
     "The guide that fits your level and zone, and all the others."),
    ("shot-v-enciclopedia.png", "Enciclopedia", "Todo el juego, y qué cae en tu zona: con su porcentaje y a quién cazar.",
     "The whole game, and what drops in your zone: with its chance and who to hunt."),
    ("shot-159-manual-mazmorras.png", "Mazmorras", "La que te toca, qué misiones llevar y cómo llegar a la entrada.",
     "The dungeon for your level, which quests to bring and how to get there."),
    ("shot-g-bolsas.png", "Bolsas y banco", "Tres vistas, banco desde cualquier lugar y qué vender cuando se llenan.",
     "Three views, your bank from anywhere and what to sell when they fill up."),
    ("shot-g-manada.png", "La Jauría", "Tu grupo en el mapa, con permiso, y el clan a un clic.",
     "Your group on the map, with consent, and the guild one click away."),
    # 1.1.0 (tools/banco/galeria110.lua)
    ("shot-bv-quees.png", "Una bienvenida que te pregunta", "Elige el idioma de Alfa y decide, una por una, qué hace solo. Tú mandas.",
     "Pick Alfa's language and decide, one by one, what it does for you. You're in charge."),
    ("shot-lya-historias.png", "Lya y sus historias", "Tu loba compañera guarda la historia de cada misión y te cuenta datos de cada zona.",
     "Your companion she-wolf keeps every quest's story and tells you about each zone."),
    ("shot-pesca-diario.png", "Reingeniería de la pesca", "Una tecla para todo, diario de capturas, logros, metas y guía de 1 a 300.",
     "One key for everything, a catch journal, achievements, goals and a 1–300 guide."),
    ("shot-pesca-guia.png", "Guía de pesca", "Dónde pescar según tu habilidad, instructores, vendedores y el concurso.",
     "Where to fish for your skill, trainers, vendors and the contest."),
    ("shot-vista.png", "Paisaje y gráficos", "Los ajustes del juego en palabras simples, con preajustes y deshacer de un clic.",
     "The game's graphics settings in plain words, with presets and one-click undo."),
    ("shot-planes.png", "Mis planes", "Arma tus propias metas: objetos, oro, profesiones, lugares, misiones o niveles.",
     "Build your own goals: items, gold, professions, places, quests or levels."),
    ("shot-monturas.png", "Monturas y mascotas", "Cómo conseguir cada una, si ya la tienes y \"Guíame\".",
     "How to get each one, whether you already have it, and \"Guide me\"."),
    # 1.1.4 (las escenas de Lya y de la intro: ver curseforge/LEEME.md)
    ("shot-lya-poses.png", "Lya, tu loba compañera", "Negrita, con su pañoleta de Alfa: corre, se busca la cola, duerme, aúlla y pide salchichas.",
     "Black, with her Alfa bandana: she runs, chases her tail, sleeps, howls and begs for sausages."),
    ("shot-lya-globo.png", "Lya platica contigo", "Lore de Warcraft, datos de cada zona, de tu raza y tus profesiones, y consejos de amiga.",
     "Warcraft lore, facts about every zone, your race and professions, and friendly tips."),
    ("shot-intro.png", "Cada entrada, una bienvenida", "La intro del lobo y la luna te recibe al entrar al juego; con una versión nueva, después sale lo nuevo.",
     "The wolf and moon intro greets you when you log in; with a new version, what's new comes next."),
    ("shot-notas.png", "Lo nuevo, a la vista", "Al actualizar, una ventana te cuenta qué cambió. La cierras y sigues jugando.",
     "After an update, a window tells you what changed. Close it and keep playing."),
    # 1.3.6 (tools/banco/galeria136.lua, galeria.lua y manual.lua): al final, para
    # que las imágenes que ya usa curseforge/descripcion.md conserven su número.
    ("shot-136-buscador.png", "Busca en todo Alfa", "Escribe una palabra: Alfa te encuentra la página y el ajuste, y si no, te ofrece a Lya.",
     "Type a word: Alfa finds the page and the setting, or offers you Lya."),
    ("shot-136-lya-guia.png", "Pregúntale a Lya", "Todo Alfa explicado por Lya, con un clic que te lleva a donde se hace.",
     "All of Alfa explained by Lya, with a click that takes you where it's done."),
    # 1.3.7: el medidor de daño (tools/banco/galeria137.lua) toma el lugar de «Tu pelea»
    # (su fondo verde liso se veía mal).
    ("shot-137-medidor.png", "Tu daño y el de tu grupo", "El medidor sale solo en grupo, compacto y sin tapar tus barras.",
     "The damage meter shows up only in a group, compact and never covering your bars."),
    ("shot-g-builds.png", "Talentos", "Qué talento poner ahora, tu plan de talentos y tu equipo.",
     "Which talent to take now, your talent plan and your gear."),
    ("shot-manual-curacion.png", "Curación con un clic", "Marcos de grupo y banda: cura, selecciona y quita perjuicios con tus clics.",
     "Party and raid frames: heal, target and cleanse with your clicks."),
    ("shot-159-manual-mundo.png", "Mapa", "El mapa de Alfa: el mundo entero, tus marcadores y un solo control de capas.",
     "Alfa's map: the whole world, your markers and one layer control."),
    ("shot-159-manual-rastreador.png", "Tu ruta, en un solo recuadro", "Qué hacer, cuánto llevas, cómo llegar y qué sigue, con sus botones adentro.",
     "What to do, how far along you are, how to get there and what's next, with the buttons inside."),
    ("shot-manual-comercio.png", "Comercio", "¿Vender, subastar o transformar? Lo que más oro te deja con cada objeto.",
     "Vendor, auction or craft? What makes you the most gold with each item."),
    ("shot-manual-recoleccion.png", "Recolección", "Minas, hierbas, pesca y tesoros, con rutas para juntar.",
     "Mining, herbs, fishing and treasures, with gathering routes."),
    ("shot-manual-comodidades.png", "Comodidades", "Detalles que hacen el juego más cómodo, todos en un lugar.",
     "Little touches that make the game more comfortable, all in one place."),
    # 1.3.7 (tools/banco/galeria137.lua)
    ("shot-137-oro.png", "Tu oro, en toda la cuenta", "Cuánto tiene cada personaje, por reino y facción, y cuánto ganas por hora.",
     "How much each character has, by realm and faction, and how much you make per hour."),
    ("shot-137-zona.png", "Llegar a una zona", "Su nombre, de quién es y para qué niveles, con su propia animación.",
     "Its name, who holds it and its level range, with its own animation."),
    ("shot-137-descubrir.png", "Descubrir un lugar", "Un destello dorado, la experiencia que ganaste y algo que Lya sabe de ahí.",
     "A golden flash, the experience you earned and something Lya knows about the place."),
    ("shot-137-mazmorra.png", "Entrar a una mazmorra", "En morado, con sus niveles y cuántos jefes te esperan.",
     "In purple, with its level range and how many bosses await."),
    ("shot-137-nivel.png", "Subir de nivel, sin ventanas encimadas", "Un solo resumen al terminar la animación: tu talento y qué aprender, a un clic.",
     "One summary after the game's animation: your talent and what to learn, one click away."),
    ("shot-137-pesca.png", "De la pesca a la pelea", "Si algo te ataca mientras pescas, un clic te pone tus armas; lo demás vuelve al terminar.",
     "If something attacks while you fish, one click equips your weapons; the rest comes back after the fight."),
    ("shot-137-perdi.png", "Lo que me perdí", "Los avisos que no alcanzaste a ver quedan guardados, con su hora.",
     "Notices you didn't get to see are kept, with their time."),
    ("shot-137-info.png", "Barra de información y recargas", "Rendimiento, oro, equipo, bolsas y experiencia por hora; y cuánto le falta a cada botón.",
     "Performance, gold, gear, bags and XP per hour; plus the time left on each button."),
    # 1.3.8 (escenas del escritorio y tools/banco/galeria138*.lua)
    ("shot-138-pantallas.png", "Alfa en tu segundo monitor", "El juego en tu pantalla principal y en la otra tu guía, la flecha, el mapa, Hoy, Lya y más.",
     "The game on your main screen; on the other, your guide, the arrow, the map, Today, Lya and more."),
    ("shot-138-editor.png", "Tu escritorio, a tu modo", "Arrastra los paneles sobre una rejilla con imán y agrega más desde el catálogo.",
     "Drag panels on a snapping grid and add more from the catalog."),
    ("shot-138-flecha-barco.png", "Viajes en barco, claros", "A dónde, cuándo sale, el siguiente y cuándo llegas, en la flecha.",
     "Where to, when it leaves, the next one and when you arrive, right on the arrow."),
    ("shot-138-pesca-previa.png", "Antes de pescar", "Elige tu caña, tu cebo y tu barra; Alfa lo recuerda por personaje.",
     "Pick your pole, your lure and your bar; Alfa remembers it per character."),
    ("shot-138-pesca-pescador.png", "Tu nivel de pescador", "Del 1 al 60, con títulos, récords y el pez de la semana.",
     "From 1 to 60, with titles, records and the fish of the week."),
    ("shot-138-enc-lista-alfa.png", "Cómo se consigue cada objeto", "La Enciclopedia dice de dónde sale, de qué facción es y qué tan probable es.",
     "The Encyclopedia shows where it comes from, its faction and how likely it drops."),
    ("shot-138-candado-bolsas.png", "Candado para tus objetos", "Lo que tiene candado no se borra, no se vende por error y Alfa nunca lo toca.",
     "Locked items can't be deleted, sold by mistake or touched by Alfa."),
    ("shot-138-curacion-todos.png", "Curación a tu color", "Por clase, un solo color o según la vida; «En peligro» es un borde suave.",
     "By class, one colour or by health; \"In danger\" is a soft border."),
    # 1.3.9 (área interfaz: BANCO_FOTOS=1 tools/banco/prueba_139_interfaz.lua)
    ("shot-139i-bienvenida-3.png", "Configura Alfa en un minuto", "Tres pantallas y Alfa te lleva a tu primera acción: tu guía, tus misiones o tus oficios.",
     "Three screens, then Alfa takes you to your first action: your guide, your quests or your professions."),
    ("shot-139i-acomodar-hoy.png", "Hoy, a tu manera", "Sube, baja u oculta cada parte de Hoy; lo urgente sube solo en la ciudad o en una mazmorra.",
     "Move or hide each part of Today; what's urgent rises on its own in a city or a dungeon."),
    ("shot-139i-primera-vez.png", "Cada página te dice para qué sirve", "La primera vez, una línea abajo y «Enséñame» para un recorrido de 3 pasos.",
     "The first time, a line at the bottom and \"Show me\" for a 3-step tour."),
    # 1.4.0 (área ventana, n.º 86: BANCO_FOTOS=1 BANCO_ETAPA=galeria tools/banco/prueba_140_ventana.lua;
    # las de otras áreas se copian de sus capturas). Con fondo nocturno (FONDO_NOCHE).
    ("shot-140-ventana-hoy.png", "Alfa 1.4: una ventana nueva", "Barra lateral, la portada de Hoy con tu día y lo primero que conviene hacer, en grande.",
     "A sidebar, Today's cover with your day and the first thing to do, front and center."),
    ("shot-140-ventana-bienvenida.png", "Lo nuevo, con «Pruébalo»", "La primera vez en la 1.4, cada novedad en su tarjeta y a un clic de probarla.",
     "The first time on 1.4, every new feature on its own card, one click away from trying it."),
    ("shot-140-ventana-hoy-horda.png", "Alfa se viste de tu bando", "Madera y rojo sangre para la Horda, piedra y azul real para la Alianza.",
     "Wood and blood red for the Horde, stone and royal blue for the Alliance."),
    ("shot-140-ventana-ajustes.png", "Todo en su lugar", "Cada sección con su ícono, la página con su título grande y cambios suaves entre páginas.",
     "Every section with its icon, each page with a big title and smooth page changes."),
    ("shot-140-temporada.png", "Tu temporada con la manada", "Tu aventura desde que usas Alfa, en tarjetas y lista para compartir.",
     "Your adventure since you started with Alfa, on cards and ready to share."),
    ("shot-140-pantallas.png", "Dos pantallas, rehecho", "Tableros grandes y claros en tu otro monitor; al volver, todo queda como estaba.",
     "Big, clear boards on your other monitor; switch back and everything is as it was."),
    ("shot-140-mundo-viaje-boat-muelle.png", "Viajes más claros", "La tarjeta del barco, compacta y con su transporte bien dibujado.",
     "The boat card, compact and with a clear drawing of the ride."),
    # 1.4.2 (tools/banco/galeria142.lua): tu ficha y las 40 mejoras.
    ("shot-142-ficha.png", "Tu ficha de cazador", "Tu personaje en 3D, tu oro, tu equipo, tus oficios y lo que sigue, para presumirlo.",
     "Your character in 3D, your gold, gear, professions and what's next, ready to show off."),
    ("shot-142-personajes.png", "Toda tu manada, junta", "Cada personaje de tu cuenta con su nivel, su oro y sus oficios, y el oro de todos.",
     "Every character on your account with level, gold and professions, plus everyone's gold."),
    ("shot-142-portada.png", "Hoy, sin nada fuera de lugar", "Los recuadros de la portada crecen lo necesario y nada se sale.",
     "Today's cover boxes grow as needed and nothing spills out."),
    ("shot-142-mapa.png", "Limpiar el mapa con un clic", "En la M, un clic esconde los íconos que estorban; otro clic y vuelven como estaban.",
     "On the M map, one click hides the icons in your way; one more brings them back."),
    ("shot-142-lista.png", "¡Lista para entregar!", "Terminas una misión por tu cuenta y Alfa te dice con quién se entrega, y te lleva.",
     "Finish a quest on your own and Alfa tells you who takes it, and takes you there."),
    ("shot-142-nuevas.png", "Misiones nuevas al subir", "Al subir de nivel ves las misiones que se acaban de abrir, la más cercana primero.",
     "When you level up, see the quests that just opened, closest first."),
    ("shot-142-caida.png", "¿Qué me tumbó?", "Al caer, el golpe final, lo que más te pegó y cuánto se podía evitar.",
     "When you fall: the killing blow, what hit hardest and how much you could have avoided."),
    ("shot-142-medidor.png", "El medidor mide más", "Daño recibido, daño evitable, cortes y limpiezas de toda tu manada.",
     "Damage taken, avoidable damage, interrupts and dispels for your whole pack."),
    ("shot-142-revivir.png", "Faltan por revivir", "Al terminar la pelea, un botón para levantar a cada compañero caído; el clic es tuyo.",
     "After the fight, a button to raise each fallen friend; you make the click."),
    ("shot-142-companeros.png", "Con quién cazaste", "Alfa recuerda a la gente de tus grupos para volver a cazar juntos.",
     "Alfa remembers the people you grouped with, so you can hunt together again."),
    ("shot-142-reponer.png", "Siempre a la mano", "El comerciante te repone el agua, la comida o las flechas de siempre con un botón.",
     "The vendor restocks your usual water, food or arrows with one button."),
    ("shot-142-subastas.png", "Tus subastas", "Lo que tienes a la venta, lo que ya se vendió y cuándo vence, en todos tus personajes.",
     "What you have for sale, what already sold and when it expires, on all your characters."),
    ("shot-142-aqui.png", "Qué pica aquí", "Qué sale donde pescas, cuánto vale y tus lugares que más dejan.",
     "What bites where you fish, what it's worth and your best spots."),
    # 1.4.3 (tools/banco/galeria143.lua): el mapa de la mazmorra, tu plan para conseguirlo y el banco.
    ("shot-143-mapa.png", "El mapa de la mazmorra", "Los jefes en su lugar y en su orden, el camino punteado y por dónde vas.",
     "The bosses in their place and order, the dotted path and where you are."),
    ("shot-143-brujula.png", "La brújula de la mazmorra", "Su aro gira contigo: el siguiente jefe, la sala en la que estás y hacia dónde queda.",
     "Its ring turns with you: the next boss, the room you're in and which way it is."),
    ("shot-143-conseguir.png", "Un plan para conseguirlo", "Dices qué y cuánto; Alfa descuenta lo que ya tienes y te dice dónde juntar cada cosa.",
     "Say what and how much; Alfa counts what you already have and tells you where to gather it."),
    ("shot-143-oro.png", "Quiero 100 de oro", "Las formas que más oro por hora te dejan, la mejor primero y con su tiempo.",
     "The ways that earn you the most gold per hour, best first and with their time."),
    ("shot-143-banco.png", "Comprar casillas, sin problemas", "«Banco del juego»: tu siguiente visita sale con el banco del juego, sin que Alfa lo toque.",
     "\"Game bank\": your next visit shows the game's own bank, untouched by Alfa."),
    # 1.4.6 (tools/banco/prueba_146_podio.lua y prueba_146_mapa_botin.lua): el podio y lo que suelta cada jefe.
    ("shot-146-podio.png", "El podio de la manada", "Al terminar la mazmorra, tu grupo en sus pedestales de lobo y un premio para cada quien.",
     "When the dungeon ends, your group on wolf pedestals and an award for each one."),
    ("shot-146-botin-vancleef.png", "Lo que suelta cada jefe", "Un clic en un jefe del mapa de la mazmorra: lo que suelta, con su %, y el jefe en 3D.",
     "Click a boss on the dungeon map: what it drops, with its %, and the boss in 3D."),
    # 1.5.0: Senderos (tres caminos de tools/senderos.py lua ... sobre el mapa del juego,
    # lado a lado) y los avisos sobre el juego (galeria150_ux.lua, fondo «pasto», después).
    ("shot-150-senderos.png", "Senderos: la flecha camina por donde se puede",
     "Alfa arma su mapa a pie con el terreno del juego: rodea cerros, cruza puentes y sube en elevadores.",
     "Alfa builds its walking map from the game's terrain: around hills, over bridges and up lifts."),
    ("shot-150-avisos.png", "Avisos que se ven sobre el juego", "Cada aviso con la banda de su módulo, claro sobre cualquier fondo y con su botón.",
     "Each notice with its module's band, clear over any background and with its button."),
]
# 1.4.0 (86): las vistas de la 1.4 van sobre un cielo de noche (nada de verde liso).
NOCHE = {a for a, *_ in VISTAS if a.startswith(("shot-140-", "shot-142-", "shot-143-", "shot-146-", "shot-150-"))}
# 1.4.2: los avisos y la barra del mapa son chicos; se agrandan para que se lean.
AMPLIAR_142 = {"shot-142-mapa.png": 1.9, "shot-142-lista.png": 1.7, "shot-142-caida.png": 1.7,
               "shot-142-revivir.png": 1.7, "shot-142-reponer.png": 1.8}


def fuente(nombre, tam):
    return ImageFont.truetype(str(FUENTES / nombre), tam)


def fondo_marca():
    """Fondo oscuro con un brillo verde suave arriba a la izquierda."""
    im = Image.new("RGB", (ANCHO, ALTO), FONDO)
    brillo = Image.new("L", (ANCHO, ALTO), 0)
    d = ImageDraw.Draw(brillo)
    d.ellipse([-500, -600, 900, 500], fill=70)
    d.ellipse([1100, 600, 2200, 1500], fill=35)
    brillo = brillo.filter(ImageFilter.GaussianBlur(220))
    verde = Image.new("RGB", (ANCHO, ALTO), (40, 70, 30))
    im.paste(verde, (0, 0), brillo)
    return im


def fondo_noche():
    """1.4.0: cielo de noche, azul profundo con un brillo frío y estrellas."""
    import random
    im = Image.new("RGB", (ANCHO, ALTO), (9, 12, 20))
    cielo = Image.new("RGB", (ANCHO, ALTO), (22, 30, 48))
    mascara = Image.linear_gradient("L").resize((ANCHO, ALTO))
    im = Image.composite(im, cielo, mascara)
    brillo = Image.new("L", (ANCHO, ALTO), 0)
    d = ImageDraw.Draw(brillo)
    d.ellipse([-400, -500, 800, 400], fill=60)
    d.ellipse([1100, 650, 2100, 1500], fill=30)
    brillo = brillo.filter(ImageFilter.GaussianBlur(220))
    im.paste(Image.new("RGB", (ANCHO, ALTO), (60, 80, 120)), (0, 0), brillo)
    d = ImageDraw.Draw(im)
    azar = random.Random(140)
    for _ in range(140):
        x, y = azar.randrange(ANCHO), azar.randrange(ALTO // 2)
        v = azar.randrange(110, 230)
        d.point((x, y), fill=(v, v, min(255, v + 15)))
    return im


def logo(tam):
    p = MARCA / "logo.tga"
    if not p.exists():
        p = RAIZ / "curseforge" / "avatar.png"
    im = Image.open(p).convert("RGBA")
    im.thumbnail((tam, tam), Image.LANCZOS)
    return im


def sombra(im, radio=24, opacidad=170):
    w, h = im.size
    s = Image.new("RGBA", (w + radio * 4, h + radio * 4), (0, 0, 0, 0))
    ImageDraw.Draw(s).rectangle([radio * 2, radio * 2 + 10, radio * 2 + w, radio * 2 + h + 10], fill=(0, 0, 0, opacidad))
    return s.filter(ImageFilter.GaussianBlur(radio))


def cabecera(im, titulo, es, en):
    d = ImageDraw.Draw(im)
    lg = logo(64)
    im.paste(lg, (56, 40), lg)
    d.text((140, 44), titulo, font=fuente("Inter-SemiBold.ttf", 40), fill=TEXTO)
    d.text((140, 96), es, font=fuente("Inter-Regular.ttf", 22), fill=TENUE)
    d.rectangle([56, 128 + 14, 56 + 44, 128 + 17], fill=ACENTO)
    d.text((ANCHO - 56, 52), "ALFA", font=fuente("Inter-SemiBold.ttf", 22), fill=ACENTO, anchor="ra")
    d.text((ANCHO - 56, 84), "toxic3000 · La Jauría", font=fuente("Inter-Regular.ttf", 18), fill=TENUE, anchor="ra")
    d.text((ANCHO // 2, ALTO - 34), en, font=fuente("Inter-Regular.ttf", 18), fill=TENUE, anchor="mm")


# 1.3.7: las vistas chicas (un anuncio, un aviso, una barra) se agrandan hasta
# este tanto para que se lean; las de antes se quedan como estaban.
AMPLIAR = {a: 1.7 for a, *_ in VISTAS if a.startswith("shot-137-")}
AMPLIAR.update({"shot-138-flecha-barco.png": 1.7, "shot-138-candado-bolsas.png": 1.3, "shot-138-pesca-previa.png": 1.2})
AMPLIAR.update(AMPLIAR_142)
# 1.4.3: el banco es una ventana chica; se agranda un poco para que se lea.
AMPLIAR.update({"shot-143-banco.png": 1.25, "shot-143-brujula.png": 2.2})
# 1.4.6: la ficha de lo que suelta un jefe es chica; se agranda para que se lea.
AMPLIAR.update({"shot-146-botin-vancleef.png": 1.6})
# 1.5.0: los avisos son chicos; se agrandan para que se lean.
AMPLIAR.update({"shot-150-avisos.png": 1.4})
AMPLIAR.update({"shot-159-manual-rastreador.png": 2.4})


def modelo_ficha(v, escala=1.25):
    """1.4.2: el banco no dibuja modelos 3D; en el recuadro del personaje de la
    ficha va una nota honesta (el lobo de Alfa tenue y «Tu personaje en 3D»)."""
    v = v.convert("RGB")
    k = escala / 1.25       # 1.7.0: la captura puede venir a 2×
    caja = tuple(round(c * k) for c in (31, 151, 380, 675))
    if v.width < caja[2] or v.height < caja[3]:
        return v
    d = ImageDraw.Draw(v)
    lg = logo(round(150 * k))
    tenue = lg.copy()
    tenue.putalpha(lg.split()[3].point(lambda a: int(a * 0.35)))
    cx = (caja[0] + caja[2]) // 2
    v.paste(tenue, (cx - tenue.width // 2, round(300 * k)), tenue)
    d.text((cx, round(490 * k)), "Tu personaje en 3D", font=fuente("Inter-Medium.ttf", round(20 * k)), fill=TENUE, anchor="mm")
    d.text((cx, round(520 * k)), "Your character in 3D", font=fuente("Inter-Regular.ttf", round(16 * k)), fill=(110, 122, 112),
           anchor="mm")
    return v


def enmarcar(vista, titulo, es, en, ampliar=1.0, noche=False, escala=None):
    im = fondo_noche() if noche else fondo_marca()
    cabecera(im, titulo, es, en)
    caja_w, caja_h = ANCHO - 160, ALTO - 170 - 80
    v = vista.convert("RGB")
    # 1.7.0: con la escala de la captura (foto-*.json) el tamaño a la vista es el de siempre (como a 1.25×)
    f = min(ampliar * 1.25 / (escala or 1.25), caja_w / v.width, caja_h / v.height)
    if f > 1 or escala:
        v = v.resize((round(v.width * f), round(v.height * f)), Image.LANCZOS)
    v.thumbnail((caja_w, caja_h), Image.LANCZOS)
    x = (ANCHO - v.width) // 2
    y = 170 + (caja_h - v.height) // 2
    s = sombra(v)
    im.paste(s, (x - 48, y - 48), s)
    im.paste(v, (x, y))
    ImageDraw.Draw(im).rectangle([x - 1, y - 1, x + v.width, y + v.height], outline=(52, 70, 56))
    return im


def portada(vistas):
    """La imagen principal: marca a la izquierda, dos vistas encimadas a la derecha."""
    im = fondo_marca()
    d = ImageDraw.Draw(im)
    lg = logo(150)
    im.paste(lg, (90, 150), lg)
    d.text((90, 330), "Alfa", font=fuente("Inter-SemiBold.ttf", 110), fill=TEXTO)
    d.text((94, 470), "Guía a tu manada", font=fuente("Inter-Medium.ttf", 40), fill=ACENTO)
    d.multiline_text((94, 540), "El todo en uno para WoW Forever:\nguías, mapa, pesca, Lya, talentos,\nenciclopedia, mazmorras y tu clan.",
                     font=fuente("Inter-Regular.ttf", 28), fill=TENUE, spacing=10)
    d.text((94, 720), "Hecho por toxic3000", font=fuente("Inter-SemiBold.ttf", 30), fill=TEXTO)
    d.text((94, 762), "para La Jauría · 10 idiomas · GPL-3.0", font=fuente("Inter-Regular.ttf", 24), fill=TENUE)
    atras, frente = vistas
    for v, (x, y, w) in ((atras, (820, 90, 700)), (frente, (700, 380, 760))):
        v = v.convert("RGB").copy()
        v.thumbnail((w, 1000), Image.LANCZOS)
        s = sombra(v, 30, 200)
        im.paste(s, (x - 60, y - 60), s)
        im.paste(v, (x, y))
        ImageDraw.Draw(im).rectangle([x - 1, y - 1, x + v.width, y + v.height], outline=(52, 70, 56))
    return im


def lya_sprite(cuadro=0, escala=4):
    """Lya (src/Alfa_Lya/Media/lya-cuerpo*.tga, celda `cuadro`) con su borde verde. 1.8.0: cuadros de
    120 x 108 cada 128 texeles, 8 por fila (tools/lya_hd.py --juego); `escala` sigue contando pixeles
    del dibujo de 60 x 54."""
    media = RAIZ / "src" / "Alfa_Lya" / "Media"
    pelo = Image.open(media / "lya-cuerpo.tga").convert("RGBA")
    borde = Image.open(media / "lya-cuerpo-borde.tga").convert("RGBA")
    cw, ch, paso, cols = 120, 108, 128, 8
    x, y = (cuadro % cols) * paso, (cuadro // cols) * paso
    caja = (x, y, x + cw, y + ch)
    p, b = pelo.crop(caja), borde.crop(caja)
    verde = Image.new("RGBA", b.size, ACENTO + (255,))
    tenido = Image.new("RGBA", b.size, (0, 0, 0, 0))
    tenido.paste(verde, (0, 0), b.split()[3].point(lambda v: int(v * 0.85)))
    tenido.alpha_composite(p)
    return tenido.resize((cw * escala // 2, ch * escala // 2), Image.LANCZOS)


def banner():
    """El encabezado ancho de CurseForge y del README: la marca, lo que es y lo
    mejor de Alfa a la vista (tres ventanas y Lya)."""
    ancho, alto = 1600, 600
    im = Image.new("RGB", (ancho, alto), FONDO)
    brillo = Image.new("L", (ancho, alto), 0)
    dd = ImageDraw.Draw(brillo)
    dd.ellipse([-400, -500, 900, 520], fill=80)
    dd.ellipse([900, 200, 2000, 1100], fill=40)
    brillo = brillo.filter(ImageFilter.GaussianBlur(200))
    im.paste(Image.new("RGB", (ancho, alto), (40, 70, 30)), (0, 0), brillo)
    d = ImageDraw.Draw(im)
    lg = logo(96)
    im.paste(lg, (80, 70), lg)
    d.text((80, 180), "Alfa", font=fuente("Inter-SemiBold.ttf", 96), fill=TEXTO)
    d.text((84, 300), "Guía a tu manada · Lead your pack", font=fuente("Inter-Medium.ttf", 30), fill=ACENTO)
    d.multiline_text((84, 356), "El todo en uno para WoW Forever:\nguías, mapa, pesca, Lya y mucho más.",
                     font=fuente("Inter-Regular.ttf", 26), fill=TENUE, spacing=10)
    x = 84
    for chip in ("Gratis", "10 idiomas", "Hecho por toxic3000"):
        f = fuente("Inter-SemiBold.ttf", 20)
        w = d.textlength(chip, font=f) + 28
        d.rounded_rectangle([x, 470, x + w, 508], radius=6, outline=ACENTO, width=2)
        d.text((x + 14, 489), chip, font=f, fill=TEXTO, anchor="lm")
        x += w + 12
    # tres ventanas encimadas a la derecha
    capas = [("shot-g-mundo.png", (900, 40, 600)), ("shot-pesca-diario.png", (1000, 230, 520)), ("shot-g-inicio.png", (760, 280, 560))]
    for archivo, (vx, vy, vw) in capas:
        if not (ORIGEN / archivo).exists():
            continue
        v = Image.open(ORIGEN / archivo).convert("RGB")
        v.thumbnail((vw, 1000), Image.LANCZOS)
        s = sombra(v, 26, 190)
        im.paste(s, (vx - 52, vy - 52), s)
        im.paste(v, (vx, vy))
        ImageDraw.Draw(im).rectangle([vx - 1, vy - 1, vx + v.width, vy + v.height], outline=(52, 70, 56))
    try:
        ly = lya_sprite(0, 3)
        im.paste(ly, (590, alto - ly.height - 24), ly)
    except FileNotFoundError:
        pass
    return im


def nombre_de(archivo: str) -> str:
    """shot-g-inicio.png -> inicio.png (el nombre de la imagen sin su número)."""
    nombre = archivo[len("shot-"):]
    for prefijo in ("g-", "v-", "159-manual-"):
        if nombre.startswith(prefijo):
            nombre = nombre[len(prefijo):]
    return nombre


def version_actual() -> str:
    return json.loads((RAIZ / "tools" / "alfa.json").read_text(encoding="utf-8"))["version"]


def foto_de(archivo: str, origen: pathlib.Path | None = None) -> dict:
    """Lo que el banco dejó junto a una captura (1.7.0, BANCO_FOTO_BOTONES=1): su versión y lo que se lee en ella."""
    meta = (origen or ORIGEN) / ("foto-" + archivo[len("shot-"):-len(".png")] + ".json")
    if not meta.exists():
        return {}
    try:
        return json.loads(meta.read_text(encoding="utf-8"))
    except ValueError:
        return {}


def leer_registro() -> dict:
    try:
        return json.loads(REGISTRO.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}


def viejas(version: str | None = None) -> list:
    """-> [(imagen publicada, por qué es vieja)] de la galería (curseforge/galeria) según tools/galeria.json."""
    version = version or version_actual()
    registro = leer_registro()
    out = []
    for i, (archivo, *_) in enumerate(VISTAS, 1):
        imagen = f"{i:02d}-{nombre_de(archivo)}"
        r = registro.get(imagen)
        if not r:
            m = re.match(r"shot-(\d)(\d)(\d+)", archivo)
            para = f" (se hizo para la {m.group(1)}.{m.group(2)}.{m.group(3)})" if m else ""
            out.append((imagen, f"publicada antes de la 1.7.0: no se sabe de qué versión es{para}"))
            continue
        if r.get("version") != version:
            out.append((imagen, f"es de la {r.get('version') or '¿?'}"))
        otras = sorted(set(v for v in r.get("versiones_en_texto") or [] if v != version))
        if otras:
            out.append((imagen, f"dice {', '.join(otras)} en sus textos"))
    return out


def repintar(nombres=None, dist=None) -> list:
    """Pinta otra vez las capturas de la galería con las escenas de ESCENAS (en paralelo). -> problemas"""
    sys.path.insert(0, str(RAIZ / "tools"))
    import prueba
    from concurrent.futures import ThreadPoolExecutor
    ORIGEN.mkdir(parents=True, exist_ok=True)
    escenas = [(e, env) for e, env in ESCENAS if not nombres or e in nombres or e.removesuffix(".lua") in nombres]
    if nombres and len(escenas) != len(nombres):
        return [f"no conozco la escena: {', '.join(sorted(set(nombres) - {e for e, _ in escenas} - {e.removesuffix('.lua') for e, _ in escenas}))}"]
    antes = time.time()

    def una(par):
        escena, env = par
        salida, cortado = prueba.correr(escena, {**env, "BANCO_CAPTURAS": str(ORIGEN), "BANCO_FOTO_BOTONES": "1",
                                                "BANCO_FOTO_ESCALA": "2"}, dist=dist)
        malas = [l for l in salida if l.startswith(("ERROR", "lupa"))]
        return escena, cortado, malas

    prob = []
    with ThreadPoolExecutor(max_workers=min(4, len(escenas) or 1)) as hilos:
        for escena, cortado, malas in hilos.map(una, escenas):
            if cortado:
                prob.append(f"{escena}: {cortado}")
            prob += [f"{escena}: {m[:160]}" for m in malas[:3]]
            print(f"  {escena}: {'cortada' if cortado else 'lista'}")
    import shutil
    for destino, origen in ALIAS.items():
        o = ORIGEN / origen
        if o.exists() and o.stat().st_mtime >= antes - 1:
            shutil.copy2(o, ORIGEN / destino)
            mo, md = (ORIGEN / ("foto-" + n[len("shot-"):-len(".png")] + ".json") for n in (origen, destino))
            if mo.exists():
                shutil.copy2(mo, md)
    nuevas = [a for a, *_ in VISTAS if (ORIGEN / a).exists() and (ORIGEN / a).stat().st_mtime >= antes - 1]
    repintar.nuevas = nuevas
    print(f"Capturas de la galería repintadas: {len(nuevas)} de {len(VISTAS)}")
    if not nombres:
        sin = [a for a, *_ in VISTAS if a not in nuevas]
        if sin:
            print("Sin escena que las pinte hoy (se queda la imagen publicada): " + ", ".join(sin))
    return prob


def enmarcar_cartel(vista, titulo, es, en, fondo, estilo, ampliar=1.0, escala=None):
    """1.7.0 (A5): la vista con el estilo de los carteles (tools/cartel.py), en el tamaño de la galería."""
    sys.path.insert(0, str(RAIZ / "tools"))
    import cartel
    S = cartel.S
    margen = 64
    ancho_texto = ANCHO - 2 * margen
    # el título con serifa, en un renglón (baja la letra hasta caber) y el subtítulo en uno o dos
    tam = 72
    while cartel.ancho(titulo, cartel.letra("titulo", tam)) > ancho_texto and tam > 44:
        tam -= 2
    sub_tam = 26
    lineas = cartel.renglones(es, cartel.letra("texto", sub_tam), ancho_texto)
    while len(lineas) > 2 and sub_tam > 20:
        sub_tam -= 1
        lineas = cartel.renglones(es, cartel.letra("texto", sub_tam), ancho_texto)
    plan = {"titulo": {"lineas": [titulo], "tam": tam, "x": margen, "y": 40, "alto": round(tam * 1.04)}}
    y_sub = 40 + round(tam * 1.04) + 8
    arriba, abajo = cartel.ESTILOS[estilo]["titulo"]
    for velo in (0.2, 0.35, 0.5, 0.65, 0.8, 0.95):
        base = cartel._fondo({"fondo": fondo}, velo, (ANCHO, ALTO))
        luz_t = cartel._luz_bajo(base, (margen, 40, ANCHO - margen, y_sub))
        luz_s = cartel._luz_bajo(base, (margen, y_sub, ANCHO - margen, y_sub + 36 * len(lineas)))
        if (min(cartel.contraste(arriba, luz_t), cartel.contraste(abajo, luz_t)) >= cartel.CONTRASTE_TITULO
                and cartel.contraste(cartel.TEXTO, luz_s) >= cartel.CONTRASTE_TEXTO):
            break
    lienzo = base.convert("RGBA")
    cartel._titulo(lienzo, plan, estilo)
    d = ImageDraw.Draw(lienzo)
    fs = cartel.letra("texto", sub_tam)
    for k, linea in enumerate(lineas):
        d.text((margen * S, (y_sub + k * round(sub_tam * 1.32)) * S), linea, font=fs, fill=cartel.TEXTO + (255,))
    # la vista, con su sombra, entre los textos y el pie
    zona = (margen, y_sub + round(sub_tam * 1.32) * len(lineas) + 28, ANCHO - margen, ALTO - 96)
    v, _ = cartel.recortar_borde(vista.convert("RGBA"))
    zw, zh = zona[2] - zona[0], zona[3] - zona[1]
    f = min(ampliar * 1.25 / (escala or 1.25), zw / v.width, zh / v.height)
    w, h = round(v.width * f), round(v.height * f)
    x, y = zona[0] + (zw - w) / 2, zona[1] + (zh - h) / 2
    v = v.resize((round(w * S), round(h * S)), Image.LANCZOS)
    sombra_, m = cartel._sombra(Image, ImageFilter, v.size, 18 * S, 210, 10 * S)
    lienzo.alpha_composite(sombra_, (round(x * S) - m, round(y * S) - m + 12 * S))
    mascara = Image.new("L", v.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle([0, 0, v.width - 1, v.height - 1], radius=10 * S, fill=255)
    v.putalpha(mascara)
    lienzo.alpha_composite(v, (round(x * S), round(y * S)))
    d = ImageDraw.Draw(lienzo)
    d.rounded_rectangle([round(x * S), round(y * S), round((x + w) * S) - 1, round((y + h) * S) - 1], radius=10 * S,
                        outline=ACENTO + (110,), width=S)
    # el pie: el lobo de Alfa, «ALFA» y el texto en inglés
    lg = Image.open(cartel.LOGO).convert("RGBA").resize((48 * S, 48 * S), Image.LANCZOS)
    py = ALTO - 72
    lienzo.alpha_composite(lg, (margen * S, py * S))
    cartel._texto_espaciado(d, margen + 62, py + 2, "ALFA", cartel.letra("fuerte", 22), cartel.TEXTO + (255,), 6)
    d.text(((margen + 62) * S, (py + 30) * S), "para WoW Forever", font=cartel.letra("texto", 14), fill=TENUE + (255,))
    if en:
        fe = cartel.letra("texto", 17)
        tope = ANCHO - 2 * margen - 260
        lineas_en = cartel.renglones(en, fe, tope)
        for k, linea in enumerate(lineas_en[:2]):
            d.text(((ANCHO - margen) * S, (py + 24 + (k - (len(lineas_en[:2]) - 1) / 2) * 22) * S), linea,
                   font=fe, fill=TENUE + (255,), anchor="rm")
    return lienzo.convert("RGB").resize((ANCHO, ALTO), Image.LANCZOS)


# 1.7.0 (A4): su escena de hoy pinta PEOR que la imagen publicada (los nombres de objetos ya no vienen en Alfa: los da
# el juego, y la escena no los pone). No se reemplazan solas; con --solo sí, cuando su escena quede bien.
SE_QUEDAN = {
    "shot-pesca-diario.png": "salen «Objeto 118» en vez de peces",
    "shot-monturas.png": "salen números en vez de monturas",
    "shot-143-mapa.png": "el plano sale como un cuadro liso",
    "shot-143-conseguir.png": "sale un solo paso, sin el nombre del objeto",
    "shot-143-oro.png": "salen dos planes en vez de cuatro",
}


def elegidas(solo=None, sin=None) -> set:
    """Los archivos de VISTAS que se arman: todos, solo los números de `solo`, o todos menos los de `sin`."""
    numeros = lambda t: {int(x) for x in t.split(",") if x.strip()} if t else set()
    s, n = numeros(solo), numeros(sin)
    return {a for i, (a, *_) in enumerate(VISTAS, 1) if (i in s if s else a not in SE_QUEDAN) and i not in n}


def comparar(nuevas, estilo=None) -> list:
    """Hojas de «antes (publicada) | ahora» de lo repintado, para decidir con los ojos. -> [hojas]"""
    destino = RAIZ / "paquetes" / "galeria-comparar"
    destino.mkdir(parents=True, exist_ok=True)
    for v in destino.glob("*.jpg"):
        v.unlink()
    fondos = sorted(p.stem for p in (RAIZ / "marca" / "fondos").glob("*.jpg")) if estilo else []
    W, H, hojas = 640, 400, []
    f = fuente("Inter-SemiBold.ttf", 18)
    lote = [(i, v) for i, v in enumerate(VISTAS, 1) if v[0] in nuevas]
    for k in range(0, len(lote), 6):
        hoja = Image.new("RGB", (2 * W + 10, 6 * (H + 30)), (18, 22, 20))
        d = ImageDraw.Draw(hoja)
        for fila, (i, (archivo, titulo, es, en)) in enumerate(lote[k:k + 6]):
            y = fila * (H + 30)
            nombre = f"{i:02d}-{nombre_de(archivo)}"
            foto = foto_de(archivo)
            ahora = imagen_de(archivo, titulo, es, en, i, estilo, fondos)
            vieja = SALIDA / nombre
            d.text((8, y + 5), f"{nombre} · antes", font=f, fill=TENUE)
            d.text((W + 18, y + 5), f"ahora (Alfa {foto.get('version') or '¿?'})", font=f, fill=ACENTO)
            if vieja.exists():
                hoja.paste(Image.open(vieja).convert("RGB").resize((W, H), Image.LANCZOS), (0, y + 28))
            hoja.paste(ahora.resize((W, H), Image.LANCZOS), (W + 10, y + 28))
        r = destino / f"hoja-{k // 6 + 1:02d}.jpg"
        hoja.save(r, quality=88)
        hojas.append(r)
    return hojas


def imagen_de(archivo, titulo, es, en, i, estilo=None, fondos=()):
    """La imagen armada (marco de siempre o estilo de cartel) de una vista."""
    vista = Image.open(ORIGEN / archivo)
    escala = foto_de(archivo).get("escala")
    if archivo == "shot-142-ficha.png":
        vista = modelo_ficha(vista, escala or 1.25)
    if estilo and fondos:
        return enmarcar_cartel(vista, titulo, es, en, fondos[i % len(fondos)], estilo, AMPLIAR.get(archivo, 1.0), escala)
    return enmarcar(vista, titulo, es, en, AMPLIAR.get(archivo, 1.0), archivo in NOCHE, escala)


def armar(estilo=None, salida=None, elegidas_=None, entera=True) -> int:
    salida = pathlib.Path(salida) if salida else SALIDA
    salida.mkdir(parents=True, exist_ok=True)
    faltan = [a for a, *_ in VISTAS if not (ORIGEN / a).exists()]
    if faltan:
        # 1.3.2: una vista que el banco no dibujó se queda con su imagen de antes.
        print("AVISO: sin vista nueva del banco, se queda la imagen de antes:", ", ".join(faltan))
    # 1.4.0: nunca borra una imagen que la descripción de CurseForge (o unas
    # notas ya publicadas) enlaza: esas direcciones tienen que seguir vivas.
    desc = SALIDA.parent / "descripcion.md"
    enlazadas = set()
    if desc.exists():
        enlazadas = set(re.findall(r"galeria/([\w.\-]+\.png)", desc.read_text(encoding="utf-8")))
    # 1.4.5: también las que enlazan el README, el CHANGELOG, los anuncios y la
    # web (docs/web/img guarda su copia en JPG con el mismo nombre).
    otros = [RAIZ / "README.md", RAIZ / "CHANGELOG.md", *(RAIZ / "docs" / "anuncios").glob("*.md"),
             *(RAIZ / "docs" / "web").rglob("*.html")]
    for o in otros:
        if o.exists():
            texto = o.read_text(encoding="utf-8", errors="replace")
            enlazadas |= {m + ".png" for m in re.findall(r"(?:galeria|img)/(\d\d-[\w.\-]+?)\.(?:png|jpg)", texto)}
    # 1.4.5 (27): nunca borra nada. Una imagen vieja que ya no sale de VISTAS
    # ni la enlaza la descripción se queda y se avisa (unas notas ya publicadas
    # o el Discord pueden enlazarla; en la 1.4.4 hubo que restaurar 7 a mano).
    nuevas = {"00-portada.png", "00-banner.png"} | {f"{i:02d}-{nombre_de(a)}" for i, (a, *_) in enumerate(VISTAS, 1)}
    sobran = sorted(v.name for v in salida.glob("*.png")
                    if v.name not in nuevas and v.name not in enlazadas and not v.name.startswith("juego-"))
    if sobran:
        print(f"AVISO: {len(sobran)} imágenes viejas ya no salen de la galería ni las enlaza la descripción, el README, el CHANGELOG ni la web; "
              "se quedan (bórralas a mano si de verdad sobran): " + ", ".join(sobran))
    # 1.4.0 (86): la portada con la ventana nueva, si el banco ya la dibujó.
    atras = ORIGEN / "shot-140-ventana-rutas.png"
    frente = ORIGEN / "shot-140-ventana-hoy.png"
    if not (atras.exists() and frente.exists()):
        atras, frente = ORIGEN / "shot-g-rutas.png", ORIGEN / "shot-g-inicio.png"
    if not entera:
        pass   # con --solo o --sin, la portada y el banner se quedan
    elif atras.exists() and frente.exists():
        portada([Image.open(atras), Image.open(frente)]).save(salida / "00-portada.png")
        banner().save(salida / "00-banner.png")
    else:
        print(f"AVISO: sin {atras.name} o {frente.name}: se quedan la portada y el banner de antes")
    fondos = sorted(p.stem for p in (RAIZ / "marca" / "fondos").glob("*.jpg")) if estilo else []
    if estilo and not fondos:
        print("No hay fondos en marca/fondos/: la galería sale con el marco de siempre")
        estilo = None
    if entera and SE_QUEDAN:
        print("Se quedan como están (su escena pinta peor; --solo N para cambiarlas igual): "
              + "; ".join(f"{i} {SE_QUEDAN[v[0]]}" for i, v in enumerate(VISTAS, 1) if v[0] in SE_QUEDAN))
    registro = leer_registro() if salida == SALIDA else {}
    for i, (archivo, titulo, es, en) in enumerate(VISTAS, 1):
        if archivo in faltan or (elegidas_ is not None and archivo not in elegidas_):
            continue
        nombre = f"{i:02d}-{nombre_de(archivo)}"
        foto = foto_de(archivo)
        imagen_de(archivo, titulo, es, en, i, estilo, fondos).save(salida / nombre)
        registro[nombre] = {"captura": archivo, "version": foto.get("version"), "fecha": foto.get("fecha"),
                            "versiones_en_texto": foto.get("versiones_en_texto") or [], "estilo": estilo or "marco"}
    if salida == SALIDA:
        REGISTRO.write_text(json.dumps(dict(sorted(registro.items())), ensure_ascii=False, indent=1) + "\n",
                            encoding="utf-8", newline="\n")
    # capturas del juego, si las hay: curseforge/capturas/<nombre>.png|jpg -> galeria/juego-<nombre>.png
    if CAPTURAS.is_dir():
        for c in sorted(CAPTURAS.iterdir()):
            if c.suffix.lower() in (".png", ".jpg", ".jpeg"):
                titulo = c.stem.split("-", 1)[-1].replace("_", " ").capitalize()
                enmarcar(Image.open(c), titulo, "", "").save(salida / f"juego-{c.stem}.png")
    print(f"OK {salida}: {len(list(salida.glob('*.png')))} imágenes")
    return 0


def main(argv=None) -> int:
    global ORIGEN
    argv = sys.argv[1:] if argv is None else argv
    sys.stdout.reconfigure(encoding="utf-8", errors="backslashreplace")

    def valor(bandera):
        return argv[argv.index(bandera) + 1] if bandera in argv and argv.index(bandera) + 1 < len(argv) else None

    if valor("--capturas"):
        ORIGEN = pathlib.Path(valor("--capturas")).resolve()
    estilo = valor("--estilo")
    if estilo and estilo not in ("dorado", "verde"):
        print("--estilo: dorado o verde")
        return 1
    if "--revisar" in argv:
        malas = viejas()
        for imagen, por in malas:
            print(f"GALERIA vieja {imagen}: {por}")
        print(f"GALERIA: {len(malas)} de {len(VISTAS)} imágenes viejas (versión actual {version_actual()})")
        return 1 if malas else 0
    if "--repintar" in argv:
        if not valor("--capturas") and not os.environ.get("GALERIA_CAPTURAS"):
            ORIGEN = RAIZ / "paquetes" / "galeria-capturas"
        resto = valor("--repintar")
        nombres = [n.strip() for n in resto.split(",")] if resto and not resto.startswith("--") else None
        prob = repintar(nombres, dist=os.environ.get("ALFA_DIST"))
        for x in prob:
            print("REPINTAR", x)
        hojas = comparar(repintar.nuevas, estilo)
        print(f"Para ver antes de publicar ({len(hojas)} hojas): {RAIZ / 'paquetes' / 'galeria-comparar'}")
        print(f"Si te gusta: python -I tools/galeria.py --capturas \"{ORIGEN}\" [--solo N,... | --sin N,...]")
        return 1 if prob else 0
    parte = bool(valor("--solo") or valor("--sin"))
    return armar(estilo, valor("--salida"), elegidas(valor("--solo"), valor("--sin")), not parte)


if __name__ == "__main__":
    sys.exit(main())
