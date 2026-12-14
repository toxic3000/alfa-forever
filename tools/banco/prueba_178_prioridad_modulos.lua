-- banco: BANCO_FUENTES=1
-- Prueba de la 1.7.8 (mejora 27): los avisos de los módulos que se saltan el freno dicen por qué.
--
-- K.Aviso no pasa por el freno de repeticiones lo que trae `importante = "siempre"` o `prioridad = 1`
-- (Kit/Ventanas.lua). Toxic: «no para de mandar esa notificación». En los módulos había avisos así
-- que nacen de un clic (Ponerte al día, Restablecer, la ruta de entregas) o de un suceso (fin de la
-- ruta, los ajustes vacíos, te atacan pescando) sin decir nada más. Ahora cada uno dice por qué puede
-- salir: `pedido = true` (responde a tu clic), `suceso`/`sirve` (una vez por suceso) o
-- `repetir = true` (urgente, con su propio freno).
--   1. en el código de los módulos, cada K.Aviso / M.Aviso / Aviso con «siempre» o prioridad 1 lo dice;
--   2. el fin de «Terminar mis misiones» dicho por un aviso sale una sola vez aunque se pida 5 veces.
PRUEBA_AREA("1.7.8 avisos sin freno (módulos)")
PRUEBA_ENTRAR()
local K = AlfaNucleo.Kit

local function modulo(p)
  if p:find("^Alfa_Nucleo/") or p:find("^Alfa/") then return false end
  return p:find("^Alfa_") ~= nil
end
-- El texto de la llamada que empieza en `i` (hasta cerrar su paréntesis)
local function llamada(texto, i)
  local d, j = 0, texto:find("%(", i)
  if not j then return "" end
  for k = j, math.min(#texto, j + 1500) do
    local c = texto:sub(k, k)
    if c == "(" then d = d + 1 elseif c == ")" then d = d - 1 if d == 0 then return texto:sub(i, k) end end
  end
  return texto:sub(i, math.min(#texto, j + 1500))
end

PASO("los avisos con «siempre» o prioridad 1 dicen por qué", function()
  if not REVISA(type(FUENTES_CARGADAS) == "table", "el banco no guardó el código (falta «-- banco: BANCO_FUENTES=1»)") then return end
  local malos, vistos = {}, 0
  for p, texto in pairs(FUENTES_CARGADAS) do
    if modulo(p) then
      local desde = 1
      while true do
        local a = texto:find("%f[%w_%.][%w_%.]*Aviso%s*%(", desde)
        if not a then break end
        desde = a + 5
        local c = llamada(texto, a)
        local sinComentarios = c:gsub("%-%-[^\n]*", "")
        if sinComentarios:find('importante%s*=%s*"siempre"') or sinComentarios:find("prioridad%s*=%s*1%f[^%d]") then
          vistos = vistos + 1
          if not (sinComentarios:find("pedido%s*=%s*true") or sinComentarios:find("suceso%s*=") or sinComentarios:find("sirve%s*=")
            or sinComentarios:find("repetir%s*=%s*true")) then
            local linea = select(2, texto:sub(1, a):gsub("\n", "")) + 1
            malos[#malos + 1] = p .. ":" .. linea
          end
        end
      end
    end
  end
  table.sort(malos)
  print(("PRUEBA: %d avisos de módulos con «siempre» o prioridad 1, %d sin decir por qué"):format(vistos, #malos))
  for _, m in ipairs(malos) do print("SIN FRENO " .. m) end
  REVISA(vistos > 0, "no encontré ningún aviso con «siempre» (¿cambió la forma de llamarlos?)")
  REVISA(#malos == 0, #malos .. " avisos se saltan el freno sin decir por qué: " .. table.concat(malos, ", "))
end)

PASO("el fin de la ruta, dicho por un aviso, sale una vez", function()
  local Ru = NS_OF("Alfa_Rutas")
  if not (Ru and Ru.Aviso) then return end
  local salen = 0
  local aviso0 = K.Aviso
  K.Aviso = function(o) local r = aviso0(o) if r then salen = salen + 1 end return r end
  for _ = 1, 5 do Ru.Aviso("¡Cerraste tu ruta!", "5 misiones", { lobo = "aullando", suceso = "rutas.cerrarFin" }) TIEMPO(1) end
  K.Aviso = aviso0
  REVISA(salen <= 1, "el aviso del fin de la ruta salió " .. salen .. " veces en 5 s")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
