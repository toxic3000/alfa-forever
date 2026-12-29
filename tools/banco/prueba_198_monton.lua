-- Prueba de la 1.9.8 (2): lo que no paga la subasta, al comerciante.
--
-- Una de cada tres ventas dejó menos de 5 de plata: el consejo miraba cada unidad y nunca el montón.
--   M1 el mínimo: 5 de plata a nivel 39, y sube o baja con el nivel
--   M2 el consejo del montón: a la subasta, al comerciante o «junta N»; y juntando N, ya paga
--   M3 lo dicen igual la tarjeta, «Separar», la página y el cuadro del objeto; la cuenta única (M.Valor) no cambia
--   M4 KPI: con 248 ventas de verdad (cuántas y cuánto dejaron, sin nombres), las de menos de 5 de plata pasan de 36 % a
--      menos de 10 % y el oro total no baja más de 3 %, pague lo que pague el comerciante (de 10 a 80 % de la subasta)
PRUEBA_AREA("1.9.8 el montón")
dofile("tools/banco/subasta198.lua")
JUGADOR({ bando = "Horda", raza = "Orc", clase = "WARRIOR", nivel = 39 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Co, Bo = NS_OF("Alfa_Comercio"), NS_OF("Alfa_Bolsas")
if not REVISA(type(Co.ConsejoMonton) == "function", "el consejo no mira el montón: manda a subastar aunque deje unos cobres") then return PRUEBA_FIN() end
local function consejo(id, n) return Co.ConsejoMonton(Co.Consejo(id), n) end

PASO("M1: el mínimo va con tu nivel", function()
  REVISA(Co.MinimoSubasta() == 500, "a nivel 39 no son 5 de plata: " .. Co.MinimoSubasta())
  REVISA(Co.MinimoSubasta(10) < 200 and Co.MinimoSubasta(60) > 700, "no sube ni baja con el nivel")
end)

PASO("M2: subasta, comerciante o junta más", function()
  S198.Precio(4306, 200) -- deja 190; el comerciante, 150: 40 de más cada uno, 13 para llegar a 5 de plata
  local c = consejo(4306, 20)
  REVISA(c.mejor == "subastar", "con 20 sí pagaba y dice " .. c.mejor)
  c = consejo(4306, 5)
  REVISA(c.mejor == "guardar" and c.junta == 13, "con 5 no dice que juntes 13: " .. c.mejor .. " " .. tostring(c.junta))
  REVISA(c.motivo:find("Junta 13", 1, true), "no dice cuántos: " .. tostring(c.motivo))
  REVISA(consejo(4306, 13).mejor == "subastar" and consejo(4306, 12).mejor == "guardar", "juntar los que dice no lo vuelve rentable")
  S198.Precio(2589, 20) -- deja 19 contra 13: ni una pila de 20 llega
  c = consejo(2589, 12)
  REVISA(c.mejor == "vender" and c.valor == 13 and c.poco == 72, "lo que ni en pila paga no va al comerciante: " .. c.mejor)
  S198.Precio(5000, 300) -- no se apila: 185 de más
  REVISA(consejo(5000, 1).mejor == "vender", "una pieza suelta que deja 2 de plata sigue yendo a la subasta")
  S198.OBJ[5002] = { "Perla rara", 0, 7, 1, 1 }
  S198.Precio(5002, 200)
  REVISA(consejo(5002, 1).mejor == "subastar", "lo que el comerciante no compra se quedó sin salida")
  REVISA(Co.Consejo(4306).mejor == "subastar" and Co.Valor(4306).donde == "subasta", "cambió la cuenta única")
end)

PASO("M3: todos dicen lo mismo", function()
  S198.Bolsas({ { 4306, 5 }, { 2589, 12 }, { 5000, 1 }, { 2838, 20 } })
  S198.Precio(2838, 300)
  Bo.Sugerencias.Invalidar()
  TIEMPO(2)
  local Sp = Bo.Separar
  REVISA(Sp.Clase(2838) == "subasta", "«Separar» ya no marca lo que sí paga")
  REVISA(Sp.Clase(2589) == "vendedor", "«Separar» manda el lino a: " .. tostring(Sp.Clase(2589)))
  REVISA(Sp.Clase(4306) == nil, "«Separar» marca lo que conviene juntar: " .. tostring(Sp.Clase(4306)))
  local r = Co.AlVender.Reparto()
  REVISA(r.subasta.n == 1 and r.subasta.ids[2838], "la tarjeta manda a la subasta " .. r.subasta.n .. " cosas")
  REVISA(r.comerciante.ids[2589], "la tarjeta no manda el lino al comerciante")
  local d = Co.AlVender.Tarjeta("comerciante", r)
  print("PRUEBA: " .. d.texto)
  REVISA(d.texto:find("Junta más antes de publicar: Paño de seda (hasta 13)", 1, true), "la tarjeta no dice qué juntar")
  local cuadro = Co.LineaCuadro(Co.ConsejoMonton(Co.Consejo(4306), Co.CuantosLlevas(4306)))
  REVISA(cuadro:find("Junta 13", 1, true), "el cuadro del objeto dice otra cosa: " .. cuadro)
end)

PASO("M4: con sus 248 ventas", function()
  -- objeto:cuántos:cobre, en su orden (de su partida, sin nombres)
  local V = dofile("tools/banco/ventas198.lua")
  local base, chicas = 0, 0
  for _, v in ipairs(V) do base, chicas = base + v[3], chicas + (v[3] < 500 and 1 or 0) end
  print(string.format("MEDIDA ANTES %d ventas, %.0f %% de menos de 5 de plata", #V, chicas / #V * 100))
  local apila = {}
  for _, v in ipairs(V) do if v[2] > 1 then apila[v[1]] = true end end
  for _, parte in ipairs({ 0.1, 0.25, 0.5, 0.8 }) do
    local junto, ultimo, oro, ventas, malas = {}, {}, 0, 0, 0
    for _, v in ipairs(V) do
      local id, q, u = v[1], v[2], v[3] / v[2]
      junto[id] = (junto[id] or 0) + q
      ultimo[id] = u * parte
      local c = Co.ConsejoMonton({ mejor = "subastar", valor = u, venta = u * parte, info = { pila = apila[id] and 20 or 1 } }, junto[id])
      if c.mejor ~= "guardar" then
        local x = c.valor * junto[id]
        oro = oro + x
        if c.mejor == "subastar" then ventas, malas = ventas + 1, malas + (x < 500 and 1 or 0) end
        junto[id] = 0
      end
    end
    for id, n in pairs(junto) do oro = oro + n * ultimo[id] end -- (lo que quedó sin juntar, al comerciante: lo peor que puede pasar)
    local baja = (1 - oro / base) * 100
    print(string.format("MEDIDA si el comerciante paga el %.0f %%: %d ventas, %.0f %% chicas, el oro baja %.2f %%", parte * 100, ventas, malas / ventas * 100, baja))
    REVISA(malas / ventas < 0.10, "siguen siendo muchas las ventas chicas")
    REVISA(baja <= 3, "el oro total baja más de 3 %")
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
