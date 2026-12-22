-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.9.1 (26): abrir la ficha de un personaje o de un objeto. Cuenta real, PC lenta (todo cuesta x2).
--
-- Buscar lo suyo, armar los renglones y acomodarlos iba en un cuadro (36 ms un personaje y 31 un objeto en una PC normal;
-- hasta 95-100 ms en una lenta), y abrirla desde fuera volvía a medir la ficha de antes. Con la ventana ya abierta, ningún
-- cuadro pasa del tope; y al acabar está completa, elegida en su lista, y sin quedar a medias si abres otra enseguida.
PRUEBA_AREA("1.9.1 ficha")
dofile("tools/banco/lento.lua")
JUGADOR_TOXIC()
LENTO.Instalar()
ENTRAR_FIEL({ asentado = true })
local TOPE = 15 * LENTO.factor -- (la meta, 16 ms en una PC normal)
local M = NS_OF("Alfa_Enciclopedia")
local V = M.V
local function lf() return V.ui.lf end
CUADROS_JUEGO(1, 60)
V.Abrir({ kind = "pnj", id = 11520 }) -- (la primera arma la ventana y carga los datos: aparte)
for _ = 1, 20 do CUADROS_JUEGO(1, 30) end
V.Abrir({ kind = "objeto", id = 159 })
CUADROS_JUEGO(3, 30)

local function abrir(kind, id)
  LENTO.Reiniciar()
  LENTO.EnCuadro("abrir " .. kind .. " " .. id, V.Abrir, { kind = kind, id = id })
  CUADROS_JUEGO(1, 60)
  return LENTO.Peor(0)
end
local function completa(kind, id, que)
  local f = V.est.ficha
  REVISA(f and f.id == id and V.est.actual.id == id, que .. ": la ficha no es la que se abrió: " .. tostring(f and f.id))
  if not f then return end
  local pila = lf().FichaPila
  REVISA((pila:GetAlpha() or 1) == 1 and lf().FichaDesp:IsShown(), que .. ": la ficha quedó escondida")
  REVISA((pila:GetHeight() or 0) > 60, que .. ": la ficha quedó sin acomodar")
  if not V.B then return end
  local n = 0
  for _, b in ipairs(V.B.secciones) do if b:IsShown() then n = n + 1 end end
  REVISA(n == #f.secciones and n > 0, que .. ": se ven " .. n .. " secciones de " .. #f.secciones)
end

PASO("cada ficha, por partes y completa", function()
  for _, x in ipairs({ { "pnj", 448 }, { "objeto", 2589 }, { "pnj", 11520 }, { "objeto", 2835 }, { "objeto", 2589 }, { "mision", 783 } }) do
    local ms, que = abrir(x[1], x[2])
    print(string.format("MEDIDA 26: ficha %s %d, su cuadro más largo %.0f ms (tope %d, x%d)", x[1], x[2], ms, TOPE, LENTO.factor))
    REVISA(ms <= TOPE, string.format("la ficha de %s %d paró %.0f ms (tope %d): %s", x[1], x[2], ms, TOPE, tostring(que)))
    completa(x[1], x[2], x[1] .. " " .. x[2])
  end
end)
PASO("si abres otra a medio armar, queda la última", function()
  V.Abrir({ kind = "objeto", id = 2835 })
  CUADRO_JUEGO(1 / 60)
  V.Abrir({ kind = "pnj", id = 448 })
  CUADRO_JUEGO(1 / 60)
  V.RehacerFicha()
  CUADROS_JUEGO(1, 60)
  completa("pnj", 448, "la última")
end)
PASO("cerrarla a medias y volver a abrir", function()
  V.Abrir({ kind = "objeto", id = 2835 })
  V.Cerrar()
  CUADROS_JUEGO(0.5, 60)
  V.Abrir({ kind = "objeto", id = 2589 })
  CUADROS_JUEGO(1, 60)
  completa("objeto", 2589, "tras cerrar")
  V.Cerrar()
end)
PRUEBA_FIN()
