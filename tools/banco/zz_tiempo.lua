-- banco: BANCO_FIEL=1
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("zz tiempo")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
RELOJ_FIEL()
local Ru = T.Ru
local Ta, H, Cr = Ru.Tareas, AlfaRuta.Hacer, Ru.Cerrar
local V = N.Viaje
local P = V._p
local fmt = string.format
local function quieto(tope)
  for _ = 1, tope or 60 do
    CUADROS_JUEGO(0.5, 60)
    if not Ta.Alguna() and (not Cr.Midiendo or Cr.Midiendo() == 0) then CUADROS_JUEGO(3, 60) if not Ta.Alguna() then return end end
  end
end
local R0 = PERFIL_RELOJ
local cuadro = 0
local eventos = {}
local function espia(tb, k, nom) local f = tb[k] tb[k] = function(...) local c0 = cuadro local r = { f(...) } eventos[#eventos + 1] = fmt("%s[%d-%d]", nom, c0, cuadro) return unpack(r, 1, 6) end end
espia(Cr, "MedirParadas", "medir") espia(Cr, "EnOrden", "enorden") 
if Ru.Optimo then espia(Ru.Optimo, "Ordenar", "optimo") end
espia(Ru.Rinde, "Cuentas", "cuentas") espia(Ru.Rinde, "Pobres", "pobres")
local est0, n, ms = V.Estimar, 0, 0
V.Estimar = function(...) n = n + 1 local t = PERFIL_RELOJ() local a, b = est0(...) ms = ms + (PERFIL_RELOJ() - t) * 1000 return a, b end
for _, c in ipairs({ { { "entregar", "cerca" }, 1417, 0.506, 0.450 }, { { "entregar", "cerca", "mandados" }, 1417, 0.462, 0.470 } }) do
    H.Terminar(true)
    T.Poner(T.REGISTRO) T.Ir(c[2], c[3], c[4]) T.Diario()
    for _, k in ipairs({ "entregar", "cerca", "oro", "mandados" }) do H.Elegir(k, false) end
    quieto()
    for _, k in ipairs(c[1]) do H.Elegir(k, true) end
    local abre = false
    local abrir = Ru.Guias.Abrir
    Ru.Guias.Abrir = function(...) abre = true return abrir(...) end
    n, ms = 0, 0
    H.Empezar()
    local l = {}
    for i = 1, 120 do
      cuadro = i CUADROS_JUEGO(1 / 60, 60)
      l[#l + 1] = fmt("%d:%d/%d", i, Cr.Midiendo(), n)
      if abre then break end
    end
    print(table.concat(l, " "))
    print("estimar", n, ms) print(table.concat(eventos, " ")) eventos = {}
    Ru.Guias.Abrir = abrir
    local function lista() local o = {} for _, s in ipairs(Ru.Personaje().especiales.hacer.steps) do for _, x in ipairs(s.goals or s.objetivos or {}) do o[#o + 1] = tostring(x.type or x.tipo) .. ":" .. tostring(x.quest or x.q or x.id or x.mision) end end return table.concat(o, " ") end
    print("PUESTA", lista())
    quieto(40)
    print("AJUSTADA", lista())
    local calma
    local claves = {} for _, k in ipairs(c[1]) do claves[k] = true end
    Ta.Lanzar("banco:calma", function(ceder) return H.Armar(claves, ceder) end, function(res) calma = res end)
    for _ = 1, 40 * 60 do CUADROS_JUEGO(1 / 60, 60) if calma then break end end
    local o = {} for _, s in ipairs(calma.pasos) do for _, x in ipairs(s.goals or s.objetivos or {}) do o[#o + 1] = tostring(x.type or x.tipo) .. ":" .. tostring(x.quest or x.q or x.id or x.mision) end end
    print("CALMA", table.concat(o, " "))
end
PRUEBA_FIN("x")
