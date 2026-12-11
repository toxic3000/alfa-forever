-- banco: BANCO_FIEL=1
-- El caso de Toxic (captura del 10/12): que sale en «Tu ruta» desde el Refugio de la Zaga con cada casilla.
dofile("tools/banco/ruta170.lua")
R170.Entrar()
local T, Ru, N = R170, R170.Ru, R170.N
N.Viaje._p.sincrono = true
local visto
do
  local orig = Ru.Optimo.Ordenar
  Ru.Optimo.Ordenar = function(p, d, c, op) local o, s = orig(p, d, c, op) visto = { p = p, d = d, c = c, o = o, s = s } return o, s end
end
local function nada() end
local function ver(nombre, claves)
  local res = Ru.Hacer.Armar(claves, nada)
  print("== " .. nombre .. ": " .. tostring(res.titulo or res.porque) .. " | " .. tostring(res.texto))
  for i, s in ipairs(res.pasos or {}) do
    local l = {}
    for _, g in ipairs(s.goals or s.objetivos or {}) do l[#l + 1] = (g.t or g.tipo) .. ":" .. tostring(g.quest or "") end
    local g = (s.goals or s.objetivos)[1]
    print(("  %d. %-28s %s  mapa %s %.1f,%.1f  seg %s hace %s | %s"):format(i, tostring(s.title or s.titulo), table.concat(l, " "), tostring(g.map or g.mapa), g.x or 0, g.y or 0,
      tostring(s.seg and math.floor(s.seg)), tostring(s.hace and math.floor(s.hace)), tostring(s.por)))
  end
end
PASO("rutas", function()
  ver("entregar", { entregar = true })
  ver("cerca", { cerca = true })
  ver("entregar+cerca", { entregar = true, cerca = true })
  if visto then
    print("  camino: " .. math.floor(visto.s) .. " s, " .. #visto.p .. " paradas")
  end
end)
PRUEBA_FIN("1.7.0 el caso")
