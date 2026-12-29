-- Alfa - Rutas: el plan «Mejorar mi equipo» y el oro que no se toca (1.9.9). toxic3000 / La Jauría. GPL-3.0.
--
-- Una idea más de Planes, de un clic: tus tres piezas más flojas que sí tienen algo mejor a tu alcance, de dónde sale cada una,
-- y tu mejor arma, una sola, con lo que cuesta y cómo llegar. Aquí no se calcula nada de equipo: lo hallado (en tarea de fondo)
-- es de Alfa_Builds/Floja.lua, con la única cuenta de «¿qué me mejora?» (N.Equipo.QueMejora). Cada pieza es una meta de objeto
-- que guarda de dónde sale (`fuente`): su avance lo dice y «Llévame» va ahí. Se ofrece; empezarlo, comprar y ponérsela es tuyo.
-- Sin nada mejor a tu alcance, la idea no sale.
--
--   Me.Metas() -> metas, texto | nil            (la plantilla «equipo» de Planes.lua; nil: nada, o se está buscando)
--   Me.Fuente(t) -> la fuente limpia | nil      (Pl.NuevaMeta: solo números y su tipo)
--   Me.Texto(m) -> «+18 %, de la misión «X»» ; Me.Ir(m, boton) -> bool
--   AlfaRuta.OroLibre(item | nil) -> cobre que puedes gastar, apartado, "montura" | "plan" | nil
--       Apartado: lo de aprender a montar y tu primera montura (desde el 30 y hasta que la tengas; paladines y brujos, no) o
--       lo que junta tu plan activo, lo que sea más. La épica, solo si sigues su plan: son unos 1000 de oro, y apartarlos sin que
--       lo pidas te dejaría sin nada que comprar del 50 al 60. Con `item`, si es una meta de ese plan, lo del plan no se aparta:
--       se junta para comprarla. Es para sugerir: Alfa nunca gasta ni te impide gastar.
--       El oro de un plan se suelta al terminarlo, al tener ya lo que se compra con él (las metas que van después) o al gastarlo
--       tras juntarlo; entonces solo se aparta lo que falta por pagar. Sin saber cuánto es, se aparta completo.
--   Me.Revisar()   una pieza de un plan se cumple también al ponerte algo que ya la iguala o la supera (misma cuenta, con la
--       especialización con que se buscó, fuera de combate); Me.Superada(m) -> bool ; Me.SinMision(m) -> bool (ya la entregaste)
--   AlfaRuta.IrServicio(tipo) -> bool           («Llévame» al banco, a la subasta… más cercanos)

local ADDON, M = ...
local L, N = M.L, M.N
local type, ipairs, tonumber, rawget, format, max, min, floor = type, ipairs, tonumber, rawget, string.format, math.max, math.min, math.floor

local Me = {}
M.MejorarEquipo = Me
Me.MONTURA_DESDE, Me.MONTURA_HASTA = 30, 59 -- (desde cuando Inicio la pone de meta; al 60 el oro es para la otra)
Me.ANIMAL = 100000 -- cobre: la montura normal, ya sabiendo montar (como en Dia40.lua)
local RIDING = 762
local DE_CLASE = { PALADIN = true, WARLOCK = true }
local TIPOS = { bolsas = true, mision = true, jefe = true, vende = true, oficio = true, otro = true, enemigo = true, subasta = true }
local CAMPOS = { "id", "qid", "npc", "mapa", "map", "x", "y", "zona", "precio", "fecha", "oficio", "mejora" }

local function builds(clave, ...)
	local B = rawget(_G, "AlfaBuilds")
	local f = type(B) == "table" and B[clave]
	if type(f) ~= "function" then return nil end
	local ok, a = N.Intentar("rutas.mejorarEquipo." .. clave, f, ...)
	if ok then return a end
	return nil
end

---------------------------------------------------------------------------
-- El oro que no se toca
---------------------------------------------------------------------------
-- ¿Ya tienes montura? El juego no lo dice sin ambigüedad: se apunta al comprarla (Dia40.lua) o al verte en ella.
function Me.ConMontura(si)
	local d = N.DatosPersonaje(M.ID)
	if si then d.conMontura = true end
	return d.conMontura == true
end
local function verMontura()
	if Me.ConMontura() then return end
	if N.SiJuego(rawget(_G, "IsMounted")) and not N.SiJuego(rawget(_G, "UnitOnTaxi"), "player") then Me.ConMontura(true) end
end
N.Evento("PLAYER_MOUNT_DISPLAY_CHANGED", verMontura)
N.AlConectar(verMontura)

local function paraLaMontura()
	local nivel = M.num(N.LeerNumero(UnitLevel and UnitLevel("player")), 1)
	if nivel < Me.MONTURA_DESDE or nivel > Me.MONTURA_HASTA then return 0 end
	if DE_CLASE[N.Leer(UnitClass and select(2, UnitClass("player"))) or ""] then return 0 end
	local C = N.Cliente
	local ok, r = N.Intentar("rutas.mejorarEquipo.rango", C and C.RangoOficio, RIDING)
	-- (ya sabes montar: falta el animal, hasta que Alfa te vea comprarlo o ir en él)
	if ok and M.num(N.LeerNumero(r), 0) > 0 then return Me.ConMontura() and 0 or Me.ANIMAL end
	local _, costo = M.Planes.Equitacion()
	return M.num(costo, 0)
end
-- ¿Le falta esa meta? (sin armar sus textos: se pregunta por cada pieza que se mira)
local function pendiente(Pl, pl, m)
	if Pl.EstaHecha(pl, m) then return false end
	if m.tipo == "nota" or m.tipo == "lugar" then return true end
	if m.tipo == "objeto" then
		if m.fuente and Me.Superada(m) then return false end
		return Pl.Cuantos(m) < (m.cantidad or 1)
	end
	return not Pl.Estado(m)
end
-- ¿Se paga con oro? Lo que sueltan un jefe o una misión, y lo que juntas o haces tú, no.
local PAGA = { vende = true, subasta = true, otro = true }
local function esCompra(m)
	if m.tipo == "prof" then return m.linea == RIDING end
	return m.tipo == "objeto" and not m.jefe and (not m.paso or m.paso == "comprar") and (not m.fuente or PAGA[m.fuente.tipo] == true)
end
local function costoDe(m) -- -> cobre | nil (no se sabe)
	if m.tipo ~= "objeto" then return nil end
	local p = m.fuente and tonumber(m.fuente.precio)
	if p then return p end
	local Bo = rawget(_G, "AlfaBolsas")
	if type(Bo) ~= "table" or type(Bo.SiguienteBolsa) ~= "function" then return nil end
	local ok, b = N.Intentar("rutas.mejorarEquipo.bolsa", Bo.SiguienteBolsa)
	if ok and type(b) == "table" and tonumber(b.item) == m.item and (tonumber(b.costo) or 0) > 0 then return tonumber(b.costo) end
	return nil
end
-- Lo que falta por pagar de las metas que van después de la del oro. -> cobre | nil (no se sabe), ¿ya tienes lo que se compraba?
local function porPagar(Pl, pl, desde)
	local queda, compras, faltan, sinPrecio, hasta = 0, false, false, false, nil
	for _, m in ipairs(pl.metas) do if m.tipo == "nivel" then hasta = m.nivel end end
	for i = desde + 1, #pl.metas do
		local m = pl.metas[i]
		if esCompra(m) then
			compras = true
			if pendiente(Pl, pl, m) then
				faltan = true
				local c = costoDe(m)
				if c then queda = queda + c else sinPrecio = true end
			end
		elseif m.tipo == "lugar" and m.servicio == "class" and N.PorAprender and pendiente(Pl, pl, m) then
			local ok, _, c, conocido = N.Intentar("rutas.mejorarEquipo.aprender", N.PorAprender, hasta)
			if ok and conocido then queda = queda + M.num(c, 0) end
		end
	end
	return not sinPrecio and queda or nil, compras and not faltan
end
local function deTuPlan(item)
	local Pl = M.Planes
	local pl = Pl.Activo()
	local n, falta, junta = 0, false, false
	for _, m in ipairs(pl and pl.metas or {}) do junta = junta or m.tipo == "oro" end
	if not junta then return 0 end
	for i, m in ipairs(pl.metas) do
		if item and m.tipo == "objeto" and m.item == item then return 0 end
		falta = falta or pendiente(Pl, pl, m)
		if m.tipo == "oro" then
			local x = M.num(m.cobre, 0)
			local queda, comprado = porPagar(Pl, pl, i)
			if queda and (comprado or Pl.OroGastado(pl, m)) then x = min(x, queda) end
			n = max(n, x)
		end
	end
	return falta and n or 0
end
-- (lo gastado se apunta en cuanto baja: si luego vuelves a tener esa cifra, ya no es para eso)
N.Evento("PLAYER_MONEY", function()
	local pl = M.Planes.Activo()
	for _, m in ipairs(pl and pl.metas or {}) do if m.tipo == "oro" then M.Planes.OroGastado(pl, m) end end
end)
function Me.OroLibre(item)
	local oro = M.num(N.LeerNumero(GetMoney and GetMoney()), 0)
	local montura, plan = paraLaMontura(), deTuPlan(tonumber(item))
	local apartado = max(montura, plan)
	return max(0, oro - apartado), apartado, apartado > 0 and (montura >= plan and "montura" or "plan") or nil
end

---------------------------------------------------------------------------
-- La meta de una pieza
---------------------------------------------------------------------------
function Me.Fuente(t)
	if type(t) ~= "table" or not TIPOS[t.tipo] or not tonumber(t.id) then return nil end
	local f = { tipo = t.tipo, arma = t.arma and true or nil, aveces = t.aveces and true or nil }
	for _, k in ipairs(CAMPOS) do f[k] = tonumber(t[k]) end
	f.rama = type(t.rama) == "string" and t.rama:sub(1, 40) or nil -- (con qué especialización se buscó)
	return f
end

-- Las que ya no te hacen falta: d.planMejor[uid] = la pieza (la meta puede cambiar de pieza).
local function mejores()
	local d = N.DatosPersonaje(M.ID)
	if type(d.planMejor) ~= "table" then d.planMejor = {} end
	return d.planMejor
end
function Me.Superada(m) return m.uid ~= nil and mejores()[m.uid] == m.item end

-- ¿Lo que llevas ya la iguala o la supera? Solo con un sí claro (como Alfa_Mazmorras/Perseguir.lua).
local function superada(m)
	local E = N.Equipo
	if not (type(E) == "table" and E.QueMejora and E.Rama) or (E.Activo and not E.Activo()) then return false end
	if m.fuente.rama and m.fuente.rama ~= E.Rama() then return false end
	local r = E.QueMejora(m.item, { catalogo = "solo" })
	return type(r) == "table" and r.usable and not r.incompleto and not r.puesto and type(r.delta) == "number" and r.delta <= 0 or false
end
function Me.Revisar()
	if InCombatLockdown and InCombatLockdown() then return end
	local Pl, viejos, quedan, cambio = M.Planes, mejores(), {}, false
	for _, pl in ipairs(Pl.Lista()) do
		for _, m in ipairs(pl.metas) do
			if m.tipo == "objeto" and m.fuente then
				if viejos[m.uid] == m.item then quedan[m.uid] = m.item
				elseif not Pl.EstaHecha(pl, m) and Pl.Cuantos(m) < (m.cantidad or 1) and superada(m) then quedan[m.uid], cambio = m.item, true end
			end
		end
	end
	N.DatosPersonaje(M.ID).planMejor = quedan
	if cambio then Pl.RevisarPiezas() end
end
local function revisarLuego()
	N.UnaSiNo("rutas.mejorarEquipo.revisar", 2, Me.Revisar, { fueraDeCombate = true })
end
N.Evento("PLAYER_EQUIPMENT_CHANGED", revisarLuego)
N.Escuchar("ALFA_EQUIPO", revisarLuego) -- (cambió lo que llevas, o el juego ya trae una pieza que le faltaba)

-- ¿Ya entregaste la misión que la daba, y no la tienes?
function Me.SinMision(m)
	local f, C = m.fuente, N.Cliente
	if not (f and f.tipo == "mision" and f.qid and C and C.MisionHecha) then return false end
	return C.MisionHecha(f.qid) and M.Planes.Cuantos(m) < (m.cantidad or 1) and true or false
end

function Me.Texto(m)
	local f = m.fuente
	if Me.SinMision(m) then return L["ya entregaste su misión: quítala y busca otra"] end
	local de = builds("OrigenPieza", f)
	local gana = f.mejora and f.mejora < 100 and "+" .. floor(f.mejora + 0.5) .. " %" or nil
	if gana and de then return format(L["%s, %s"], gana, de) end
	return gana or de
end

function Me.Ir(m, boton)
	if m.uid and Me.SinMision(m) then -- (el botón dice «Quitarla»; su aviso trae «Deshacer»)
		for _, pl in ipairs(M.Planes.Lista()) do
			for _, x in ipairs(pl.metas) do if x.uid == m.uid then return M.Planes.QuitarMeta(pl.id, m.uid, true) and true or false end end
		end
	end
	if InCombatLockdown and InCombatLockdown() then
		M.TrasPelea(L["Mi plan"], "mejorarEquipoIr", function() Me.Ir(m, boton) end, "llevo")
		return false
	end
	-- (si a esa fuente no se puede ir, como cualquier objeto de un plan)
	return builds("IrPieza", m.fuente) and true or M.Conseguir.Ir(m, boton)
end

---------------------------------------------------------------------------
-- La idea
---------------------------------------------------------------------------
function Me.Metas()
	local e = builds("MejorarEquipo")
	if type(e) ~= "table" then return nil end
	local metas, partes, vista = {}, {}, {}
	local function agregar(r)
		if not r or vista[r.id] then return end
		vista[r.id] = true
		metas[#metas + 1] = { tipo = "objeto", item = r.id, cantidad = 1, nombre = M.NombreConocido(r.id), fuente = r }
	end
	for _, r in ipairs(e.piezas) do
		agregar(r)
		if not (e.arma and e.arma.id == r.id) then
			local de = Me.Texto({ fuente = r })
			local pieza = M.NombreObjeto(r.id)
			partes[#partes + 1] = format(L["%s: %s"], builds("NombreGrupo", r.grupo) or "?", de and format(L["%s (%s)"], pieza, de) or pieza)
		end
	end
	if e.arma then
		agregar(e.arma)
		local de = Me.Texto({ fuente = e.arma })
		local pieza = M.NombreObjeto(e.arma.id)
		partes[#partes + 1] = format(L["Tu mejor arma a tu alcance: %s"], de and format(L["%s (%s)"], pieza, de) or pieza)
	end
	if #metas == 0 then return nil end
	return metas, table.concat(partes, ". ") .. "."
end

-- Lo que se buscaba en el fondo ya está (o llegó un nombre): las ideas se arman otra vez.
N.Escuchar("ALFA_MEJORAS", function()
	M.Planes.ideasViejas = true
	M.Avisar("PLANES")
end)

AlfaRuta = type(rawget(_G, "AlfaRuta")) == "table" and rawget(_G, "AlfaRuta") or {}
AlfaRuta.OroLibre = function(item) return Me.OroLibre(item) end
AlfaRuta.IrServicio = function(tipo) return M.Cerca and M.Cerca.Ir(tipo) or false end
