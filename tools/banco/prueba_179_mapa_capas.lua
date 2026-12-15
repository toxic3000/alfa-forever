-- Prueba de la 1.7.9 (mejoras 40, 41 y 46): capas del mapa que se volvieron una, y los peligros rojos
-- en el minimapa.
--   40. «Misiones que puedes aceptar» y «Misiones por color» pintaban lo mismo: queda una sola capa
--       (quests.available, del índice de MisionesColor, con el color de dificultad) y la migración 15
--       la deja prendida si tenías cualquiera de las dos.
--   41. «Raros en el mapa» (rares.rare) y «Raros de tu zona» (mundo.raros) pintaban los mismos raros
--       encimados: queda «Raros de tu zona», con lo que traía la otra (el recién visto brilla, «Lo viste
--       hace…», los vistos que los datos no traen, clic = su ficha). RarosPines solo pinta el minimapa.
--   46. Los peligros rojos (élites que te pasan por mucho) también en el minimapa: los 5 más
--       cercanos, tenues, con su ajuste (mundo.peligrosMinimapa).
PRUEBA_AREA("1.7.9 mapa capas")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Capas, Pe, RP = Mu.Capas, Mu.Peligros, Mu.RarosPines
local Pn = N.Pines
local function capa(nombre) return (Pn and Pn.Lista and Pn.Lista(nombre)) or {} end

PASO("40/41/46: el control de capas", function()
  REVISA(Capas.PorId("misiones.color") == nil, "«Misiones por color» sigue como otra capa")
  REVISA(Capas.PorId("misiones.disponibles") ~= nil, "falta «Misiones que puedes aceptar»")
  REVISA(Capas.PorId("raros.mapa") == nil, "«Raros en el mapa» sigue como otra capa")
  REVISA(Capas.PorId("raros.zona") ~= nil, "falta «Raros de tu zona»")
  local mini = Capas.PorId("raros.peligrosMinimapa")
  REVISA(mini ~= nil, "falta «Peligros rojos en el minimapa» en el control de capas")
  REVISA(N.AjusteDeFabrica("qol.availableQuests") == true, "«Misiones que puedes aceptar» no viene prendida de fábrica")
  REVISA(N.AjusteDeFabrica("mundo.peligrosMinimapa") == true, "mundo.peligrosMinimapa sin valor de fábrica")
end)

PASO("40/41: la migración 15", function()
  local M15 = Capas.Migrar179
  if not REVISA(type(M15) == "function", "falta Capas.Migrar179") then return end
  -- de fábrica las dos (misionesColor prendida): queda prendida
  local db = { settings = {} }
  REVISA(M15(db).misiones == "prendida" and (db.settings.qol == nil or db.settings.qol.availableQuests == nil), "de fábrica no quedó prendida")
  -- apagaste «por color» y nunca prendiste la otra: queda apagada
  db = { settings = { mundo = { misionesColor = false } } }
  REVISA(M15(db).misiones == "apagada" and db.settings.qol.availableQuests == false, "con las dos apagadas, se prendió")
  -- solo la de aceptar prendida: queda prendida
  db = { settings = { qol = { availableQuests = true }, mundo = { misionesColor = false } } }
  REVISA(M15(db).misiones == "prendida" and db.settings.qol.availableQuests == true, "con «Misiones que puedes aceptar» prendida, se apagó")
  -- «Raros en el mapa» prendida y «Raros de tu zona» apagada: queda «Raros de tu zona»
  db = { settings = { rares = { worldRares = true }, mundo = { raros = false } } }
  local r = M15(db)
  REVISA(r.raros and db.settings.mundo.raros == nil and db.settings.rares.worldRares == nil, "los raros del mapa no pasaron a «Raros de tu zona»")
  db = { settings = { rares = { worldRares = false } } }
  REVISA(not M15(db).raros and db.settings.rares.worldRares == false, "tocó los raros de quien los tenía apagados")
end)

-- Un índice de peligros: siete élites rojos (nivel 40) y uno naranja, un raro de los datos.
local function indice()
  local porZona = {}
  for i = 1, 7 do
    Pe.Anotar(porZona, 9000 + i, { name = "Ogro " .. i, elite = true, level = 40, spawns = { { map = 1426, x = 10 + i * 8, y = 50 } } })
  end
  Pe.Anotar(porZona, 9050, { name = "Bruto", elite = true, level = 13, spawns = { { map = 1426, x = 90, y = 90 } } })
  Pe.Anotar(porZona, 9100, { name = "Raro de los datos", rare = true, level = 12, spawns = { { map = 1426, x = 80, y = 20 } } })
  local raros = {}
  for z, l in pairs(porZona) do
    for _, c in ipairs(l) do if c.rare then raros[z] = raros[z] or {} raros[z][#raros[z] + 1] = c end end
  end
  Pe.PonerIndice(porZona, raros)
end

PASO("46: los peligros rojos en el minimapa", function()
  if not REVISA(Pe and Pe.PonerIndice and Pe.Anotar and Pe.CAPA_MINI, "falta Peligros.CAPA_MINI") then return end
  CON(Mu.Descubrir, { Zona = function() return 1426 end }, function()
    CON(_G, { UnitLevel = function() return 10 end }, function()
      indice()
      N.PonerAjuste("mundo.peligros", false)
      N.PonerAjuste("mundo.raros", false)
      Pe.Refrescar()
      local l = capa(Pe.CAPA_MINI)
      REVISA(#l > 0 and #l <= 5, "en el minimapa salen " .. #l .. " peligros (se esperaban de 1 a 5)")
      for _, p in ipairs(l) do
        REVISA(p.state == "dim", "un peligro del minimapa no sale tenue")
        REVISA(not tostring(p.label or ""):find("Bruto", 1, true), "salió en el minimapa un peligro que no es rojo")
      end
      REVISA(#capa(Pe.CAPA) == 0, "con «Peligros» apagada salieron en el mapa")
      N.PonerAjuste("mundo.peligrosMinimapa", false)
      Pe.Refrescar()
      REVISA(#capa(Pe.CAPA_MINI) == 0, "apagado, siguen los peligros en el minimapa")
      N.PonerAjuste("mundo.peligrosMinimapa", nil)
      N.PonerAjuste("mundo.peligros", nil)
      N.PonerAjuste("mundo.raros", nil)
    end)
  end)
end)

PASO("41: «Raros de tu zona» con lo de «Raros en el mapa»", function()
  if not (Pe and Pe.PinesRaros) then return end
  local ahora = (N.Cliente and N.Cliente.Ahora and N.Cliente.Ahora()) or time()
  local hist = {
    ["rare:9100"] = { kind = "rare", id = 9100, name = "Raro de los datos", map = 1426, x = 80, y = 20, t = ahora - 600 },
    ["rare:9300"] = { kind = "rare", id = 9300, name = "Raro de Forever", map = 1426, x = 12, y = 14, t = ahora - 30000 },
    ["rare:9400"] = { kind = "rare", id = 9400, name = "De otra zona", map = 1411, x = 12, y = 14, t = ahora - 30 },
  }
  local emitido
  CON(_G, { AlfaRaros = { Historial = function() return hist end, Activo = function() return true end }, UnitLevel = function() return 10 end }, function()
    CON(N, { Emitir = function(msg, a, b) emitido = { msg, a, b } end }, function()
      indice()
      local l = Pe.PinesRaros(1426)
      local por = {}
      for _, p in ipairs(l) do por[p.label] = p end
      local datos, forever = por["Raro de los datos"], por["Raro de Forever"]
      REVISA(datos and datos.glow, "el raro que viste hace 10 min no brilla")
      REVISA(forever and not forever.glow, "el raro visto que los datos no traen no sale (o brilla sin ser reciente)")
      REVISA(not por["De otra zona"], "salió un raro de otra zona")
      if datos then
        local t = {}
        datos.tooltip({ SetText = function(_, x) t[#t + 1] = x end, AddLine = function(_, x) t[#t + 1] = x end })
        local s = table.concat(t, "|")
        REVISA(s:find("Lo viste hace", 1, true), "el globo no dice cuándo lo viste: " .. s)
        CON(_G, { IsShiftKeyDown = function() return false end }, function() datos.onClick() end)
        REVISA(emitido and emitido[1] == "SHOW_RARES" and emitido[3] == 9100, "el clic no abre su ficha")
      end
    end)
  end)
  Pe.Olvidar()
end)

PASO("41: RarosPines ya no pinta raros en el mapa con «Raros de tu zona» prendida", function()
  if not (RP and RP.Refrescar) then return end
  N.PonerAjuste("rares.enabled", true)
  N.PonerAjuste("rares.worldRares", true)
  N.PonerAjuste("mundo.raros", true)
  CON(Mu.Descubrir, { Zona = function() return 1426 end }, function()
    indice()
    local op
    local capaAntes = Pn.Capa
    Pn.Capa = function(nombre, pines, o) if nombre == "rares.rare" then op = o end return capaAntes(nombre, pines, o) end
    RP.Refrescar()
    Pn.Capa = capaAntes
    local l = capa("rares.rare")
    REVISA(#l == 0 or (op and op.mundo == false), "con «Raros de tu zona» prendida, los raros salen dos veces en el mapa")
    REVISA(Pn.CUBRE and Pn.CUBRE["rares.rare"] == "mundo.raros", "Pines.lua no sabe que «Raros de tu zona» cubre a los otros")
  end)
  N.PonerAjuste("rares.worldRares", nil)
  N.PonerAjuste("mundo.raros", nil)
  Pe.Olvidar()
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)

PRUEBA_FIN()
