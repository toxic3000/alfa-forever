-- Prueba de la 1.7.9 (mejora 15, revisión #15): la distancia de tu plan sigue al día en sus páginas.
--
-- La mejora 15 dejó de rehacer todo cada 1,5 s cuando solo cambian las yardas: Planes avisa PLAN_DISTANCIA y el
-- recuadro cambia ese texto. Pero el editor del plan (vista «plan»: «Ahora: A 230 yd») y la tarjeta de «Ahora sigues»
-- de la página Planes solo se repintaban con PLAN_AVANCE: caminando se quedaban en la primera distancia hasta llegar.
-- Ahora el editor cambia el renglón de la meta de ahora (nada más) y la página Planes, si está a la vista, se rehace.
PRUEBA_AREA("1.7.9 optimizacion, planes en pantalla")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ru = NS_OF("Alfa_Rutas")
local Pl, VP = Ru.Planes, Ru.VistaPlanes
local Cl = N.Cliente

-- Tú, en el continente 0, caminando hacia (1000, 1000); la meta está ahí.
local px, py = 1000, 1400
local MAW, PJ, EV = Cl.MapaAMundo, Cl.PosicionJugador, Cl.EnVuelo
Cl.MapaAMundo = function() return 0, 1000, 1000 end
Cl.PosicionJugador = function() return 0, px, py end
Cl.EnVuelo = function() return false end
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end

local function caminar(veces)
  for _ = 1, veces do
    py = py - 8
    Pl.Revisar(true)
  end
  RUN_TIMERS(1)
end
-- La yarda que dice ahora Planes de la meta de ahora (la misma cuenta que pinta cada página).
local function yardas(m) local _, _, _, txt = Pl.Estado(m) return txt or "" end

local pl, meta
PASO("el editor del plan dice la distancia de ahora mientras caminas", function()
  pl = Pl.Nuevo("Prueba 179 vista", { { tipo = "lugar", modo = "punto", mapa = 1429, x = 50, y = 50, nombre = "Lejos" } })
  if not REVISA(pl, "no se pudo armar el plan") then return end
  meta = pl.metas[1]
  Pl.Seguir(pl.id, true)
  RUN_TIMERS(2)
  VP.Abrir(pl.id)
  RUN_TIMERS(2)
  if not REVISA(VP.Mostrando(pl.id), "el editor del plan no se abrió") then return end
  local filas = VP._filas
  if not REVISA(type(filas) == "table" and filas[1], "no hay renglones de metas en el editor") then return end
  local antes = filas[1].Sub:GetText()
  caminar(20) -- 30 s caminando, 160 yd más cerca
  local ahora = filas[1].Sub:GetText()
  local quiere = yardas(meta)
  print(("PRUEBA: editor antes «%s», ahora «%s», Planes dice «%s»"):format(tostring(antes), tostring(ahora), quiere))
  REVISA(ahora ~= antes, "el renglón de la meta se quedó en «" .. tostring(antes) .. "» tras caminar 160 yd")
  REVISA(tostring(ahora):find(quiere, 1, true) ~= nil, "el renglón dice «" .. tostring(ahora) .. "» y la distancia es «" .. quiere .. "»")
  VP.Alternar(pl.id)
end)

PASO("la tarjeta de «Ahora sigues» en la página Planes también", function()
  if not pl then return end
  N.Abrir("planes") RUN_TIMERS(3)
  local ui = Ru.PlanesUI
  if not REVISA(ui and ui.ahora, "no está «Ahora sigues» en la página Planes") then return end
  local function textoPlan()
    for _, c in ipairs(ui.ahora.pool or {}) do
      if c:IsShown() and c.alfaDatos and tostring(c.alfaDatos.texto):find("Lejos", 1, true) then return c.alfaDatos.texto end
    end
  end
  local antes = textoPlan()
  if not REVISA(antes, "tu plan no está en «Ahora sigues»") then return end
  caminar(20)
  RUN_TIMERS(2)
  local ahora = textoPlan()
  print(("PRUEBA: tarjeta antes «%s», ahora «%s»"):format(tostring(antes), tostring(ahora)))
  REVISA(tostring(ahora):find(yardas(meta), 1, true) ~= nil, "la tarjeta de tu plan se quedó en «" .. tostring(antes) .. "»; la distancia es «" .. yardas(meta) .. "»")
end)

PASO("sin la página a la vista, caminar no la rehace", function()
  if not pl then return end
  if N.Ventana and N.Ventana.frame then N.Ventana.frame:Hide() end
  py = 2000 -- (lejos otra vez: caminar sin llegar)
  Pl.Revisar(true)
  RUN_TIMERS(3)
  local RP, n = N.RehacerPagina, 0
  N.RehacerPagina = function(v, ...) n = n + 1 print("PRUEBA: rehecha " .. tostring(v and v.key or v)) return RP(v, ...) end
  caminar(20)
  RUN_TIMERS(2)
  N.RehacerPagina = RP
  REVISA(n == 0, n .. " páginas rehechas caminando con la ventana cerrada")
  Pl.Dejar()
end)

Cl.MapaAMundo, Cl.PosicionJugador, Cl.EnVuelo = MAW, PJ, EV
PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
