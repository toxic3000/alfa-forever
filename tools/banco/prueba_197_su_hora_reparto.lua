-- Prueba de la 1.9.7 (9): dónde se va su hora.
--
-- «Su hora» sabía qué hacías (misiones, caza, viaje) pero no en qué se iba el tiempo: peleando, comiendo, de camino, muerto o
-- en ciudad. Un renglón en Inicio con un solo consejo, de la misma cuenta. Con el código de antes: falla.
--   H1  cada rato a lo suyo; pelear, al segundo
--   H2  con menos de una hora medida no sale; con la hora, sí
--   H3  un solo consejo, el de lo que más se pasa; si nada se pasa, ninguno, y sin elogio si casi no se pelea
--   H4  ausente, en una mazmorra o parado sin hacer nada no cuenta; lo de los días y de la versión no cambia
--   H5  en Inicio: un renglón, y con algo urgente cede
PRUEBA_AREA("1.9.7 su hora reparto")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Sh = N.SuHora
if not REVISA(Sh.Hora, "no reparte tu hora") then PRUEBA_FIN() return end
local MI = NS_OF("Alfa_Inicio")
local x = 1000
local taxi, dentro, afk, resting, muerto, combate, come, vida = false, false, false, false, false, false, false, 100
N.MiPosicion = function() return 1417, 50, 50 end
N.MiPosicionMundo = function() return 0, x, 2000 end
UnitOnTaxi = function() return taxi end
UnitIsAFK = function() return afk end
IsResting = function() return resting end
UnitIsDeadOrGhost = function(u) return u == "player" and muerto end
IsInInstance = function() if dentro then return true, "party" end return false, "none" end
UnitHealth = function() return vida end
UnitHealthMax = function() return 100 end
C_Spell = C_Spell or {}
C_Spell.GetSpellName = function(id) return ({ [433] = "Comida", [430] = "Bebida" })[id] end
C_UnitAuras = C_UnitAuras or {}
C_UnitAuras.GetAuraDataBySpellName = function(u, n) if come and u == "player" and n == "Comida" then return { name = n } end end
local function ratos(n, camina) for _ = 1, n do NOW = NOW + Sh.CADA if camina then x = x + 30 end Sh.Tic() end end
local function pelea(seg) FIRE_EVENT("PLAYER_REGEN_DISABLED") NOW = NOW + seg FIRE_EVENT("PLAYER_REGEN_ENABLED") end
local function nuevo() Sh.Olvidar() Sh.Tic() end
local function h() return Sh.Hora() or { seg = 0, pelea = 0, comer = 0, camino = 0, muerto = 0, ciudad = 0, otro = 0 } end

PASO("H1: cada rato a lo suyo; pelear, al segundo", function()
  nuevo()
  ratos(4, true)
  REVISA(h().camino == 60, "caminar un minuto: " .. h().camino)
  for _ = 1, 3 do pelea(7) NOW = NOW + 8 x = x + 30 Sh.Tic() end
  REVISA(h().pelea == 21 and h().camino == 84, "tres peleas de 7 s: " .. h().pelea .. " peleando, " .. h().camino .. " de camino")
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  ratos(3)
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(h().pelea == 66, "una pelea de 45 s larga: " .. h().pelea)
  come = true ratos(2) come = false
  REVISA(h().comer == 30, "comer 30 s: " .. h().comer)
  vida = 60 ratos(2) vida = 100
  REVISA(h().comer == 60, "recuperar vida quieto: " .. h().comer)
  muerto = true ratos(4, true) muerto = false
  REVISA(h().muerto == 60, "volver a tu cuerpo: " .. h().muerto)
  resting = true ratos(4, true) resting = false
  REVISA(h().ciudad == 60, "en la ciudad: " .. h().ciudad)
  taxi = true ratos(4) taxi = false
  REVISA(h().camino == 144, "volar es ir de camino: " .. h().camino)
  local suma = 0
  for _, p in ipairs(Sh.PARTES) do suma = suma + h()[p] end
  REVISA(suma == h().seg, "las partes no suman el total")
end)

PASO("H2: con menos de una hora medida no ocupa un renglón", function()
  nuevo()
  REVISA(MI.TuHora.Renglon() == nil, "sin nada medido saca un renglón")
  ratos(80, true)
  local r = MI.TuHora.Renglon()
  REVISA(r == nil, "con 20 minutos medidos ya sale: " .. tostring(r and r.texto))
  ratos(160, true)
  REVISA(MI.TuHora.Renglon() ~= nil, "con la hora medida no sale")
end)

PASO("H3: un consejo, el de lo que más se pasa; si nada se pasa, ninguno", function()
  local function arma(p) nuevo() Sh.Hora() N.DatosPersonaje("suhora").horas = { [date("%Y%m%d")] = p } return MI.TuHora.Renglon().texto end
  local casos = {
    { { pelea = 1800, camino = 1000, muerto = 800 }, "22 % muerto o volviendo: jala de uno en uno" },
    { { pelea = 1800, camino = 900, comer = 1100 }, "29 % recuperando vida: lleva vendas y comida" },
    { { pelea = 1000, camino = 2600, comer = 300, muerto = 100 }, "65 % de camino: junta misiones de la misma zona" },
    { { pelea = 1500, camino = 900, ciudad = 1600 }, "40 % en ciudad: vende y entrena en una sola vuelta" },
    { { pelea = 120, camino = 300, otro = 3600 }, "3 % peleando, 90 % en lo demás" },
    { { camino = 1000, ciudad = 680, otro = 2320 }, "0 % peleando, 58 % en lo demás" },
    { { pelea = 2400, camino = 1000, comer = 400, muerto = 200 }, "60 % peleando: va bien repartida" },
  }
  for _, c in ipairs(casos) do
    local t = arma(c[1])
    print("   " .. t)
    REVISA(t == c[2], "esperaba «" .. c[2] .. "» y dice «" .. t .. "»")
  end
  local a = MI.TuHora.Renglon().ayuda
  print("   " .. a:gsub("\n", " / "))
  REVISA(a:find("Peleando: 60 %", 1, true) and a:find("Muerto o volviendo: 5 %", 1, true) and a:find("Estimado", 1, true), "el globo no trae el reparto")
end)

PASO("H4: ausente, mazmorra o parado no cuentan; la cuenta de siempre no cambia", function()
  nuevo()
  ratos(4, true)
  local antes = h().seg
  afk = true ratos(10, true) afk = false
  REVISA(h().seg == antes, "ausente contó " .. h().seg - antes)
  dentro = true ratos(10) pelea(30) ratos(1) dentro = false Sh.Tic()
  REVISA(h().seg - antes <= 15, "la mazmorra contó " .. h().seg - antes)
  antes = h().seg
  ratos(40)
  REVISA(h().seg - antes <= 90, "diez minutos parado contaron " .. h().seg - antes)
  for act in pairs(N.DatosPersonaje("suhora").dias[date("%Y%m%d")] or {}) do
    local es = false
    for _, a in ipairs(Sh.ACTIVIDADES) do es = es or a == act end
    REVISA(es, "metió «" .. tostring(act) .. "» entre las actividades")
  end
  for i = 1, 20 do N.DatosPersonaje("suhora").horas[("202001%02d"):format(i)] = { pelea = 1 } end
  N.DatosPersonaje("suhora").horas[date("%Y%m%d")] = nil
  ratos(2, true)
  local n = 0
  for _ in pairs(N.DatosPersonaje("suhora").horas) do n = n + 1 end
  REVISA(n <= Sh.HORA_DIAS, "guarda " .. n .. " días")
end)

PASO("H5: en Inicio, un renglón al final", function()
  N.DatosPersonaje("suhora").horas = { [date("%Y%m%d")] = { pelea = 1000, camino = 2600 } }
  local Po = MI.Portada or (MI.Pagina and MI.Pagina.Portada)
  if not REVISA(Po and Po.Vamos, "no está la portada") then return end
  local l = Po.Vamos()
  local n = 0
  for i, r in ipairs(l) do if r.clave == "hora" then n = n + 1 REVISA(i == #l, "no va al final") REVISA(not r.accion, "trae un botón") end end
  REVISA(n == 1 and #l <= Po.MAX_VAMOS, n .. " renglones de tu hora, " .. #l .. " en total")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
