-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos): lo que cambia tus ajustes o tu pantalla con un clic y ninguna escena corría entero:
--   «Importar ajustes» (la ventana, con texto bueno, cortado, ajeno y un código), «Dejar solo lo básico», «Volver a como
--   venía», las pestañas con el mando, la rueda en «Acomodar la pantalla» y /alfa datos con un PNJ en el blanco.
PRUEBA_AREA("1.9.1 hueco ajustes")
PRUEBA_ENTRAR()
dofile("tools/banco/paginas189.lua")
local N, O = AlfaNucleo, Alfa.UI.Options
local K = N.Kit
local Bv = NS_OF("Alfa_Bienvenida")
Bv.masResto, Bv.masCopias = true, true -- (la página completa, con «Tus perfiles» abierto)
NS_OF("Alfa_Lya").Cerebro.Mostrar(false) -- (a la vista, lo diría ella en su globo)
local avisos, chat = {}, {}
N.Escuchar("ALFA_AVISO", function(o) avisos[#avisos + 1] = o end)
DEFAULT_CHAT_FRAME.AddMessage = function(_, t) chat[#chat + 1] = tostring(t) end
local function ultimo() local a = avisos[#avisos] return a and (tostring(a.titulo) .. ": " .. tostring(a.texto)) or "(ningún aviso)" end

-- El botón a la vista que dice eso (en toda la pantalla o dentro de raiz; con fila: el de esa fila de ajustes).
local function dice(b)
  for _, r in ipairs({ b:GetRegions() }) do if r.GetText and r:IsVisible() and r:GetText() then return r:GetText() end end
end
local function boton(txt, raiz, fila)
  local hallado
  for _, f in ipairs(ALL_FRAMES()) do
    if f._kind == "Button" and f:IsVisible() and dice(f) == txt then
      local p, dentro, enFila = f, raiz == nil, fila == nil
      while p do
        if p == raiz then dentro = true end
        local d = rawget(p, "alfaDatos")
        if type(d) == "table" and d.titulo == fila then enFila = true end
        p = p:GetParent()
      end
      if dentro and enFila then hallado = f end
    end
  end
  return hallado
end
local function clic(txt, raiz, fila)
  local b = boton(txt, raiz, fila)
  if REVISA(b ~= nil, "no se ve el botón «" .. txt .. "»" .. (fila and (" de «" .. fila .. "»") or "")) then
    -- (el clic de verdad: N.PidioJugador lo sabe por el ratón, que el banco no mueve)
    CON(N, { PidioJugador = function() return true end }, function() b:Click() end)
    TIEMPO(1)
  end
end

PASO("«Importar ajustes»: el texto bueno se pone; el cortado y el ajeno no tocan nada", function()
  N.PonerAjuste("nucleo.escalaVentanas", 1.1)
  local bueno = Bv.Perfiles.Exportar()
  N.PonerAjuste("nucleo.escalaVentanas", 0.9)
  N.Abrir("bienvenida") TIEMPO(2)
  local v
  local function importar(texto)
    clic("Importar", nil, "Importar ajustes")
    v = _G.AlfaPerfilImportar
    if not REVISA(v and v:IsVisible(), "no abrió la ventana de importar") then return end
    local caja
    for _, f in ipairs(ALL_FRAMES()) do
      local p = f._kind == "EditBox" and f or nil
      while p do if p == v then caja = f end p = p:GetParent() end
    end
    REVISA(caja and caja:GetText() == "", "la caja no abre vacía")
    if texto then caja:SetText(texto) end
    clic("Importar", v)
  end
  importar(nil)
  REVISA(v:IsVisible() and ultimo():find("No pegaste nada", 1, true), "sin pegar nada: " .. ultimo())
  importar("hola, manada")
  REVISA(v:IsVisible() and ultimo():find("no es un perfil de Alfa", 1, true), "un texto ajeno: " .. ultimo())
  importar(bueno:sub(1, math.floor(#bueno / 2)))
  REVISA(v:IsVisible() and ultimo():find("le falta un pedazo", 1, true), "un texto cortado: " .. ultimo())
  REVISA(N.Ajuste("nucleo.escalaVentanas") == 0.9, "un texto malo cambió tus ajustes")
  importar(bueno)
  REVISA(not v:IsVisible(), "la ventana se quedó abierta")
  REVISA(ultimo():find("Se pusieron %d+ ajustes"), "no dice cuántos puso: " .. ultimo())
  REVISA(N.Ajuste("nucleo.escalaVentanas") == 1.1, "no puso el ajuste del texto: " .. tostring(N.Ajuste("nucleo.escalaVentanas")))
  -- Lo de antes quedó guardado y se puede volver.
  REVISA(Bv.Perfiles.Aplicar("Antes de importar") and N.Ajuste("nucleo.escalaVentanas") == 0.9, "lo de antes no quedó guardado")
  importar("jauría-silencio")
  REVISA(not v:IsVisible() and N.Ajuste("lya.sonido") == false and N.Ajuste("nucleo.escalaVentanas") == 0.9, "el código corto no puso solo lo suyo")
  importar("JAURIA-SILENCIO")
  REVISA(ultimo():find("Ya los tenías así", 1, true), "el mismo código otra vez: " .. ultimo())
  N.PonerAjuste("nucleo.escalaVentanas", nil)
end)

PASO("«Dejar solo lo básico» pregunta, calla y ya no encuentra nada que callar", function()
  N.Abrir("bienvenida") TIEMPO(2)
  local antes = #N.CambiosBasico()
  REVISA(antes > 0, "de fábrica no hay nada que callar")
  clic("Dejar solo lo básico", nil, "Solo lo básico")
  REVISA(K.DialogoAbierto(), "no preguntó antes")
  REVISA(#N.CambiosBasico() == antes, "calló antes de que aceptaras")
  clic("Dejar solo lo básico")
  REVISA(#N.CambiosBasico() == 0, "quedaron " .. #N.CambiosBasico() .. " cosas sin callar")
  TIEMPO(12)
  N.Abrir("bienvenida") TIEMPO(2)
  clic("Dejar solo lo básico", nil, "Solo lo básico")
  REVISA(not K.DialogoAbierto() and ultimo():find("Ya tienes solo lo básico", 1, true), "la segunda vez: " .. ultimo())
end)

PASO("«Volver a como venía» pregunta y deja todo como venía", function()
  N.PonerAjuste("ui.reduceMotion", not N.AjusteDeFabrica("ui.reduceMotion"))
  O.Abrir("cambios") TIEMPO(1)
  local _, claves = O.Cambiados()
  REVISA(#claves > 1, "no hay cambios que devolver")
  clic("Volver a como venía")
  REVISA(#select(2, O.Cambiados()) == #claves, "lo devolvió sin preguntar")
  clic("Volver a como venía") -- (el de la pregunta, encima)
  REVISA(#select(2, O.Cambiados()) == 0, "quedan " .. #select(2, O.Cambiados()) .. " cambiados")
  local t = table.concat(P189.Textos(O.view), " | ")
  REVISA(t:find("no has cambiado ningún ajuste", 1, true), "la página sigue enseñando cambios: " .. t:sub(1, 200))
  REVISA(boton("Volver a como venía") == nil, "el botón sigue sin nada que devolver")
end)

PASO("con el mando, LB y RB recorren las páginas y vuelven por el mismo camino", function()
  N.Abrir("inicio") TIEMPO(1)
  local ida = {}
  for i = 1, 6 do
    ida[i] = O.Pagina().key .. "/" .. tostring(O.view)
    O.StepTab(1) TIEMPO_CORTO(0.3)
  end
  local vistas = {}
  for _, k in ipairs(ida) do REVISA(not vistas[k], "RB repitió " .. k) vistas[k] = true end
  for i = 6, 1, -1 do
    O.StepTab(-1) TIEMPO_CORTO(0.3)
    local k = O.Pagina().key .. "/" .. tostring(O.view)
    REVISA(k == ida[i], "LB no volvió por el mismo camino: " .. k .. " en vez de " .. ida[i])
  end
  O.StepTab(-1) TIEMPO_CORTO(0.3)
  REVISA(O.Pagina().key == "inicio", "antes de la primera página se fue a " .. O.Pagina().key)
  O.frame:Hide()
end)

PASO("«Acomodar la pantalla»: la rueda agranda, tiene tope y Ctrl+Z la deshace de una vez", function()
  local Ac = Bv.Acomodar
  AlfaNavArrow:Show()
  REVISA(Ac.Abrir() == true, "no abrió")
  local n = 0
  for clave, m in pairs(Ac.Marcas()) do
    local e = K.MovibleDe(clave)
    if m:IsShown() and e.op.escala then
      n = n + 1
      local es = e.op.escala
      local function ahora() if type(es) == "table" then return es.get() end return e.marco:GetScale() end
      local antes = ahora()
      FIRE(m, "OnMouseWheel", 1) FIRE(m, "OnMouseWheel", 1)
      REVISA(math.abs(ahora() - antes - 0.1) < 0.011, clave .. ": dos pasos de rueda van de " .. antes .. " a " .. ahora())
      Ac.Deshacer()
      REVISA(math.abs(ahora() - antes) < 0.011, clave .. ": deshacer no volvió a " .. antes .. ": " .. ahora())
      TIEMPO_CORTO(2)
      for _ = 1, 40 do FIRE(m, "OnMouseWheel", 1) end
      REVISA(ahora() <= 1.61, clave .. ": sin tope: " .. ahora())
      for _ = 1, 60 do FIRE(m, "OnMouseWheel", -1) end
      REVISA(ahora() >= 0.59, clave .. ": se encoge de más: " .. ahora())
      Ac.Deshacer()
      TIEMPO_CORTO(2)
    end
  end
  print("KPI con rueda: " .. n)
  REVISA(n > 0, "nada se agranda con la rueda")
  Ac.Cerrar()
end)

PASO("/alfa datos: sin blanco, con uno que está cerca y con uno que no conoce", function()
  local function datos(guid, x, y, mapa)
    chat = {}
    CON(_G, { UnitGUID = function(u) if u == "target" then return guid end return "Player-1-1" end }, function()
      CON(C_Map, { GetBestMapForUnit = function() return mapa end, GetPlayerMapPosition = function() return mapa and CreateVector2D(x, y) end }, function()
        SlashCmdList.ALFA("datos") TIEMPO(1)
      end)
    end)
    return table.concat(chat, " | ")
  end
  local AD = AlfaDatos
  AD.Cargar()
  local id, l = 240, nil -- Marshal Dughan, Villadorada
  for _, p in ipairs(AD.Lugares(id)) do l = l or p end
  REVISA(l ~= nil, "los datos no tienen al alguacil Dughan")
  local t = datos(nil, l.x / 100, l.y / 100, l.map)
  REVISA(t:find("Pon un PNJ en el blanco", 1, true), "sin blanco: " .. t)
  t = datos("Creature-0-1-0-1-240-0", l.x / 100, l.y / 100, l.map)
  local yd = tonumber(t:match("%(240%) a (%d+) yardas"))
  REVISA(yd and yd <= 3, "parado junto a él: " .. t)
  t = datos("Creature-0-1-0-1-240-0", l.x / 100, l.y / 100, nil)
  REVISA(t:find("no dice dónde estás", 1, true), "sin saber dónde estás: " .. t)
  t = datos("Creature-0-1-0-1-9999999-0", l.x / 100, l.y / 100, l.map)
  REVISA(t:find("no tienen a ese PNJ (9999999)", 1, true), "uno que no conoce: " .. t)
end)
PRUEBA_FIN()
