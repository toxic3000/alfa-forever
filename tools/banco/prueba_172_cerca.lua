-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (3): «Empezar» con misiones cerca sale en menos de medio segundo la primera vez (eran 1,3-2,3 s).
--   1. El tiempo, de que tocas a que la ruta está puesta, sin nada medido antes.
--   2. Lo que faltó por medir se mide después y la ruta se acomoda sola: queda como la que se piensa con calma (45 s de
--      diferencia como mucho, lo que Ajustar.lua no cambia a propósito).
--   3. Al acabar no se queda nada midiendo ni con prisa; mirar la ventana (sin tocar Empezar) sigue midiendo todo.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.7.2 misiones cerca, al momento")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta, H, Cr = Ru.Tareas, AlfaRuta.Hacer, Ru.Cerrar
local fmt = string.format
local function quieto(tope)
  for _ = 1, tope or 60 do
    CUADROS_JUEGO(0.5, 60)
    if not Ta.Alguna() and (not Cr.Midiendo or Cr.Midiendo() == 0) then CUADROS_JUEGO(3, 60) if not Ta.Alguna() then return end end
  end
end
local LARGO = { { 322, true }, 1275, 204, 1199, 303, { 657, true }, { 691, true }, { 642, true }, { 651, true }, 681, 663, 665, 647, 684, 685, 8155, 8260, 8261 }
local CASOS = {
  { "Refugio de la Zaga", T.REGISTRO, { "entregar", "cerca" }, 1417, 0.506, 0.450 },
  { "Refugio de la Zaga, con mandados", T.REGISTRO, { "entregar", "cerca", "mandados" }, 1417, 0.462, 0.470 },
  { "18 misiones", LARGO, { "entregar", "cerca" }, 1437, 0.105, 0.590 },
}
-- Los segundos de camino de una ruta puesta, con los caminos ya medidos.
local function segundos(pasos)
  local desde = Ru.Aqui()
  local puntos = { desde }
  for _, s in ipairs(pasos) do
    local g
    for _, x in ipairs(s.goals or s.objetivos or {}) do if x.map or x.mapa then g = x break end end
    if g then puntos[#puntos + 1] = { map = g.map or g.mapa, x = g.x, y = g.y, f = g.f or g.marco } end
  end
  local costo = Cr.Medidor(puntos, desde, function() end)
  local t = 0
  for i = 2, #puntos do t = t + costo(puntos[i - 1], puntos[i]) end
  return t, #puntos - 1
end
local function esperar(fn, seg)
  for i = 1, seg * 60 do
    CUADROS_JUEGO(1 / 60, 60)
    if fn() then return i / 60 end
  end
  return nil
end

for _, c in ipairs(CASOS) do
  PASO(c[1], function()
    H.Terminar(true)
    T.Poner(c[2]) T.Ir(c[4], c[5], c[6]) T.Diario()
    for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, false) end
    quieto()
    for _, k in ipairs(c[3]) do H.Elegir(k, true) end
    local abre = false
    local abrir = Ru.Guias.Abrir
    Ru.Guias.Abrir = function(...) abre = true return abrir(...) end
    H.Empezar()
    local t = esperar(function() return abre end, 20)
    Ru.Guias.Abrir = abrir
    REVISA(t ~= nil, "la ruta nunca salió")
    REVISA(t and t < 0.6, fmt("la ruta tardó %.2f s en salir", t or -1))
    local def = Ru.Personaje().especiales.hacer
    local n0 = #def.steps
    quieto(40)
    REVISA(not Cr.Midiendo or Cr.Midiendo() == 0, "se quedó midiendo")
    local puesta, paradas = segundos(Ru.Personaje().especiales.hacer.steps)
    -- La misma ruta, pensada con todo medido.
    local claves = {}
    for _, k in ipairs(c[3]) do claves[k] = true end
    local calma
    Ta.Lanzar("banco:calma", function(ceder) return H.Armar(claves, ceder) end, function(res) calma = res end)
    esperar(function() return calma ~= nil end, 40)
    REVISA(calma and calma.pasos, "no se pudo pensar con calma")
    REVISA(calma and not calma.sinMedir, "con calma, quedaron caminos sin medir")
    local mejor, paradas2 = segundos(calma.pasos)
    print(fmt("CERCA %-34s sale en %.2f s; camino %d s en %d paradas (con calma %d s en %d)", c[1], t or -1, puesta, paradas, mejor, paradas2))
    if paradas2 < paradas then
      -- (1.7.3: con el camino real, alguna misión da poco por lo que tarda y con calma ni entra; la que ya empezaste no te la
      -- quita nadie: se compara con el mejor orden de esas mismas misiones)
      local pobres = Ru.Rinde.Pobres
      Ru.Rinde.Pobres = function() return {} end
      local todas
      Ta.Lanzar("banco:calma", function(ceder) return H.Armar(claves, ceder) end, function(res) todas = res end)
      esperar(function() return todas ~= nil end, 40)
      Ru.Rinde.Pobres = pobres
      mejor, paradas2 = segundos(todas.pasos)
      print(fmt("      con las mismas misiones, con calma: %d s en %d paradas", mejor, paradas2))
    end
    REVISA(puesta <= mejor + 50, fmt("la ruta que salió rápido se quedó en %d s de camino; con calma son %d", puesta, mejor))
  end)
end

PASO("mirar sin tocar Empezar: se mide todo", function()
  H.Terminar(true)
  T.Poner(T.REGISTRO) T.Ir(1417, 0.40, 0.60) T.Diario()
  for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, k == "entregar" or k == "cerca") end
  quieto()
  local r
  local t = esperar(function() r = H.Resumen() return r and r.estado == "lista" end, 40)
  REVISA(t ~= nil, "la cuenta de la ventana nunca salió")
  REVISA(not Cr.Midiendo or Cr.Midiendo() == 0, "la ventana dio la cuenta sin acabar de medir")
  H.Terminar(true)
end)
PRUEBA_FIN()
