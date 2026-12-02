-- Alfa - Pesca: los datos fijos de la pesca (toxic3000 / La Jauría). GPL-3.0.
--
-- Todo aquí son IDs del juego (objetos, hechizos, PNJ, mapas) y números de
-- reglas; los nombres se leen del cliente en vivo (el idioma del jugador).
--
-- 1.5.6 (L3): el catálogo de lo que se pesca, las recetas de pescado, los
-- bancos de peces y las misiones de pesca ya NO son listas fijas: hasta la
-- 1.5.5 venían del Codex del motor de antes (1.1.0), incompletas (66 cosas
-- menos que los datos de Alfa) y rozando la regla de docs/LEGAL.md. Ahora las
-- arma DatosAlfa.lua desde los datos de Alfa (VMaNGOS y CMaNGOS) en estas
-- mismas tablas, vacías hasta que hacen falta. La guía de 1 a 300 (los
-- tramos de antes) es la de Rutas, «Pesca 1-300» (Alfa_Rutas/OficiosPesca.lua).
-- Quedan aquí las reglas: los rangos, los cebos y lo que suman, el equipo con
-- Pesca de Forever, la maestría y los logros.

local ADDON, M = ...
local N = AlfaNucleo
local L = N.Textos(M.EN)
M.L = L

M.ID = "pesca"
M.SKILL = 356   -- Pesca
M.COCINA = 185  -- Cocina
M.FOGATA = 818  -- Fogata básica (un hechizo de Cocina)
M.CANA_BASICA = 6256

-- Los rangos de la profesión por su tope de habilidad. Desde: la habilidad con
-- la que ya se puede aprender el siguiente.
M.RANGOS = {
	{ tope = 75, nombre = L["Aprendiz"], siguiente = 50 },
	{ tope = 150, nombre = L["Oficial"], siguiente = 125 },
	{ tope = 225, nombre = L["Experto"], siguiente = 200 },
	{ tope = 300, nombre = L["Artesano"], siguiente = 275 },
	{ tope = 375, nombre = L["Maestro"] },
}

function M.NombreRango(tope)
	tope = tonumber(tope) or 0
	for _, r in ipairs(M.RANGOS) do
		if tope <= r.tope then return r.nombre, r end
	end
	return M.RANGOS[#M.RANGOS].nombre, M.RANGOS[#M.RANGOS]
end

---------------------------------------------------------------------------
-- Cebos: id -> { bono, habilidad que pide, minutos que dura }
---------------------------------------------------------------------------
M.CEBOS = {
	[6529] = { bono = 25, pide = 0, min = 10 },    -- Baratija brillante
	[6530] = { bono = 50, pide = 50, min = 10 },   -- Lombrices
	[6811] = { bono = 50, pide = 50, min = 10 },   -- Lente acuadinámica
	[6532] = { bono = 75, pide = 100, min = 10 },  -- Baratijas brillantes
	[7307] = { bono = 75, pide = 100, min = 10 },  -- Gusano comecarne
	[6533] = { bono = 100, pide = 100, min = 5 },  -- Atrayente de peces acuadinámico
}

-- Equipo con bonificación de Pesca que se consigue en Forever (para la guía:
-- "cómo conseguirlo" sale del Codex). La bonificación real se lee del objeto.
M.EQUIPO_GUIA = { 6256, 6365, 6366, 6367, 12225, 19022, 19970, 7996, 19972, 19969, 19979, 276203, 276272, 259846 }

-- Juguetes y cosas de pesca de Forever (se fabrican con Pesca) que salen en
-- el menú de juguetes además de lo que se reconozca en tus bolsas.
M.JUGUETES = { 279967, 279965, 279966 }

---------------------------------------------------------------------------
-- Catálogo de lo que se pesca. clase:
--   pez       un pez para cocinar o vender
--   trofeo    un pez de peso, raro y caro
--   concurso  los peces raros del concurso de Tuercespina
--   mision    los que pide una misión de pesca
--   sorpresa  un pez hinchado que se abre (trae otra cosa adentro)
--   botin     cofres, cajas y restos que salen del agua
---------------------------------------------------------------------------
M.CLASES = { "pez", "trofeo", "concurso", "mision", "sorpresa", "botin" }
M.CLASE = {}       -- id -> clase                       (DatosAlfa.lua las llena)
M.CATALOGO = {}    -- { { id, clase } } en orden
M.NOMBRE_CLASE = {
	pez = L["Pez"], trofeo = L["Trofeo"], concurso = L["Concurso"], mision = L["De misión"],
	sorpresa = L["Sorpresa"], botin = L["Del agua"], otro = L["Otra captura"],
}
M.TONO_CLASE = { pez = "acento", trofeo = "oro", concurso = "raro", mision = "mazmorra", sorpresa = "aviso", botin = "neutro", otro = "neutro" }

---------------------------------------------------------------------------
-- Recetas de pescado: { crudo, cocinado, receta (el objeto que la enseña),
-- hechizo, habilidad de Cocina }; bancos de peces: objeto -> { mapas, da }.
-- (DatosAlfa.lua las llena desde los datos de Alfa)
---------------------------------------------------------------------------
M.RECETAS = {}
M.RECETAS_DE = {} -- crudo -> { receta, ... }
M.BANCOS = {}
M.BANCOS_DE = {} -- objeto pescado -> { banco, ... }

---------------------------------------------------------------------------
-- PNJ y misiones de pesca
---------------------------------------------------------------------------
M.NAT_PAGLE = 12919
M.HEMING = 2626            -- el pescador de Bahía del Botín
M.CONCURSO_PNJ = { 15077, 15078, 15079 }
M.MISIONES = {} -- las que piden algo de lo que se pesca (DatosAlfa.lua)

---------------------------------------------------------------------------
-- Maestría de cada captura y logros de la manada
---------------------------------------------------------------------------
M.MAESTRIA = {
	{ n = 10, nombre = L["Conocido"] },
	{ n = 50, nombre = L["Habitual"] },
	{ n = 100, nombre = L["Diestro"] },
	{ n = 250, nombre = L["Veterano"] },
	{ n = 500, nombre = L["Maestro del agua"] },
	{ n = 1000, nombre = L["Leyenda"] },
}

-- -> nivel (0-6), nombre, siguiente (cantidad), anterior
function M.Maestria(n)
	n = tonumber(n) or 0
	local nivel, nombre, anterior = 0, nil, 0
	for i, t in ipairs(M.MAESTRIA) do
		if n >= t.n then nivel, nombre, anterior = i, t.nombre, t.n end
	end
	local sig = M.MAESTRIA[nivel + 1]
	return nivel, nombre, sig and sig.n or nil, anterior
end

-- Los logros: cada uno lee el registro (Registro.lua: L.Medir).
--   que: "capturas" | "especies" | "trofeo" | "habilidad" | "maximo" | "cebos" | "bancos" | "zonas"
--        | "especiesZona" | "lotes" | "cocinado" | "hora" | "racha" | "maestria" | "concurso" | "valor" | "escapes"
M.LOGROS = {
	{ id = "primera", que = "capturas", n = 1, icono = "ic-pesca", nombre = L["Primer tirón"], texto = L["Saca tu primera captura del agua."] },
	{ id = "cien", que = "capturas", n = 100, icono = "ic-pesca", nombre = L["Cien al cesto"], texto = L["Junta 100 capturas."] },
	{ id = "quinientas", que = "capturas", n = 500, icono = "ic-pesca", nombre = L["Red llena"], texto = L["Junta 500 capturas."] },
	{ id = "mil", que = "capturas", n = 1000, icono = "ic-raros", nombre = L["Mil y un peces"], texto = L["Junta 1000 capturas."] },
	{ id = "especies5", que = "especies", n = 5, icono = "ic-enciclopedia", nombre = L["Ojo de pescador"], texto = L["Pesca 5 especies distintas."] },
	{ id = "especies25", que = "especies", n = 25, icono = "ic-enciclopedia", nombre = L["Coleccionista del agua"], texto = L["Pesca 25 especies distintas."] },
	{ id = "trofeo", que = "trofeo", n = 1, icono = "ic-oro", nombre = L["De los que se presumen"], texto = L["Pesca un trofeo o un pez de concurso."] },
	{ id = "oficial", que = "habilidad", n = 75, icono = "ic-nivel", nombre = L["Ya no eres aprendiz"], texto = L["Llega a 75 de habilidad."] },
	{ id = "experto", que = "habilidad", n = 150, icono = "ic-nivel", nombre = L["Mano firme"], texto = L["Llega a 150 de habilidad."] },
	{ id = "artesano", que = "habilidad", n = 225, icono = "ic-nivel", nombre = L["Lectura del agua"], texto = L["Llega a 225 de habilidad."] },
	{ id = "maximo", que = "maximo", n = 300, icono = "ic-lobo", nombre = L["Señor de las aguas"], texto = L["Llega a la habilidad máxima de pesca."] },
	{ id = "cebos", que = "cebos", n = 10, icono = "ic-mas", nombre = L["Siempre con cebo"], texto = L["Pon un cebo 10 veces."] },
	{ id = "bancos", que = "bancos", n = 25, icono = "ic-recoleccion", nombre = L["Cazador de bancos"], texto = L["Saca 25 capturas de bancos de peces."] },
	{ id = "zonas", que = "zonas", n = 10, icono = "ic-mapa", nombre = L["Caña viajera"], texto = L["Pesca en 10 zonas distintas."] },
	{ id = "especiesZona", que = "especiesZona", n = 5, icono = "ic-mundo", nombre = L["Aguas conocidas"], texto = L["Pesca 5 especies distintas en una misma zona."] },
	{ id = "lotes", que = "lotes", n = 10, icono = "ic-oficios", nombre = L["Cocina junto al agua"], texto = L["Cocina 10 lotes desde tu cola de cocina."] },
	{ id = "cocinado", que = "cocinado", n = 100, icono = "ic-oficios", nombre = L["Olor a fogata"], texto = L["Cocina 100 piezas de pescado."] },
	{ id = "hora", que = "hora", n = 3600, icono = "ic-reloj", nombre = L["Paciencia de lobo"], texto = L["Pesca una hora en una sola sesión."] },
	{ id = "racha", que = "racha", n = 15, icono = "ic-exito", nombre = L["Ni uno se escapa"], texto = L["Saca 15 capturas seguidas sin que se te escape ninguna."] },
	{ id = "maestria", que = "maestria", n = 3, icono = "ic-huella", nombre = L["Lo conozco de memoria"], texto = L["Llega a la maestría Diestro con una captura."] },
	{ id = "concurso", que = "concurso", n = 1, icono = "ic-raros", nombre = L["Domingo de concurso"], texto = L["Saca una captura en Tuercespina durante el concurso de pesca."] },
	{ id = "valor", que = "valor", n = 100000, icono = "ic-oro", nombre = L["El mar paga"], texto = L["Pesca 10 de oro en valor en una sola sesión."] },
}

---------------------------------------------------------------------------
-- Sonidos (kits del juego; nada de grabaciones)
---------------------------------------------------------------------------
local SK = type(SOUNDKIT) == "table" and SOUNDKIT or {}
M.SONIDOS = {
	{ id = "suave", nombre = L["Suave"], kit = SK.U_CHAT_SCROLL_BUTTON or 1115 },
	{ id = "carrete", nombre = L["Carrete"], kit = SK.FISHING_REEL_IN or 3407 },
	{ id = "monedas", nombre = L["Monedas"], kit = SK.LOOT_WINDOW_COIN_SOUND or 120 },
	{ id = "campana", nombre = L["Campana"], kit = SK.ALARM_CLOCK_WARNING_2 or 12867 },
	{ id = "aviso", nombre = L["Aviso"], kit = SK.MAP_PING or 3175 },
}
M.SONIDO_DE = {}
for _, s in ipairs(M.SONIDOS) do M.SONIDO_DE[s.id] = s end
M.SONIDO_TROFEO = SK.UI_EPICLOOT_TOAST or 31578
M.SONIDO_LOGRO = SK.UI_AUTO_QUEST_COMPLETE or 23404

-- El concurso de pesca de Tuercespina: los domingos de 14:00 a 16:00 del reino.
M.CONCURSO = { dia = 1, desde = 14, hasta = 16, mapa = 1434 }

-- Los días de la semana (1 = domingo, como el calendario del juego).
M.DIAS = { L["domingo"], L["lunes"], L["martes"], L["miércoles"], L["jueves"], L["viernes"], L["sábado"] }
