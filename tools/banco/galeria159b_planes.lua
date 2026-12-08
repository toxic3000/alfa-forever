-- banco: BANCO_FIEL=1
-- Capturas de la 1.5.9, segunda vuelta (equipo planes): la página Planes (shot-159b-planes-*.png).
--   BANCO_159B_SUF=-x sufijo ; BANCO_159B_ALTO=600 la ventana bajita ; BANCO_159B_ANCHO=760 angosta ;
--   BANCO_159B_VACIO=1 sin planes ; BANCO_159B_LETRA=1 letra grande ; BANCO_159B_ABAJO=1 el final de la página
local function ENV(n) local v = os and os.getenv and os.getenv(n) return v ~= nil and v ~= "" and v or nil end
PRUEBA_AREA("galeria 159b planes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
FIEL_POSICION_MAPA(1424, 0.5, 0.57) -- Costasur
FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
RUN_TIMERS(3)
AlfaDatos.Cargar()
local M = NS_OF("Alfa_Rutas")
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
local NOMBRES = { [2840] = "Barra de cobre", [2770] = "Mena de cobre", [4306] = "Tela de seda", [2592] = "Tela de lana", [8590] = "Objeto 8590" }
if (type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma or "") == "deDE" then NOMBRES[2840], NOMBRES[2770], NOMBRES[4306], NOMBRES[2592] = "Kupferbarren", "Kupfererz", "Seidenstoff", "Wollstoff" end
local nom = M.NombreObjeto
M.NombreObjeto = function(id) return NOMBRES[id] or nom(id) end
local con = M.NombreConocido
M.NombreConocido = function(id) return NOMBRES[id] or con(id) end
local an = AlfaDatos.Nombre
AlfaDatos.Nombre = function(t, id, ...) if t == "objeto" and NOMBRES[id] then return NOMBRES[id] end return an(t, id, ...) end
local OF = { [185] = "Cocina", [356] = "Pesca", [164] = "Herrería", [186] = "Minería", [129] = "Primeros auxilios" }
if type(AlfaIdiomaDB) == "table" and AlfaIdiomaDB.idioma == "deDE" then OF = { [185] = "Kochkunst", [356] = "Angeln", [164] = "Schmiedekunst", [186] = "Bergbau", [129] = "Erste Hilfe" } end
M.OficiosGuia.Nombre = function(l) return OF[l] or ("L" .. l) end
local Pl = M.Planes
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
if not ENV("BANCO_159B_VACIO") then
  Pl.Nuevo("Mi plan", { { tipo = "objeto", item = 8590, cantidad = 1 } })
  local plan = M.Conseguir.Armar(2840, 40)
  local pl = M.Conseguir.Seguir(plan)
end
RUN_TIMERS(5)
SNAPSHOTS = {}
BANCO_LETRA = tonumber(ENV("BANCO_159B_FACTOR") or 0.64)
UnitName = function() return "Toxic" end
if ENV("BANCO_159B_LETRA") then N.PonerAjuste("nucleo.letraGrande", true) end
N.Emitir("SHOW_OPTIONS", "planes")
local f = N.Ventana.frame
if ENV("BANCO_159B_ALTO") then f:SetHeight(tonumber(ENV("BANCO_159B_ALTO"))) end
if ENV("BANCO_159B_ANCHO") then f:SetWidth(tonumber(ENV("BANCO_159B_ANCHO"))) end
RUN_TIMERS(5)
N.Emitir("SHOW_OPTIONS", "planes")
RUN_TIMERS(5)
if ENV("BANCO_159B_ABAJO") then
  local O = N.Ventana
  local sc = O.scroll or (O.frame and O.frame.Scroll) or nil
  for _, x in ipairs(ALL_FRAMES()) do
    if rawget(x, "_scrollchild") or (x.GetObjectType and x:GetObjectType() == "ScrollFrame" and x:IsVisible()) then
      local max = x.GetVerticalScrollRange and x:GetVerticalScrollRange() or 0
      print("scroll", tostring(x:GetName()), max)
      if tonumber(max) and max > 0 then x:SetVerticalScroll(math.min(max, tonumber(ENV("BANCO_159B_ABAJO")))) end
    end
  end
  RUN_TIMERS(2)
end
local entries, l, b, w, h = DUMP(f)
SNAPSHOTS["159b-planes" .. (ENV("BANCO_159B_SUF") or "")] = { entries = entries, l = l, b = b, w = w, h = h }
