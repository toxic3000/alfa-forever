-- Prueba de la 1.5.7 (equipo 8, oficios): botones mudos, cebos, especializaciones,
-- lo que tu mascota puede aprender, metas de reputación y «¿Qué oficio elijo?».
--
-- Del análisis de contenido (docs/notas-1.5.7/analisis-contenido.md); cada caso falla
-- con la 1.5.6:
--   P5  botones que de verdad deben responder (le di clic y no hizo nada):
--       a «‹ Otra cosa» con un plan de oro volvía a armar el mismo plan;
--       b «Reactivar todos» sin avisos callados no decía nada;
--       c «Volver a Combate» en el globo de Lya, con el globo ya callándose, no hacía nada;
--       d las tarjetas de la Enciclopedia que abren lo que ya está abierto;
--       e la tarjeta de un plan ya abierto y su «Editar» (lo mismo que la tarjeta);
--       f el mapa: «–» en su tope, «Centrar en mí» ya centrado (y su ícono de raros);
--       g «Servicios en el minimapa» con «Servicios» apagado: clicable y mudo.
--   P8  los cebos en dos tablas: el atrayente dura 5 minutos, no 10.
PRUEBA_AREA("1.5.7 oficios")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Ru = NS_OF("Alfa_Rutas")

-- El texto de un marco (el suyo o el de su primer texto hijo).
local function textoDe(f)
  if rawget(f, "_kind") == "FontString" then return rawget(f, "_text") end
  for _, c in ipairs(rawget(f, "_children") or {}) do
    if rawget(c, "_kind") == "FontString" and type(rawget(c, "_text")) == "string" and c:IsShown() then return c._text end
  end
  return nil
end
-- El botón a la vista con ese texto (dentro de `raiz`, si se da).
local function dentro(f, raiz)
  if not raiz then return true end
  local p = f
  for _ = 1, 40 do
    if p == raiz then return true end
    p = p.GetParent and p:GetParent() or nil
    if not p then return false end
  end
  return false
end
local function botonCon(texto, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    local k = rawget(f, "_kind")
    if (k == "Button" or k == "CheckButton") and f:IsVisible() and textoDe(f) == texto and dentro(f, raiz) then return f end
  end
  return nil
end
local function clic(b, boton)
  FIRE(b, "OnClick", boton or "LeftButton", false)
  TIEMPO_CORTO(0.5)
end
-- ¿Algún texto a la vista que contenga `trozo`?
local function seVe(trozo)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and type(rawget(f, "_text")) == "string" and f._text:find(trozo, 1, true) and f:IsVisible() then return true end
  end
  return false
end
-- Lo que Alfa dijo (chat, aviso o respuesta a un clic) mientras corre fn.
local function loQueDijo(fn)
  local dicho = {}
  local imp, av, add = N.Imprimir, K.Aviso, DEFAULT_CHAT_FRAME.AddMessage
  N.Imprimir = function(t, ...) dicho[#dicho + 1] = tostring(t) return imp(t, ...) end
  K.Aviso = function(o, ...) dicho[#dicho + 1] = type(o) == "table" and tostring(o.texto or o.titulo) or tostring(o) return av(o, ...) end
  DEFAULT_CHAT_FRAME.AddMessage = function(s, t, ...) dicho[#dicho + 1] = tostring(t) return add(s, t, ...) end
  local ok, e = pcall(fn)
  N.Imprimir, K.Aviso, DEFAULT_CHAT_FRAME.AddMessage = imp, av, add
  if not ok then error(e, 0) end
  return dicho
end

---------------------------------------------------------------------------
-- P5 a. «‹ Otra cosa» con un plan de oro
---------------------------------------------------------------------------
PASO("P5a: «‹ Otra cosa» sale del plan de oro", function()
  local VC = Ru.VistaConseguir
  VC.Abrir("100 de oro")
  TIEMPO_CORTO(0.5)
  local est = VC.Estado()
  REVISA(est.oro ~= nil, "«100 de oro» no armó un plan de oro (la prueba no prueba nada)")
  local v = VC.Ventana()
  local b = botonCon("‹ Otra cosa", v)
  REVISA(b ~= nil, "no hay «‹ Otra cosa» a la vista en el plan de oro")
  if not b then return end
  clic(b)
  est = VC.Estado()
  REVISA(est.oro == nil and est.plan == nil, "«‹ Otra cosa» volvió a armar el mismo plan de oro: el clic no se nota")
  -- En las ideas (sin nada atrás) no se enseña: no tendría a dónde volver.
  REVISA(botonCon("‹ Otra cosa", v) == nil, "«‹ Otra cosa» sigue a la vista en las ideas, sin a dónde volver")
  v:Cerrar()
end)

---------------------------------------------------------------------------
-- P5 b. «Reactivar todos» sin nada callado
---------------------------------------------------------------------------
PASO("P5b: «Reactivar todos» sin avisos callados lo dice o va apagado", function()
  local padre = CreateFrame("Frame", nil, UIParent)
  padre:SetSize(600, 800)
  local g = N.GrupoCentroAvisos(padre)
  REVISA(g ~= nil, "no se armó el Centro de avisos")
  if not g then return end
  if g.Refrescar then g:Refrescar() end
  TIEMPO_CORTO(0.3)
  local b = botonCon("Reactivar todos", padre)
  REVISA(b ~= nil, "no hay «Reactivar todos»")
  if not b then return end
  REVISA(N.Callados() == 0, "la prueba esperaba 0 avisos callados")
  if b:IsEnabled() == false then return end
  local dicho = loQueDijo(function() clic(b) end)
  REVISA(#dicho > 0, "«Reactivar todos» sin avisos callados no dijo nada (clicable y mudo)")
  padre:Hide()
end)

---------------------------------------------------------------------------
-- P5 c. «Volver a Combate» con el globo ya callándose
---------------------------------------------------------------------------
PASO("P5c: el botón del globo de Lya vale aunque el globo ya se esté callando", function()
  local Ly = NS_OF("Alfa_Lya")
  local UI = Ly and Ly.UI
  REVISA(UI and UI.Hablar, "no está el globo de Lya")
  if not (UI and UI.Hablar) then return end
  local hecho = false
  UI.Hablar({ texto = "Prueba del globo", acciones = { { texto = "Volver a Combate", fn = function() hecho = true end } } })
  TIEMPO_CORTO(0.2)
  local b = botonCon("Volver a Combate", rawget(_G, "AlfaLyaGlobo"))
  REVISA(b ~= nil, "el globo no enseña «Volver a Combate»")
  if not b then return end
  -- Se calla con su fundido (en el juego dura 0,35 s y el botón sigue a la vista).
  UI.Callar()
  if b:IsVisible() then clic(b) else hecho = true end
  REVISA(hecho, "«Volver a Combate» a la vista no hizo nada (el globo ya se estaba callando)")
  UI.Callar(true)
end)

---------------------------------------------------------------------------
-- P5 d. Las tarjetas de la Enciclopedia que abren lo ya abierto
---------------------------------------------------------------------------
PASO("P5d: la tarjeta de lo que la Enciclopedia ya enseña la cierra", function()
  local E = NS_OF("Alfa_Enciclopedia")
  local V = E and E.V
  REVISA(V and V.Abrir, "no está la Enciclopedia")
  if not V then return end
  A.Fire("SHOW_OPTIONS", "enciclopedia")
  TIEMPO(1)
  local b = botonCon("Mi primera montura")
  REVISA(b ~= nil, "la página de la Enciclopedia no enseña «Mi primera montura»")
  if not b then return end
  clic(b)
  TIEMPO(1)
  REVISA(V.Visible(), "la tarjeta «Mi primera montura» no abrió la Enciclopedia")
  local a = V.est and V.est.actual
  REVISA(type(a) == "table" and a.id == "montura", "la Enciclopedia no enseña la guía de la montura: " .. tostring(a and a.id))
  b = botonCon("Mi primera montura")
  if b then clic(b) TIEMPO(1) end
  REVISA(not V.Visible(), "otro clic en la tarjeta de lo que ya se ve no hizo nada (la Enciclopedia sigue igual)")
  if V.Visible() then V.Cerrar() end
end)

---------------------------------------------------------------------------
-- P5 e. La tarjeta de un plan ya abierto y su «Editar»
---------------------------------------------------------------------------
PASO("P5e: la tarjeta de un plan alterna y «Editar» ya no repite lo mismo", function()
  local Pl, VP = Ru.Planes, Ru.VistaPlanes
  local pl = Pl.Nuevo("Plan de prueba 157", { { tipo = "nivel", nivel = 60 } })
  -- (1.5.11: la tarjeta grande es la del plan que sigues, en «Ahora sigues»; los otros van en filas)
  Pl.Seguir(pl.id)
  TIEMPO(1)
  A.Fire("SHOW_OPTIONS", "planes")
  TIEMPO(1)
  local b = botonCon("Plan de prueba 157")
  if not b then
    -- (la tarjeta es un marco con su título dentro)
    for _, f in ipairs(ALL_FRAMES()) do
      local d = rawget(f, "alfaDatos")
      if type(d) == "table" and d.titulo == "Plan de prueba 157" and f:IsVisible() then b = f break end
    end
  end
  REVISA(b ~= nil, "la página de planes no enseña la tarjeta del plan")
  if not b then return end
  local function clicTarjeta()
    local d = rawget(b, "alfaDatos")
    if type(d) == "table" and d.alClic then d.alClic(b) else clic(b) end
    TIEMPO_CORTO(0.3)
  end
  clicTarjeta()
  REVISA(VP.Mostrando and VP.Mostrando(pl.id), "la tarjeta no abrió el plan")
  clicTarjeta()
  REVISA(not (VP.Mostrando and VP.Mostrando(pl.id)), "otro clic en la tarjeta del plan ya abierto no hizo nada")
  local d = rawget(b, "alfaDatos")
  local sec = type(d) == "table" and d.secundaria
  REVISA(not (sec and sec.texto == "Editar"), "«Editar» sigue haciendo lo mismo que la tarjeta")
  Pl.Borrar(pl.id)
end)

---------------------------------------------------------------------------
-- P5 f. El mapa: «–» en su tope y «Centrar en mí» ya centrado
---------------------------------------------------------------------------
PASO("P5f: el zoom en su tope va apagado y «Centrar en mí» dice algo", function()
  local Mu = NS_OF("Alfa_Mundo")
  local V = Mu and Mu.Ventana
  REVISA(V and V.Abrir, "no está el mapa de Alfa")
  if not V then return end
  V.Abrir()
  TIEMPO(2)
  local mapa = rawget(_G, "AlfaMundoMapa")
  if mapa and V.Asomar then mapa.Cabecera.IsMouseOver = function() return true end TIEMPO(1) end -- (1.9.1, 43: salen al acercar el ratón)
  local menos = botonCon("\226\128\147", mapa)
  REVISA(menos ~= nil, "no hay «–» en el mapa de Alfa")
  if not menos then return end
  for _ = 1, 12 do
    if menos:IsEnabled() == false then break end
    clic(menos)
    TIEMPO(1)
  end
  REVISA(menos:IsEnabled() == false, "«–» sigue clicable con el mapa ya lo más lejos (el clic no hace nada)")
  -- «Centrar en mí»: dos veces; la segunda ya estás ahí y lo dice.
  local centrar
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "alfaInfo") and f:IsVisible() and dentro(f, mapa) then
      local i = f.alfaInfo
      if type(i) == "table" and i[1] == "Centrar en mí" then centrar = f break end
    end
  end
  REVISA(centrar ~= nil, "no hay «Centrar en mí» en el mapa")
  if not centrar then V.Cerrar() return end
  REVISA(rawget(centrar, "alfaIcono") ~= "ic-raros", "«Centrar en mí» sigue con el ícono de los raros")
  clic(centrar)
  TIEMPO(3)
  clic(centrar)
  TIEMPO_CORTO(0.3)
  REVISA(seVe("Aquí estás"), "«Centrar en mí» ya centrado no dijo nada")
  V.Cerrar()
end)

---------------------------------------------------------------------------
-- P5 g. «Servicios en el minimapa» con «Servicios» apagado
---------------------------------------------------------------------------
PASO("P5g: una capa que depende de otra apagada no queda clicable y muda", function()
  local Mu = NS_OF("Alfa_Mundo")
  local Panel = Mu and Mu.Panel
  REVISA(Panel and Panel.Alternar, "no está el panel de capas")
  if not Panel then return end
  local antes = N.Ajuste("maps.servicePins")
  N.PonerAjuste("maps.servicePins", false)
  Panel.Alternar(UIParent)
  TIEMPO_CORTO(0.3)
  local fila = botonCon("Servicios en el minimapa", rawget(_G, "AlfaMundoCapas"))
  REVISA(fila ~= nil, "no está la fila «Servicios en el minimapa»")
  if fila then REVISA(fila:IsEnabled() == false, "«Servicios en el minimapa» con los servicios apagados sigue clicable y muda") end
  Panel.Ocultar()
  N.PonerAjuste("maps.servicePins", antes)
end)

---------------------------------------------------------------------------
-- P8. Los cebos: una sola cuenta (el atrayente dura 5 minutos)
---------------------------------------------------------------------------
PASO("P8: los cebos de la guía de Pesca dicen lo mismo que Pesca", function()
  local D = Ru.OficiosDatos
  REVISA(type(D.MinutosCebo) == "function", "la guía de oficios no sabe cuánto dura cada cebo (todos «10 minutos»)")
  if type(D.MinutosCebo) ~= "function" then return end
  REVISA(D.MinutosCebo(6533) == 5, "el Atrayente de peces acuadinámico dura 5 minutos, la guía dice " .. tostring(D.MinutosCebo(6533)))
  REVISA(D.MinutosCebo(6530) == 10, "las Lombrices duran 10 minutos, la guía dice " .. tostring(D.MinutosCebo(6530)))
end)

---------------------------------------------------------------------------
-- C4. Las especializaciones de oficio
---------------------------------------------------------------------------
local HAB = {}
C_SkillInfo = C_SkillInfo or {}
local skillReal = C_SkillInfo.GetSkillLineInfoByID
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return skillReal and skillReal(id) or nil end
  return { rank = h[1], maxRank = h[2], isHeader = false }
end
local function conNivel(n, fn) CON(_G, { UnitLevel = function() return n end }, fn) end

PASO("C4: Herrería 200 y nivel 40: la guía dice «Es hora de elegir»", function()
  local Of = Ru.OficiosGuia
  REVISA(type(Of.Especialidad) == "function", "la guía de oficios no sabe de especializaciones (sigue de largo en Herrería 200)")
  if type(Of.Especialidad) ~= "function" then return end
  HAB[164] = { 200, 225 }
  conNivel(40, function()
    CON(N.Cliente, { ConoceHechizo = function() return false end }, function()
      local info = Of.Especialidad(164)
      REVISA(info and info.puede and not info.elegida, "con Herrería 200 y nivel 40 no se puede elegir especialización")
      REVISA(info and #info.opciones == 2, "Herrería no trae sus dos especializaciones")
      for _, op in ipairs(info and info.opciones or {}) do
        REVISA(op.mision and op.nombre and op.nombre ~= "", "una especialización sin misión o sin nombre: " .. tostring(op.clave))
        REVISA((Of.TextoEspecialidad(op) or ""):find("receta", 1, true), "la especialización no dice cuántas recetas abre: " .. tostring(op.clave))
      end
      local def = Of.Armar(164)
      REVISA(type(def) == "table", "no se armó la guía de Herrería")
      if type(def) ~= "table" then return end
      local paso, pos
      for i, s in ipairs(def.steps) do if s.especialidad then paso, pos = s, i end end
      REVISA(paso ~= nil, "la guía de Herrería 1-300 no tiene el paso de elegir especialización")
      if not paso then return end
      REVISA(paso.title:find("Es hora de elegir", 1, true), "el paso no dice «Es hora de elegir»: " .. tostring(paso.title))
      local opcionales, hechizos = 0, {}
      for _, g in ipairs(paso.goals) do
        if g.optional then opcionales = opcionales + 1 end
        if g.t == "learn" then hechizos[g.spell] = true end
      end
      REVISA(opcionales == #paso.goals, "el paso de elegir frena la guía (sus metas no son opcionales)")
      REVISA(hechizos[9788] and hechizos[9787], "el paso no lleva a Armero y Forjador de armas")
      -- En su lugar: después de lo que sube hasta 200, antes de lo que sube de 200.
      for i, s in ipairs(def.steps) do
        local hasta = s.when and s.when[1] and tonumber(s.when[1].n)
        if hasta and s.section == paso.section then
          if i < pos then REVISA(hasta <= 200, "un paso que sube más allá de 200 va antes de elegir: " .. tostring(s.title)) end
          if i > pos then REVISA(hasta > 200, "un paso hasta " .. hasta .. " va después de elegir") end
        end
      end
    end)
    -- Ya elegida (sabes Armero): ni el paso ni «Es hora de elegir».
    CON(N.Cliente, { ConoceHechizo = function(id) return id == 9788 end }, function()
      local info = Of.Especialidad(164)
      REVISA(info and info.elegida and info.elegida.hechizo == 9788, "sabiendo Armero no sale como tu especialización")
      local def = Of.Armar(164)
      for _, s in ipairs(type(def) == "table" and def.steps or {}) do
        REVISA(not s.especialidad, "con Armero ya elegido, la guía sigue pidiendo elegir")
      end
    end)
  end)
  HAB[164] = nil
end)

PASO("C4: la ventana de oficios enseña las opciones con «Guíame»", function()
  local Co = NS_OF("Alfa_Comercio")
  local VO = Co and Co.VentanaOficios
  if not (VO and VO.Especialidad) then REVISA(false, "la ventana de oficios no enseña tu especialización") return end
  HAB[164] = { 190, 225 }
  conNivel(40, function()
    CON(N.Cliente, { ConoceHechizo = function() return false end }, function()
      local titulo, tarjetas = VO.Especialidad(164)
      REVISA(titulo and titulo:find("190", 1, true) == nil and titulo:find("200", 1, true), "cerca de 200, no avisa a cuántos puntos se elige: " .. tostring(titulo))
      HAB[164] = { 205, 225 }
      titulo, tarjetas = VO.Especialidad(164)
      REVISA(titulo and titulo:find("Es hora de elegir", 1, true), "con 205 la ventana no dice «Es hora de elegir»: " .. tostring(titulo))
      local conGuia = 0
      for _, t in ipairs(tarjetas or {}) do if t.accion and t.accion.alClic then conGuia = conGuia + 1 end end
      REVISA(conGuia == 2, "las dos opciones no traen «Guíame»: " .. conGuia)
      -- «Guíame»: a quien da la misión (Desbloquear arma el camino).
      local pedido
      CON(Ru.Recoger, { Desbloquear = function(q) pedido = q end }, function()
        for _, t in ipairs(tarjetas or {}) do if t.accion then t.accion.alClic() break end end
      end)
      REVISA(pedido ~= nil, "«Guíame» de una especialización no llevó a su misión")
      VO.Abrir(164)
      TIEMPO_CORTO(0.3)
      REVISA(seVe("Es hora de elegir"), "la ventana de oficios abierta no enseña «Es hora de elegir»")
      local v = VO.Ventana()
      if v then v:Cerrar() end
    end)
  end)
  -- Sin especialización (Alquimia) o lejos del rango: nada.
  HAB[164] = { 120, 150 }
  conNivel(40, function()
    local t = VO.Especialidad(164)
    REVISA(t == nil, "con Herrería 120 ya sale la especialización: " .. tostring(t))
    REVISA(VO.Especialidad(171) == nil, "Alquimia no tiene especialización y salió una")
  end)
  HAB[164] = nil
end)

---------------------------------------------------------------------------
-- C9. «¿Qué oficio elijo?»
---------------------------------------------------------------------------
PASO("C9: con nivel 5 y menos de dos oficios, «¿Qué oficio elijo?» en Hoy y en Comercio", function()
  local Co = NS_OF("Alfa_Comercio")
  local El = Co and Co.Elegir
  REVISA(El ~= nil, "no existe «¿Qué oficio elijo?» (Comercio/Elegir.lua)")
  if not El then return end
  conNivel(12, function()
    El.Olvidar()
    local t = El.Tarjeta()
    REVISA(t and t.titulo == "¿Qué oficio elijo?", "con nivel 12 y sin oficios no sale la tarjeta")
    REVISA(t and t.texto:find("Minería + Herrería", 1, true), "al guerrero no le dice que Minería + Herrería se ayudan: " .. tostring(t and t.texto))
    -- En Hoy, en «Para ti ahora».
    local Pt = NS_OF("Alfa_Inicio").ParaTi
    local hay = false
    for _, x in ipairs(Pt.Tarjetas()) do if x.titulo == "¿Qué oficio elijo?" then hay = true end end
    REVISA(hay, "«¿Qué oficio elijo?» no sale en «Para ti ahora» de Hoy")
    -- La ventana: cada pareja con «Aprender» al instructor.
    local pedido
    CON(Co.Oficios, { Instructor = function(l) pedido = l return true end }, function()
      El.Abrir()
      TIEMPO_CORTO(0.3)
      REVISA(El.Visible(), "«Ver las opciones» no abrió la ventana")
      local b = botonCon("Aprender Minería", El.Ventana())
      REVISA(b ~= nil, "la ventana no ofrece «Aprender Minería»")
      if b then clic(b) end
    end)
    REVISA(pedido == 186, "«Aprender Minería» no llevó al instructor de Minería: " .. tostring(pedido))
    local parejas = El.Parejas(true)
    REVISA(parejas[1] and parejas[1].paraTi, "la primera pareja no es la de tu clase")
    local metal
    for _, x in ipairs(parejas) do if x.clave == "metal" then metal = x end end
    REVISA(metal and metal.piezas and metal.piezas > 0, "Herrería no cuenta piezas que un guerrero puede usar: " .. tostring(metal and metal.piezas))
    -- Con precio de tu reino lo dice; sin precio, pide escanear (nada inventado).
    local sin = El.Ganas(El.PAREJAS[1])
    -- 1.7.0 (E1): el precio de tu reino, en la cuenta única de Comercio.
    local CoM = NS_OF("Alfa_Comercio")
    local rr = CoM.Reino()
    local antesP, antesH = rr.p[2770], rr.h[2770]
    rr.p[2770], rr.h[2770] = nil, nil
    CoM.Anotar(2770, 25, 30, 1)
    local _, con = El.Ganas(El.PAREJAS[1])
    REVISA(con >= 1, "con el precio del cobre en tu reino, no lo usa")
    rr.p[2770], rr.h[2770] = antesP, antesH
    REVISA(#sin > 0, "Minería no dice qué juntas al empezar")
    if El.Ventana() then El.Ventana():Cerrar() end
  end)
  -- Ya con dos oficios principales (o nivel 3): nada.
  HAB[186], HAB[164] = { 40, 75 }, { 30, 75 }
  conNivel(12, function()
    El.Olvidar()
    REVISA(El.Tarjeta() == nil, "con dos oficios principales sigue «¿Qué oficio elijo?»")
  end)
  HAB[186], HAB[164] = nil, nil
  conNivel(3, function()
    El.Olvidar()
    REVISA(El.Tarjeta() == nil, "con nivel 3 ya sale «¿Qué oficio elijo?»")
  end)
  El.Olvidar()
end)

---------------------------------------------------------------------------
-- C5. Metas de reputación en Mis planes
---------------------------------------------------------------------------
PASO("C5: una reputación hasta Amistoso arma sus pasos en Mis planes", function()
  local Pl = Ru.Planes
  REVISA(type(Pl.ArmarRep) == "function", "Mis planes no tiene metas de reputación")
  if type(Pl.ArmarRep) ~= "function" then return end
  local AD = AlfaDatos
  AD.Cargar()
  -- Un enemigo con lugar (el banco no pasa los puntos del mundo al mapa: su lugar, de banco).
  local npc = 7153
  local lugar = { { map = 1448, x = 40.5, y = 55.2 } }
  local rep = { reaction = 4, currentStanding = 1000 }
  local CR = { GetFactionDataByID = function(id)
    if id ~= 576 then return nil end
    return { name = "Bastión Fauces de Madera", reaction = rep.reaction, currentStanding = rep.currentStanding, factionID = 576 }
  end, GetWatchedFactionData = function()
    return { name = "Bastión Fauces de Madera", reaction = rep.reaction, currentReactionThreshold = 0, nextReactionThreshold = 3000,
      currentStanding = rep.currentStanding, factionID = 576 }
  end, GetNumFactions = function() return 1 end, GetFactionDataByIndex = function(i)
    if i == 1 then return { name = "Bastión Fauces de Madera", reaction = rep.reaction, factionID = 576 } end
  end }
  CON(_G, { C_Reputation = CR }, function()
    CON(AD, { RepPorMuerte = function(f) if f == 576 then return { { npc = npc, valor = 20, tope = 6 } } end return {} end,
      MasCercano = function() return nil end,
      Lugares = function(ref) if ref == npc then return lugar end return {} end }, function()
      local metas, info = Pl.PasosRep(576, 5)
      REVISA(info.falta == 2000, "lo que falta para Amistoso no es 3000 - 1000: " .. tostring(info.falta))
      local caza
      for _, m in ipairs(metas) do if m.tipo == "lugar" then caza = m end end
      REVISA(info.porMisiones >= info.falta or (caza and caza.nombre:find("Caza ≈", 1, true)), "sin misiones suficientes, el plan no manda a cazar")
      if info.caza then
        REVISA(info.caza.n == math.ceil((info.falta - info.porMisiones) / 20), "la caza no dice cuántos: " .. tostring(info.caza.n))
      end
      local pl = Pl.ArmarRep(576, 5)
      REVISA(pl ~= nil, "no se armó el plan de reputación")
      if not pl then return end
      local ultima = pl.metas[#pl.metas]
      REVISA(ultima and ultima.tipo == "rep" and ultima.rango == 5, "el plan no termina con la meta de reputación")
      REVISA(Pl.Titulo(ultima):find("hasta Amistoso", 1, true), "la meta no dice «hasta Amistoso»: " .. Pl.Titulo(ultima))
      local hecha, _, _, txt = Pl.Estado(ultima)
      REVISA(not hecha and txt:find("te faltan", 1, true), "la meta no dice cuánto falta: " .. tostring(txt))
      rep.reaction, rep.currentStanding = 5, 3100
      hecha = Pl.Estado(ultima)
      REVISA(hecha, "ya en Amistoso, la meta no se cumple")
      rep.reaction, rep.currentStanding = 4, 1000
      -- El editor: la meta de reputación se abre con su formulario.
      local VP = Ru.VistaPlanes
      VP.Abrir(pl.id)
      VP.EditarMeta(ultima)
      TIEMPO_CORTO(0.3)
      REVISA(seVe("La facción"), "el editor no enseña el formulario de la reputación")
      -- Hoy: «Armar un plan» desde tu reputación.
      local Rep = NS_OF("Alfa_Inicio").Reputacion
      local r = Rep.Actual()
      REVISA(r and r.faccion == 576, "Hoy no sabe qué facción sigues")
      local a = Rep.Accion and Rep.Accion(r)
      REVISA(a and a.texto == "Armar un plan", "la reputación de Hoy no ofrece «Armar un plan»")
      local pl2 = Rep.ArmarPlan and Rep.ArmarPlan(r)
      REVISA(pl2 and pl2.nombre:find("Bastión", 1, true), "«Armar un plan» de Hoy no armó el plan")
      local v = rawget(_G, "AlfaPlanEditor")
      if v and v.Cerrar then v:Cerrar() end
      Pl.Borrar(pl.id)
      if pl2 then Pl.Borrar(pl2.id) end
    end)
  end)
end)

---------------------------------------------------------------------------
-- C1. Lo que tu mascota puede aprender (cazador)
---------------------------------------------------------------------------
PASO("C1: el cazador ve qué bestia domar para enseñar a su mascota", function()
  local B = NS_OF("Alfa_Builds")
  local Dm = B and B.Domar
  REVISA(Dm ~= nil, "no existe «Lo que tu mascota puede aprender» (Builds/Domar.lua)")
  if not Dm then return end
  local AD = AlfaDatos
  AD.Cargar()
  -- Dos bestias de los datos: una de nivel bajo y otra más alta (hasta 28). Su lugar, de banco.
  local baja, alta
  AD.Cada("pnj_info", function(id)
    local i = AD.Info(id)
    if i and i.tipoCriatura == 1 and i.nivelMin > 0 then
      if not baja and i.nivelMin <= 8 then baja = id end
      if not alta and i.nivelMin >= 20 and i.nivelMin <= 28 then alta = id end
    end
    return baja ~= nil and alta ~= nil
  end)
  REVISA(baja and alta, "no hay bestias en los datos del banco")
  if not (baja and alta) then return end
  local HAB_M = { [17253] = { 17253, 1 }, [17255] = { 17253, 2 }, [17256] = { 17253, 3 } }
  local falso = {
    HabilidadesMascota = function() return { 17253, 17255, 17256 } end,
    HabilidadMascota = function(h) local x = HAB_M[h] return x and { hechizo = h, grupo = x[1], rango = x[2] } or nil end,
    BestiasQueEnsenan = function(h)
      if h == 17253 then return { baja } elseif h == 17255 then return { alta } elseif h == 17256 then return { 99999999 } end
      return {}
    end,
    MasCercano = function() return nil end,
    Lugares = function(ref) if ref == baja or ref == alta then return { { map = 1429, x = 30 + ref % 10, y = 40 } } end return {} end,
  }
  local d = N.DatosPersonaje("builds")
  local antes = d.domar
  d.domar = {}
  CON(_G, { UnitClass = function() return "Cazador", "HUNTER", 3 end }, function()
    conNivel(30, function()
      CON(AD, falso, function()
        Dm.Olvidar()
        local l = Dm.Sugerencias(4, true)
        REVISA(#l >= 1 and l[1].rango == 2 and l[1].npc == alta, "a nivel 30 no ofrece el rango 2 con la bestia que lo sabe: " .. tostring(l[1] and l[1].rango))
        if l[1] then
          REVISA(Dm.Texto(l[1]):find("dómala", 1, true), "no dice que domándola lo aprendes: " .. Dm.Texto(l[1]))
          REVISA(l[1].mapa ~= nil, "la bestia no tiene lugar para «Llévame»")
          local puesto
          CON(N.Viaje, { Destino = function(...) puesto = { ... } return { ok = true } end, Empezar = function() end }, function()
            Dm.Ir(l[1])
          end)
          REVISA(puesto ~= nil, "«Llévame» no puso la flecha en la bestia")
        end
        -- Hoy: la tarjeta del cazador.
        local T = NS_OF("Alfa_Inicio").Clase.T.domar
        local r = T and T.leer()
        REVISA(r and r.valor and r.valor ~= "—", "Hoy no enseña lo que tu mascota puede aprender")
        -- Talentos: el bloque.
        A.Fire("SHOW_OPTIONS", "builds")
        TIEMPO(1)
        REVISA(seVe("Lo que tu mascota puede aprender"), "Talentos no enseña «Lo que tu mascota puede aprender»")
        -- Ya lo sabe: no se ofrece.
        d.domar[17255] = true
        Dm.Olvidar()
        l = Dm.Sugerencias(4, true)
        REVISA(#l == 0, "ofrece un rango que tu mascota ya sabe")
        d.domar = {}
        -- A nivel 10, solo lo de su nivel.
        conNivel(10, function()
          Dm.Olvidar()
          l = Dm.Sugerencias(4, true)
          REVISA(l[1] and l[1].rango == 1, "a nivel 10 ofrece una bestia que todavía no puede domar")
        end)
      end)
    end)
  end)
  -- Un guerrero no ve nada de esto.
  Dm.Olvidar()
  REVISA(#Dm.Sugerencias(4, true) == 0, "un guerrero ve «Lo que tu mascota puede aprender»")
  d.domar = antes
  Dm.Olvidar()
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
