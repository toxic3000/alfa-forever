-- Prueba de la 1.4.8 (paquete A, Rutas).
--
--   C28  Ligero.Entrega sin «desde» mide desde tu lugar (antes, la primera aparición del PNJ).
--   C29  «unos N enemigos» cuenta el descanso (con descanso, cada uno da el doble hasta gastarlo).
--   C30  Mis planes guarda el id del objeto, no «Objeto 1234»: el nombre sale al pintar.
--   O25  una ráfaga de QUEST_LOG_UPDATE no aplaza sin fin la suma de la Vuelta.
--   O27  el botón del objeto de misión se pinta por eventos (alcance, objetivo, recarga).
--   U49  «⋯» junto al paso del rastreador abre el mismo menú del clic derecho.
--   U45  sin saber qué deja más oro: «Llévame a la subasta» y «Abrir mi oficio».
--   U26  lo pedido en plena pelea queda en espera y se hace al terminar.
--   U31/U75  sin «Codex» en los textos de Rutas, y «Revisar Alfa» con su botón.
PRUEBA_AREA("1.4.8 rutas")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Cl = N.Cliente
local R = NS_OF("Alfa_Rutas")
local floor, format = math.floor, string.format

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = t[k] } t[k] = v end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do t[k] = a.v end
  if not ok then error(e, 0) end
end

local avisos = {}
local function conAvisos(fn)
  avisos = {}
  con(K, { Aviso = function(o) avisos[#avisos + 1] = o return {} end }, fn)
end
local function ultimo() return avisos[#avisos] end

-- Lo que dice un marco y sus hijos (para hallar un botón por su texto).
local function textoDe(f)
  local t = {}
  local function ver(x, prof)
    if prof > 12 or not x then return end
    for _, r in ipairs(x.GetRegions and { x:GetRegions() } or {}) do
      if r.GetText and r:IsShown() and r:GetText() then t[#t + 1] = r:GetText() end
    end
    for _, h in ipairs(x.GetChildren and { x:GetChildren() } or {}) do if h:IsShown() then ver(h, prof + 1) end end
  end
  ver(f, 0)
  return table.concat(t, " | ")
end
local function botonQueDice(f, texto)
  local hallado
  local function ver(x, prof)
    if hallado or prof > 12 or not x then return end
    -- El botón más adentro que lo dice (no la tarjeta que lo lleva).
    for _, h in ipairs(x.GetChildren and { x:GetChildren() } or {}) do ver(h, prof + 1) end
    if hallado then return end
    if x.GetObjectType and x:GetObjectType() == "Button" and x:IsShown() and textoDe(x):find(texto, 1, true) then hallado = x end
  end
  ver(f, 0)
  return hallado
end

-- El bosque de Elwynn (uiMapID 1429) en el mundo, como en prueba_147_rutas.
local ELWYNN = { c = 0, top = -7939.583, left = 1535.417, bottom = -10254.166, right = -1935.417 }
local function V2(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
local function xy(pos)
  if type(pos) ~= "table" then return nil end
  if pos.GetXY then return pos:GetXY() end
  return pos.x, pos.y
end
C_Map.GetMapPosFromWorldPos = function(c, pos)
  local wx, wy = xy(pos)
  if not wx then return nil end
  local f = ELWYNN
  if c ~= f.c then return nil end
  local px, py = (f.left - wy) / (f.left - f.right), (f.top - wx) / (f.top - f.bottom)
  if px < 0 or px > 1 or py < 0 or py > 1 then return nil end
  return 1429, V2(px, py)
end
C_Map.GetWorldPosFromMapPos = function(ui, pos)
  if ui ~= 1429 then return nil end
  local x, y = xy(pos)
  if not x then return nil end
  local f = ELWYNN
  return f.c, V2(f.top + (f.bottom - f.top) * y, f.left + (f.right - f.left) * x)
end
local function punto(x, y)
  local c, pos = C_Map.GetWorldPosFromMapPos(1429, V2(x / 100, y / 100))
  local wx, wy = pos:GetXY()
  return format("%d,%d,%d,10", c, floor(wx), floor(wy))
end

local AD = rawget(_G, "AlfaDatos")
PASO("los datos de prueba entran al paquete de Alfa", function()
  REVISA(AD and AD.Agregar, "no existe AlfaDatos.Agregar")
  if not (AD and AD.Agregar) then return end
  -- 990101 se entrega al PNJ 990101: primero un punto lejos (47, 43), después
  -- uno junto a ti (20, 80).
  AD.Agregar("misiones", "990101\t5;1;;;990101;990101;;;;;;12;;;")
  AD.Agregar("pnj", "990101\t" .. punto(47, 43) .. "|" .. punto(20, 80))
  if AD.OlvidarIndices then AD.OlvidarIndices() end
  REVISA(AD.Mision(990101) ~= nil, "la misión de prueba no entró")
end)

---------------------------------------------------------------------------
PASO("C28: a quién se entrega, sin «desde», mide desde tu lugar", function()
  local Lg = R.Ligero
  con(Cl, { PosicionEnMapa = function() return 1429, 21, 79 end }, function()
    local e = Lg and Lg.Entrega(990101)
    REVISA(e and e.map == 1429, "no hay entrega para la misión de prueba")
    REVISA(e and math.abs(e.x - 20) < 1 and math.abs(e.y - 80) < 1,
      format("sin «desde», la entrega sale en (%s, %s) y no en la de junto a ti (20, 80)", tostring(e and e.x), tostring(e and e.y)))
    -- Con «desde», manda «desde» (lo de siempre).
    local d = Lg.Entrega(990101, { map = 1429, x = 46, y = 42 })
    REVISA(d and math.abs(d.x - 47) < 1, "con «desde» ya no mide desde ahí")
  end)
  -- Sin saber dónde estás (en una instancia), no truena.
  con(Cl, { PosicionEnMapa = function() return nil end }, function()
    REVISA(Lg.Entrega(990101) ~= nil, "sin tu lugar ya no da ninguna entrega")
  end)
end)

---------------------------------------------------------------------------
PASO("C29: «unos N» cuenta la experiencia de descanso", function()
  local Nv = R.Nivel
  REVISA(Nv and Nv.Enemigos, "no existe Nivel.Enemigos")
  if Nv and Nv.Enemigos then
  REVISA(Nv.Enemigos(1400, 100, 0) == 14, "sin descanso: " .. tostring(Nv.Enemigos(1400, 100, 0)))
  REVISA(Nv.Enemigos(1400, 100, 500) == 9, "con 500 de descanso (5 dan el doble): " .. tostring(Nv.Enemigos(1400, 100, 500)))
  REVISA(Nv.Enemigos(1400, 100, 5000) == 7, "con descanso de sobra (todos el doble): " .. tostring(Nv.Enemigos(1400, 100, 5000)))
  end
  -- puente 1.5.0: la vista del motor propio (tipo «subir», nivel 12); los 1400
  -- que faltan salen de tu barra (nivel 11, 0 de 1400)
  local v = { index = 4, objetivos = { { tipo = "subir", estado = "abierta", nivel = 12 } } }
  local function texto(desc)
    local d
    con(_G, { GetXPExhaustion = function() return desc end }, function()
      con(Nv, { DondeRinde = function() return { nombre = "Jabalí", nivel = 10, xp = 100, titulo = "La caza", p = {} } end,
        XPPorHora = function() return nil end }, function()
        con(R.Indice, { Jugador = function() return { level = 11, xp = 0, xpMax = 1400 } end }, function()
          d = Nv.Aviso(v, 4)
        end)
      end)
    end)
    return d and d.texto or ""
  end
  REVISA(texto(nil):find("unos 14 Jabalí", 1, true), "sin descanso no dice «unos 14»: " .. texto(nil))
  REVISA(texto(500):find("unos 9 Jabalí", 1, true), "con 500 de descanso no dice «unos 9»: " .. texto(500))
  -- Un descanso secreto no se lee: cuenta como nada.
  local secreto = rawget(_G, "BANCO_SECRETO") and BANCO_SECRETO(500) or nil
  if secreto then REVISA(texto(secreto):find("unos 14 Jabalí", 1, true), "un descanso secreto cambió la cuenta: " .. texto(secreto)) end
end)

---------------------------------------------------------------------------
PASO("C30: Mis planes guarda el id y el nombre sale al pintar", function()
  local Pl, Cs = R.Planes, R.Conseguir
  local NOMBRES = {}
  local pedidos = {}
  con(AD, { Nombre = function(t, id) if t == "objeto" then return NOMBRES[id] end end }, function()
    con(N, { ObjetoListo = function(id, fn) pedidos[#pedidos + 1] = { id = id, fn = fn } return false end }, function()
      -- Un plan de «Conseguir» con el objeto aún sin nombre.
      local plan = { id = 990150, cantidad = 40, nombre = R.NombreObjeto(990150),
        pasos = { { tipo = "juntar", item = 990150, meta = 40, como = "recoleccion" } } }
      local pl = Cs.Seguir(plan)
      REVISA(pl ~= nil, "Seguir este plan no armó el plan")
      if not pl then return end
      REVISA(type(pl.objeto) == "table" and pl.objeto.item == 990150 and pl.objeto.cantidad == 40, "el plan no guardó el id del objeto")
      REVISA(pl.metas[1] and pl.metas[1].nombre == nil, "la meta guardó «" .. tostring(pl.metas[1] and pl.metas[1].nombre) .. "» como nombre")
      REVISA(#pedidos > 0 and pedidos[1].id == 990150, "no le pidió el objeto al juego")
      -- El juego trae el nombre: el plan se llama como el objeto, sin tocarlo.
      NOMBRES[990150] = "Barra de cobre"
      local repintes = 0
      R.Escuchar("PLANES", function() repintes = repintes + 1 end)
      if pedidos[1] and pedidos[1].fn then pedidos[1].fn(990150, true) end
      REVISA(repintes > 0, "al llegar el objeto no repintó los planes")
      local de = Pl.De(pl.id)
      REVISA(de and de.nombre == "Conseguir 40 × Barra de cobre", "el plan sigue llamándose «" .. tostring(de and de.nombre) .. "»")
      REVISA(Pl.Titulo(de.metas[1]):find("Barra de cobre", 1, true), "la meta no dice el nombre: " .. Pl.Titulo(de.metas[1]))
      -- Un plan de antes (sin el id) con «Objeto 990151» en el nombre se arregla solo.
      local viejo = Pl.Nuevo(format("Conseguir %d × %s", 20, R.NombreProvisional(990151)), { { tipo = "objeto", item = 990151, cantidad = 20 } }, "conseguir")
      viejo.objeto = nil
      NOMBRES[990151] = "Tela de seda"
      local visto
      for _, x in ipairs(Pl.Lista()) do if x.id == viejo.id then visto = x end end
      REVISA(visto and visto.nombre == "Conseguir 20 × Tela de seda", "el plan viejo no se arregló: " .. tostring(visto and visto.nombre))
      -- El nombre que le pones tú manda.
      Pl.Renombrar(pl.id, "Mi cobre")
      NOMBRES[990150] = "Copper Bar"
      REVISA(Pl.De(pl.id).nombre == "Mi cobre", "tu nombre se perdió: " .. tostring(Pl.De(pl.id).nombre))
      Pl.Borrar(pl.id)
      Pl.Borrar(viejo.id)
    end)
  end)
end)

---------------------------------------------------------------------------
PASO("O25: una ráfaga de QUEST_LOG_UPDATE no aplaza sin fin la Vuelta", function()
  local Vt = R.Vuelta
  local d = R.Personaje()
  d.vuelta = { i = 1, paradas = { { clave = "npc:1", p = { map = 1429, x = 50, y = 50 }, nombre = "Uno", misiones = { 990101 }, titulos = { "Una" } } } }
  local sumas = 0
  BANCO_RELOJ_REAL = true
  local Re = N.Reloj
  local function tic(seg) NOW = NOW + seg Re.Tic() end
  local enLog = function(q) return q == 990101 end
  con(Cl, { EnMision = enLog }, function()
  con(A.Compat, { IsOnQuest = enLog }, function() -- (también el de antes, para probar solo el plazo)
    REVISA(Vt.Retomar(), "la vuelta guardada no se retomó")
    con(Vt, { Sumar = function() sumas = sumas + 1 return 0 end }, function()
      -- Un evento cada 0,4 s: con N.Una el plazo de 1 s se reiniciaba sin fin.
      for _ = 1, 3 do FIRE_EVENT("QUEST_LOG_UPDATE") tic(0.4) end
      REVISA(sumas == 1, "a 1,2 s de una ráfaga la Vuelta no se sumó (" .. sumas .. ")")
      for _ = 1, 3 do FIRE_EVENT("QUEST_LOG_UPDATE") tic(0.4) end
      tic(1.5)
      REVISA(sumas == 2, "una ráfaga de 2,4 s debía sumar 2 veces (una por segundo de plazo): " .. sumas)
    end)
    Vt.Cancelar(true)
  end)
  end)
  BANCO_RELOJ_REAL = nil
  Vt.Reiniciar()
end)

---------------------------------------------------------------------------
PASO("O27: el botón del objeto de misión se pinta por eventos", function()
  local Ob = R.Objeto
  local b = rawget(_G, "AlfaQuestItemButton")
  local propio = false
  if not b then
    propio = true
    b = CreateFrame("Button", "AlfaQuestItemButton", UIParent)
    b.Label = b:CreateFontString(nil, "OVERLAY")
    -- 1.5.0: sin el motor el botón de verdad no existe y este de prueba necesita su letra, como el de Alfa
    b.Label:SetFontObject(GameFontNormal)
  end
  if not b.Icon then b.Icon = b:CreateTexture(nil, "ARTWORK") end
  -- (el banco: el reloj de recarga del motor sin SetCooldown)
  if b.Cooldown and not b.Cooldown.SetCooldown then b.Cooldown.SetCooldown = function() end end
  if b.Cooldown and not b.Cooldown.Clear then b.Cooldown.Clear = function() end end
  b.itemID = 9001
  b:Show()
  Ob.Enganchar()
  Ob.Pintar()
  REVISA(b.alfaAro ~= nil, "no puso la huella")
  local luego = 0
  local recarga = { 0, 0 }
  BANCO_RELOJ_REAL = true
  local Re = N.Reloj
  local function tic(seg) NOW = NOW + seg Re.Tic() end
  con(_G, { UnitExists = function(u) return u == "target" end }, function()
    con(C_Container, { GetItemCooldown = function() return recarga[1], recarga[2] end }, function()
      con(R.Rastreador, { Luego = function() luego = luego + 1 end }, function()
        -- El motor pinta el ícono al cambiar el alcance: con eso basta, sin esperar un cuadro.
        b.tint = "far"
        b.Icon:SetVertexColor(1, 0, 0, 1)
        REVISA(not b.alfaAro:IsShown(), "lejos se ve la huella")
        luego = 0
        b.tint = "near"
        b.Icon:SetVertexColor(1, 1, 1, 1)
        REVISA(b.alfaAro:IsShown(), "al pasar a «cerca» la huella no salió al momento")
        REVISA(luego == 1, "el rastreador no supo que estás cerca (" .. luego .. ")")
        -- Con recarga: se apaga y vuelve sola justo al terminar.
        recarga[1], recarga[2] = NOW, 10
        FIRE_EVENT("BAG_UPDATE_COOLDOWN")
        REVISA(not b.alfaAro:IsShown(), "con recarga sigue la huella")
        recarga[1], recarga[2] = 0, 0
        tic(9)
        REVISA(not b.alfaAro:IsShown(), "volvió antes de que termine la recarga")
        tic(1.2)
        REVISA(b.alfaAro:IsShown(), "al terminar la recarga la huella no volvió sola")
      end)
    end)
  end)
  BANCO_RELOJ_REAL = nil
  b.itemID, b.tint = nil, nil
  if propio then b:Hide() end
end)

---------------------------------------------------------------------------
PASO("U49: «⋯» junto al paso abre el menú del clic derecho", function()
  local Rs = R.Rastreador
  -- puente 1.5.0: el paso del motor de guías propio (AlfaGuia), con su espejo de campos
  local meta = { t = "kill", status = "active", index = 1, text = "Jabalí: 0/5", quest = 92, title = "Misión 92",
    tipo = "hacer", estado = "abierta", indice = 1, texto = "Jabalí: 0/5", mision = 92 }
  local vista = { index = 1, indice = 1, title = "Caza jabalíes", texto = "Caza jabalíes", estado = "vivo", current = 1, actual = 1,
    goals = { meta }, objetivos = { meta }, metas = { meta } }
  local guia = { id = "prueba/148", titulo = "Prueba", title = "Prueba", total = 1, pasos = { {} } }
  local motor = { Actual = function() return guia end, Indice = function() return 1 end, PasoVivo = function() return 1, vista end,
    Vista = function(i) if i == 1 then return vista end end, Avance = function() return 0, 1 end }
  local menu
  con(AlfaGuia, motor, function()
    con(K, { Menu = function(_, op) menu = op end }, function()
      N.PonerAjuste("rutas.seguimientoCompleto", true)
      Rs.Mostrar()
      TIEMPO(1)
      Rs.Pintar()
      local pm = Rs.Piezas().pasoMenu
      REVISA(pm ~= nil, "el rastreador no tiene «⋯» junto al paso")
      if not pm then return end
      REVISA(pm:IsShown(), "con el seguimiento completo «⋯» no se ve")
      local F = rawget(_G, "AlfaRastreador")
      REVISA(F and pm:GetRight() and F:GetRight() and pm:GetRight() <= F:GetRight() + 0.5, "«⋯» se sale del rastreador")
      FIRE(pm, "OnClick", "LeftButton")
      REVISA(menu and menu[1] and menu[1].texto == "Llévame", "«⋯» no abrió el menú del paso: " .. tostring(menu and menu[1] and menu[1].texto))
      -- En la vista de lo esencial, solo al pasar el ratón.
      N.PonerAjuste("rutas.seguimientoCompleto", nil)
      Rs.Encima(false) TIEMPO(1)
      Rs.Pintar()
      if Rs.Compacto() and N.Ajuste("rutas.rastreadorEsencial") ~= false then
        REVISA(not pm:IsShown(), "en lo esencial «⋯» se ve sin el ratón encima")
        Rs.Encima(true)
        Rs.Pintar()
        REVISA(pm:IsShown(), "con el ratón encima «⋯» no se ve")
        Rs.Encima(false) TIEMPO(1)
      end
    end)
  end)
  Rs.Pintar()
end)

---------------------------------------------------------------------------
PASO("U45: sin saber qué deja más, «Llévame a la subasta» y «Abrir mi oficio»", function()
  local VC, Cs = R.VistaConseguir, R.Conseguir
  REVISA(VC.MiOficio, "no existe VistaConseguir.MiOficio")
  if not VC.MiOficio then return end
  local fue
  con(Cl, { RangoOficio = function(l) if l == 171 then return 75, 150 end return nil end }, function()
    con(C_Spell, { GetSpellName = function(id) if id == 2259 then return "Alquimia" end end }, function()
      local of = VC.MiOficio()
      REVISA(of and of.hechizo == "Alquimia", "no supo cuál es tu oficio: " .. tostring(of and of.hechizo))
      con(Cs, { Oro = function(c) return { meta = c or 1000000, falta = c or 1000000, tienes = 0, opciones = {} } end }, function()
        con(R.Cerca, { Ir = function(t) fue = t return true end }, function()
          VC.Abrir("100 de oro")
          TIEMPO(1)
          local v = VC.Ventana()
          REVISA(v and v:IsShown(), "no abrió «Un plan para conseguir…»")
          if not v then return end
          REVISA(textoDe(v):find("Aún no sé qué te deja más", 1, true), "no salió la tarjeta de «Aún no sé»: " .. textoDe(v):sub(1, 200))
          local sub = botonQueDice(v, "Llévame a la subasta")
          local ofi = botonQueDice(v, "Abrir mi oficio")
          REVISA(sub, "la tarjeta no tiene «Llévame a la subasta»")
          REVISA(ofi, "la tarjeta no tiene «Abrir mi oficio»")
          local seguro = ofi and ofi.alfaSeguro
          if type(seguro) == "function" then seguro = seguro(ofi) end
          REVISA(type(seguro) == "table" and seguro.type == "spell" and seguro.spell == "Alquimia", "«Abrir mi oficio» no abre tu oficio con el botón seguro")
          if sub then FIRE(sub, "OnClick", "LeftButton") end
          REVISA(fue == "auction", "«Llévame a la subasta» no fue a la subasta: " .. tostring(fue))
          if v:IsShown() then v:Cerrar() end
        end)
      end)
    end)
  end)
  -- Sin oficio que se abra, solo la subasta.
  con(Cl, { RangoOficio = function() return nil end }, function()
    REVISA(VC.MiOficio() == nil, "sin oficio dice que tienes uno")
  end)
end)

---------------------------------------------------------------------------
PASO("U26: lo que pides en plena pelea se hace al terminar", function()
  local Di, Gr, Ir = R.Diario, R.Grises, R.IrMision
  local abrio, listas = 0, 0
  conAvisos(function()
    con(_G, { InCombatLockdown = function() return true end }, function()
      REVISA(Di.Abrir() == false, "en combate abrió el registro")
      local a = ultimo()
      REVISA(a and a.texto == "Lo abro en cuanto termine la pelea.", "no dice que lo abre al terminar: " .. tostring(a and a.texto))
      REVISA(N.PendientesDeCombate() >= 1, "no quedó en espera")
      -- Dos clics: una sola espera (el último manda).
      local antes = N.PendientesDeCombate()
      Di.Abrir()
      REVISA(N.PendientesDeCombate() == antes, "dos clics dejaron dos esperas")
    end)
    con(Di, { Abrir = function() abrio = abrio + 1 end }, function()
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      TIEMPO(1)
    end)
  end)
  REVISA(abrio == 1, "al terminar la pelea no abrió el registro (" .. abrio .. ")")
  -- Abandonar en combate: al terminar, la misma pregunta (nunca sin tu «Sí»).
  local EC = R.EnCurso
  conAvisos(function()
    con(_G, { InCombatLockdown = function() return true end }, function()
      EC.AbandonarMision(92)
      local a = ultimo()
      REVISA(a and a.texto == "Te lo pregunto en cuanto termine la pelea.", "abandonar en combate: " .. tostring(a and a.texto))
    end)
    local pregunto
    con(EC, { AbandonarMision = function(q) pregunto = q end }, function()
      FIRE_EVENT("PLAYER_REGEN_ENABLED")
      TIEMPO(1)
    end)
    REVISA(pregunto == 92, "al terminar la pelea no preguntó por la misión")
  end)
  -- Ya no queda ningún «Se puede al salir de combate.» que no haga nada (salvo
  -- «Aprender todo»: con el entrenador cerrado, gastar tu oro después no es seguro).
  REVISA(Gr and Ir, "faltan Grises o IrMision")
end)

---------------------------------------------------------------------------
PASO("U31/U75: sin «Codex» y con «Revisar Alfa»", function()
  local Ce = R.Cerca
  local a
  -- 1.5.0: la búsqueda de lugares cercanos es de Alfa (M.CercaBuscar); el motor ya no está.
  local motor = R.CercaBuscar or (A.Nav and rawget(A.Nav, "nearby"))
  REVISA(type(motor) == "table", "no está la búsqueda de lugares cercanos")
  if type(motor) ~= "table" then return end
  conAvisos(function()
    -- El motivo «apagado»: sin el nombre del motor y con su botón.
    con(motor, { Find = function() return nil, "disabled" end }, function() Ce.Ir("auction") end)
    a = ultimo()
  end)
  REVISA(a, "con los datos apagados no avisó")
  if not a then return end
  REVISA(not (a.texto or ""):find("Codex", 1, true), "el aviso dice «Codex»: " .. tostring(a.texto))
  REVISA((a.texto or ""):find("Revisar Alfa", 1, true), "el aviso no dice qué hacer: " .. tostring(a.texto))
  REVISA(a.accion and a.accion.texto == "Revisar Alfa" and type(a.accion.alClic) == "function", "el aviso manda a «Revisar Alfa» sin su botón")
end)

PRUEBA_FIN("1.4.8 rutas")
