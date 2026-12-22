-- Alfa - Bienvenida: tus respaldos y los errores atrapados (1.2.9).
-- toxic3000 / La Jauría. GPL-3.0.
--
-- Los respaldos los hace el núcleo (Alfa_Nucleo/Respaldos.lua): cada semana
-- y antes de una migración, los últimos 3. Aquí:
--   * tus perfiles van en cada respaldo (N.RespaldoExtra "perfiles"); al
--     restaurar vuelven los que faltan, sin borrar los de ahora;
--   * restaurar pregunta primero y guarda lo de ahora como el perfil
--     «Antes de restaurar»;
--   * si al entrar tus ajustes llegaron vacíos (ALFA_AJUSTES_DANADOS), un
--     aviso ofrece volver al último respaldo;
--   * los errores atrapados (Alfa_Nucleo/Errores.lua) para copiar o borrar.
--
--   Rs.Texto(r) -> "18/11/2026 20:15 · Alfa 1.2.9 · cada semana"
--   Rs.Restaurar(i)        con su pregunta        Rs.Ahora() respalda ya
--   Rs.CopiarErrores()     la ventana para copiar  Rs.BorrarErrores()

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L

local format = string.format

local Rs = {}
M.Respaldos = Rs

local MOTIVOS = { semanal = "cada semana", migracion = "antes de actualizar", manual = "lo hiciste tú" }

-- Tus perfiles (Perfiles.lua) van en cada respaldo.
local function perfiles()
	local d = N.Datos(M.ID)
	d.perfiles = type(d.perfiles) == "table" and d.perfiles or {}
	return d.perfiles
end
if N.RespaldoExtra then
	N.RespaldoExtra("perfiles", perfiles, function(x)
		local cur = perfiles()
		for nombre, p in pairs(x) do
			if cur[nombre] == nil and type(p) == "table" then cur[nombre] = p end
		end
	end)
end

function Rs.Lista() return N.Respaldos and N.Respaldos() or {} end

function Rs.Texto(r)
	if type(r) ~= "table" then return "" end
	local motivo = MOTIVOS[r.motivo] and L[MOTIVOS[r.motivo]] or tostring(r.motivo or "")
	return format(L["%s · Alfa %s · %s"], tostring(r.cuando or "?"), tostring(r.v or "?"), motivo)
end

-- 1.4.3 (UX-A22): si no se pudo, lo dice (antes el botón parecía no hacer nada).
local function noPude()
	-- 1.4.7 (U17): un botón para recargar, en vez de pedir que escribas /reload.
	K.Aviso({ titulo = L["No pude respaldar"], texto = L["Inténtalo otra vez en un momento, o recarga la interfaz con el botón."], icono = "ic-aviso", tono = "aviso",
		accion = { texto = L["Recargar ahora"], alClic = function() if ReloadUI then ReloadUI() end end } })
end

function Rs.Ahora()
	if not N.Respaldar then noPude() return false end
	local okP, ok, r = pcall(N.Respaldar, "manual")
	if not okP then ok = false end
	if not ok then noPude() end
	if ok then
		K.Aviso({ titulo = L["Respaldo hecho"], texto = format(L["Tus ajustes quedaron guardados: %s."], Rs.Texto(r)), icono = "ic-exito" })
		if M.alCambiar then M.alCambiar() end
	end
	return ok
end

local function restaurarYa(i, o)
	-- Lo de ahora, por si acaso.
	if M.Perfiles and M.Perfiles.Guardar then M.Perfiles.Guardar(L["Antes de restaurar"]) end
	local ok, r = N.RestaurarRespaldo(i, o)
	if ok then
		K.Aviso({ titulo = L["Respaldo restaurado"], texto = format(L["Tus ajustes volvieron a como estaban: %s. Algunas cosas se ven completas al recargar."], Rs.Texto(r)),
			icono = "ic-exito", accion = { texto = L["Recargar ahora"], alClic = function() if ReloadUI then ReloadUI() end end } })
		if M.alCambiar then M.alCambiar() end
	else
		K.Aviso({ titulo = L["No pude restaurar"], texto = L["Ese respaldo ya no está."], icono = "ic-aviso", tono = "aviso" })
	end
	return ok
end
Rs.RestaurarYa = restaurarYa

-- (1.4.4) Dónde está ahora el respaldo r: la lista se corre al hacer uno
-- nuevo con la lista llena, así que un aviso guarda el respaldo, no su número.
function Rs.Posicion(r)
	for j, x in ipairs(Rs.Lista()) do if x == r then return j end end
	return nil
end

-- i: el número en la lista, o el respaldo mismo (se busca al clicar).
function Rs.Restaurar(i, o)
	local r = type(i) == "table" and i or Rs.Lista()[i]
	if type(i) == "table" and not Rs.Posicion(i) then r = nil end
	if not r and type(i) == "table" then
		K.Aviso({ titulo = L["No pude restaurar"], texto = L["Ese respaldo ya no está."], icono = "ic-aviso", tono = "aviso" })
		return false
	end
	if not (r and N.RestaurarRespaldo) then return false end
	K.Dialogo({
		titulo = L["¿Restaurar este respaldo?"], icono = "ic-reloj",
		texto = format(L["Tus ajustes vuelven a como estaban: %s. Lo de ahora queda guardado como el perfil «%s»."], Rs.Texto(r), L["Antes de restaurar"]),
		aceptar = L["Restaurar"], alAceptar = function()
			local j = Rs.Posicion(r)
			if not j then
				K.Aviso({ titulo = L["No pude restaurar"], texto = L["Ese respaldo ya no está."], icono = "ic-aviso", tono = "aviso" })
				return
			end
			restaurarYa(j, o)
		end,
	})
	return true
end

-- Al entrar, si los ajustes llegaron vacíos: un aviso con «Restaurar».
local function ofrecer(r)
	if not Rs.Posicion(r) then return end
	-- 1.3.3: importante = "siempre": sale aunque se esté entrando en silencio.
	-- 1.7.8 (27): una vez por hora aunque el aviso llegue otra vez (suceso)
	K.Aviso({ titulo = L["Tus ajustes de Alfa llegaron vacíos"], icono = "ic-alerta", tono = "aviso", duracion = 30, lya = false, importante = "siempre",
		suceso = "respaldos.vacios", ventana = 3600,
		texto = format(L["Puede que el archivo se dañara. Tienes un respaldo del %s."], tostring(r.cuando or "?")),
		accion = { texto = L["Restaurar"], alClic = function() Rs.Restaurar(r) end } })
end
N.Escuchar("ALFA_AJUSTES_DANADOS", function(r)
	-- Unos segundos después de entrar, cuando ya salió lo demás.
	if N.Despues then
		N.Despues(10, function() if N.AjustesDanados() == r then ofrecer(r) end end)
	else
		ofrecer(r)
	end
end)

-- 1.4.3 (100): Alfa mudó tus ajustes a la versión nueva (una migración, con
-- su respaldo de antes): un aviso con «Volver como estaban», de un clic (con
-- su pregunta, Rs.Restaurar). Al entrar en silencio queda para Hoy.
function Rs.AlMigrar(r, corridas)
	if type(r) ~= "table" then return false end
	local i = Rs.Posicion(r)
	if not i then return false end
	Rs.ultimaMigracion = r -- (1.4.4: el respaldo, no su número)
	K.Aviso({ titulo = format(L["Alfa acomodó tus ajustes para la %s"], tostring(N.version or "")), icono = "ic-reloj", duracion = 20,
		texto = L["Antes guardé una copia. Si algo no te gusta como quedó, vuelve a como estaba con un clic."],
		accion = { texto = L["Volver como estaban"], alClic = function() Rs.Restaurar(r, { sinMigrar = true }) end } })
	return true
end
-- (1.9.1, 20: la migración corre en el cuadro de la entrada, el más cargado; su aviso, en otro)
N.Escuchar("ALFA_MIGRADO", function(r, corridas)
	if AlfaBase.EnEntrada and AlfaBase.EnEntrada() then N.Despues(0, function() Rs.AlMigrar(r, corridas) end) else Rs.AlMigrar(r, corridas) end
end)

---------------------------------------------------------------------------
-- Los errores atrapados
---------------------------------------------------------------------------
function Rs.ResumenErrores()
	local l = N.Errores and N.Errores() or {}
	if #l == 0 then return L["Ninguno: todo en orden."] end
	local ult = l[#l]
	return format(L["%d guardados. El último: %s."], #l, tostring(ult and ult.cuando or "?"))
end

function Rs.CopiarErrores()
	local texto = N.ErroresTexto and N.ErroresTexto() or ""
	if texto == "" then
		K.Aviso({ titulo = L["Errores atrapados"], texto = L["Ninguno: todo en orden."], icono = "ic-exito" })
		return false
	end
	if K.Copiar then
		pcall(K.Copiar, L["Errores atrapados"], texto, { hint = L["Cópialos con Ctrl+C y pégalos en tu reporte. «Reportar» ya los lleva."] })
	end
	return true
end

function Rs.BorrarErrores()
	if N.BorrarErrores then N.BorrarErrores() end
	K.Aviso({ titulo = L["Lista de errores borrada"], icono = "ic-cerrar" })
	if M.alCambiar then M.alCambiar() end
end
