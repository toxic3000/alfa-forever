-- Prueba de la 1.5.0 (paridad con la 1.4.6, docs/notas-1.5.0/paridad-146.md):
-- «Para tu nivel ahora» en Mazmorras. Un orco de nivel 23 en Durotar: la 1.4.6 recomendaba el
-- Castillo de Colmillo Oscuro (mejor a 23); la 1.5.0, las Cuevas de los Lamentos (mejor a 20):
-- con los datos de Alfa sus 6 misiones para recoger sumaban más que tres niveles de distancia.
-- Ahora las misiones solo inclinan la balanza entre las que te quedan a tu nivel (a 2 o menos
-- de su mejor nivel). Y a ningún nivel recomienda una cuyo mejor nivel quede a más de 4 si hay
-- otra más cerca.
-- Falla con HEAD: a nivel 23 sale la de mejor nivel 20.
-- banco: BANCO_FIEL=1
PRUEBA_AREA("1.5.0 mazmorra para tu nivel")
PRUEBA_ENTRAR()
local Mz = NS_OF("Alfa_Mazmorras")
local D, V = Mz.D, Mz.V
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
RUN_TIMERS(5)
REVISA(D and V and V.Recomendada, "faltan los datos o la vista de Mazmorras")
if not (D and V and V.Recomendada) then PRUEBA_FIN() return end

local function conNivel(n, fn)
  CON(_G, { UnitLevel = function() return n end, UnitEffectiveLevel = function() return n end }, function()
    local C = AlfaNucleo.Cliente
    local j0 = C and C.Jugador
    if C then C.Jugador = function() local t = j0 and j0() or {} t = type(t) == "table" and t or {} t.level = n return t end end
    local ok, e = pcall(fn)
    if C then C.Jugador = j0 end
    if not ok then error(e, 0) end
  end)
end
local function mejor(d) return D.MejorNivel and D.MejorNivel(d.key) or math.floor(((d.minLevel or 1) + (d.maxLevel or 60)) / 2) end

for _, n in ipairs({ 23, 34 }) do
  PASO("a nivel " .. n, function()
    conNivel(n, function()
      local d, modo = V.Recomendada()
      REVISA(d, "no recomienda nada a nivel " .. n)
      if not d then return end
      local b = mejor(d)
      -- ¿hay otra para tu nivel con su mejor nivel más cerca?
      local masCerca
      for _, o in ipairs(D.Lista()) do
        if o.kind == "dungeon" and o.minLevel and o.maxLevel and n >= o.minLevel - 1 and n <= o.maxLevel then
          if math.abs(mejor(o) - n) < math.abs(b - n) and (not masCerca or math.abs(mejor(o) - n) < math.abs(mejor(masCerca) - n)) then masCerca = o end
        end
      end
      local lejos = math.abs(b - n)
      -- la de tu nivel gana si otra solo tiene más misiones (a nivel 23: Colmillo Oscuro, no las Cuevas)
      if n == 23 then
        REVISA(not (masCerca and lejos > 2), ("a nivel %d recomienda %s (mejor a %d) habiendo %s (mejor a %d)"):format(n,
          tostring(d.name or d.key), b, masCerca and tostring(masCerca.name or masCerca.key) or "-", masCerca and mejor(masCerca) or 0))
      end
      -- y nunca una fuera de tu rango ni a más de 4 niveles de su mejor nivel
      REVISA(n >= (d.minLevel or 0) - 1 and n <= (d.maxLevel or 99) and lejos <= 4,
        ("a nivel %d recomienda %s (%s-%s, mejor a %d)"):format(n, tostring(d.name or d.key), tostring(d.minLevel), tostring(d.maxLevel), b))
    end)
  end)
end

PRUEBA_FIN()
