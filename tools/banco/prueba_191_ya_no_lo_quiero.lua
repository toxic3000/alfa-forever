-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (30 y 31): «Ya no lo quiero» aprende cada vez y trae siempre su «Deshacer».
--
-- Toxic lo tocó 6 veces y la 1.9.0 solo guardó 1 porqué: la segunda de cada clase ya no preguntaba (ni dejaba
-- deshacer), y si no decías por qué, «Para ti» volvía a ofrecer justo lo que acababas de quitar.
--   D1  quitas 5 misiones una tras otra: 5 veces sale la pregunta con «Deshacer», 0 avisos (antes 1 de 5)
--   D2  ninguna de las 5 vuelve a «Para ti», aunque no dijiste por qué
--   D3  «Deshacer» en la última te la devuelve y se vuelve a ofrecer
--   D4  «Está lejos» y luego «Es difícil»: valen las dos (antes la segunda borraba la primera)
--   D5  «Quitar los planes que no sigo»: «Deshacer» ahí mismo, sin aviso
--   D6  lo guardado de la 1.9.0 sigue valiendo, y no crece sin fin
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 ya no lo quiero")
local N = R170.Entrar()
local K = N.Kit
local Ru = R170.Ru
local Pt, EC, Rz = Ru.ParaTi, Ru.EnCurso, Ru.Rechazos

local avisos = {}
local avisoOrig = K.Aviso
K.Aviso = function(o)
  if type(o) == "table" and (tostring(o.titulo):find("quitad", 1, true) or tostring(o.titulo):find("Dejaste de seguir", 1, true)) then avisos[#avisos + 1] = o.titulo end
  return avisoOrig(o)
end
local function menu()
  local m = rawget(_G, "AlfaKitMenu")
  if not (m and m:IsShown()) then return nil end
  for _, o in ipairs((Ru.RechazosUI and Ru.RechazosUI.menu) or {}) do if o.valor == "deshacer" then return m end end
  return nil
end
local function elegir(v) local m = menu() local fn = m and m.alElegir K.CerrarMenu() if fn then fn(v) end RUN_TIMERS(1) end
local function listo() return Pt.Estado() == "listo" end
local function ofrecida(q)
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas" }) do
    for _, f in ipairs(Pt.Lista(filtro) or {}) do if f.qid == q or f.irA == q then return true end end
  end
  return false
end
local function seguirYQuitar()
  local f
  Pt.Pedir()
  R170.Correr(listo)
  for _, x in ipairs(Pt.Lista("nivel") or {}) do if x.qid and x.tipo ~= "mazmorra" then f = x break end end
  if not f then return nil end
  Pt.Ir(f)
  R170.Correr()
  RUN_TIMERS(3)
  N.Emitir("SHOW_OPTIONS", "planes")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  for _, it in ipairs(EC.Lista()) do
    if it.plan or it.tipo == "plan" or it.id == "mis-rutas/desbloquear" then
      K.CerrarMenu()
      EC.Quitar(it, { dueno = Ru.PlanesUI.secAhora })
      RUN_TIMERS(1)
      return f.irA or f.qid
    end
  end
  return nil
end

local quitadas, conDeshacer = {}, 0
PASO("D1: quitas 5 seguidas: cada una pregunta y trae «Deshacer», sin avisos", function()
  Rz.Olvidar()
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  REVISA(listo(), "«Para ti» no terminó")
  for _ = 1, 5 do
    local q = seguirYQuitar()
    if q then quitadas[#quitadas + 1] = q end
    if menu() then conDeshacer = conDeshacer + 1 end
    if #quitadas < 5 then elegir("saltar") end
  end
  print(("MEDIDA QUITAR %d quitadas, %d con «Deshacer», %d avisos"):format(#quitadas, conDeshacer, #avisos))
  REVISA(#quitadas == 5, "solo se quitaron " .. #quitadas)
  REVISA(conDeshacer == 5, "«Deshacer» salió " .. conDeshacer .. " de 5 veces")
  REVISA(#avisos == 0, #avisos .. " avisos")
end)

PASO("D3: «Deshacer» devuelve la última y se ofrece otra vez", function()
  local u = quitadas[5]
  if not u or not menu() then REVISA(false, "no hay pregunta abierta") return end
  local n = Rz.Cuenta(7)
  elegir("deshacer")
  R170.Correr()
  local esta = false
  for _, it in ipairs(EC.Lista()) do if it.plan or it.tipo == "plan" or it.id == "mis-rutas/desbloquear" then esta = true end end
  REVISA(esta, "no volvió el plan")
  REVISA(Rz.Ofrece({ familia = "mision", clave = u }), "la que recuperaste se quedó callada")
  REVISA(Rz.Cuenta(7) == n - 1, "la cuenta no bajó")
  quitadas[5] = nil
end)

PASO("D2: ninguna de las que quitaste vuelve, aunque no dijiste por qué", function()
  local vuelven, distintas = 0, {}
  for _, q in ipairs(quitadas) do
    distintas[q] = true
    if ofrecida(q) then vuelven = vuelven + 1 end
  end
  local d = 0
  for _ in pairs(distintas) do d = d + 1 end
  print(("MEDIDA REPETIDAS %d de %d vuelven a «Para ti»; %d distintas"):format(vuelven, #quitadas, d))
  REVISA(vuelven == 0, vuelven .. " de las que quitaste vuelven a salir")
  REVISA(d == #quitadas, "te volvió a ofrecer la misma: " .. d .. " distintas de " .. #quitadas)
  REVISA(#(Pt.Lista("nivel") or {}) > 0, "«Para ti» se quedó vacío")
end)

PASO("D4: dos razones valen las dos", function()
  Rz.Olvidar()
  seguirYQuitar()
  elegir("lejos")
  seguirYQuitar()
  elegir("dificil")
  REVISA(not Rz.Ofrece({ familia = "mision", clave = 1, seg = 5000 }), "«Es difícil» borró «Está lejos»")
  REVISA(not Rz.Ofrece({ familia = "mision", clave = 1, seg = 60, peligro = { elite = true } }), "no aprendió «Es difícil»")
  REVISA(Rz.Ofrece({ familia = "mision", clave = 1, seg = 60 }), "dejó de ofrecer una cerca y fácil")
end)

PASO("D5: quitar los que no sigues: «Deshacer» ahí mismo", function()
  Rz.Olvidar()
  K.CerrarMenu()
  avisos = {}
  local G = Ru.Guia
  for _, id in ipairs({ "a/humano/1", "a/humano/2", "a/humano/3" }) do pcall(G.Abrir, id) end
  R170.Correr()
  local antes = #EC.Lista()
  N.Emitir("SHOW_OPTIONS", "planes")
  CUADROS_JUEGO(1, 30)
  local n = EC.QuitarOtras(true)
  RUN_TIMERS(1)
  REVISA(n >= 1, "no había otras guías que quitar (" .. antes .. " en la lista)")
  REVISA(#avisos == 0, "salió el aviso «" .. tostring(avisos[1]) .. "»")
  REVISA(menu(), "no salió «Deshacer» en la página")
  elegir("deshacer")
  REVISA(#EC.Lista() == antes, "«Deshacer» no las regresó: " .. #EC.Lista() .. " de " .. antes)
end)

PASO("D6: lo de la 1.9.0 sigue valiendo y no crece sin fin", function()
  local p = Ru.Personaje()
  p.rechazos = { f = { mision = { r = "lejos", s = 400, t = time() }, mazmorra = { r = "dificil", t = time() } }, n = {} }
  REVISA(not Rz.Ofrece({ familia = "mision", seg = 500 }) and Rz.Ofrece({ familia = "mision", seg = 350 }), "«lejos» de la 1.9.0 se perdió")
  REVISA(not Rz.Ofrece({ familia = "mazmorra" }), "«difícil» de la 1.9.0 se perdió")
  local fam = Rz.Familia
  for i = 1, 60 do
    Rz.Familia = function() return "mision", i end
    Rz.AlQuitar({ tipo = "guia" }, {})
  end
  Rz.Familia = fam
  K.CerrarMenu()
  local n = 0
  for _ in pairs(p.rechazos.q or {}) do n = n + 1 end
  REVISA(n > 0 and n <= 30, "recuerda " .. n .. " quitadas (tope 30)")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
