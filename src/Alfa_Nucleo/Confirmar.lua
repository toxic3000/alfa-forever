-- Alfa - Núcleo: lo que cada módulo pide confirmar en el juego (1.4.3, mejora 1).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- /alfa confirmar (la ventana vive en Alfa_Rutas/Confirmar.lua) recorre una
-- por una las cosas que el banco de pruebas no puede ver. Antes su lista
-- estaba escrita entera en ese archivo; desde la 1.4.3 cada módulo registra
-- sus propios puntos aquí, en el Núcleo, y la ventana los junta con los suyos:
--
--   N.Confirmar(modulo, lista [, version])
--     modulo  el id de su página («combate», «manada»...) o su nombre
--     lista   { { id, titulo, texto, abrir = fn | nil, area = nil }, ... }
--             id: corto y único dentro del módulo (se guarda como
--             «modulo.id»); titulo y texto ya traducidos (L["..."]); texto en
--             pasos cortos «1. ...\n2. ...\nFunciona si: ...»; abrir = lo que
--             Alfa hace con «Abrirlo» (abrir la página, poner la flecha).
--     version la versión que lo trae (de fábrica, la de ahora): la ventana
--             enseña primero lo de la última versión.
--   N.PuntosConfirmar([version]) -> { { id, modulo, area, titulo, texto, abrir, version }, ... }
--             en el orden en que se registraron; con version, solo esa.
--   N.ConfirmarModulos() -> { modulo, ... }
--
-- El mensaje ALFA_CONFIRMAR (id) avisa de cada punto nuevo, por si la ventana
-- ya estaba armada. Un módulo apagado no registra nada: su punto no sale.
-- Nada de esto corre solo: es una lista; probar es siempre un clic del jugador.
--
-- 1.7.1 (P1): LO QUE FALTA PROBAR DE ESTA VERSIÓN, aparte de ese catálogo. Sale
-- arriba en /alfa confirmar, cinco cosas como mucho, y cada una se marca sola
-- cuando Alfa ya vio en el juego lo que necesitaba (y guarda que lo vio):
--
--   N.PorProbar({
--     id = "equipo.tema",      único («ruido.vueltaOro»)
--     (los textos, ya traducidos: los del módulo)
--     titulo,                  corto: lo que se prueba
--     paso,                    UN paso claro, en una frase o dos
--     hecho = function() return "si" | "no" | nil, "lo que vio" end,
--                              si: ya se sabe y va bien; no: ya se sabe y no va
--                              como Alfa esperaba; nil: todavía no se sabe;
--                              "falta": lo guardado ya no vale, hay que verlo
--     ojo = { pregunta, si = "Sí, se ve bien", no = "No" },
--                              cuando solo el ojo del jugador lo dice: sale con
--                              dos botones, y de `hecho` solo se usa el detalle
--     sonda = true,            sin `hecho`: la marca N.Probado desde una sonda
--     solo = true,             no hay nada que hacer: se marca jugando (no
--                              cuenta entre las cinco)
--     callado = true,          (1.7.2) nadie la provoca jugando normal y no hace
--                              falta pedirla: solo sale cuando su sonda ya la vio
--     aplica = function() return true | false, "por qué no" end,
--                              ¿este personaje puede probarlo?
--     abrir = function() … end, abrirTexto = "Llévame",   (si Alfa ayuda)
--     minutos = 3, orden = 10 (menor = antes), modulo = "ruido" })   -> true
--   N.Probado(id, "si" | "no" | nil, detalle)   se marca a mano (una sonda que
--     ve pasar algo que luego no se puede volver a leer; o el botón del ojo)
--   N.RevisarPorProbar() -> cuántas cambiaron   (pregunta cada `hecho`)
--   N.FaltaProbar(id) -> true si sigue sin saberse   (1.7.2: una sonda deja de mirar al saberlo)
--   N.PuntosPorProbar() -> { punto, ... } por orden; cada uno con lo suyo y
--     estado, detalle, t, aplica, porque
-- Lo visto se guarda en N.Datos("confirmar").pv[id] = { e, t, v, d, ojo? } y no
-- se borra si luego `hecho` ya no lo ve. `hecho` corre al abrir la lista, un
-- minuto después de entrar, mientras juegas cada diez (1.7.2: lo que solo se ve
-- a media sesión se perdía si no abrías la lista) y cuando una sonda lo pide;
-- nunca en combate ni al salir del juego (ahí el juego ya da ceros). Sin avisos: solo la lista. El
-- mensaje ALFA_PROBADO (id) dice que algo se marcó.
--
-- 1.7.7 (mejora 18): cinco a la vista, y son las de esta versión. Lo de versiones anteriores que sigue sin verse
-- (Toxic tenía 11 de la 1.7.0–1.7.2, 6 sin ver) ya no le quita lugar a lo nuevo: pasa a «se marca jugando» (solo)
-- hasta que su sonda lo vea. Un punto es de antes si está en DE_ANTES (los registrados hasta la 1.7.6, que no
-- decían su versión) o si trae `version = "x.y.z"` distinta de la de ahora (desde la 1.7.7, opcional).

local _, N = ...

local type, ipairs, pairs, tostring, tonumber, sort = type, ipairs, pairs, tostring, tonumber, table.sort

local PUNTOS, POR_ID, MODULOS = {}, {}, {}

local function versionDeAhora()
	local v = tostring(N.version or "")
	return v:match("^(%d+%.%d+%.%d+)") or v
end

function N.Confirmar(modulo, lista, version)
	if type(modulo) ~= "string" or modulo == "" or type(lista) ~= "table" then return 0 end
	version = type(version) == "string" and version or versionDeAhora()
	local n = 0
	for _, p in ipairs(lista) do
		if type(p) == "table" and type(p.id) == "string" and type(p.titulo) == "string" then
			local id = modulo .. "." .. p.id
			local punto = POR_ID[id]
			if not punto then
				punto = { id = id }
				POR_ID[id] = punto
				PUNTOS[#PUNTOS + 1] = punto
			end
			punto.modulo, punto.version = modulo, version
			punto.area = type(p.area) == "string" and p.area or nil
			punto.titulo, punto.texto = p.titulo, type(p.texto) == "string" and p.texto or ""
			punto.abrir = type(p.abrir) == "function" and p.abrir or nil
			n = n + 1
			if N.Emitir then N.Emitir("ALFA_CONFIRMAR", id) end
		end
	end
	if n > 0 and not MODULOS[modulo] then
		MODULOS[modulo] = true
		MODULOS[#MODULOS + 1] = modulo
	end
	return n
end

function N.PuntosConfirmar(version)
	local out = {}
	for _, p in ipairs(PUNTOS) do
		if not version or p.version == version then out[#out + 1] = p end
	end
	return out
end

function N.ConfirmarModulos()
	local out = {}
	for i, m in ipairs(MODULOS) do out[i] = m end
	return out
end

---------------------------------------------------------------------------
-- 1.7.1 (P1): lo que falta probar de esta versión
---------------------------------------------------------------------------
local POR, POR_PROBAR_ID = {}, {}
local ESTADO = { si = true, no = true }
N.POR_PROBAR_TOPE = 5

-- 1.7.7 (18): los que se registraron antes de esta versión (sin `version`): sin ver, se marcan jugando.
local DE_ANTES = {
	["comercio.comision"] = true, ["comercio.escaneo"] = true, ["comercio.desencantar"] = true,
	["enciclopedia.zona"] = true, ["manada.lobos"] = true, -- (manada.gruposJuego se fue con GruposJuego.lua, 1.7.7, mejora 20)
	["mazmorras.lugar"] = true, ["mazmorras.plano"] = true, ["mazmorras.coincide"] = true,
	["ligera.fondo"] = true, ["rutas.tranvia"] = true, ["ruido.cuadro"] = true, ["ruido.vueltaOro"] = true,
}
N.POR_PROBAR_DE_ANTES = DE_ANTES

local function enCombate() return InCombatLockdown and InCombatLockdown() and true or false end

local function marcas()
	local d = N.Datos("confirmar")
	if type(d.pv) ~= "table" then d.pv = {} end
	return d.pv
end

local function cadena(v) return type(v) == "string" and v ~= "" and v or nil end
local function funcion(v) return type(v) == "function" and v or nil end

function N.PorProbar(p)
	if type(p) ~= "table" or not cadena(p.id) or not cadena(p.titulo) then return false end
	local ojo = type(p.ojo) == "table" and cadena(p.ojo.pregunta) and p.ojo or nil
	if not ojo and not funcion(p.hecho) and p.sonda ~= true then return false end -- (nada la marcaría nunca)
	local punto = POR_PROBAR_ID[p.id]
	if not punto then
		punto = {}
		POR_PROBAR_ID[p.id] = punto
		POR[#POR + 1] = punto
		punto.puesto = #POR
	end
	punto.id, punto.titulo, punto.paso = p.id, p.titulo, cadena(p.paso) or ""
	punto.hecho, punto.ojo, punto.solo = funcion(p.hecho), ojo, p.solo == true and not ojo or nil
	punto.callado = p.callado == true and not ojo or nil
	punto.aplicaFn, punto.abrir, punto.abrirTexto = funcion(p.aplica), funcion(p.abrir), cadena(p.abrirTexto)
	punto.minutos, punto.orden, punto.modulo = tonumber(p.minutos), tonumber(p.orden) or 50, cadena(p.modulo)
	punto.version = cadena(p.version)
	punto.deAntes = DE_ANTES[p.id] or (punto.version ~= nil and punto.version ~= versionDeAhora()) or nil
	return true
end

-- Lo que dice una función de otro módulo (si falla, queda anotado y no dice nada).
local function preguntar(punto, fn)
	if not fn then return nil end
	local a, b
	N.Intentar("confirmar." .. punto.id, function() a, b = fn() end)
	return a, b
end

function N.Probado(id, e, detalle, deOjo)
	local punto = POR_PROBAR_ID[id]
	if not punto then return false end
	local m = marcas()
	if e == nil then
		if m[id] == nil then return false end
		m[id] = nil
	else
		if not ESTADO[e] then return false end
		local viejo = type(m[id]) == "table" and m[id] or nil
		detalle = cadena(detalle) or (viejo and viejo.e == e and viejo.d) or nil
		if viejo and viejo.e == e and viejo.d == detalle then return false end
		m[id] = { e = e, d = detalle, t = viejo and viejo.e == e and viejo.t or (time and time() or 0), v = versionDeAhora(), ojo = deOjo and true or nil }
	end
	if N.Emitir then N.Emitir("ALFA_PROBADO", id) end
	return true
end

function N.FaltaProbar(id)
	local x = marcas()[id]
	return POR_PROBAR_ID[id] ~= nil and not (type(x) == "table" and ESTADO[x.e])
end

function N.RevisarPorProbar()
	if enCombate() then return 0 end
	local n = 0
	for _, p in ipairs(POR) do
		if p.hecho and not p.ojo then
			local e, d = preguntar(p, p.hecho)
			if (ESTADO[e] or e == "falta") and N.Probado(p.id, ESTADO[e] and e or nil, d) then n = n + 1 end
		end
	end
	return n
end

function N.PuntosPorProbar()
	local m = marcas()
	local out = {}
	for _, p in ipairs(POR) do
		local x = type(m[p.id]) == "table" and ESTADO[m[p.id].e] and m[p.id] or nil
		if x or not p.callado then
			local copia = {}
			for k, v in pairs(p) do copia[k] = v end
			copia.estado, copia.t, copia.detalle = x and x.e, x and x.t, x and x.d
			-- 1.7.7 (18): lo de antes, sin ver, no ocupa uno de los cinco: se marca jugando. Lo que solo tu ojo
			-- contesta no puede marcarse solo: espera detrás de lo de esta versión.
			if p.deAntes and not x then
				if p.ojo then copia.orden = 1000 + (p.orden or 50) else copia.solo = true end
			end
			-- (todavía sin marcar, o del ojo: lo que Alfa ya vio hasta ahora)
			if p.hecho and not enCombate() and (not x or p.ojo) then
				local _, d = preguntar(p, p.hecho)
				copia.detalle = cadena(d) or copia.detalle
			end
			local si, porque = true, nil
			if p.aplicaFn then si, porque = preguntar(p, p.aplicaFn) end
			copia.aplica, copia.porque = si ~= false, cadena(porque)
			out[#out + 1] = copia
		end
	end
	sort(out, function(a, b)
		if a.orden ~= b.orden then return a.orden < b.orden end
		return a.puesto < b.puesto
	end)
	return out
end

if N.Evento and N.Una then
	local FUERA = { fueraDeCombate = true }
	N.Evento("PLAYER_ENTERING_WORLD", function() N.Una("confirmar.revisar", 60, N.RevisarPorProbar, FUERA) end)
	-- (1.7.2, 42: y otra vez mientras juegas, al recoger un botín, cada diez minutos como mucho)
	N.Evento("LOOT_CLOSED", function() N.UnaSiNo("confirmar.revisar", 600, N.RevisarPorProbar, FUERA) end)
end
