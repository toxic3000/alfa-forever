-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.3 (mejora 19): «Listo para el 40», como plan.
--
-- A los 40 la montura cuesta unos 100 de oro y Toxic es guerrero 38. «Camino a su montura» solo decía cuánto oro falta. Ahora el
-- plan de Planes (la plantilla «montura») suma lo de tu instructor hasta el 40, dice cuánto tardas a TU ritmo (de «Su hora») y qué
-- lo acelera: vender lo que no usas y hacer más lo que más te deja. Nada propio guardado: lee lo que ya existe.
--   L1 el oro es el de la montura y el de tu instructor (hasta el 40)
--   L2 horas a tu ritmo y con el plan: con el plan, la mitad o menos (el KPI)
--   L3 el texto lo dice y cabe; sin ritmo medido no inventa horas
-- Con el código de antes no existe Pl.Listo40: falla.
PRUEBA_AREA("1.8.3 listo para el 40")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 38 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Pl = Ru.Planes
local Sh = N.SuHora
local format = string.format

if not REVISA(Pl and type(Pl.Listo40) == "function", "no existe Pl.Listo40") then return PRUEBA_FIN() end

-- tu instructor de guerreros (lo que Alfa aprendió al visitarlo)
local SERVICIOS = {
  { "Golpe heroico", "Rango 5", "available", 30, 200000 },
  { "Grito de batalla", "Rango 4", "available", 38, 400000 },
  { "Rajar", "Rango 1", "used", 20, 1000 },
}
GetNumTrainerServices = function() return #SERVICIOS end
GetTrainerServiceInfo = function(i) local s = SERVICIOS[i] return s[1], s[2], s[3] end
GetTrainerServiceLevelReq = function(i) return SERVICIOS[i][4] end
GetTrainerServiceCost = function(i) return SERVICIOS[i][5] end
IsTradeskillTrainer = function() return false end
FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED")

local oro = 200000 -- 20 de oro
GetMoney = function() return oro end
UnitLevel = function(u) if u == nil or u == "player" then return 38 end return 1 end
-- lo que vendes ya: 50 de oro en tus bolsas que nadie usa
AlfaBolsas = AlfaBolsas or {}
AlfaBolsas.Venta = function() return 12, 500000 end

-- Tu ritmo (lo guardado de «Su hora»): 2 h de misiones a 1 de oro la hora y 1 h de caza a 4 de oro la hora
local function dia() return date("%Y%m%d") end
Sh.Olvidar()
local d = N.DatosPersonaje("suhora")
d.v = 1
d.dias = { [dia()] = { misiones = { s = 7200, x = 40000, c = 10000 }, caza = { s = 3600, x = 20000, c = 40000 } } }
d.zonas = {}

PASO("L1: el oro es el de la montura y el de tu instructor", function()
  local r = Pl.Listo40()
  if not REVISA(r, "no da nada") then return end
  print(format("MEDIDA LISTO40 montura %d, instructor %d, total %d, falta %d", r.montura, r.instructor, r.total, r.falta))
  REVISA(r.instructorConocido, "no conoce a tu instructor")
  REVISA(r.instructor == 600000, "el instructor cuesta " .. tostring(r.instructor) .. " (son 600000: lo que ya sabes no cuenta)")
  REVISA(r.total == r.montura + 600000, "el total no suma la montura y el instructor")
  local p = Pl.Plantilla("montura")
  REVISA(p and p.nombre == "Listo para el 40", "el plan no se llama «Listo para el 40»: " .. tostring(p and p.nombre))
  local meta = p and p.metas[1]
  REVISA(meta and meta.tipo == "oro" and meta.cobre == r.total, "la meta de oro no es el total: " .. tostring(meta and meta.cobre))
end)

PASO("L2: horas a tu ritmo y con el plan (la mitad)", function()
  local r = Pl.Listo40()
  if not r then return end
  REVISA(r.ritmo and r.ritmo > 0, "no sabe tu ritmo")
  REVISA(r.mejor and r.mejor.actividad == "caza", "lo que más te deja es la caza: " .. tostring(r.mejor and r.mejor.actividad))
  REVISA(r.venta == 500000, "lo que vendes ya es " .. tostring(r.venta))
  print(format("MEDIDA HORAS ahora %.1f -> con el plan %.1f", r.horasAhora or -1, r.horasPlan or -1))
  REVISA(r.horasAhora and r.horasPlan and r.horasPlan <= r.horasAhora * 0.5, "con el plan no es la mitad o menos")
end)

PASO("L3: lo dice y cabe; sin ritmo no inventa horas", function()
  local r = Pl.Listo40()
  local t = r and Pl.TextoListo40(r, 2)
  REVISA(t and t:find("a tu ritmo", 1, true) and t:find("acelera", 1, true), "el texto no dice el ritmo ni lo que acelera: " .. tostring(t))
  REVISA(t and #t <= 300, "el texto es largo: " .. tostring(t and #t))
  print("  " .. tostring(t))
  Sh.Olvidar()
  local r2 = Pl.Listo40()
  local t2 = Pl.TextoListo40(r2, 2)
  REVISA(r2.horasAhora == nil and not t2:find("a tu ritmo", 1, true), "sin ritmo medido inventó horas: " .. t2)
end)

PRUEBA_FIN("1.8.3 listo para el 40")
