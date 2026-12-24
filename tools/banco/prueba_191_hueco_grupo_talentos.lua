-- Prueba de la 1.9.1 (huecos): «Equipo y estadísticas» y «Compartir», de la página Talentos, con clics.
--   Equipo: buscar para tu nivel llena sus filas (nombre, mejora y nivel), ordenadas por ranura, y «Cómo conseguirlo» guía a ESA pieza.
--   Compartir: importar una cadena, seguir ese plan, borrarlo con su confirmación; y tus talentos de ahora, de ida y vuelta.
PRUEBA_AREA("1.9.1 hueco: equipo y compartir")
dofile("tools/banco/talentos177.lua")
JUGADOR_TOXIC()
GetMoney = function() return 500000 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")
local P = M.Pagina

local function leer(f) return f and f.GetText and f:GetText() end
local function texto(f) return type(rawget(f, "Texto")) == "table" and leer(f.Texto) end
local function botones(que)
  local l = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.GetScript and f:GetScript("OnClick") and texto(f) == que then l[#l + 1] = f end
  end
  return l
end
local function clic(que)
  local b = botones(que)[1]
  REVISA(b, "no se ve el botón «" .. que .. "»")
  if b then b:Click() TIEMPO(1) end
end
local function abrir(vista) AlfaBuilds.Abrir() TIEMPO(1) P.Ir(vista) TIEMPO(2) end
-- las filas a la vista que tienen estas piezas, de arriba a abajo
local function filas(a, b)
  local l = {}
  for _, f in ipairs(ALL_FRAMES()) do if rawget(f, a) and rawget(f, b) and rawget(f, "id") and f:IsVisible() then l[#l + 1] = f end end
  table.sort(l, function(x, y) return x:GetTop() > y:GetTop() end)
  return l
end

PASO("Equipo: buscar llena las filas con lo mejor para tu nivel", function()
  F172.Vestir({ floja = 3 })
  local plan = M.BuildElegido()
  if not REVISA(plan, "no hay plan elegido") then return end
  abrir("equipo")
  clic("Buscar equipo para mi nivel")
  local n = 0
  while M.Equipo.Ocupado() and n < 600 do TIEMPO(0.1) n = n + 1 end
  TIEMPO(2)
  local res = M.Equipo.Resultado(plan)
  if not REVISA(res and #res.grupos > 0, "la búsqueda no halló nada") then return end
  local piezas = {}
  for _, g in ipairs(res.grupos) do for _, it in ipairs(g.items) do piezas[#piezas + 1] = it end end
  local l = filas("Mejora", "Guia")
  print("KPI filas: " .. #l .. " de " .. #piezas .. " en " .. #res.grupos .. " ranuras")
  REVISA(#l == #piezas, "se ven " .. #l .. " filas de " .. #piezas)
  for i, it in ipairs(piezas) do
    local f = l[i]
    if f then
      REVISA(f.id == it.id and leer(f.Nombre) == M.Equipo.Nombre(it.id), "la fila " .. i .. " es otra pieza: " .. tostring(leer(f.Nombre)))
      if i > 1 then REVISA(f:GetTop() <= l[i - 1]:GetBottom() + 0.5, "la fila " .. i .. " se encima con la de arriba") end
      REVISA(f.Nombre:GetRight() <= f.Nivel:GetLeft() + 0.5, "el nombre de " .. it.id .. " se mete en su nivel")
      local m = texto(f.Mejora) or leer(f.Mejora)
      local espero = it.vacio and "Ranura vacía" or it.mejora and it.mejora > 0.5 and (math.floor(it.mejora + 0.5) .. " % mejor")
      if espero then REVISA(m == espero, "la mejora de " .. it.id .. " dice " .. tostring(m) .. " y es " .. espero) end
    end
  end
  local guio
  CON(M.Equipo, { Guiar = function(id) guio = id return true end }, function() if l[2] then l[2].Guia:Click() end end)
  REVISA(l[2] and guio == l[2].id, "«Cómo conseguirlo» guió a otra pieza: " .. tostring(guio))
end)

local import
PASO("Compartir: la cadena que se importa sale en la lista y se puede seguir", function()
  abrir("compartir")
  REVISA(#filas("Usar", "Borrar") == 0, "salen planes importados sin tener ninguno")
  local plan = M.BuildElegido()
  local copia = P.CampoCopia()
  local cadena = copia.Edit:GetText()
  REVISA(cadena:find("^ALFA1;") and cadena == M.Compartir.Exportar(plan), "la cadena de arriba no es la de tu plan: " .. tostring(cadena):sub(1, 60))
  -- la de un compañero: la misma sin su último talento, con su nombre
  local otra = cadena:gsub(",[^,;]*$", ""):gsub("^(ALFA1;[^;]*;[^;]*;[^;]*;[^;]*;)[^;]*", "%1Plan de Ana")
  local campo
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "Edit") and f ~= copia and rawget(f, "caja") and f:IsVisible() and f.Edit.GetText then campo = f end
  end
  if not REVISA(campo, "no hay dónde pegar") then return end
  campo.Edit:SetText("hola")
  clic("Importar")
  REVISA(#filas("Usar", "Borrar") == 0 and M.Compartir.Lista()[1] == nil, "importó algo que no es una cadena")
  campo.Edit:SetText(otra)
  clic("Importar")
  local l = filas("Usar", "Borrar")
  REVISA(#l == 1 and leer(l[1].Nombre) == "Plan de Ana", "el plan importado no sale: " .. #l)
  REVISA(campo.Edit:GetText() == "", "el campo no se limpió")
  campo.Edit:SetText(otra)
  clic("Importar")
  REVISA(#filas("Usar", "Borrar") == 1, "el mismo plan se importó dos veces")
  if not l[1] then return end
  import = l[1].id
  l[1].Usar:Click() TIEMPO(2)
  REVISA(M.BuildElegido() and M.BuildElegido().id == import, "«Seguir este plan» no lo eligió")
  abrir("compartir")
  l = filas("Usar", "Borrar")
  REVISA(l[1] and texto(l[1].Usar) == "Lo estás siguiendo", "no dice que lo estás siguiendo")
end)

PASO("Compartir: borrar pregunta primero y, al aceptar, se va y vuelves a un plan de Alfa", function()
  if not import then return end
  local l = filas("Usar", "Borrar")
  local dialogo
  CON(K, { Dialogo = function(o) dialogo = o return true end }, function() l[1].Borrar:Click() end)
  REVISA(dialogo and M.Importado(import), "borró sin preguntar")
  if not dialogo then return end
  dialogo.alAceptar() TIEMPO(2)
  REVISA(#filas("Usar", "Borrar") == 0 and not M.Importado(import), "el plan sigue ahí")
  local b = M.BuildElegido()
  REVISA(b == nil or b.id ~= import, "sigues un plan que ya no existe")
end)

PASO("Compartir: «Usar mis talentos de ahora» y su cadena, de ida y vuelta", function()
  local plan
  for _, b in ipairs(M.Builds()) do if not b.importado and #b.talentos > 5 then plan = plan or b end end
  local activos, n = {}, 0
  for _, t in ipairs(plan.talentos) do
    if n < 4 and not activos[t[1]] then activos[t[1]] = 1 n = n + 1 end
  end
  local A = ARBOL177(M, M.ClaseJugador(), plan, { activos = activos })
  abrir("compartir")
  clic("Usar mis talentos de ahora")
  local s = P.CampoCopia().Edit:GetText()
  print("KPI cadena: " .. tostring(s))
  local van = {}
  for sp, r in (s:match("([^;]*)$") or ""):gmatch("(%d+)%-(%d+)") do van[tonumber(sp)] = tonumber(r) end
  local cuenta = 0
  for sp, r in pairs(van) do cuenta = cuenta + 1 REVISA(activos[sp] == r, "lleva un talento que no tienes: " .. sp) end
  REVISA(cuenta == n, "lleva " .. cuenta .. " talentos y tienes " .. n)
  REVISA(s:match("^ALFA1;[^;]*;([^;]*);") == plan.spec, "la rama con más puntos es " .. plan.spec .. " y dice " .. tostring(s:match("^ALFA1;[^;]*;([^;]*);")))
  local b, err = M.Compartir.Importar(s)
  REVISA(b and #b.talentos == n and b.spec == plan.spec, "Alfa no lee su propia cadena: " .. tostring(err))
  if b then M.Compartir.Borrar(b.id) end
  A.devolver()
end)
PRUEBA_FIN()
