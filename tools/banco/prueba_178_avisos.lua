-- Prueba de la 1.7.8: los avisos, sin lata.
--
-- Toxic (guerrero 37, solo, en las mazmorras de Forever): «sale un mensaje que
-- dice que algo de lo que tienes se puede abrir; si estoy matando algo que
-- suelta algún objeto que se debe abrir, no para de mandar esa notificación y
-- es molesto». Y de los cuadros de aviso: «tienen un borde negro u oscuro
-- medio feo... difuminarlo más, hacerlo menos visible o mejor quitarlo».
-- Se revisa:
--   1. Diez cajas en una pelea: un solo aviso, después de la pelea, que las
--      cuenta todas («Tienes 10 cosas por abrir»); nada en plena pelea.
--   2. Diez peleas seguidas, una caja en cada una: un solo aviso.
--   3. Con el aviso a la vista, lo nuevo no lo cierra ni saca otro.
--   4. Cerrado con su X, se calla aunque sigan llegando cajas.
--   5. Con «Abrir» (tu clic) sí vuelve con lo que falta, como siempre.
--   6. Pasados los minutos de calma, si sigue habiendo algo nuevo, un aviso.
--   7. La tarjeta de aviso (K.Aviso) casi no tiene sombra alrededor: corta
--      (5 px como mucho) y tenue (alfa 0.3 como mucho), y su orilla se sigue
--      separando del fondo (eso lo mide prueba_150_ux_avisos.lua).
PRUEBA_AREA("1.7.8 avisos")
PRUEBA_ENTRAR()
-- (cada temporizador espera sus segundos: el aviso a la vista se queda su rato)
RELOJ_FIEL()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local Bo = NS_OF("Alfa_Bolsas")
local Ab = Bo and Bo.Abrir

-- Las bolsas a mano (como prueba_140_diario).
local bolsas = { [0] = {}, [1] = {}, [2] = {}, [3] = {}, [4] = {} }
local numCasillas = { [0] = 16, [1] = 16, [2] = 16, [3] = 16, [4] = 16 }
local CCv = {}
for k, v in pairs(C_Container) do CCv[k] = v end
C_Container.GetContainerNumSlots = function(b) return numCasillas[b] or 0 end
C_Container.GetContainerItemInfo = function(b, s) return bolsas[b] and bolsas[b][s] end
C_Container.GetContainerItemID = function(b, s) local i = bolsas[b] and bolsas[b][s] return i and i.itemID end
local function caja(id, n)
  return { itemID = id, stackCount = n or 1, hasLoot = true, quality = 1, iconFileID = 134400,
    hyperlink = "|cffffffff|Hitem:" .. id .. "::::::::|h[Caja " .. id .. "]|h|r" }
end
local libres = {}
local function olvidar() if AlfaNucleo and AlfaNucleo.BolsasOlvidar then AlfaNucleo.BolsasOlvidar() end end -- 1.8.4: la lectura de las bolsas se comparte; aquí se cambian sin aviso
local function vaciar()
  olvidar()
  for b = 0, 4 do bolsas[b] = {} end
end
local function meter(id)
  olvidar()
  for b = 0, 4 do
    for s = 1, numCasillas[b] do
      local i = bolsas[b][s]
      if i and i.itemID == id then i.stackCount = i.stackCount + 1 return end
    end
  end
  for b = 0, 4 do
    for s = 1, numCasillas[b] do
      if not bolsas[b][s] then bolsas[b][s] = caja(id) return end
    end
  end
end

-- La pelea (el candado del juego).
local pelea = false
local iclAntes = InCombatLockdown
InCombatLockdown = function() return pelea or (iclAntes and iclAntes()) or false end
local function empieza() pelea = true FIRE_EVENT("PLAYER_REGEN_DISABLED") TIEMPO_CORTO(0.2) end
local function acaba() pelea = false FIRE_EVENT("PLAYER_REGEN_ENABLED") end
local function botin() FIRE_EVENT("BAG_UPDATE_DELAYED") end

-- Los avisos de «por abrir» que de verdad salieron (y si fue en pelea).
local salidos, enPelea = {}, 0
local avisoReal = K.Aviso
K.Aviso = function(o)
  local r = avisoReal(o)
  if type(o) == "table" and type(o.id) == "string" and o.id:find("^bolsas%.porAbrir%.abrir") and type(r) == "table" then
    salidos[#salidos + 1] = { o = o, a = r }
    if pelea then enPelea = enPelea + 1 end
  end
  return r
end
local function cerrarTodos()
  for _, a in ipairs(K.Avisos and K.Avisos() or {}) do if a.alfaVivo and a.Cerrar then a:Cerrar() end end
  TIEMPO_CORTO(0.3)
end
local function limpio()
  cerrarTodos()
  salidos, enPelea = {}, 0
  vaciar()
  if Ab and Ab.Olvidar then Ab.Olvidar() end
  if Ab then Ab.Base() end
  TIEMPO(1)
end

PASO("cargó lo de «por abrir»", function() REVISA(Ab ~= nil and Ab.RevisarAhora ~= nil, "no cargó Alfa_Bolsas/Abrir.lua") end)

PASO("diez cajas en una pelea: un solo aviso, al terminar, con las diez", function()
  if not Ab then return end
  limpio()
  empieza()
  for k = 1, 10 do
    meter(k <= 6 and 4632 or 4633)
    botin()
    TIEMPO(2)
  end
  REVISA(#salidos == 0, "salieron " .. #salidos .. " avisos en plena pelea")
  acaba()
  botin()
  TIEMPO(8)
  REVISA(#salidos == 1, "diez cajas en una pelea dieron " .. #salidos .. " avisos (debía ser uno)")
  REVISA(enPelea == 0, "un aviso salió en plena pelea")
  local o = salidos[1] and salidos[1].o
  local todo = o and ((o.titulo or "") .. " " .. (o.texto or "")) or ""
  REVISA(todo:find("10", 1, true) ~= nil, "el aviso no cuenta las diez cajas: «" .. todo .. "»")
  print("UNA PELEA: " .. #salidos .. " aviso(s): " .. todo)
end)

PASO("diez peleas, una caja en cada una: un solo aviso", function()
  if not Ab then return end
  limpio()
  for k = 1, 10 do
    empieza()
    TIEMPO(8)
    acaba()
    meter(4632)
    botin()
    TIEMPO(12)
  end
  REVISA(#salidos <= 1, "diez peleas con una caja cada una dieron " .. #salidos .. " avisos")
  REVISA(enPelea == 0, "un aviso salió en plena pelea")
  print("DIEZ PELEAS: " .. #salidos .. " aviso(s)")
end)

PASO("con el aviso a la vista, lo nuevo no lo cierra ni saca otro", function()
  if not Ab then return end
  limpio()
  meter(4632)
  botin()
  TIEMPO_CORTO(4) -- (la tanda: 3 s sin botín nuevo; el aviso dura 12 s)
  REVISA(#salidos == 1, "la primera caja no avisó")
  local a = salidos[1] and salidos[1].a
  local turno = a and a.turno
  for _ = 1, 4 do
    meter(4633)
    botin()
    TIEMPO_CORTO(1)
  end
  REVISA(#salidos == 1, "con el aviso a la vista salieron " .. (#salidos - 1) .. " más")
  REVISA(a and a.alfaVivo and a.turno == turno, "el aviso a la vista se cerró y volvió a salir")
end)

PASO("cerrado con su X, se calla aunque sigan llegando cajas", function()
  if not Ab then return end
  limpio()
  meter(4632)
  botin()
  TIEMPO(5)
  local a = salidos[1] and salidos[1].a
  REVISA(a ~= nil, "la primera caja no avisó")
  if a and a.BotonCerrar then a.BotonCerrar:Click() end
  TIEMPO(1)
  for _ = 1, 6 do
    empieza()
    TIEMPO(5)
    acaba()
    meter(4633)
    botin()
    RUN_TIMERS(120)
  end
  REVISA(#salidos == 1, "tras cerrarlo con la X volvió " .. (#salidos - 1) .. " veces")
end)

PASO("con «Abrir» (tu clic) vuelve con lo que falta", function()
  if not Ab then return end
  limpio()
  meter(4632) meter(4632) meter(4632)
  botin()
  TIEMPO(5)
  local o = salidos[1] and salidos[1].o
  REVISA(o ~= nil, "no avisó las cajas")
  local ac = o and o.acciones and o.acciones[1]
  REVISA(ac and type(ac.seguro) == "table" and (ac.seguro.macrotext or ""):find("item:4632", 1, true), "el botón «Abrir» no es seguro")
  if ac and ac.trasClic then ac.trasClic() end
  bolsas[0][1].stackCount = 2
  botin()
  -- (a clics seguidos: vuelve al momento, sin esperar la tanda de 3 s)
  TIEMPO_CORTO(1.5)
  REVISA(#salidos == 2, "tras abrir una no volvió al momento con las que faltan (" .. #salidos .. ")")
  TIEMPO(5)
  REVISA(#salidos == 2, "tras abrir una no volvió con las que faltan")
end)

PASO("pasada la calma, lo nuevo se avisa otra vez (una)", function()
  if not Ab then return end
  limpio()
  meter(4632)
  botin()
  TIEMPO(5)
  cerrarTodos() -- (se fue solo, no con la X)
  local calma = (Ab.CALMA or 300) + 10
  RUN_TIMERS(calma)
  meter(4633)
  botin()
  TIEMPO(5)
  REVISA(#salidos == 2, "pasados los minutos de calma no avisó lo nuevo (" .. #salidos .. ")")
end)

PASO("la tarjeta de aviso casi no tiene sombra alrededor", function()
  cerrarTodos()
  local a = avisoReal({ pedido = true, lya = false, modulo = "ruta", titulo = "Guardé tu guía", texto = "Una línea.", duracion = 600 })
  REVISA(type(a) == "table", "no salió el aviso")
  if type(a) ~= "table" then return end
  local l, b, w, h = a:GetRect()
  local fuera, alfa = 0, 0
  for _, t in ipairs(type(a.Sombra) == "table" and a.Sombra or {}) do
    if t:IsShown() then
      local tl, tb, tw, th = t:GetRect()
      if tl then
        fuera = math.max(fuera, l - tl, tl + tw - (l + w), b - tb, tb + th - (b + h))
      end
      local vc = rawget(t, "_vc") or { 1, 1, 1, 1 }
      alfa = math.max(alfa, (vc[4] or 1) * (rawget(t, "_alpha") or 1))
    end
  end
  print(("SOMBRA: %.1f px fuera, alfa %.2f"):format(fuera, alfa))
  REVISA(fuera <= 5.01, ("la sombra sale %.1f px de la tarjeta (5 como mucho)"):format(fuera))
  REVISA(alfa <= 0.301, ("la sombra es muy oscura (alfa %.2f; 0.3 como mucho)"):format(alfa))
  cerrarTodos()
end)

C_Container.GetContainerNumSlots = CCv.GetContainerNumSlots
C_Container.GetContainerItemInfo = CCv.GetContainerItemInfo
C_Container.GetContainerItemID = CCv.GetContainerItemID
InCombatLockdown = iclAntes
K.Aviso = avisoReal

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
