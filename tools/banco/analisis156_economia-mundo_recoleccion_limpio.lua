-- Análisis 1.5.6 (economía y mundo): «Limpiar mapa» (mapa de la M) y los nodos de Recolección.
--
-- Pregunta: el botón «Limpiar mapa» dice «esconde los íconos de Alfa que no son esenciales» del MAPA.
-- ¿También apaga los nodos de minería/hierbas/tesoros en el MINIMAPA y en la página de Recolección?
-- (En el WTF de Toxic: mundo.limpio = true y settings.recoleccion.{mineria,hierbas,pesca,tesoros} = false.)
PRUEBA_AREA("1.5.6 análisis recolección + modo limpio")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local M = NS_OF("Alfa_Recoleccion")
local R = M and M.R

local function estado(etq)
  local t = {}
  for _, tipo in ipairs(M.TIPOS or {}) do
    t[#t + 1] = tipo .. "=" .. tostring(R.TipoActivo(tipo)) .. "/" .. tostring(N.Get("recoleccion", tipo))
  end
  local vis = 0
  for g = 1, #(M.GRUPOS or {}) do if R.GrupoVisible(g) then vis = vis + 1 end end
  print(string.format("MEDIDA %s: capa/ajuste %s | grupos visibles (mapa y minimapa) %d de %d | minimapa ajuste=%s",
    etq, table.concat(t, " "), vis, #(M.GRUPOS or {}), tostring(N.Get("recoleccion", "minimapa"))))
  return vis
end

PASO("Limpiar mapa no debería apagar los nodos del minimapa", function()
  REVISA(R and AlfaMundo and AlfaMundo.PonerModoLimpio, "falta Recolección o Mundo")
  if not (R and AlfaMundo and AlfaMundo.PonerModoLimpio) then return end
  R.Refiltrar()
  TIEMPO(1)
  local antes = estado("antes")
  AlfaMundo.PonerModoLimpio(true)
  TIEMPO(1)
  local durante = estado("con el mapa limpio")
  REVISA(durante == antes, "con «Limpiar mapa» los nodos desaparecen también del minimapa (" .. antes .. " -> " .. durante .. " grupos)")
  AlfaMundo.PonerModoLimpio(false)
  TIEMPO(1)
  local despues = estado("al volver a «Ver todo»")
  REVISA(despues == antes, "al «Ver todo» no vuelven los nodos (" .. despues .. ")")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
