-- Análisis (1.7.2, puntos 28 y 29): cuántas filas, de prueba, sin decir nada.
PRUEBA_AREA("1.7.2 análisis enciclopedia")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local AD = AlfaDatos
PASO("contar", function()
  E.V.Abrir({ tipo = "objeto" })
  for _ = 1, 4000 do if E.Cat.Listo("objeto") and E.Cat.Listo("montura") and E.Cat.Listo("mascota") and E.Cat.Listo("pnj") and E.Cat.Listo("mision") then break end RUN_TIMERS(1) end
  local c = E.Cat.Col("objeto")
  local n, r, sinMarca, conOrigen, sinNada, b = 0, 0, 0, 0, 0, { 0, 0, 0, 0 }
  local desconocidos = {}
  for i = 1, c.n do
    local id = c.id[i]
    if c.q[i] >= 20 then
      n = n + 1
      local rec = E.Base.Item(id)
      if #rec.sources > 0 then conOrigen = conOrigen + 1 if conOrigen < 10 then print("con fuente y sin marca", id, rec.sources[1].type) end end
      local f = E.F.Objeto(id)
      local hay = false
      for _, s in ipairs(f.secciones) do if s.clave == "origen" then hay = true end end
      if not hay then sinNada = sinNada + 1 if sinNada < 10 then print("calla", id) end end
      if E.SabidoAparte then local _, st = E.Cat.Calidad(c, i) if st then r = r + 1 desconocidos[#desconocidos+1]=id end end
    end
    local req = c.req[i] or 0
    local m = (req <= 1 and 2) or (math.abs(req - 30) <= 5 and 1) or 3
    if c.q[i] >= 10 then m = 4 end
    b[m] = b[m] + 1
  end
  print("filas", c.n, "sin fuentes", n, "de verdad no se sabe", r, "con rec.sources", conOrigen, "ficha que calla", sinNada)
  print("montones a nivel 30", b[1], b[2], b[3], b[4])
  print("pnj", E.Cat.Total("pnj"), "mision", E.Cat.Total("mision"), "montura", E.Cat.Total("montura"), "mascota", E.Cat.Total("mascota"))
  print("muestra", table.concat(desconocidos, " ", 1, 60))
end)
PRUEBA_FIN()
