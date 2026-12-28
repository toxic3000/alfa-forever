-- Prueba de la 1.9.4: medida por versión (punto 8).
--
-- «Todo lo que agregues lo puedas comprobar»: cada versión promete menos viaje, menos caídas... y Alfa no guardaba con qué
-- versión pasó cada cosa. Aquí se juega un rato y se revisa:
--   V1  la ficha de esta versión junta lo que se jugó: actividad, experiencia con descanso, caídas, tandas, flecha
--   V2  «Su hora» separa el viaje en vuelo, camino y ciudad, y conserva lo que ya tenía guardado de antes
--   V3  la experiencia dice cuánto puso el descanso, también si el juego lo baja un momento después
--   V4  al salir se suman las horas, los tirones, la memoria y los avisos tocados de esta sesión (no los de antes)
--   V6  las versiones de antes se arman una vez con lo que ya había (los números de su partida del 21 al 25/12)
--   V5  tope: seis versiones, y la 1.9.10 va después de la 1.9.9
-- Con el código de antes no existe N.MedidaVersion ni N.SuHora.Viaje (falla).
PRUEBA_AREA("1.9.4 medida por versión")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mv, Sh = N.MedidaVersion, N.SuHora
if not REVISA(type(Mv) == "table" and type(Sh.Viaje) == "function" and type(Sh.Descanso) == "function",
  "no existe la medida por versión (N.MedidaVersion, N.SuHora.Viaje, N.SuHora.Descanso)") then return PRUEBA_FIN() end

local pos = { x = 1000 }
local taxi, posada = false, false
local antes = { UnitOnTaxi, IsResting, N.MiPosicion, N.MiPosicionMundo, N.version }
N.MiPosicion = function() return 1417, 50, 50 end
N.MiPosicionMundo = function() return 0, pos.x, 2000 end
UnitOnTaxi = function() return taxi end
IsResting = function() return posada end
local function ratos(n)
  for _ = 1, n do NOW = NOW + Sh.CADA pos.x = pos.x + 40 Sh.Tic() end
end
local function ficha() return Mv.Ficha() end
local base = ficha()
for k in pairs(base) do base[k] = nil end

PASO("V2: lo guardado de antes se conserva y el viaje nuevo se separa", function()
  Sh.Olvidar()
  local d = AlfaNucleoCharDB.suhora
  Sh.Ritmos() -- (arma la tabla)
  -- como lo dejó la 1.9.1 en su juego: sin separar
  d.dias["20261224"] = { caza = { x = 8666, s = 2505, c = 1565 }, viaje = { x = 0, s = 2625, c = 464 } }
  Sh.Tic()
  taxi = true ratos(8) taxi = false
  ratos(4)
  posada = true ratos(2) posada = false
  local v = Sh.Viaje()
  print(("MEDIDA VIAJE vuelo %d camino %d ciudad %d sin separar %d"):format(v.vuelo, v.camino, v.ciudad, v.sinSeparar))
  REVISA(v.vuelo == 120, "2 min de vuelo contaron " .. v.vuelo)
  REVISA(v.camino == 60, "1 min de camino contó " .. v.camino)
  REVISA(v.ciudad == 30, "medio minuto en la ciudad contó " .. v.ciudad)
  REVISA(v.sinSeparar == 2625 and v.seg == 2625 + 210, "el viaje de antes no se conservó: " .. v.sinSeparar .. " de " .. v.seg)
  REVISA(Sh.Ritmo("caza").xp == 8666, "se perdió la caza guardada antes")
end)

PASO("V3: la experiencia dice cuánto puso el descanso", function()
  FIRE_EVENT("PLAYER_REGEN_DISABLED") FIRE_EVENT("PLAYER_REGEN_ENABLED")
  N.Emitir("ALFA_XP", 1000, 400)
  N.Emitir("ALFA_XP_DESCANSO", 100) -- (el juego lo bajó un momento después)
  ratos(1)
  N.Emitir("ALFA_XP", 500, 0)
  ratos(1)
  local r = Sh.Descanso()
  REVISA(r and r.xp == 1500, "la experiencia medida salió " .. tostring(r and r.xp) .. " (la de antes de la 1.9.4 no se sabe: no cuenta)")
  REVISA(r and r.conDescanso == 500 and r.sinDescanso == 1000, "con descanso salió " .. tostring(r and r.conDescanso))
end)

PASO("el descanso que baja tarde lo dice la cuenta de verdad (Experiencia.lua)", function()
  local xp, desc = 1000, 5000
  local g = { UnitXP, UnitXPMax, GetXPExhaustion, UnitLevel }
  UnitXP, UnitXPMax, GetXPExhaustion, UnitLevel = function() return xp end, function() return 50000 end, function() return desc end, function() return 39 end
  N.Experiencia.Reiniciar()
  local antesD = Sh.Descanso().conDescanso
  xp = xp + 200
  FIRE_EVENT("PLAYER_XP_UPDATE", "player")
  desc = desc - 100
  FIRE_EVENT("UPDATE_EXHAUSTION")
  ratos(1)
  UnitXP, UnitXPMax, GetXPExhaustion, UnitLevel = g[1], g[2], g[3], g[4]
  REVISA(Sh.Descanso().conDescanso - antesD == 100, "de 200 con 100 de descanso contó " .. (Sh.Descanso().conDescanso - antesD))
end)

PASO("V1: la ficha de la versión junta lo jugado", function()
  local f = ficha()
  local v = f.act.viaje or {}
  REVISA(v.vu == 120 and v.pi == 60 and v.ci == 30, ("el viaje de la ficha: %s, %s, %s"):format(tostring(v.vu), tostring(v.pi), tostring(v.ci)))
  REVISA(f.act.caza and f.act.caza.x == 1700, "la caza de la ficha dio " .. tostring(f.act.caza and f.act.caza.x) .. " de experiencia (sin lo de antes)")
  REVISA(f.xm == 1700 and f.d == 600, "la ficha dice " .. tostring(f.d) .. " de descanso de " .. tostring(f.xm))
  FIRE_EVENT("PLAYER_DEAD")
  FIRE_EVENT("PLAYER_DEAD") -- (a veces llega dos veces)
  NOW = NOW + 60
  FIRE_EVENT("PLAYER_DEAD")
  REVISA(ficha().ca == 2, "dos caídas contaron " .. tostring(ficha().ca))
end)

PASO("la flecha: al acabar una caminata queda cuánto falló", function()
  local C = N.Viaje and N.Viaje._p.Cumple
  if not REVISA(C and C.AlTerminar, "la flecha no le dice nada a la ficha") then return end
  C.AlTerminar(80, 100)
  REVISA(ficha().fl and ficha().fl[1] == 20, "prometer 80 s y tardar 100 es fallar 20 %, salió " .. tostring(ficha().fl and ficha().fl[1]))
  for _ = 1, 40 do C.AlTerminar(50, 100) end
  REVISA(#ficha().fl == Mv.FLECHAS, "se guardaron " .. #ficha().fl .. " caminatas")
  C.AlTerminar(0, 100)
  REVISA(ficha().fl[#ficha().fl] == 50, "una caminata sin promesa contó")
end)

PASO("lo que te quedó de la subasta va aparte del oro de cada actividad", function()
  local c0 = ficha().act.caza.c
  N.Emitir("ALFA_ORO", 12000, "subasta", 0, "subasta")
  N.Emitir("ALFA_ORO", 500, "correo", 0, "deposito")
  ratos(1)
  REVISA(ficha().sb == 12000, "de una venta de 1 de oro 20 de plata quedó " .. tostring(ficha().sb))
  REVISA(ficha().act.caza.c == c0, "la venta se contó como oro de cazar")
end)

PASO("V4: al salir, horas, tirones, memoria y avisos de ESTA sesión", function()
  local U, M = N.Uso, N.Medidas
  U.Datos().p.avisos = { n = 0, b = { viejo = { n = 50, toco = 9 } } }
  Mv.Entrar()
  local clave = U.AvisoSalio({ id = "prueba" })
  U.AvisoFin(clave, "toco")
  U.AvisoSalio({ id = "prueba2" })
  local s0 = ficha().s or 0
  M.cuentaTirones, M.peorTiron = 3, 61.6
  Mv.Cerrar({ sesion = 3600, memL = 50000, mem = 40000, memFin = 70000 })
  local f = ficha()
  REVISA(f.s - s0 == 3600, "una hora contó " .. tostring(f.s - s0))
  REVISA(f.ti == 3 and f.tm == 62, "los tirones: " .. tostring(f.ti) .. ", " .. tostring(f.tm))
  REVISA(f.me == 70000 and f.mc == 20000, "la memoria: " .. tostring(f.me) .. ", creció " .. tostring(f.mc))
  REVISA(f.as == 2 and f.at == 1, "los avisos de la sesión: " .. tostring(f.as) .. " y tocados " .. tostring(f.at) .. " (los 50 de antes no cuentan)")
end)

PASO("Alfa la cierra sola al salir del juego", function()
  local s0 = ficha().s
  N.Medidas.Entrar()
  NOW = NOW + 1800
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(ficha().s - s0 >= 1800, "al salir, media hora sumó " .. tostring(ficha().s - s0) .. " s")
end)

PASO("V6: lo de antes de la 1.9.4 se rearma una vez, sin inventar", function()
  local d = N.Datos("medidas")
  local H = 3600
  local hoy = time()
  local function f(t) return date("%d/%m %H:%M", t) end
  local mediodia = time({ year = tonumber(date("%Y", hoy)), month = tonumber(date("%m", hoy)), day = tonumber(date("%d", hoy)), hour = 12, min = 0, sec = 0 })
  local a, b, c = mediodia - 4 * 86400, mediodia - 2 * 86400, mediodia - 86400
  local viejas = d.entradas
  d.versiones, d.versionesV = {}, nil
  d.entradas = {
    { v = "1.9.0", f = f(a), sesion = H, mem = 50000, memFin = 75000, tirones = { { ms = 53 }, { ms = 59, carga = true } } },
    { v = "1.9.1", f = f(b), sesion = 2 * H, mem = 47000, memFin = 90000, tirones = { { ms = 64 } } },
    { v = "1.9.0", f = f(c), sesion = H }, { v = "1.9.1", f = f(c + 2 * H), sesion = H }, -- (un día con dos versiones)
    { v = "1.9.1", f = "roto", sesion = H },
  }
  local function dia(t) return date("%Y%m%d", t) end
  AlfaNucleoCharDB.suhora.dias = { [dia(a)] = { caza = { s = 1200, x = 4000, c = 0 } }, [dia(b)] = { misiones = { s = 3600, x = 25000, c = 100 } },
    [dia(c)] = { caza = { s = 999, x = 999, c = 0 } } }
  local comb = N.DatosPersonaje("combate")
  local caidas = comb.caidas
  comb.caidas = { l = { { t = a + 60 }, { t = a + 120 }, { t = b + 60 }, { t = b - 9 * H } } }
  REVISA(Mv.Sembrar() == 2, "no armó las dos versiones de antes")
  local x, y = d.versiones["1.9.0"], d.versiones["1.9.1"]
  REVISA(x.s == 2 * H and y.s == 3 * H and x.re and y.re, "las horas: " .. tostring(x.s) .. " y " .. tostring(y.s))
  REVISA(x.act.caza.x == 4000 and y.act.misiones.x == 25000 and not y.act.caza, "un día jugado con dos versiones se le puso a una")
  REVISA(x.ca == 2 and y.ca == 1, "las caídas: " .. tostring(x.ca) .. " y " .. tostring(y.ca))
  REVISA(x.ti == 1 and x.tm == 53 and x.me == 75000 and x.mc == 25000, "tirones o memoria mal")
  x.s = 1
  REVISA(Mv.Sembrar() == 0 and d.versiones["1.9.0"].s == 1, "las armó otra vez")
  d.entradas, comb.caidas = viejas, caidas
end)

PASO("V5: seis versiones como mucho; se van las más viejas", function()
  local d = N.Datos("medidas")
  d.versiones = {}
  for _, v in ipairs({ "1.9.8", "1.9.10", "1.9.9", "1.9.4", "1.9.5", "1.9.6", "1.9.7" }) do d.versiones[v] = { n = 1, s = 1 } end
  N.version = "2.0.0"
  ficha()
  local n = 0
  for _ in pairs(d.versiones) do n = n + 1 end
  REVISA(n == Mv.TOPE, "quedaron " .. n .. " versiones")
  REVISA(d.versiones["2.0.0"] and d.versiones["1.9.10"] and not d.versiones["1.9.4"] and not d.versiones["1.9.5"], "no se quedaron las más nuevas")
end)

UnitOnTaxi, IsResting, N.MiPosicion, N.MiPosicionMundo, N.version = antes[1], antes[2], antes[3], antes[4], antes[5]
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
