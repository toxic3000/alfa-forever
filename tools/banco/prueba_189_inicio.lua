-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.8.9 (paginas): Inicio (portada, SIN la franja del lobo) y «Cómo voy» con menos botones.
--
-- Datos de su juego: Inicio 9 botones y «Cómo voy» 19 que nunca tocó.
--   I1 «Llévame a…» trae 4 lugares + «Otro lugar…» (antes 6 + «Otro lugar…»); banco y buzón siguen en el menú;
--   I2 «Cómo voy» plegado deja un renglón («Tus avisos: elige cuáles y cuándo»); «Acomodar» y «Lugares de
--      Llévame a…» salen al desplegarlo.
-- La franja del lobo (P.saludo) no se toca: sus botones se cuentan igual antes y después.
PRUEBA_AREA("1.8.9 inicio")
PRUEBA_ENTRAR()
dofile("tools/banco/paginas189.lua")
local A, N = Alfa, AlfaNucleo
local MI = NS_OF("Alfa_Inicio")
local P = MI.Pagina or MI

local function tiene(lista, txt)
  for _, x in ipairs(lista) do if tostring(x):find(txt, 1, true) then return true end end
  return false
end

PASO("I1: los lugares de fábrica son 4", function()
  local f = N.AjusteDeFabrica("inicio.cercaRapidos")
  print("de fábrica: " .. tostring(f))
  local n = 0
  for _ in tostring(f):gmatch("[^,]+") do n = n + 1 end
  REVISA(n == 4, "la fila trae " .. n .. " lugares de fábrica (4)")
  REVISA(not tostring(f):find("bank", 1, true) and not tostring(f):find("mailbox", 1, true), "banco y buzón siguen en la fila")
end)

PASO("I1: la portada muestra 4 lugares y «Otro lugar…»", function()
  local v = P189.Abrir("inicio")
  REVISA(v, "no abrió Inicio")
  local e = P189.Etiquetas(v)
  print("botones de la portada: " .. #e .. ": " .. table.concat(e, " | "))
  REVISA(not tiene(e, "Banco") and not tiene(e, "Buzón"), "Banco o Buzón siguen en la fila de «Llévame a…»")
  REVISA(tiene(e, "Otro lugar"), "falta «Otro lugar…»")
  REVISA(#e <= 12, "la portada trae " .. #e .. " botones (12 o menos)")
end)

PASO("I1: el menú de «Otro lugar…» sigue ofreciendo banco y buzón", function()
  local Ce = rawget(_G, "AlfaCerca")
  local ok, tipos = pcall(Ce and Ce.Tipos or function() return {} end)
  local hay = {}
  for _, t in ipairs(ok and tipos or {}) do hay[t.tipo] = true end
  print("lugares que conoce AlfaCerca: " .. (function() local l = {} for k in pairs(hay) do l[#l + 1] = k end table.sort(l) return table.concat(l, ",") end)())
  REVISA(hay.bank and hay.mailbox, "AlfaCerca ya no ofrece banco o buzón")
end)

PASO("I2: «Cómo voy» plegado trae un solo renglón de ajustes", function()
  -- «Lo nuevo para ti» (dos tarjetas con su cierre) sale siete días tras cada versión: no es parte de la página.
  if N.version and N.Kit and N.Kit.Descartar then N.Kit.Descartar("hoy.lonuevo." .. N.version, true) end
  N.Set("inicio", "verAjustes", false)
  local v = P189.Abrir("dia")
  REVISA(v, "no abrió Cómo voy")
  local e = P189.Etiquetas(v)
  print("botones de Cómo voy: " .. #e)
  REVISA(tiene(e, "Tus avisos: elige cuáles"), "falta «Tus avisos: elige cuáles y cuándo»")
  REVISA(not tiene(e, "Acomodar"), "«Acomodar «Cómo voy»» se ve plegado")
  REVISA(not tiene(e, "Lugares de"), "«Lugares de Llévame a…» se ve plegado")
  local n = 0
  for _, t in ipairs(e) do if not t:find("^Volver a mostrar") and not t:find("Ver menos", 1, true) then n = n + 1 end end -- (el pie de lo que descartaste no cuenta; ni «Ver menos», 1.9.1: la vuelve corta)
  REVISA(n <= 16, "Cómo voy trae " .. n .. " botones (16 o menos)")
end)

PASO("I2: al desplegar salen Acomodar y Lugares", function()
  N.Set("inicio", "verAjustes", true)
  N.RehacerPagina(N.Ventana.view)
  TIEMPO(3)
  local e = P189.Etiquetas(N.Ventana.view)
  REVISA(tiene(e, "Acomodar"), "desplegado, falta «Acomodar «Cómo voy»»")
  REVISA(tiene(e, "Lugares de"), "desplegado, falta «Lugares de Llévame a…»")
  N.Set("inicio", "verAjustes", false)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
