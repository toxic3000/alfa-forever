-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.6 (9): lo que conviene llevar, con lo que ya tienes y el camino a quien lo vende.
--
-- «Conviene llevar: Pociones de salud, Vendas» no decía cuántas llevas ni dónde conseguirlas, y contaba pociones de más nivel.
--   L1  dice cuántas quiere y cuántas llevas de cada cosa
--   L2  una poción que pide más nivel que el tuyo no cuenta
--   L3  «Llévame» pone la flecha a un vendedor de los datos de Alfa, con la poción de tu nivel; nada se carga antes del clic
--   L4  si nadie vende lo que falta (vendas), abre cómo conseguirlo; en combate no hace nada
--   L5  los remedios solo si los consejos de los jefes de ESA mazmorra hablan de veneno o enfermedad
--   L6  de guerrero, pícaro y curandero, de los dos bandos y de nivel 10 a 60: «Llévame» siempre acaba en alguien que está
--       ahí cualquier día (ni dentro de una instancia ni solo en una feria); si la de tu nivel no la vende nadie, la anterior
--   L7  los venenos no los vende nadie que puedas visitar: «Cómo conseguirlo», nunca «Llévame»
dofile("tools/banco/ruta170.lua")
R170.nivel = 39
PRUEBA_AREA("1.9.6 lo que conviene llevar")
local T = R170
T.Poner({ { 691, false } })
local N = T.Entrar()
local MM = NS_OF("Alfa_Mazmorras")
local D, Co, Ct, P = MM.D, MM.Consumibles, MM.Cotejo, MM.P
local AD = AlfaDatos
local SM = "scarlet-monastery-library"
local LLEVO, PIDE = {}, { [13446] = 45, [3928] = 35, [1710] = 21, [929] = 12, [858] = 3 }
local gc, gi = C_Item.GetItemCount, C_Item.GetItemInfo
local cuenta = function(id) return LLEVO[tonumber(id)] or 0 end
C_Item.GetItemCount = cuenta
GetItemCount = cuenta
C_Item.GetItemInfo = function(x, ...)
  local id = tonumber(x)
  if PIDE[id] then return "Poción " .. id, "item:" .. id, 1, PIDE[id] + 10, PIDE[id], "Consumible", "Poción", 5, "", 134830 end
  return gi(x, ...)
end
local function fila() for _, x in ipairs(Ct.Lista(SM)) do if x.clave == "consumibles" then return x end end end

PASO("L1: cuántas llevas de cada cosa", function()
  LLEVO[3928], LLEVO[8544] = 1, 4
  local f = fila()
  if not REVISA(f, "no hay renglón de lo que conviene llevar") then return end
  print("   " .. f.texto)
  REVISA(f.texto:find("Pociones de salud (llevas 1 de 3)", 1, true), "no dice las pociones que ya llevas: " .. f.texto)
  REVISA(f.texto:find("Vendas (llevas 4 de 10)", 1, true), "no dice las vendas que ya llevas: " .. f.texto)
end)

PASO("L2: la que no puedes tomar no cuenta", function()
  LLEVO[3928], LLEVO[13446], LLEVO[8544] = nil, 5, 10
  local f = fila()
  REVISA(f and not f.hecho and f.texto:find("Pociones de salud (3)", 1, true), "a nivel 39 le bastan pociones de nivel 45: " .. tostring(f and f.texto))
end)

PASO("L3: «Llévame» a quien la vende", function()
  LLEVO[13446] = nil
  local f = fila()
  if not REVISA(f and f.accion and f.accion.texto == "Llévame", "no ofrece llevarte: " .. tostring(f and f.accion and f.accion.texto)) then return end
  local g, vc = D.Guiar, AD.VendedorCercano
  local punto, etiqueta, pidio, de
  D.Guiar = function(p, e, ...) punto, etiqueta = p, e return g(p, e, ...) end
  AD.VendedorCercano = function(id, ...) if PIDE[id] then local tb = debug.traceback() if not pidio and not tb:find("Comida.lua", 1, true) then pidio, de = id, tb end end return vc(id, ...) end
  fila()
  REVISA(pidio == nil, "buscó vendedores solo por pintar el renglón: " .. tostring(de))
  f.accion.alClic()
  T.Cuadros(nil, 1, 30)
  D.Guiar, AD.VendedorCercano = g, vc
  print("   " .. tostring(etiqueta) .. " en " .. tostring(punto and punto.map))
  REVISA(pidio == 3928, "a nivel 39 buscó la poción " .. tostring(pidio))
  if not REVISA(punto and punto.map and punto.x and punto.y, "no puso la flecha a nadie") then return end
  local vende
  for _, v in ipairs(AD.VendedoresDe(3928)) do
    local ref = type(v) == "table" and (v.ref or v.id or v[1]) or v
    local c = AD.VendedorCercano(3928)
    if c and (ref == c.ref) then vende = true end
  end
  REVISA(vende, "a quien te lleva no vende esa poción en los datos")
end)

PASO("L4: lo que nadie vende, cómo conseguirlo; en combate, nada", function()
  LLEVO[3928], LLEVO[8544] = 5, nil
  local f = fila()
  if not REVISA(f and f.accion and f.accion.texto == "Cómo conseguirlo", "las vendas no las vende nadie y ofrece " .. tostring(f and f.accion and f.accion.texto)) then return end
  local R, id, n = AlfaRuta.Conseguir, nil, nil
  AlfaRuta.Conseguir = function(a, b) id, n = a, b end
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  f.accion.alClic()
  REVISA(id == nil, "en combate se puso a buscar")
  InCombatLockdown = icl
  f.accion.alClic()
  AlfaRuta.Conseguir = R
  REVISA(id == 8544 and n == 10, "a nivel 39 pide " .. tostring(n) .. " de " .. tostring(id))
end)

PASO("L5: remedios solo con respaldo", function()
  if not Co.Comprar then return REVISA(false, "no hay camino a lo que falta") end
  local peligro = { veneno = 0, enfermedad = 0, nada = 0 }
  for _, d in ipairs(D.Lista()) do
    if d.kind == "dungeon" then
      local p = Co.Peligros(d.key)
      local claves = {}
      for _, r in ipairs(Co.Recomendados(d.key)) do claves[r.clave] = true end
      REVISA((claves.antidoto ~= nil) == (p.veneno and true or false), d.key .. ": antídoto sin respaldo o respaldo sin antídoto")
      REVISA((claves.enfermedad ~= nil) == (p.enfermedad and true or false), d.key .. ": remedio sin respaldo o respaldo sin remedio")
      if p.veneno then peligro.veneno = peligro.veneno + 1 elseif p.enfermedad then peligro.enfermedad = peligro.enfermedad + 1 else peligro.nada = peligro.nada + 1 end
    end
  end
  print(string.format("   veneno %d, enfermedad %d, ninguno %d", peligro.veneno, peligro.enfermedad, peligro.nada))
  REVISA(peligro.nada > 0 and peligro.veneno > 0, "todas o ninguna piden remedios")
end)

PASO("L6: siempre a alguien que está ahí", function()
  if not Co.Comprar then return REVISA(false, "no hay camino a lo que falta") end
  LLEVO = {}
  local uf, g = UnitFactionGroup, P.Llevame
  local recs, clave = Co.Recomendados, nil
  Co.Recomendados = function() return { { clave = clave, texto = clave, tienes = 0, quiere = 3, ok = false } } end
  local punto
  P.Llevame = function(v) punto = v return true end
  local R = AlfaRuta.Conseguir
  AlfaRuta.Conseguir = function() end
  local FERIANTE = 14847 -- (vende pociones, y solo está mientras dura la Feria de la Luna Negra)
  REVISA(AD.EsDeFiesta(FERIANTE) and #AD.Lugares(FERIANTE) > 0, "los datos ya no traen a quien solo vende en la feria: la prueba no prueba nada")
  local malas, n = {}, 0
  for _, bando in ipairs({ "Alliance", "Horde" }) do
    UnitFactionGroup = function() return bando, bando end
    for _, sitio in ipairs({ { 1417, 0.506, 0.450 }, { bando == "Horde" and 1412 or 1429, 0.45, 0.60 } }) do
      T.Ir(sitio[1], sitio[2], sitio[3])
      for _, c in ipairs({ "salud", "mana" }) do
        clave = c
        for nivel = 10, 60 do
          T.nivel, punto = nivel, nil
          local que, _, id = Co.Comprar(SM)
          n = n + 1
          local feria
          for _, l in ipairs(punto and AD.Lugares(FERIANTE) or {}) do
            if l.map == punto.map and math.abs(l.x - punto.x) < 0.01 and math.abs(l.y - punto.y) < 0.01 then feria = true end
          end
          local dentro = punto and not (C_Map.GetMapInfo(punto.map) or {}).name
          if que ~= "vendedor" or not punto or feria or dentro then
            malas[#malas + 1] = ("%s %s nivel %d desde %d: %s %s%s"):format(bando, c, nivel, sitio[1], tostring(que), tostring(id), feria and " (la feria)" or "")
          end
        end
      end
    end
  end
  print(("   %d casos, %d mal"):format(n, #malas))
  REVISA(#malas == 0, (malas[1] or "") .. " | " .. tostring(malas[#malas]))
  -- la de tu nivel si alguien la vende; si no, la anterior que sí
  UnitFactionGroup = uf
  T.Ir(1417, 0.506, 0.450)
  for _, x in ipairs({ { "salud", 39, 3928 }, { "salud", 46, 3928 }, { "mana", 39, 6149 }, { "mana", 45, 6149 }, { "mana", 58, 6149 } }) do
    clave, T.nivel = x[1], x[2]
    local que, _, id = Co.Comprar(SM)
    REVISA(que == "vendedor" and id == x[3], ("a nivel %d, de %s: %s %s; debía ser %d"):format(x[2], x[1], tostring(que), tostring(id), x[3]))
  end
  T.nivel, P.Llevame, AlfaRuta.Conseguir, Co.Recomendados = 39, g, R, recs
end)

PASO("L7: los venenos, cómo conseguirlos", function()
  LLEVO, PIDE[8544] = {}, 0 -- (el banco inventa un nivel para las vendas)
  local uc = UnitClass
  UnitClass = function(u) if u == nil or u == "player" then return "Pícaro", "ROGUE", 4 end return uc(u) end
  C_Item.GetItemCount = function(id) id = tonumber(id) return (id == 3928 or id == 8544) and 20 or 0 end
  GetItemCount = C_Item.GetItemCount
  local f = fila()
  if REVISA(f and f.texto:find("Venenos", 1, true), "a un pícaro sin venenos no se lo dice: " .. tostring(f and f.texto)) then
    REVISA(f.accion and f.accion.texto == "Cómo conseguirlo", "ofrece llevarte a quien vende venenos, y no hay a quién: " .. tostring(f.accion and f.accion.texto))
    local R, id = AlfaRuta.Conseguir, nil
    AlfaRuta.Conseguir = function(a) id = a end
    f.accion.alClic()
    AlfaRuta.Conseguir = R
    print("   " .. f.texto)
    REVISA(id == 6950, "a nivel 39 pide el veneno " .. tostring(id))
  end
  UnitClass, C_Item.GetItemCount, GetItemCount = uc, cuenta, cuenta
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
