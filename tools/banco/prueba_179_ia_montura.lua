-- Prueba de la 1.7.9 (ia, mejora 77): al nivel 40, Lya ofrece el plan de la montura.
--
-- En el juego: en el 40 Lya solo prendía la montura en «Cómo voy», una página que Toxic nunca abre; él usa
-- Planes y ya había tocado «Mi primera montura». Ahora el globo de Lya del 40 trae «Seguir el plan de la
-- montura» (un clic: el plan en marcha con su flecha), si aún no sabes montar y no lo sigues ya.
--   1  en el 40 con ajustes por prender: «Prepáralo» y «Seguir el plan de la montura»; el clic lo pone en marcha
--   2  si ya lo sigues, no lo ofrece otra vez (vuelve «Ahora no»), y seguirlo de nuevo no arma otro plan
--   3  en el 40 sin ajustes que cambiar: un globo con solo el plan
--   4  si ya sabes montar, nada de plan
--   5  en otro nivel (20), nada de plan
PRUEBA_AREA("1.7.9 ia montura")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Ly = NS_OF("Alfa_Lya")
local Ru = NS_OF("Alfa_Rutas")
local Su, Ce, Pl = Ly.Sugerencias, Ly.Cerebro, Ru.Planes
N.Set("lya", "frecuencia", "muchos")

local NIVEL, ORO, MONTAR = 40, 300000, 0 -- 30 de oro, sin equitación
UnitLevel = function() return NIVEL end
GetMoney = function() return ORO end
local rangoOficio = N.Cliente.RangoOficio
N.Cliente.RangoOficio = function(linea, ...)
  if linea == 762 then return MONTAR end
  return rangoOficio and rangoOficio(linea, ...)
end

local dichos = {}
local function conLya(fn)
  local activa, visible, decir = Ce.Activa, Ly.UI.Visible, Ce.Decir
  Ce.Activa = function() return true end
  Ly.UI.Visible = function() return true end
  Ce.Decir = function(c) dichos[#dichos + 1] = c return true end
  local ok, e = pcall(fn)
  Ce.Activa, Ly.UI.Visible, Ce.Decir = activa, visible, decir
  if not ok then error(e) end
end
local function boton(c, texto)
  for _, a in ipairs(c and c.acciones or {}) do if a.texto == texto then return a.fn end end
  return nil
end
local PLAN, PREPARALO, AHORA_NO = Ly.L["Seguir el plan de la montura"], Ly.L["Prepáralo"], Ly.L["Ahora no"]
local function subir(n)
  local desde = #dichos
  conLya(function() Su.Reiniciar() Su.AlSubir(n) RUN_TIMERS(30) end)
  -- (el globo de los ajustes o del plan: el que trae sus botones; la plática de Lya puede colarse)
  for i = desde + 1, #dichos do
    local c = dichos[i]
    if boton(c, PREPARALO) or boton(c, PLAN) or boton(c, AHORA_NO) then return c end
  end
  return nil
end
local function limpiar()
  N.DatosPersonaje("lya").sugeridos = nil
  if AlfaPlanes.Activo() then AlfaPlanes.Dejar() end
  for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
end
local function deMontura()
  local n = 0
  for _, pl in ipairs(Pl.Lista()) do if pl.plantilla == "montura" then n = n + 1 end end
  return n
end

PASO("1: en el 40, «Seguir el plan de la montura» y un clic lo pone en marcha", function()
  limpiar()
  A.Set("rutas.grises", false)
  local c = subir(40)
  if not REVISA(c, "en el 40 Lya no dijo nada") then return end
  REVISA(boton(c, PREPARALO) ~= nil, "se perdió «Prepáralo»")
  local fn = boton(c, PLAN)
  if not REVISA(fn, "el globo del 40 no trae «Seguir el plan de la montura»") then return end
  conLya(fn)
  RUN_TIMERS(2)
  local pl = AlfaPlanes.Activo()
  REVISA(pl and pl.plantilla == "montura", "el clic no dejó en marcha el plan de la montura")
  REVISA(pl and #pl.metas > 0, "el plan de la montura salió sin metas")
  REVISA(A.Get("rutas.grises") == false, "seguir el plan no debe cambiar tus ajustes (eso es «Prepáralo»)")
end)

PASO("2: si ya lo sigues, no lo ofrece otra vez y no arma otro", function()
  local c = subir(40)
  REVISA(c and boton(c, PLAN) == nil, "ya lo sigues y lo vuelve a ofrecer")
  REVISA(c and boton(c, AHORA_NO) ~= nil, "sin el plan, vuelve «Ahora no»")
  local antes = deMontura()
  AlfaPlanes.Dejar()
  local pl = AlfaPlanes.SeguirPlantilla("montura")
  REVISA(pl and AlfaPlanes.Activo() == pl, "seguir la plantilla otra vez no la dejó en marcha")
  REVISA(deMontura() == antes, ("armó otro plan de la montura (%d, antes %d)"):format(deMontura(), antes))
end)

PASO("3: en el 40 sin ajustes que cambiar, solo el plan", function()
  limpiar()
  A.Set("rutas.grises", true)
  A.Set("inicio.montura", true)
  REVISA(Su.Para(40) == nil, "el banco aún tiene ajustes por prender en el 40")
  local c = subir(40)
  REVISA(c and boton(c, PLAN) ~= nil, "sin ajustes que cambiar, Lya no ofrece el plan de la montura")
  REVISA(c and boton(c, PREPARALO) == nil, "ofrece «Prepáralo» sin nada que preparar")
  A.Set("rutas.grises", nil)
end)

PASO("4: si ya sabes montar, nada de plan", function()
  limpiar()
  MONTAR = 75
  A.Set("rutas.grises", false)
  local c = subir(40)
  REVISA(not (c and boton(c, PLAN)), "ya sabes montar y te ofrece el plan de la montura")
  REVISA(Su.PlanMontura(40) == nil, "Su.PlanMontura da algo sabiendo montar")
  MONTAR = 0
  A.Set("rutas.grises", nil)
end)

PASO("5: en otro nivel, nada de plan", function()
  limpiar()
  NIVEL = 20
  A.Set("combate.salDeAhi", false)
  local c = subir(20)
  REVISA(c and boton(c, PREPARALO) ~= nil and boton(c, PLAN) == nil, "en el 20 ofrece el plan de la montura")
  A.Set("combate.salDeAhi", nil)
  NIVEL = 40
  limpiar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
