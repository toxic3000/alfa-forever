-- banco: BANCO_FIEL=1
-- Análisis de la 1.8.4 (datos): qué paquetes a pedido carga Alfa solo (sin que abras nada) y quién los pide.
PRUEBA_AREA("1.8.4 paquetes")
local reloj = os.clock
local base = reloj()
debugprofilestop = function() return (reloj() - base) * 1000 end
local lista = {}
local CA = C_AddOns
local carga = CA.LoadAddOn
local function mirar(n, ...)
  local antes = LOADED[n]
  local t = reloj()
  local a, b = carga(n, ...)
  if not antes and LOADED[n] and tostring(n):sub(1, 4) == "Alfa" then
    local pila = debug.traceback("", 2):gsub("\n%s+", " < "):gsub("%[C%]: in function[^<]*", "")
    lista[#lista + 1] = { n, (reloj() - t) * 1000, pila:sub(1, 400) }
  end
  return a, b
end
CA.LoadAddOn = mirar
LoadAddOn = mirar
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local function cuadros(n) for _ = 1, n do CUADRO_JUEGO(1 / 60) end end
print("== tras entrar")
CUADROS_JUEGO(60, 60)
for _, x in ipairs(lista) do print(string.format("  %-28s %6.1f ms  %s", x[1], x[2], x[3])) end
lista = {}
print("== 10 min quieto")
for _ = 1, 40 do TIEMPO(15) CUADROS_JUEGO(2, 60) end
for _, x in ipairs(lista) do print(string.format("  %-28s %6.1f ms  %s", x[1], x[2], x[3])) end
PRUEBA_FIN()
