-- Prueba de la 1.5.0 (paquete 2, parte D): las ventanas sueltas del motor, de Alfa.
--
-- La tarjeta de un raro, el lobo del minimapa, el botón del Esc, el chat de tus
-- misiones, los reemplazos y los títulos de guía son código de Alfa (AlfaBase.*),
-- y la bienvenida, las novedades, el buscador y las mazmorras del motor llevan a
-- las páginas de Alfa. Aquí se revisa que todo eso haga lo mismo que antes.
-- (Con BANCO_FIRMA_TARJETA=1 imprime las piezas de la tarjeta, para compararla
-- con la de antes: misma salida en las dos builds.)
PRUEBA_AREA("1.5.0 ventana d")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = AlfaBase

local function texto(f, buscado)
  for _, r in ipairs({ f:GetRegions() }) do
    if r.GetText and r:IsShown() and r:GetText() == buscado then return true end
  end
  for _, c in ipairs({ f:GetChildren() }) do if texto(c, buscado) then return true end end
  return false
end

PASO("lo propio está en la base de Alfa", function()
  for _, n in ipairs({ "Reemplazos", "Minimapa", "BotonEsc", "ChatGrupo", "Tarjeta", "Buscador", "Mazmorras" }) do
    REVISA(type(B[n]) == "table", "falta AlfaBase." .. n)
  end
  REVISA(type(B.T) == "function" and type(B.TituloDeGuia) == "function", "falta AlfaBase.T o AlfaBase.TituloDeGuia")
  if B.TituloDeGuia then
    REVISA(B.TituloDeGuia("Into {zone:1440}", "esMX") == "Hacia {zone:1440}", "«Into X» no sale en español")
  end
end)

-- La firma de la tarjeta (BANCO_FIRMA_TARJETA=1): sus piezas, con la de Alfa o la del motor.
if os.getenv("BANCO_FIRMA_TARJETA") then
  PASO("firma de la tarjeta", function()
    N.Set("bienvenida", "anuncios", false)
    local mostrar = (B.Tarjeta and B.Tarjeta.Mostrar) or (A.Rares and A.Rares.Toast and A.Rares.Toast.Show)
    for _, a in ipairs({
      { kind = "rare", id = 61, name = "Thuros Dedosligeros", level = 29, zone = "Bosque de Elwynn", map = 1429, x = 50, y = 50, yards = 85 },
      { kind = "treasure", id = 9, name = "Cofre maltrecho", zone = "Durotar", map = 1411, x = 40, y = 40, inSight = true },
      { kind = "founder", name = "Toxic Darunia", zone = "Durotar" } }) do
      mostrar(a)
      TIEMPO_CORTO(2)
      local f = rawget(_G, "AlfaRareToast")
      local e, l0, b0 = DUMP(f)
      local out = {}
      for _, x in ipairs(e) do
        out[#out + 1] = string.format("%s|%s|%d|%d|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%s|%s|%s", x.kind, tostring(x.tex or x.text),
          x.l - l0, x.b - b0, x.w, x.h, x.r or 0, x.g or 0, x.bb or 0, x.a or 0, x.alpha or 0, tostring(x.fontpath), tostring(x.size), tostring(x.layer))
      end
      table.sort(out)
      for _, l in ipairs(out) do print("TARJETA|" .. a.kind .. "|" .. l) end
    end
    N.Set("bienvenida", "anuncios", nil)
    -- y el lobo del minimapa
    N.Set("maps", "minimapButton", true)
    if B.Minimapa then B.Minimapa.Refrescar() elseif A.Maps and A.Maps.RefreshMinimapButton then A.Maps.RefreshMinimapButton() end
    local b = rawget(_G, "AlfaMinimapButton")
    local e, l0, b0 = DUMP(b)
    for _, x in ipairs(e) do
      print(string.format("TARJETA|mini|%s|%s|%d|%d|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%s", x.kind, tostring(x.tex), x.l - l0, x.b - b0, x.w, x.h,
        x.r or 0, x.g or 0, x.bb or 0, x.a or 0, x.alpha or 0, tostring(x.layer)))
    end
    local p, _, _, x, y = b:GetPoint(1)
    print(string.format("TARJETA|mini|lugar|%s|%.1f|%.1f", tostring(p), x or 0, y or 0))
  end)
end

PASO("la tarjeta de un raro (anuncios grandes apagados)", function()
  local Tr = B.Tarjeta
  if not Tr then return end
  N.Set("bienvenida", "anuncios", false)
  local a = { kind = "rare", id = 61, name = "Thuros Dedosligeros", level = 29, zone = "Bosque de Elwynn",
    map = 1429, x = 50, y = 50, yards = 85 }
  Tr.Mostrar(a)
  local f = rawget(_G, "AlfaRareToast")
  REVISA(f and f:IsShown(), "la tarjeta no salió")
  if not f then return end
  REVISA(texto(f, "Lya olfateó un raro") and texto(f, "Thuros Dedosligeros"), "no dice quién lo olfateó ni su nombre")
  REVISA(Tr.Datos(a) == "Nivel 29 Raro  \194\183  Bosque de Elwynn", "los datos dicen: " .. tostring(Tr.Datos(a)))
  REVISA(f.Distance:GetText() == "85 yd", "la distancia dice: " .. tostring(f.Distance:GetText()))
  REVISA(f.Target:IsShown() and f.Open:IsShown() and f.Waypoint:IsShown(), "faltan botones")
  local s = rawget(_G, "AlfaRareCardTarget")
  local m = s and s:GetAttribute("macrotext")
  REVISA(type(m) == "string" and m:find("/targetexact Thuros Dedosligeros", 1, true) and m:find("/cleartarget [nocombat]", 1, true),
    "el botón seguro no trae la macro: " .. tostring(m))
  -- «Su ficha»: la Enciclopedia en ese raro (SHOW_RARES), y la tarjeta se va.
  local pedido
  local Rz = B.Reemplazos
  local antes, antesV = Rz.Reemplazo("SHOW_RARES"), nil
  Rz.Reemplazar("SHOW_RARES", function(p) pedido = p end)
  FIRE(f.Open, "OnClick", "LeftButton")
  local E = rawget(_G, "AlfaEnciclopedia")
  Rz.Reemplazar("SHOW_RARES", antes, E and E.Visible)
  REVISA(pedido and pedido.tipo == "rare" and pedido.id == 61, "«Su ficha» no abrió la Enciclopedia en ese raro")
  REVISA(not f:IsShown(), "«Su ficha» no cerró la tarjeta")
  -- «Ir de caza»: la flecha al raro.
  Tr.Mostrar(a)
  local V = B.Viaje
  local puesto
  local orig = V.Destino
  V.Destino = function(mapa, x, y, etiqueta) puesto = { mapa, x, y, etiqueta } return true end
  FIRE(f.Waypoint, "OnClick", "LeftButton")
  V.Destino = orig
  REVISA(puesto and puesto[1] == 1429 and puesto[2] == 50 and puesto[4] == "Thuros Dedosligeros", "«Ir de caza» no puso la flecha")
  REVISA(not f:IsShown(), "«Ir de caza» no cerró la tarjeta")
  -- En una pelea «Seleccionarlo» se apaga y dice por qué; al terminar vuelve.
  Tr.Mostrar(a)
  local icl = InCombatLockdown
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  InCombatLockdown = function() return true end
  REVISA(not f.Target:IsEnabled() and f.Target.psTipLines ~= nil, "en la pelea «Seleccionarlo» sigue prendido")
  InCombatLockdown = icl
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  REVISA(f.Target:IsEnabled(), "al terminar la pelea «Seleccionarlo» no volvió")
  -- Un tesoro no se selecciona; el fundador saluda.
  Tr.Mostrar({ kind = "treasure", id = 9, name = "Cofre maltrecho", zone = "Durotar", map = 1411, x = 40, y = 40, yards = 40 })
  REVISA(not f.Target:IsShown() and texto(f, "Ir por él"), "el tesoro trae «Seleccionarlo» o no dice «Ir por él»")
  REVISA((Tr.Macro({ kind = "founder", name = "Toxic Darunia" }) or ""):find("/wave", 1, true), "el fundador no saluda")
  FIRE(f.Close, "OnClick", "LeftButton")
  REVISA(not f:IsShown(), "la ✕ no cerró la tarjeta")
  N.Set("bienvenida", "anuncios", nil)
end)

PASO("el lobo del minimapa", function()
  local Mm = B.Minimapa
  if not Mm then return end
  N.Set("maps", "minimapButton", true)
  Mm.Refrescar()
  local b = rawget(_G, "AlfaMinimapButton")
  REVISA(b and b:IsShown(), "no está el lobo del minimapa")
  if not b then return end
  N.Set("maps", "minimapButtonAngle", 90)
  local p, rel, _, x, y = b:GetPoint(1)
  REVISA(p == "CENTER" and rel == Minimap and math.abs(x) < 1 and y > 0, "a 90° no quedó arriba del minimapa")
  N.Ocultar(true)
  REVISA(math.abs(b.Icon:GetAlpha() - 0.4) < 0.01, "con Alfa oculto no se ve tenue")
  N.Ocultar(false)
  REVISA(b.Icon:GetAlpha() == 1, "al mostrar Alfa sigue tenue")
  local lineas
  local Pz = K.Piezas
  local orig = Pz.Globo
  Pz.Globo = function(_, _, titulo, l) lineas = l end
  FIRE(b, "OnEnter")
  Pz.Globo = orig
  REVISA(lineas and lineas[1] == "Clic: abrir o cerrar la ventana de Alfa" and lineas[#lineas]:find("Arrastra", 1, true),
    "el cuadro del ratón no dice lo de siempre")
  local abierta
  local h = N.Escuchar("TOGGLE_OPTIONS", function() abierta = true end)
  FIRE(b, "OnClick", "LeftButton")
  if h and N.Soltar then N.Soltar(h) end
  REVISA(abierta, "el clic no abre la ventana de Alfa")
  N.Set("maps", "minimapButtonAngle", nil)
end)

PASO("el botón del Esc abre la ventana de Alfa", function()
  local Be = B.BotonEsc
  if not Be then return end
  local pedida
  local h = N.Escuchar("SHOW_OPTIONS", function() pedida = true end)
  Be.Abrir()
  if h and N.Soltar then N.Soltar(h) end
  REVISA(pedida, "el botón del Esc no abrió la ventana")
end)

PASO("el chat de tus misiones", function()
  local Cg = B.ChatGrupo
  if not Cg then return end
  REVISA(Cg.LineaObjetivos("[Pieles]", { "Pieles 5/5", "Lobos 8/8" }) == "[Pieles] Pieles 5/5, Lobos 8/8", "la línea de objetivos cambió")
  local larga = {}
  for i = 1, 40 do larga[i] = "Objetivo largo número " .. i .. " 1/1" end
  local l = Cg.LineaObjetivos("[Pieles]", larga)
  REVISA(l and #l + #"{rt1} Alfa: " <= Cg.TOPE and l:find("\226\128\166", 1, true), "una línea larga no se corta con «…»")
  REVISA(Cg.Marca("{rt1} Alfa: hola") == 5 and Cg.Marca("hola") == nil, "no reconoce la marca de Alfa")
  REVISA(Cg.Local("{rt1} Alfa: hola"):find("logo", 1, true) and not Cg.Local("{rt1} Alfa: hola"):find("{rt1}", 1, true),
    "en tu chat la marca no se cambia por el lobo")
  -- Al entregar, solo: «¡Misión completada!» en tu chat.
  local vistos = {}
  local cf = DEFAULT_CHAT_FRAME
  local am = cf.AddMessage
  cf.AddMessage = function(self, m, ...) vistos[#vistos + 1] = m return am(self, m, ...) end
  local gql = rawget(_G, "GetQuestLink")
  GetQuestLink = function(q) return q == 4242 and "|cffffff00|Hquest:4242:10|h[El lobo hambriento]|h|r" or nil end
  TIEMPO(6)
  FIRE_EVENT("QUEST_TURNED_IN", 4242, 100, 0)
  TIEMPO_CORTO(1)
  GetQuestLink = gql
  cf.AddMessage = am
  local dicho = false
  for _, m in ipairs(vistos) do if tostring(m):find("¡Misión completada: |cffffff00|Hquest:4242", 1, true) then dicho = true end end
  REVISA(dicho, "al entregar no salió «¡Misión completada!» en tu chat")
  -- Varias listas a la vez, una sola línea.
  vistos = {}
  cf.AddMessage = function(self, m, ...) vistos[#vistos + 1] = m return am(self, m, ...) end
  for _, q in ipairs({ "[A]", "[B]", "[C]" }) do Cg.Lista(q) end
  Cg.SoltarListas()
  cf.AddMessage = am
  REVISA(#vistos == 1 and tostring(vistos[1]):find("3 misiones listas para entregar", 1, true), "las listas no salieron en una línea")
end)

PASO("los reemplazos son de Alfa", function()
  local Rz = B.Reemplazos
  if not Rz then return end
  REVISA(Rz.Reemplazo("SHOW_LOOKUP") ~= nil and Rz.Reemplazo("SHOW_DUNGEON") ~= nil and Rz.Reemplazo("SHOW_WELCOME") ~= nil,
    "la Enciclopedia, las Mazmorras o la Bienvenida no tomaron su ventana")
  local ok, porque = Rz.Reemplazar("NO_EXISTE", function() end)
  REVISA(ok == false and porque, "una clave que no existe no se rechaza")
  local llamado = 0
  Rz.Reemplazar("WHILE_HERE", function() llamado = llamado + 1 end)
  REVISA(Rz.Llamar("WHILE_HERE", {}) and llamado == 1, "no llama al reemplazo")
  Rz.Reemplazar("WHILE_HERE", nil)
end)

PASO("buscar, mazmorras y bienvenida llevan a las páginas de Alfa", function()
  local E = rawget(_G, "AlfaEnciclopedia")
  local Bu, Mz = B.Buscador, B.Mazmorras
  if not (Bu and Mz) then return end
  local buscado
  local Rz = B.Reemplazos
  local antes = Rz.Reemplazo("SHOW_LOOKUP")
  Rz.Reemplazar("SHOW_LOOKUP", function(p) buscado = p end)
  A.UI.ShowLookup({ query = "Lingote" })
  REVISA(buscado and buscado.buscar == "Lingote", "el botón «Buscar» de la guía no lleva a la Enciclopedia")
  Rz.Reemplazar("SHOW_LOOKUP", antes, E and E.Visible)
  REVISA(A.UI.LookupRows(nil, 30, "x") == 30, "el selector todavía pone filas del buscador del motor")
  local abierta
  local antesM = Rz.Reemplazo("SHOW_DUNGEON")
  Rz.Reemplazar("SHOW_DUNGEON", function(p) abierta = p.mazmorra end)
  N.Emitir("SHOW_DUNGEON", "deadmines")
  REVISA(abierta == "deadmines", "SHOW_DUNGEON no va a la página de Mazmorras")
  abierta = nil
  A.UI.DungeonsSection.HandIn("deadmines")
  REVISA(abierta == "deadmines" or (AlfaMazmorras and AlfaMazmorras.Entregar), "«Entregar lo de la mazmorra» no lleva a Mazmorras")
  Rz.Reemplazar("SHOW_DUNGEON", antesM)
  REVISA(rawget(_G, "AlfaWelcome") == nil and rawget(_G, "AlfaWhatsNew") == nil and rawget(_G, "AlfaLookupSection") == nil,
    "quedó una ventana del motor")
  REVISA(type(A.UI.Welcome) ~= "table" and type(A.UI.WhatsNew) ~= "table", "la bienvenida o las novedades del motor siguen")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
