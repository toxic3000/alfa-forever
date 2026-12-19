-- banco: BANCO_FIEL=1
-- 1.8.4 (extra 2): «¿te atiende este vendedor?» (Alfa_Mundo/Servicios.lua) le pedía al juego todo tu personaje (nombre, reino,
-- raza, clase, nivel, experiencia, bando) por cada vendedor, solo para saber tu bando: 942 veces en una sesión corta.
--   KPI: preguntas al juego (GetRealmName) al revisar 300 vendedores, de 300 a 0 (el bando, una vez por cuadro).
PRUEBA_AREA("1.8.4 tu bando una vez")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local Sv = NS_OF("Alfa_Mundo").Servicios
local cuenta = 0
local g0 = GetRealmName
GetRealmName = function(...) cuenta = cuenta + 1 return g0 and g0(...) end

PASO("revisar muchos vendedores no lee tu personaje cada vez", function()
  REVISA(Sv and Sv.TeAtiende, "falta Sv.TeAtiende")
  if not (Sv and Sv.TeAtiende) then return end
  -- (la prueba necesita datos de vendedores: se ponen dos a mano)
  local texto = "\n1\t1\n2\t2\n3\t3\n"
  local viejo = NS_OF("Alfa_Mundo").SERVICIOS
  NS_OF("Alfa_Mundo").SERVICIOS = texto
  cuenta = 0
  local n = 0
  for i = 1, 300 do if Sv.TeAtiende(1 + i % 3) ~= nil then n = n + 1 end end
  NS_OF("Alfa_Mundo").SERVICIOS = viejo
  print("vendedores revisados", n, "GetRealmName", cuenta)
  REVISA(cuenta <= 3, "revisar 300 vendedores le preguntó " .. cuenta .. " veces por tu reino (era una por vendedor)")
end)

PASO("y el resultado es el de siempre", function()
  local M = NS_OF("Alfa_Mundo")
  local viejo = M.SERVICIOS
  M.SERVICIOS = "\n10\t1\n11\t2\n12\t3\n"
  local fac = UnitFactionGroup("player")
  local alianza = (fac == "Alliance")
  REVISA(Sv.TeAtiende(12) == true, "un vendedor de las dos facciones debe atenderte")
  REVISA(Sv.TeAtiende(10) == alianza, "el vendedor de la Alianza debe atender solo a la Alianza")
  REVISA(Sv.TeAtiende(11) == not alianza, "el vendedor de la Horda debe atender solo a la Horda")
  M.SERVICIOS = viejo
end)
PRUEBA_FIN()
