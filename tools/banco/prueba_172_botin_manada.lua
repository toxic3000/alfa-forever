-- Prueba de la 1.7.2 (punto 24): el botín de cada criatura suma lo de tu hermandad.
--
-- Antes cada Alfa contaba solo sus cuerpos y no lo decía: de 72 criaturas abiertas en semanas, 16 tenían muestra
-- suficiente. Ahora la cuenta entera de una criatura sale a la hermandad (Red g, tipo b) y lo que llega se suma a lo
-- tuyo con límites: no cuenta doble, una persona no pesa de más y un objeto que nadie más vio no se enseña.
PRUEBA_AREA("1.7.2 botín de la hermandad")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ap, AD = N.Aprende, AlfaDatos
local MN = NS_OF("Alfa_Manada")
local R, Ma = MN and MN.Red, MN and MN.Aprende
REVISA(Ap and Ap.BotinJunto, "no existe el botín junto (Ap.BotinJunto)")
REVISA(Ma and Ma.MensajeBotin, "el botín no se comparte (Ma.MensajeBotin)")
if not (Ap and Ap.BotinJunto and Ma and Ma.MensajeBotin) then PRUEBA_FIN() return end
Ap.Olvidar()

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end
R.Escuchar()
local F = N.FaccionLetra and N.FaccionLetra() or "H"
local OTRA = F == "H" and "A" or "H"
local function llega(cuerpo, quien, faccion, canal)
  con(_G, { IsInGuild = function() return true end }, function()
    FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", cuerpo .. "|^2|~" .. (faccion or F), canal or "GUILD", quien, "", "", 0, "")
  end)
end
local FOR = 272291 -- una criatura de Forever (ninguna base la trae)
local LOBO = 299   -- un lobo del juego clásico
local COSA, OTRA_COSA = 770001, 770002

PASO("lo tuyo y lo de otros se suman en una sola cuenta", function()
  Ap.Datos().b[FOR] = { k = 4, [COSA] = 1 }
  Ap.CambioBotin(FOR)
  llega(string.format("1g|b|%d|20|111|%d|10|%d|4", FOR, COSA, OTRA_COSA), "Ana-Reino")
  local j = Ap.BotinJunto(FOR)
  REVISA(j and j.k == 24 and j.propio == 4 and j.lobos == 1, "no sumó 4 + 20: " .. tostring(j and j.k))
  REVISA(j and j.n[COSA] == 11, "las veces no se sumaron (1 + 10): " .. tostring(j and j.n[COSA]))
  local v = AD.Visto(FOR)
  REVISA(v and v.abiertos == 24 and v.objetos[COSA] == 11 and v.lobos == 1, "AlfaDatos.Visto no da lo de la hermandad")
end)

PASO("el mismo mensaje otra vez, o una cuenta más grande de la misma persona, no cuenta doble", function()
  for _ = 1, 3 do llega(string.format("1g|b|%d|20|111|%d|10|%d|4", FOR, COSA, OTRA_COSA), "Ana-Reino") end
  REVISA(Ap.BotinJunto(FOR).k == 24, "repetido, contó de más: " .. Ap.BotinJunto(FOR).k)
  llega(string.format("1g|b|%d|30|111|%d|15|%d|6", FOR, COSA, OTRA_COSA), "Ana-Reino")
  REVISA(Ap.BotinJunto(FOR).k == 34, "la cuenta nueva no reemplazó a la de antes: " .. Ap.BotinJunto(FOR).k)
  -- Otro personaje de la misma cuenta: mismo número de cuenta, otro nombre.
  llega(string.format("1g|b|%d|30|111|%d|15|%d|6", FOR, COSA, OTRA_COSA), "Anita-Reino")
  REVISA(Ap.BotinJunto(FOR).k == 34, "dos personajes de una persona contaron doble: " .. Ap.BotinJunto(FOR).k)
  -- Y uno tuyo, con tu propio número.
  llega(string.format("1g|b|%d|99|%.0f|%d|99", FOR, Ap.MiCuenta(), COSA), "MiOtro-Reino")
  REVISA(Ap.BotinJunto(FOR).k == 34, "lo de tu otro personaje se sumó a lo tuyo")
end)

PASO("un objeto que dijo una sola persona no se enseña; con dos, sí", function()
  local function hay(id)
    for _, o in ipairs(AD.Botin(FOR) or {}) do if o.id == id then return o end end
  end
  REVISA(hay(COSA), "no da el objeto que viste tú y también otra persona")
  REVISA(not hay(OTRA_COSA), "enseña un objeto que solo dijo una persona")
  REVISA(not AD.Fuentes(OTRA_COSA), "Fuentes da un objeto que solo dijo una persona")
  llega(string.format("1g|b|%d|10|222|%d|2", FOR, OTRA_COSA), "Beto-Reino")
  REVISA(hay(OTRA_COSA), "con dos personas sigue sin salir")
  local f = AD.Fuentes(OTRA_COSA)
  REVISA(f and f.pnj and f.pnj[1] and f.pnj[1].id == FOR, "Fuentes no lo da con dos personas")
end)

PASO("una persona no pesa más de " .. tostring(Ap.LOBO_K) .. " cuerpos", function()
  llega(string.format("1g|b|%d|5000|333|%d|5000", LOBO, COSA), "Caro-Reino")
  REVISA(not Ap.BotinJunto(LOBO), "una criatura que no abriste vale con una sola persona")
  llega(string.format("1g|b|%d|10|444", LOBO), "Dani-Reino")
  local j = Ap.BotinJunto(LOBO)
  REVISA(j and j.k == Ap.LOBO_K + 10 and j.n[COSA] == Ap.LOBO_K, "quien dice 5000 torció la cuenta: " .. tostring(j and j.k))
  REVISA(j and j.solo and j.solo[COSA], "lo que solo dijo una persona no quedó marcado")
end)

PASO("basura, la otra facción, otro canal y apagado: nada", function()
  local malos = Ma.diag.malos
  local T = { "1g|b|0|5|1|7|1", "1g|b|5|0|1", "1g|b|5|3|1|7|4", "1g|b|5|3|1|7", "1g|b|5|3|1|7|x", "1g|b|nan|3|1", "1g|b|5|3|0|7|1" }
  for _, t in ipairs(T) do llega(t, "Eva-Reino") end
  REVISA(Ma.diag.malos == malos + #T, "la basura no se contó como mala: " .. (Ma.diag.malos - malos) .. " de " .. #T)
  REVISA(not (Ap.Datos().bm or {})[5], "guardó algo de un mensaje malo")
  llega("1g|b|600|9|555|7|3", "Fer-Reino", OTRA)
  llega("1g|b|600|9|555|7|3", "Fer-Reino", F, "PARTY")
  N.Set("manada", "aprendeCompartir", false)
  llega("1g|b|600|9|555|7|3", "Fer-Reino")
  N.Set("manada", "aprendeCompartir", true)
  REVISA(not (Ap.Datos().bm or {})[600], "guardó lo que no debía oír")
  llega("1g|b|600|9|555|7|7|7|7", "Gil-Reino")
  REVISA(not (Ap.Datos().bm or {})[600], "aceptó el mismo objeto dos veces en un mensaje")
end)

PASO("lo tuyo sale: la cuenta entera, unos minutos después, y otra vez solo si creció", function()
  local salidos = {}
  local GUI = 0
  local function abrir(npc, item)
    GUI = GUI + 1
    con(_G, {
      GetNumLootItems = function() return 1 end,
      GetLootSlotLink = function() return "item:" .. item end,
      GetLootSourceInfo = function() return "Creature-0-1-2-3-" .. npc .. "-00" .. GUI, 1 end,
      InCombatLockdown = function() return false end, IsInInstance = function() return false end,
    }, function() FIRE_EVENT("LOOT_OPENED") end)
  end
  local function correr()
    for _ = 1, 20 do Ma.Salir() for _ = 1, 10 do FIRE(R.motor, "OnUpdate", 0.2) end end
  end
  local function cuantos(npc)
    local n, ult = 0
    for _, s in ipairs(salidos) do if s.t:find("^1g|b|" .. npc .. "|") then n, ult = n + 1, s end end
    return n, ult
  end
  con(_G, { IsInGuild = function() return true end }, function()
    con(C_ChatInfo, { SendAddonMessage = function(_, t, c) salidos[#salidos + 1] = { t = t, c = c } end }, function()
      abrir(LOBO + 1, 2672) abrir(LOBO + 1, 2672)
      NOW = NOW + Ma.ESPERA_LUGAR + 1 correr()
      REVISA(cuantos(LOBO + 1) == 0, "salió con dos cuerpos")
      abrir(LOBO + 1, 750)
      correr()
      REVISA(cuantos(LOBO + 1) == 0, "salió enseguida (dice qué estás cazando ahora)")
      abrir(LOBO + 1, 750)
      NOW = NOW + Ma.ESPERA_LUGAR + 1 correr()
      local n, s = cuantos(LOBO + 1)
      REVISA(n == 1 and s.c == "GUILD", "no salió una vez a la hermandad: " .. n)
      REVISA(s and s.t:find("^1g|b|300|4|%d+|750|2|2672|2|^2|~" .. F), "no trae la cuenta del momento: " .. tostring(s and s.t))
      REVISA(s and #s.t <= 255, "no cabe en un mensaje")
      abrir(LOBO + 1, 750)
      NOW = NOW + Ma.ESPERA_LUGAR + 1 correr()
      REVISA(cuantos(LOBO + 1) == 1, "volvió a salir por un cuerpo más")
      abrir(LOBO + 1, 750) abrir(LOBO + 1, 750)
      NOW = NOW + Ma.ESPERA_LUGAR + 1 correr()
      REVISA(cuantos(LOBO + 1) == 2, "creció y no volvió a salir")
      for _, x in ipairs(salidos) do REVISA(#x.t <= 255, "un mensaje pasa de 255") end
    end)
  end)
  -- El mensaje más largo posible cabe.
  local b = { k = 99999 }
  for i = 1, 40 do b[9000000 + i] = 99999 end
  Ap.Datos().b[-16777215] = b
  REVISA(#Ma.MensajeBotin(-16777215) <= 240, "el mensaje más largo no cabe: " .. #Ma.MensajeBotin(-16777215))
  Ap.Datos().b[-16777215] = nil
end)

PASO("lo guardado tiene tope y lo viejo se va; sin nombres de nadie", function()
  local d = Ap.Datos()
  for i = 1, 20 do Ap.BotinDeManada(700001, { k = i, yo = 5000 + i, ob = { 7, 1 } }, "Uno" .. i .. "-Reino") end
  local n, menor = 0, 99
  for _, s in pairs(d.bm[700001]) do n = n + 1 menor = math.min(menor, tonumber(s:match("^%d+;%d+;(%d+);"))) end
  REVISA(n == Ap.LOBOS and menor == 20 - Ap.LOBOS + 1, "no se quedan los que más abrieron: " .. n .. ", " .. menor)
  local tope = Ap.MAX_BM
  Ap.MAX_BM = 5
  for i = 1, 30 do Ap.BotinDeManada(710000 + i, { k = 3, yo = 9, ob = {} }, "Dos-Reino") end
  n = 0 for _ in pairs(d.bm) do n = n + 1 end
  REVISA(n <= 5, "pasó del tope de criaturas: " .. n)
  Ap.MAX_BM = tope
  local dia = math.floor(time() / 86400)
  d.bm[720001] = { [1] = string.format("%d;5;9;7,1", dia - Ap.BM_DIAS - 1), [2] = "roto", [3] = string.format("%d;6;9;7,1", dia) }
  d.bm[720002] = { [1] = "0;5;9;7,1" }
  Ap.PodarBotin()
  REVISA(d.bm[720001] and d.bm[720001][3] and not d.bm[720001][1] and not d.bm[720001][2], "no se fue lo viejo o lo roto")
  REVISA(d.bm[720002] == nil, "quedó una criatura sin nada")
  local function buscar(t, p)
    for k, v in pairs(t) do
      if (type(k) == "string" and k:find("Reino")) or (type(v) == "string" and v:find("Reino")) then return true end
      if type(v) == "table" and p < 6 and buscar(v, p + 1) then return true end
    end
  end
  REVISA(not buscar(d, 0), "lo guardado trae el nombre de un jugador")
end)

PASO("KPI: de cuántas criaturas se sabe el % de verdad, sola y con cuatro compañeros", function()
  Ap.Olvidar()
  math.randomseed(172)
  local criaturas = {}
  for i = 1, 72 do criaturas[i] = 100000 + i end
  local function caza() -- (la forma de lo guardado de verdad: pocas con muchas, muchas con pocas)
    local t = {}
    for _, c in ipairs(criaturas) do
      local x = math.random()
      t[c] = x < 0.22 and math.random(10, 40) or math.random(0, 9)
    end
    return t
  end
  for c, k in pairs(caza()) do if k > 0 then Ap.Datos().b[c] = { k = k, [2672] = math.ceil(k / 3) } end end
  Ap.CambioBotin(nil)
  local function seguras() local n = 0 for _, c in ipairs(criaturas) do local j = Ap.BotinJunto(c) if j and j.k >= Ap.BOTIN_SEGURO then n = n + 1 end end return n end
  local antes = seguras()
  for p = 1, 4 do
    for c, k in pairs(caza()) do if k >= Ma.BOTIN_MIN then Ap.BotinDeManada(c, { k = k, yo = p, ob = { 2672, math.ceil(k / 3) } }, "P" .. p .. "-Reino") end end
  end
  local ahora = seguras()
  print(string.format("KPI 24 (simulado): con muestra suficiente, %d de 72 -> %d de 72 con cuatro compañeros", antes, ahora))
  REVISA(ahora >= 40 and ahora > antes, "con cuatro compañeros no llega a 40: " .. ahora)
end)

PRUEBA_FIN()
