-- Prueba de la 1.9.1 (huecos): los menús «…» del Escritorio de Dos pantallas, con sus clics.
--   El del medidor (qué contar y de cuál pelea: se guarda), «Quitar del escritorio», el panel de tu última pelea con lo que
--   te pegó, y el menú de la barra (editar, ajustes, volver a una pantalla). Las escenas de antes ponían los paneles sin tocarlos.
PRUEBA_AREA("1.9.1 hueco escritorio")
PANTALLA_SIMULADA(3840, 1080)
PRUEBA_ENTRAR()
dofile("tools/banco/paginas189.lua")
local N, O = AlfaNucleo, Alfa.UI.Options
local K = N.Kit
local Bv = NS_OF("Alfa_Bienvenida")
local Es = Bv.Escritorio

local function panel(id)
  for _, x in pairs({ Es.Marco().Area:GetChildren() }) do if x.Cab and x:IsShown() and x.def.id == id then return x end end
end
local function letras(f) return (table.concat(P189.Textos(f), " | "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
-- Abre un menú con su botón y elige la fila que dice eso.
local function elegir(b, txt)
  b:Click() TIEMPO_CORTO(0.2)
  local fila
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and type(rawget(f, "Texto")) == "table" and f.Texto.GetText and f.Texto:GetText() == txt and f:GetScript("OnClick") then fila = f end
  end
  if REVISA(fila ~= nil, "«" .. txt .. "» no sale en el menú") then fila:Click() end
  TIEMPO_CORTO(0.5)
end
local function dice(t, ...) for _, x in ipairs({ ... }) do REVISA(t:find(x, 1, true), "no dice «" .. x .. "»: " .. t) end end

local pedido
AlfaCombate.LeerMedidor = function(sesion, tipo)
  pedido = sesion .. "/" .. tipo
  return { ok = true, dur = 90, total = 9000, max = 6000, filas = {
    { pos = 1, nombre = "Toxic", clase = "WARRIOR", valor = 6000, porSeg = 66 }, { pos = 2, nombre = "Ana", clase = "MAGE", valor = 3000, porSeg = 33 } } }
end
AlfaCombate.UltimaPelea = function()
  return { dur = 45, dano = 4500, dps = 100, cura = 0, cuando = time() - 120, golpe = { nombre = "Zarpazo", quien = "Mor'Ladim", cuanto = 210 },
    golpes = { { nombre = "Zarpazo", valor = 840 }, { nombre = "Golpe cuerpo a cuerpo", valor = 400 } } }
end

PASO("el escritorio, con el medidor y tu última pelea", function()
  REVISA(Es.Aplicar(Es.Geometria({ lado = "derecha", proporcion = "16:9" })) ~= false, "no se pudo poner el escritorio")
  Es.PonerPaneles({ { id = "medidor", x = 0, y = 0, w = 10, h = 10 }, { id = "pelea", x = 10, y = 0, w = 12, h = 12 } })
  TIEMPO(2)
  REVISA(panel("medidor") and panel("pelea"), "no salieron los dos paneles")
end)

PASO("el menú del medidor cambia lo que cuenta y de cuál pelea, y se queda guardado", function()
  local p = panel("medidor")
  dice(letras(p), "DPS", "Pelea actual", "Toxic", "66", "Ana", "33")
  elegir(p.Cab.Menu, "Daño")
  REVISA(pedido == "actual/dano", "pidió " .. tostring(pedido))
  dice(letras(p), "Daño", "Pelea actual", AlfaCombate.NumeroMedidor(6000), AlfaCombate.NumeroMedidor(3000))
  elegir(p.Cab.Menu, "Toda la sesión")
  REVISA(pedido == "todo/dano", "pidió " .. tostring(pedido))
  dice(letras(p), "Toda la sesión")
  local d = N.Datos(Es.ID).medidor
  REVISA(d and d.tipo == "dano" and d.sesion == "todo", "no se guardó lo elegido")
  -- La barra de cada quien, a su medida: Ana la mitad que Toxic.
  local a, b = p.barras[1].Relleno:GetWidth(), p.barras[2].Relleno:GetWidth()
  REVISA(a > 10 and math.abs(b / a - 0.5) < 0.02, "las barras no van con los números: " .. a .. " y " .. b)
end)

PASO("tu última pelea: cuánto duró, tu daño y lo que más te pegó", function()
  local t = letras(panel("pelea"))
  dice(t, "45 s", AlfaCombate.NumeroMedidor(4500), "Zarpazo", "840", "Golpe cuerpo a cuerpo", "Hace 2 min")
end)

PASO("«Quitar del escritorio» quita solo ese", function()
  elegir(panel("pelea").Cab.Menu, "Quitar del escritorio")
  TIEMPO(1)
  REVISA(panel("pelea") == nil and panel("medidor") ~= nil, "no quitó tu última pelea, o quitó de más")
  REVISA(not Es.TienePanel("pelea") and Es.TienePanel("medidor"), "no quedó guardado")
end)

PASO("el menú de la barra: editar, ajustes y volver a una pantalla", function()
  local menu = Es.Marco().Barra.Menu
  elegir(menu, "Editar escritorio")
  REVISA(Bv.EscritorioEditor.Activo(), "no se puso a editar")
  Bv.EscritorioEditor.Cerrar()
  elegir(menu, "Ajustes de Dos pantallas")
  TIEMPO(1)
  REVISA(O.frame:IsVisible() and O.Pagina().key == Es.ID, "no abrió sus ajustes: " .. tostring(O.Pagina() and O.Pagina().key))
  O.frame:Hide()
  elegir(menu, "Volver a una pantalla")
  TIEMPO(1)
  REVISA(not AlfaEscritorio.Activo() and not Es.Marco():IsVisible(), "el escritorio sigue puesto")
end)
PRUEBA_FIN()
