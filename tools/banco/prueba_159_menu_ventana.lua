-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (menu): la ventana de Alfa, simple («menos es más»).
--
-- Toxic, 07/12/2026: el menú claro y entendible. Siete nombres («no quites lo de los planes»: Planes, después
-- de Misiones) y, abajo, Avisos y Ajustes; las claves de
-- página son las de siempre (los enlaces, /alfa y el buscador siguen igual); «Sencillo» esconde ajustes, no
-- actividades; el clic derecho del lobo trae ocho cosas, sin listas dentro de listas; y el buscador primero
-- ofrece hacer lo que escribes.
PRUEBA_AREA("1.5.9 menú")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local O = N.Ventana

local function abrir(clave)
  N.Emitir("SHOW_OPTIONS", clave)
  RUN_TIMERS(3)
end
local function botones()
  local out, porClave = {}, {}
  for _, b in ipairs(O.frame.sectionButtons or {}) do
    if b:IsShown() then
      out[#out + 1] = b.psKey
      porClave[b.psKey] = b
    end
  end
  return out, porClave
end
local function etiquetas(seccion)
  local t = {}
  for _, p in ipairs(O.PaginasDe(seccion)) do t[#t + 1] = O.PageLabel(p) end
  return table.concat(t, ", ")
end

local SIETE = { { "hoy", "Inicio" }, { "aventura", "Misiones" }, { "planes", "Planes" }, { "oficios", "Oficios y oro" }, { "personaje", "Mi personaje" }, { "mundo", "Mapa" }, { "manada", "Manada" } }

local function sieteNombres(cual)
  for i, s in ipairs(SIETE) do
    local x = O.SECCIONES[i]
    REVISA(x and x.key == s[1] and x.label == s[2], cual .. ": el lugar " .. i .. " del menú dice «" .. tostring(x and x.label) .. "» y no «" .. s[2] .. "»")
    REVISA(x and #O.PaginasDe(x.key) > 0, cual .. ": «" .. s[2] .. "» no trae nada")
  end
  REVISA(#O.SECCIONES == 7, cual .. ": el menú trae " .. #O.SECCIONES .. " nombres")
end

PASO("siete nombres, y abajo Avisos y Ajustes", function()
  abrir("inicio")
  sieteNombres("completo")
  local lista, b = botones()
  REVISA(table.concat(lista, ","):find("^hoy,aventura,planes,oficios,personaje,mundo,manada,"), "el menú se ve así: " .. table.concat(lista, ", "))
  REVISA(b.ajustes and b.avisos and #lista == 9, "abajo no están (solo) Avisos y Ajustes: " .. table.concat(lista, ", "))
  -- (1.7.1: la Enciclopedia regresó al menú; Toxic no la encontraba)
  REVISA(etiquetas("aventura") == "Mis misiones, Para ti, Mazmorras, Enciclopedia", "Misiones trae: " .. etiquetas("aventura"))
  REVISA(etiquetas("oficios") == "Mis oficios, Juntar, Pescar, Vender y subastar", "Oficios y oro trae: " .. etiquetas("oficios"))
  REVISA(etiquetas("personaje"):find("^Talentos, Combate, Grupo y curación, Bolsas"), "Mi personaje trae: " .. etiquetas("personaje"))
  REVISA(etiquetas("manada") == "Mi manada, Lya", "Manada trae: " .. etiquetas("manada"))
end)

PASO("cada nombre, a un clic", function()
  local va = { hoy = "inicio", aventura = "rutas", planes = "planes", oficios = "oficios", personaje = "builds", manada = "manada" }
  for _, s in ipairs({ "aventura", "planes", "oficios", "personaje", "manada", "hoy" }) do
    local _, b = botones()
    if REVISA(b[s], "no hay botón de «" .. s .. "»") then
      FIRE(b[s], "OnClick", "LeftButton")
      RUN_TIMERS(3)
      local p = O.Pagina()
      REVISA((type(p) == "table" and p.key or p) == va[s], "el clic en «" .. s .. "» abrió " .. tostring(type(p) == "table" and p.key or p))
    end
  end
  -- El mapa no es una página: un clic abre el mapa de Alfa y la ventana se quita.
  local _, b = botones()
  FIRE(b.mundo, "OnClick", "LeftButton")
  RUN_TIMERS(3)
  REVISA(rawget(_G, "AlfaMundo") and AlfaMundoVentana and AlfaMundoVentana:IsShown() or (NS_OF("Alfa_Mundo").Ventana and NS_OF("Alfa_Mundo").Ventana.Abierta and NS_OF("Alfa_Mundo").Ventana.Abierta()) or not O.Abierta(), "«Mapa» no abrió el mapa de Alfa")
  REVISA(not O.Abierta(), "al abrir el mapa, la ventana se quedó encima")
end)

PASO("«Elegir otra guía», en Misiones", function()
  abrir("rutas")
  local boton
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.psKey == "elegirGuia" then boton = f end
  end
  if not REVISA(boton, "no hay «Elegir otra guía» en Misiones") then return end
  FIRE(boton, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  -- (1.6.0, una sola puerta: «Elegir otra guía» lleva a Planes, y el catálogo se abre desde ahí)
  REVISA(O.Abierta() and O.page and O.page.key == "planes", "«Elegir otra guía» no llevó a Planes: " .. tostring(O.page and O.page.key))
end)

PASO("las claves de antes siguen llevando a su página", function()
  for _, clave in ipairs({ "inicio", "rutas", "planes", "mazmorras", "oficios", "recoleccion", "pesca", "comercio", "builds", "combate", "curacion", "bolsas", "mundo",
    "manada", "lya", "enciclopedia", "bienvenida", "comodidades", "questing", "map", "dia" }) do
    abrir(clave)
    local p = O.Pagina()
    REVISA((type(p) == "table" and p.key or p) == clave, "«" .. clave .. "» ya no abre su página (" .. tostring(type(p) == "table" and p.key or p) .. ")")
  end
end)

PASO("Sencillo trae el menú completo: esconde ajustes, no actividades", function()
  N.PonerAjuste("bienvenida.modo", "sencillo")
  abrir("inicio")
  sieteNombres("sencillo")
  for _, clave in ipairs({ "rutas", "planes", "mazmorras", "oficios", "recoleccion", "pesca", "comercio", "builds", "combate", "bolsas", "manada", "lya" }) do
    REVISA(N.PaginaVisible(clave), "Sencillo esconde «" .. clave .. "»")
  end
  local n = #O.PaginasDe("ajustes")
  N.PonerAjuste("bienvenida.modo", "completo")
  RUN_TIMERS(1)
  REVISA(#O.PaginasDe("ajustes") > n, "Sencillo ya no esconde ningún ajuste")
end)

-- El clic derecho del lobo ---------------------------------------------------
local OCHO = { "Mostrar o esconder mi guía", "Abrir Alfa", "¿Qué quieres hacer?", "Llévame a…", "Mapa", "Mostrar u ocultar la flecha", "30 min sin avisos", "Reportar un problema" }
local function filasMenu()
  local m, out = rawget(_G, "AlfaMenu"), {}
  for _, r in ipairs(m and m:IsShown() and m.rows or {}) do
    if r:IsShown() and r.psItem and r.psItem.text then out[#out + 1] = r end
  end
  return out
end
local function clicDerecho()
  K.Piezas.CerrarMenu()
  FIRE(AlfaMinimapButton, "OnClick", "RightButton")
  RUN_TIMERS(1)
  local t = {}
  for _, r in ipairs(filasMenu()) do t[r.psItem.text] = r end
  return t
end

PASO("el clic derecho del lobo: ocho cosas y ninguna lista dentro", function()
  O.Cerrar()
  clicDerecho()
  local t = {}
  for i, r in ipairs(filasMenu()) do
    t[i] = r.psItem.text
    REVISA(not r.psItem.submenu and not r.psItem.items and not r.psItem.abre, "«" .. t[i] .. "» abre otra lista")
  end
  REVISA(table.concat(t, "|") == table.concat(OCHO, "|"), "el menú del lobo trae: " .. table.concat(t, ", "))
end)

PASO("y cada una hace lo que dice", function()
  local visto = {}
  N.Escuchar("TOGGLE_FRAME", function() visto.guia = true end)
  local abrirReporte = AlfaReporte.Abrir
  AlfaReporte.Abrir = function() visto.reporte = true end
  FIRE(clicDerecho()["Mostrar o esconder mi guía"], "OnClick", "LeftButton") RUN_TIMERS(2)
  REVISA(visto.guia, "no muestra ni esconde la guía")
  FIRE(clicDerecho()["¿Qué quieres hacer?"], "OnClick", "LeftButton") RUN_TIMERS(2)
  REVISA(O.Abierta() and (O.Pagina().key or O.Pagina()) == "inicio", "«¿Qué quieres hacer?» no abre Inicio")
  O.Cerrar()
  FIRE(clicDerecho()["Abrir Alfa"], "OnClick", "LeftButton") RUN_TIMERS(2)
  REVISA(O.Abierta(), "«Abrir Alfa» no abre la ventana")
  O.Cerrar()
  local antes = N.Ajuste("nav.arrow")
  FIRE(clicDerecho()["Mostrar u ocultar la flecha"], "OnClick", "LeftButton") RUN_TIMERS(1)
  REVISA(N.Ajuste("nav.arrow") ~= antes, "la flecha no cambió")
  FIRE(clicDerecho()["Mostrar u ocultar la flecha"], "OnClick", "LeftButton") RUN_TIMERS(1)
  REVISA(N.Ajuste("nav.arrow") == antes, "la flecha no volvió")
  FIRE(clicDerecho()["30 min sin avisos"], "OnClick", "LeftButton")
  REVISA(N.EnCalma(), "«30 min sin avisos» no calló a Alfa")
  FIRE(clicDerecho()["30 min sin avisos"], "OnClick", "LeftButton")
  REVISA(not N.EnCalma(), "otro clic no quitó la calma")
  FIRE(clicDerecho()["Reportar un problema"], "OnClick", "LeftButton") RUN_TIMERS(1)
  AlfaReporte.Abrir = abrirReporte
  REVISA(visto.reporte, "no abre el reporte")
end)

-- El buscador --------------------------------------------------------------
local function acciones(q)
  O.SetQuery(q)
  RUN_TIMERS(2)
  local t = {}
  for _, c in ipairs(O.results and O.results.acciones or {}) do t[#t + 1] = type(c.label) == "function" and c.label() or c.label end
  return t
end

PASO("el buscador ofrece primero hacerlo", function()
  abrir("inicio")
  for q, dice in pairs({ ["entregar"] = "Entregar lo listo", ["oro"] = "Hacer oro cerca de ti", ["cocina"] = "Subir Cocina", ["subir mineria"] = "Subir Minería",
    ["vender"] = "Llévame: Vendedor", ["mapa"] = "Abrir el mapa de Alfa", ["llevame"] = "Llévame a…", ["guia"] = "Seguir mi guía", ["talentos"] = "Ver qué talento sigue",
    ["quitar candado"] = "Poner o quitar el candado a un objeto" }) do
    local t = acciones(q)
    local hay = false
    for _, x in ipairs(t) do hay = hay or x == dice end
    REVISA(hay, "«" .. q .. "» no ofrece «" .. dice .. "» (" .. (#t > 0 and table.concat(t, ", ") or "nada") .. ")")
  end
  REVISA(#acciones("zzzqqq") == 0, "una palabra que no es nada ofrece acciones")
  -- Los ajustes siguen ahí, después.
  acciones("flecha")
  REVISA(O.results and (O.results.count or 0) > 0, "el buscador ya no encuentra ajustes")
end)

PASO("Enter hace la primera", function()
  acciones("abrir el mapa")
  local abrio
  local antes = AlfaMundo.Abrir
  AlfaMundo.Abrir = function(...) abrio = true return antes(...) end
  O.IrAlMejor()
  RUN_TIMERS(2)
  AlfaMundo.Abrir = antes
  REVISA(abrio, "Enter con «abrir el mapa» no abrió el mapa")
  O.SetQuery("")
end)

PASO("el ratón sigue siendo del jugador", function() O.Cerrar() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
