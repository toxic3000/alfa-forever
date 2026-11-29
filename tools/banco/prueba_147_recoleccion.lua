-- Prueba de la 1.4.7 (paquete B): los nodos propios de Recolección y la ruta en combate.
--
-- C23 (legal): la base de nodos venía de GatherLite, que según su encabezado la
-- armó desde un sitio web. Desde la 1.4.7 Alfa trae la suya (BaseAlfa.lua, de
-- tools/nodos.py con VMaNGOS y CMaNGOS) y la usa primero; la de GatherLite solo
-- completa lo que la propia no tiene cerca, hasta que la propia cubra el 95 %.
-- O62: armar la ruta de recolección es trabajo pesado: en combate espera.
local CL__antes = {} for k, v in pairs(AlfaNucleo.Cliente) do CL__antes[k] = v end -- 1.4.8: los módulos leen N.Cliente; lo fingido en Compat se copia ahí
PRUEBA_AREA("1.4.7 recolección")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local M = NS_OF("Alfa_Recoleccion")
local R, Ruta = M and M.R, M and M.Ruta

local function hay(t) return type(t) == "table" and next(t) ~= nil end

PASO("la base propia viene y sus ids son de su recurso", function()
  REVISA(hay(M.BASE_ALFA), "no está la base propia (BaseAlfa.lua)")
  REVISA(hay(M.RECURSO_ALFA), "la base propia no dice qué recurso es cada id")
  if not hay(M.RECURSO_ALFA) then return end
  local malos, nuevos = {}, 0
  for oid, clave in pairs(M.RECURSO_ALFA) do
    local g = M.porClave[clave]
    if g then
      if not M.porObjeto[oid] then malos[#malos + 1] = oid end
      local en = false
      for _, i in ipairs(M.GRUPOS[M.porObjeto[oid] or g].ids) do if i == oid then en = true end end
      if not en then malos[#malos + 1] = oid end
      nuevos = nuevos + 1
    end
  end
  REVISA(#malos == 0, "ids de la base propia sin su recurso: " .. table.concat(malos, ", "))
  REVISA(nuevos > 50, "muy pocos ids de la base propia con recurso del catálogo: " .. nuevos)
end)

-- Un punto de la base propia lejos de todo lo de GatherLite (y al revés) en una zona.
local function soloEn(una, otra, mapa, g, lejos)
  for oid, porMapa in pairs(una) do
    if M.porObjeto[oid] == g and porMapa[mapa] then
      local p = R.PuntosDe(porMapa[mapa])
      for i = 1, #p - 1, 2 do
        local x, y, cerca = p[i], p[i + 1], false
        for oid2, pm2 in pairs(otra) do
          if M.porObjeto[oid2] == g and pm2[mapa] then
            local q = R.PuntosDe(pm2[mapa])
            for j = 1, #q - 1, 2 do
              if math.abs(q[j] - x) < lejos and math.abs(q[j + 1] - y) < lejos then cerca = true break end
            end
          end
          if cerca then break end
        end
        if not cerca then return x, y end
      end
    end
  end
end

local function enIndice(idx, x, y, g)
  for i = 1, idx.n do
    if idx.g[i] == g and math.abs(idx.x[i] - x) < 0.0005 and math.abs(idx.y[i] - y) < 0.0005 then return idx.base[i] end
  end
  return false
end

PASO("en el mapa salen los de la propia y, de respaldo, los que solo tiene GatherLite", function()
  if not (R and hay(M.BASE_ALFA)) then return end
  local probadas = 0
  for _, mapa in ipairs({ 1429, 1433, 1411, 1426 }) do
    local g = M.porClave.copper_vein
    local ax, ay = soloEn(M.BASE_ALFA, M.BASE or {}, mapa, g, 0.02)
    local gx, gy = soloEn(M.BASE or {}, M.BASE_ALFA, mapa, g, 0.02)
    if ax or gx then
      local idx = R.Indice(mapa)
      if ax then REVISA(enIndice(idx, ax, ay, g), "zona " .. mapa .. ": falta un filón que solo trae la base propia") end
      if gx then REVISA(enIndice(idx, gx, gy, g), "zona " .. mapa .. ": falta un filón que solo trae GatherLite (respaldo)") end
      probadas = probadas + 1
    end
  end
  REVISA(probadas > 0, "ninguna zona para probar las dos bases")
  -- Lo mismo para quien lee la base de fuera (las guías de oficios de Rutas).
  local d = AlfaRecoleccion and AlfaRecoleccion.Datos and AlfaRecoleccion.Datos()
  local oidSolo
  for oid in pairs(M.BASE_ALFA) do if not (M.BASE and M.BASE[oid]) then oidSolo = oid break end end
  REVISA(d and oidSolo and d.base[oidSolo] ~= nil, "AlfaRecoleccion.Datos().base no ve la base propia")
  if d and oidSolo then
    local mapa = next(M.BASE_ALFA[oidSolo])
    REVISA(d.base[oidSolo][mapa] ~= nil, "AlfaRecoleccion.Datos().base no da los puntos de la base propia en su zona")
  end
end)

PASO("la ruta no se calcula en pleno combate y termina al salir", function()
  if not (Ruta and Ruta.Crear) then REVISA(false, "no está la ruta de Recolección") return end
  -- El mundo del banco: cada mapa es un cuadro de 4000 x 4000 yardas en su propio continente.
  local mundoReal, posReal = A.Compat.MapToWorld, A.Compat.GetPlayerWorldPosition
  A.Compat.MapToWorld = function(mapa, x, y) if type(mapa) == "number" then return mapa, (y or 0) * 40, (x or 0) * 40 end end
  AlfaNucleo.Cliente.MapaAMundo = A.Compat.MapToWorld -- puente 1.4.8
  A.Compat.GetPlayerWorldPosition = function() return 1429, 2000, 2000 end
  AlfaNucleo.Cliente.PosicionJugador = A.Compat.GetPlayerWorldPosition -- puente 1.4.8
  local viejo = InCombatLockdown
  InCombatLockdown = function() return true end
  local ok, por = Ruta.Crear("hierbas", nil, 1429)
  REVISA(ok, "no se pudo pedir la ruta en Elwynn: " .. tostring(por))
  TIEMPO_CORTO(0.5)
  REVISA(Ruta.Calculando(), "la ruta se calculó en pleno combate (trabajo pesado en combate)")
  InCombatLockdown = viejo
  for _ = 1, 60 do
    if not Ruta.Calculando() then break end
    TIEMPO_CORTO(0.2)
  end
  REVISA(not Ruta.Calculando(), "al salir del combate la ruta no terminó de calcularse")
  local r = Ruta.Actual()
  REVISA(r and r.n >= 3, "la ruta salió sin paradas")
  Ruta.Borrar()
  A.Compat.MapToWorld, A.Compat.GetPlayerWorldPosition = mundoReal, posReal
  AlfaNucleo.Cliente.MapaAMundo = CL__antes.MapaAMundo -- puente 1.4.8
  AlfaNucleo.Cliente.PosicionJugador = CL__antes.PosicionJugador -- puente 1.4.8
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
