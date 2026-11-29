-- Prueba de la 1.4.7 (paquete B): los nodos propios de Recolección y la ruta en combate.
--
-- C23 (legal): la base de nodos venía de GatherLite, que según su encabezado la
-- armó desde un sitio web. Desde la 1.4.7 Alfa trae la suya (BaseAlfa.lua, de
-- tools/nodos.py con VMaNGOS y CMaNGOS); desde la 1.5.0 es la única.
-- O62: armar la ruta de recolección es trabajo pesado: en combate espera.
local CL__antes = {} for k, v in pairs(AlfaNucleo.Cliente) do CL__antes[k] = v end -- 1.4.8: los módulos leen N.Cliente; lo fingido en Compat se copia ahí
PRUEBA_AREA("1.4.7 recolección")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local M = NS_OF("Alfa_Recoleccion")
local R, Ruta = M and M.R, M and M.Ruta

local function hay(t) return type(t) == "table" and next(t) ~= nil end

-- Puente 1.5.0: una sola base (la propia), a pedido (R.CargarBase; el paquete Alfa_Recoleccion_Nodos).
local BASE = R and R.CargarBase and R.CargarBase(true) or nil

PASO("la base propia viene y sus ids son de su recurso", function()
  REVISA(hay(BASE), "no está la base propia (Alfa_Recoleccion_Nodos)")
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

local function enIndice(idx, x, y, g)
  for i = 1, idx.n do
    if idx.g[i] == g and math.abs(idx.x[i] - x) < 0.0005 and math.abs(idx.y[i] - y) < 0.0005 then return idx.base[i] end
  end
  return false
end

PASO("en el mapa salen los de la base propia", function()
  if not (R and hay(BASE)) then return end
  local probadas = 0
  for _, mapa in ipairs({ 1429, 1433, 1411, 1426 }) do
    local g = M.porClave.copper_vein
    for oid, porMapa in pairs(BASE) do
      if M.porObjeto[oid] == g and porMapa[mapa] then
        local p = R.PuntosDe(porMapa[mapa])
        local idx = R.Indice(mapa)
        REVISA(enIndice(idx, p[1], p[2], g), "zona " .. mapa .. ": falta un filón de la base propia")
        probadas = probadas + 1
        break
      end
    end
  end
  REVISA(probadas > 0, "ninguna zona para probar la base")
  -- Lo mismo para quien lee la base de fuera (las guías de oficios de Rutas).
  local d = AlfaRecoleccion and AlfaRecoleccion.Datos and AlfaRecoleccion.Datos()
  local oid = next(BASE)
  REVISA(d and oid and d.base[oid] ~= nil, "AlfaRecoleccion.Datos().base no ve la base propia")
  if d and oid then
    local mapa = next(BASE[oid])
    REVISA(d.base[oid][mapa] ~= nil, "AlfaRecoleccion.Datos().base no da los puntos de la base propia en su zona")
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
