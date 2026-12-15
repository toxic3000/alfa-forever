-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.9 (errores, mejora 12, segunda vuelta): lo que el juego no puede guardar SÍ es una falla.
--
-- La mejora 12 pasó el testigo de guardado a «avisos del sistema» (no es falla del código). Pero con la misma clave
-- «guardado» G.Contar (Alfa_Nucleo/Guardado.lua) anota lo que N.RevisarGuardado encuentra: una función, un userdata
-- o una clave rara dentro de lo que Alfa guarda. Eso es un defecto de Alfa (el dato se pierde al salir) y debe
-- contar entre las fallas; ni lo nuevo ni lo que dejó la versión de antes puede esconderse como aviso del sistema.
--   vuelta 1  lo de antes: con la clave «guardado», una falla de datos y un aviso del testigo (como la 1.7.8)
--   vuelta 2  al cargar, solo el testigo pasa a los avisos del sistema; y G.Contar anota entre las fallas
PRUEBA_AREA("1.7.9 errores: lo que no se puede guardar es una falla")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
PRUEBA_ENTRAR()
local N = AlfaNucleo

if VUELTA == 1 then
  PASO("vuelta 1: lo que dejó la versión de antes", function()
    local d = N.Datos("errores")
    d.silencio = type(d.silencio) == "table" and d.silencio or {}
    local v = tostring(N.version or "dev")
    d.silencio[#d.silencio + 1] = { clave = "guardado", msg = "funcion AlfaNucleoCharDB.prueba", n = 1, v = v, t = time(), cuando = "14/12 10:00" }
    d.silencio[#d.silencio + 1] = { clave = "guardado", msg = "otro (-26228 s)", n = 1, v = v, t = time(), cuando = "14/12 10:02" }
  end)
  PRUEBA_FIN("1.7.9 guardado datos (vuelta 1)")
  return
end

local function lineas(l) local t = {} for _, e in ipairs(l or {}) do t[#t + 1] = tostring(e.clave) .. "=" .. tostring(e.msg) end return table.concat(t, ", ") end
local function hay(l, msg) for _, e in ipairs(l or {}) do if type(e.msg) == "string" and e.msg:find(msg, 1, true) then return true end end return false end

PASO("vuelta 2: lo de antes se reparte bien", function()
  local f = N.FallasEnSilencio()
  local s = N.AvisosDelSistema and N.AvisosDelSistema() or {}
  print("PRUEBA: fallas: " .. lineas(f))
  print("PRUEBA: sistema: " .. lineas(s))
  REVISA(hay(f, "funcion AlfaNucleoCharDB.prueba"), "lo que el juego no puede guardar dejó de contar como falla al cargar")
  REVISA(not hay(s, "funcion AlfaNucleoCharDB.prueba"), "lo que el juego no puede guardar pasó a los avisos del sistema")
  REVISA(not hay(f, "otro (-26228 s)"), "el aviso del testigo sigue entre las fallas")
end)

PASO("G.Contar anota entre las fallas lo que el juego no puede guardar", function()
  local G = N.Guardado
  if not REVISA(G and G.Contar, "falta N.Guardado.Contar") then return end
  AlfaNucleoCharDB.banco179datos = function() end
  local nS = #(N.AvisosDelSistema and N.AvisosDelSistema() or {})
  G.Contar()
  AlfaNucleoCharDB.banco179datos = nil
  local f, s = N.FallasEnSilencio(), N.AvisosDelSistema and N.AvisosDelSistema() or {}
  print("PRUEBA: tras Contar, fallas: " .. lineas(f))
  REVISA(hay(f, "AlfaNucleoCharDB.banco179datos"), "la función guardada no quedó entre las fallas")
  REVISA(#s == nS and not hay(s, "banco179datos"), "la función guardada se anotó como aviso del sistema")
  local txt = N.CajaNegraTexto()
  local fallasTxt = txt:match("Fallas en silencio %- (%d+)")
  REVISA(tonumber(fallasTxt or 0) >= 2, "lo que se copia no cuenta como fallas lo que no se puede guardar: " .. tostring(fallasTxt))
end)

PRUEBA_FIN("1.7.9 guardado datos")
