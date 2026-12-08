-- banco: BANCO_FIEL=1
-- Retrospectiva 1.5.9 (calma): de las recetas de un oficio que todavía dan puntos, cuáles se pueden hacer con
-- criaturas de tu nivel (hasta tu nivel + 2, sin élites), comprando o pescando; y cuáles eligió la guía. Solo mide.
-- CALMA_LINEA, CALMA_RANGO, CALMA_TOPE, CALMA_NIVEL (35)
PRUEBA_AREA("calma recetas")
local LINEA = tonumber(os.getenv("CALMA_LINEA")) or 185
local RANGO, TOPE = tonumber(os.getenv("CALMA_RANGO")) or 225, tonumber(os.getenv("CALMA_TOPE")) or 300
local NIVEL = tonumber(os.getenv("CALMA_NIVEL")) or 35
JUGADOR_TOXIC()
UnitLevel = function() return NIVEL end
local HAB = { [185] = { 225, 225 }, [356] = { 225, 225 }, [129] = { 225, 300 }, [186] = { 122, 150 }, [164] = { 51, 75 } }
HAB[LINEA] = { RANGO, TOPE }
C_SkillInfo = C_SkillInfo or {}
C_SkillInfo.GetSkillLineInfoByID = function(id) local h = HAB[id] if not h then return nil end return { rank = h[1], maxRank = h[2], isHeader = false, name = "L" .. id } end
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
ENTRAR_FIEL({ asentado = true })
if FIEL_POSICION then FIEL_POSICION(0, -3795, -836) end
local N, AD = AlfaNucleo, AlfaDatos
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
local Mu = rawget(_G, "AlfaMundo")
AD.Cargar() AD.CargarObjetos()
local function zona(c, wx, wy) local map = select(1, AD.EnMapa(c, wx, wy)) if not map then return "?" end local lo, hi if Mu and Mu.NivelesZona then lo, hi = Mu.NivelesZona(map) end return ("%s(%s-%s)"):format(tostring(map), tostring(lo), tostring(hi)) end
local function primerLugar(id) local p = AD.Mundo(id)[1] return p and zona(p.c, p.wx, p.wy) or "sin lugar" end
local lado = "A"
local function opciones(item)
  local f = AD.FuentesTodas(item)
  if not f then return nil, "sin fuente" end
  for _, v in ipairs(f.vende or {}) do local i = AD.Info(v) if i and i.lado ~= "H" and AD.Mundo(v)[1] then return 0, "se compra en " .. primerLugar(v) end end
  local mejor, txt
  for _, p in ipairs(f.pnj or {}) do
    local i = AD.Info(p.id)
    if i and (i.rango or 0) == 0 and (p.pct or 0) >= 10 and i.lado ~= lado and AD.Mundo(p.id)[1] and (i.nivelMin or 0) > 0 then
      if not mejor or i.nivelMin < mejor then mejor = i.nivelMin txt = ("criatura %d nivel %d-%d, %d%%, en %s"):format(p.id, i.nivelMin, i.nivelMax, p.pct, primerLugar(p.id)) end
    end
  end
  for _, o in ipairs(f.obj or {}) do if (o.pct or 0) >= 50 and AD.Mundo(-o.id)[1] then local t = "objeto del mundo " .. o.id .. " en " .. primerLugar(-o.id) if not mejor then mejor, txt = 1, t end end end
  if #(f.pesca or {}) > 0 then
    local pl
    for _, x in ipairs(f.pesca) do local z = AD.Pesca(x.area) local pide = z and (z.pide or z.nivel) or 0 if pide <= 225 and (x.pct or 0) >= 10 then pl = (pl and pl .. " " or "") .. x.area .. "@" .. x.pct .. "%" end end
    if pl then txt = (txt and (txt .. " · ") or "") .. "se pesca (áreas " .. pl:sub(1, 80) .. ")" mejor = mejor or -1 end
  end
  return mejor, txt or ((f.dentro and f.dentro[1]) and "dentro de otra cosa" or "subasta o botín raro")
end
local def, ctx = Of.Armar(LINEA)
local elegidas = {}
for _, s in ipairs(def.steps) do for _, g in ipairs(s.goals or {}) do if g.t == "craft" and g.spell and g.untilSkill and g.untilSkill > RANGO then elegidas[g.spell] = g.untilSkill end end end
for _, r in ipairs(ctx.recetas or {}) do
  if (r.grey or 0) > RANGO then
    local peor, lin = -2, {}
    for _, x in ipairs(r.reagents or {}) do
      local n, t = opciones(x.item)
      if n == nil then peor = 99 elseif n > peor then peor = n end
      lin[#lin + 1] = ("%dx%d: %s"):format(x.item, x.count or 1, tostring(t))
    end
    local ok = peor <= NIVEL + 2
    print(("%s receta %d -> %s · amarillo hasta %s, gris %s · desde %s · %s%s"):format(ok and "BIEN " or "ALTA ", r.spell, tostring(r.item), tostring(r.yellow), tostring(r.grey), tostring(r.desde), tostring(r.como), elegidas[r.spell] and ("  <<< la eligió la guía hasta " .. elegidas[r.spell]) or ""))
    print("       " .. table.concat(lin, " || "))
    -- quién vende la receta
    local l = {}
    for k, v in pairs(r) do if (k == "libro" or k == "book" or k == "itemReceta") then l[#l + 1] = tostring(v) end end
    local lib = tonumber(r.libro or r.recipe or r.book)
    if lib then local vs = AD.VendedoresDe(lib) local o = {} for _, v in ipairs(vs) do local i = AD.Info(v) if i and i.lado ~= "H" then o[#o + 1] = v .. " " .. primerLugar(v) end end print("       receta en: " .. table.concat(o, ", ")) end
  end
end
PRUEBA_FIN()
