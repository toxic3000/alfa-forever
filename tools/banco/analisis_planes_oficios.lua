-- banco: BANCO_FIEL=1
-- Análisis (no es prueba): las 11 guías de oficio de Alfa, por facción. De cada una:
-- cómo se aprende cada rango (instructor, libro, misión), y de cada material de cada
-- tramo: de dónde dice que sale, si la meta tiene lugar para la flecha, si solo se pesca,
-- y si la lista de vendedores salió recortada. Solo mide e imprime.
PRUEBA_AREA("analisis planes oficios")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local AD = AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of, D, Cr = Ru.OficiosGuia, Ru.OficiosDatos, Ru.OficiosCrear
local Cl = N.Cliente

local FAC = os.getenv("AP_FAC") or "A"
if FAC == "A" then
  UnitFactionGroup = function() return "Alliance", "Alianza" end
  UnitRace = function() return "Humano", "Human", 1 end
else
  UnitFactionGroup = function() return "Horde", "Horda" end
  UnitRace = function() return "Orco", "Orc", 2 end
end
UnitLevel = function() return tonumber(os.getenv("AP_NIVEL") or "40") end
local HAB = {}
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id)
  local h = HAB[id]
  if not h then return nil end
  return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id }
end
if FIEL_POSICION_MAPA then
  if FAC == "A" then FIEL_POSICION_MAPA(1453, 0.62, 0.62) else FIEL_POSICION_MAPA(1454, 0.52, 0.72) end
end

local function cont(mapa)
  local c = Cl.MapaAMundo and Cl.MapaAMundo(mapa, 50, 50)
  return c
end

PASO("datos", function() REVISA(AD.Cargar() and AD.CargarObjetos(), "datos") end)

local resumen = { sinLugar = 0, conLugar = 0, soloPesca = 0, recortado = 0, mats = 0 }
PASO("las 11 guías", function()
  local pc = Cl.PosicionJugador()
  print("AP FACCION " .. FAC .. " continente " .. tostring(pc))
  for _, linea in ipairs(D.ORDEN) do
    for k in pairs(HAB) do HAB[k] = nil end
    HAB[linea] = { 1, 75 }
    local def, ctx = Of.Armar(linea)
    if not def then
      print("AP OFICIO " .. linea .. " NO SE ARMÓ " .. tostring(ctx))
    else
      print(("AP OFICIO %d %s pasos=%d modo=%s"):format(linea, D.OFICIOS[linea].clave, #def.steps, tostring(ctx.costoModo)))
      for r = 1, 4 do
        local t = ctx.trenes[r]
        local donde = "-"
        if t and type(t.candidates) == "table" then
          local cs = {}
          for _, c in ipairs(t.candidates) do cs[c.map] = (cs[c.map] or 0) + 1 end
          local l = {}
          for m, n in pairs(cs) do l[#l + 1] = m .. (cont(m) == pc and "" or "*") end
          table.sort(l)
          donde = table.concat(l, ",")
        end
        print(("AP   RANGO %d %s npc=%s item=%s quest=%s mapas=%s"):format(r, t and t.t or "NADA", tostring(t and t.npc), tostring(t and t.item),
          tostring(t and t.quest), donde))
      end
      -- Los pasos con su tramo, y cada meta de juntar/comprar con lugar o no.
      for _, s in ipairs(def.steps) do
        local lineas = {}
        for _, g in ipairs(s.goals or {}) do
          if g.t == "collect" or g.t == "buy" then
            local item = g.item
            local f = AD.Fuentes(item)
            local fd = AD.FuentesDe(item)
            local lugar = (g.map and g.x) or (type(g.candidates) == "table" and #g.candidates > 0)
            local motor = f and (#(f.pnj or {}) + #(f.obj or {}) + #(f.vende or {})) > 0
            local soloPesca = fd and #(fd.pnj or {}) == 0 and #(fd.obj or {}) == 0 and #(fd.vende or {}) == 0 and #(fd.pesca or {}) > 0
            local recorte = fd and #(fd.vende or {}) >= 15 and f and #(f.vende or {}) > #(fd.vende or {})
            local fab = fd and fd.fabrica and #fd.fabrica > 0
            local etiqueta = (lugar and "LUGAR") or (motor and "motor") or "SIN-LUGAR"
            if s.title and s.title:find("materiales") then
              resumen.mats = resumen.mats + 1
              if lugar or motor then resumen.conLugar = resumen.conLugar + 1 else resumen.sinLugar = resumen.sinLugar + 1 end
              if soloPesca then resumen.soloPesca = resumen.soloPesca + 1 end
              if recorte then resumen.recortado = resumen.recortado + 1 end
            end
            lineas[#lineas + 1] = ("%s %d x%s %s%s%s%s"):format(g.t, item, tostring(g.count), etiqueta, soloPesca and " PESCA" or "",
              recorte and (" RECORTE(" .. #fd.vende .. "/" .. #f.vende .. ")") or "", fab and " FABRICABLE" or "")
          end
        end
        if #lineas > 0 then
          print(("AP   [%s] %s :: %s"):format(tostring(s.section), tostring(s.title), table.concat(lineas, " | ")))
        end
      end
    end
  end
  print(("AP RESUMEN %s: metas de materiales %d, con lugar %d, sin lugar %d, solo se pescan %d, vendedores recortados %d"):format(FAC,
    resumen.mats, resumen.conLugar, resumen.sinLugar, resumen.soloPesca, resumen.recortado))
end)

PRUEBA_FIN()
