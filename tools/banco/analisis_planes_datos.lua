-- banco: BANCO_FIEL=1
-- Análisis (no es prueba): datos sueltos para el informe de precisión de los planes.
PRUEBA_AREA("analisis planes datos")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, D = Ru.OficiosGuia, Ru.OficiosDatos

local function lugares(ref)
  local l = {}
  for _, p in ipairs(AD.Lugares(ref) or {}) do l[#l + 1] = tostring(p.map) .. "(" .. math.floor(p.x or 0) .. "," .. math.floor(p.y or 0) .. ")" end
  return #l .. ":" .. table.concat(l, " ", 1, math.min(#l, 4))
end
local function mundo(ref)
  local l = {}
  for _, p in ipairs(AD.Mundo(ref) or {}) do l[#l + 1] = "c" .. tostring(p.c) end
  return table.concat(l, " ", 1, math.min(#l, 4))
end

PASO("rangos sin lugar y misiones de rango", function()
  REVISA(AD.Cargar() and AD.CargarObjetos(), "datos")
  for _, linea in ipairs({ 333, 129, 185, 171 }) do
    local o = AD.Oficio(linea)
    for r = 1, 4 do
      local l = {}
      for _, npc in ipairs(o and o.rangos[r] or {}) do
        local i = AD.Info(npc)
        l[#l + 1] = npc .. "[" .. tostring(i and i.lado or "-") .. "]{" .. lugares(npc) .. "|" .. mundo(npc) .. "}"
      end
      print(("AP OFICIO %d rango %d libro=%s instructores=%s"):format(linea, r, tostring(o and o.libros[r]), table.concat(l, " ")))
    end
  end
  for _, q in ipairs({ 6610, 6622, 6624, 6607, 6608, 6609 }) do
    local m = AD.Mision(q)
    if m then
      local ob = {}
      for k = 1, #(m.objetivos or {}) - 1, 3 do ob[#ob + 1] = m.objetivos[k] .. ":" .. m.objetivos[k + 1] .. "x" .. tostring(m.objetivos[k + 2]) end
      print(("AP MISION %d lado=%s inicio=%s(%s) fin=%s min=%s oficio=%s hechizo=%s razas=%s objetivos=%s"):format(q, tostring(AD.Lado and AD.Lado(q)),
        table.concat(m.inicio or {}, ","), m.inicio and m.inicio[1] and lugares(m.inicio[1]) or "-", table.concat(m.fin or {}, ","), tostring(m.min),
        m.oficio and table.concat(m.oficio, ":") or "-", tostring(m.hechizo), tostring(m.razas), table.concat(ob, " ")))
    else
      print("AP MISION " .. q .. " no está")
    end
  end
  -- Lo que pesa la piedra arcana y la barra de arcanita para el optimizador
  local Cr = Ru.OficiosCrear
  local ctx = Of.Ctx(164)
  for _, id in ipairs({ 12363, 12360, 12359, 12799, 7910, 12364, 13422, 13760, 13888, 4603, 15422, 15408, 8171, 15409, 16204, 11175, 14047 }) do
    local fd = AD.FuentesDe(id)
    local obj = {}
    for _, x in ipairs(fd and fd.obj or {}) do obj[#obj + 1] = x.id .. ":" .. tostring(x.pct) end
    local pn = {}
    for _, x in ipairs(fd and fd.pnj or {}) do pn[#pn + 1] = x.id .. ":" .. tostring(x.pct) end
    print(("AP PESO %d = %s | obj=[%s] pnj=[%s] fabrica=%s pesca=%d"):format(id, tostring(ctx and ctx.peso[id]), table.concat(obj, " ", 1, math.min(#obj, 4)),
      table.concat(pn, " ", 1, math.min(#pn, 4)), fd and fd.fabrica and table.concat(fd.fabrica, ",") or "-", fd and #(fd.pesca or {}) or 0))
  end
end)

PRUEBA_FIN()
