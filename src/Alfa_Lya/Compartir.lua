-- Alfa - Lya: tu historia, para Discord (1.4.3, 78). toxic3000 / La Jauría.
-- GPL-3.0.
--
--   «Copiar para Discord» en «Tu historia» (la página de Lya) y con
--   /alfa lya historia copiar: un cuadro con tu historia ya escrita y
--   seleccionada (Ctrl+C), de la página más vieja a la más nueva, con tu raza,
--   tu clase y tu nivel. Sin tu nombre, tu reino ni los de nadie (N.SinPrivado),
--   sin enlaces ni colores del juego (texto limpio) y sin nada de dinero.
--   El cuadro es el de «Tu temporada» (VentanaTemporada.lua, Vt.CuadroCopiar).
--
--   Cp.Texto() -> texto    Cp.Abrir() -> texto (y la ventana)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local type, ipairs, pcall, format, max, concat = type, ipairs, pcall, string.format, math.max, table.concat
local ESP = K.ESP

local Cp = {}
M.Compartir = Cp

local MAX = 25 -- páginas como mucho (Discord corta los mensajes largos)

local function leer(v) if issecretvalue and issecretvalue(v) then return nil end return v end

-- Fuera lo que no es texto: colores, texturas y enlaces del juego.
function Cp.Limpio(s)
	if type(s) ~= "string" then return "" end
	s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	s = s:gsub("|H.-|h(.-)|h", "%1"):gsub("|n", " ")
	s = s:gsub("https?://%S+", ""):gsub("www%.%S+", "")
	return s
end

local function fechaBonita(f)
	local y, m, d = tostring(f or ""):match("^(%d+)%-(%d+)%-(%d+)$")
	if not y then return tostring(f or "") end
	return d .. "/" .. m .. "/" .. y
end

function Cp.Texto()
	local Di = M.Diario
	local lista = Di and Di.Lista() or {}
	local l = { L["**Mi historia en Azeroth** (Alfa, La Jauría)"] }
	local quien = {}
	local okR, raza = pcall(UnitRace, "player")
	local okC, clase = pcall(UnitClass, "player")
	local okN, nivel = pcall(UnitLevel, "player")
	raza, clase, nivel = okR and leer(raza), okC and leer(clase), okN and tonumber(leer(nivel))
	if type(raza) == "string" then quien[#quien + 1] = raza end
	if type(clase) == "string" then quien[#quien + 1] = clase end
	if nivel then quien[#quien + 1] = format(L["nivel %d"], nivel) end
	if #quien > 0 then l[#l + 1] = concat(quien, " · ") end
	if #lista == 0 then
		l[#l + 1] = L["Mi historia apenas empieza. ¡Pronto habrá mucho que contar!"]
	else
		-- De la más vieja a la más nueva, como se cuenta una historia.
		for i = #lista, 1, -1 do
			if #lista - i + 1 > MAX then break end
			local e = lista[i]
			local linea = Di.Linea(e)
			local t = format("• %s · **%s**", fechaBonita(e.fecha), Cp.Limpio(Di.Titulo(e)))
			if type(linea) == "string" and linea ~= "" then t = t .. " — " .. Cp.Limpio(linea) end
			l[#l + 1] = t
		end
		if #lista > MAX then l[#l + 1] = format(L["…y %d páginas más."], #lista - MAX) end
	end
	l[#l + 1] = L["¡Auuu!"]
	local s = concat(l, "\n")
	if N.SinPrivado then
		local ok, r = pcall(N.SinPrivado, s)
		if ok and type(r) == "string" then s = r end
	end
	return s
end

-- La ventana
local v
local function armar()
	if v then return v end
	v = K.Ventana({ nombre = "AlfaLyaHistoriaCopiar", titulo = L["Tu historia, para Discord"], icono = "ic-comunidad", ancho = 620, alto = 520, desplazar = true })
	v:SetTitulo(L["Tu historia, para Discord"], L["Cópiala y pégala donde quieras"], "ic-comunidad")
	local Vt = M.VentanaTemporada
	v.Copia = Vt and Vt.CuadroCopiar and Vt.CuadroCopiar(v.Cuerpo) or nil
	v.Cerrar2 = K.Boton(v, L["Cerrar"], function() v:Cerrar() end, { tipo = "fantasma" })
	v:SetPie({ v.Cerrar2 })
	v.alAcomodar = function() Cp.Pintar() end
	return v
end

function Cp.Pintar()
	if not (v and v:IsShown() and v.Copia) then return end
	local m = v.margen or 24
	v.Copia:ClearAllPoints()
	v.Copia:SetPoint("TOPLEFT", v.Cuerpo, "TOPLEFT", m, -ESP.m)
	local alto = v.Copia:Acomodar(v:AnchoCuerpo())
	v:SetAltoContenido(ESP.m + alto + ESP.l)
end

function Cp.Abrir()
	local t = Cp.Texto()
	armar()
	if not v.Copia then N.Imprimir(t) return t end
	v.Copia:Set(t)
	v.Copia:Show()
	if not v:IsShown() then v:Abrir() end
	Cp.Pintar()
	v.Copia.Campo:SetFocus()
	v.Copia.Campo:HighlightText()
	return t
end
function Cp.Ventana() return v end
