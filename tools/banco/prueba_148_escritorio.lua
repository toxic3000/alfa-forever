-- Prueba de la 1.4.8: el Escritorio revisa el ratón solo si se movió (O71).
--
-- «…» y «×» de cada panel se ven con el ratón encima. Antes se recorrían todos
-- los paneles (IsMouseOver de cada uno) cada 0,15 s aunque el ratón estuviera
-- quieto; ahora solo cuando se mueve, al cambiar a editar o cuando los paneles
-- se acomodan bajo el ratón quieto.
PRUEBA_AREA("1.4.8 escritorio")
PANTALLA_SIMULADA(3840, 1080)
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local Bv = NS_OF("Alfa_Bienvenida")
local Es = Bv.Escritorio

local cx, cy = 100, 100
local cursor = GetCursorPosition
GetCursorPosition = function() return cx, cy end

local function latir(seg)
  local d = Es.Marco()
  local n = math.floor((seg or 1) / 0.05 + 0.5)
  for _ = 1, n do FIRE(d, "OnUpdate", 0.05) end
end

PASO("el escritorio a la vista", function()
  REVISA(Es.Aplicar(Es.Geometria({ lado = "derecha", proporcion = "16:9" })) ~= false, "no se pudo poner el escritorio")
  TIEMPO(1)
  REVISA(Es.Marco() and Es.Marco():IsVisible(), "el escritorio no se ve")
end)

-- Cuántas veces se le pregunta a un panel si tiene el ratón encima.
local preguntas = 0
local function contarPreguntas()
  for _, x in pairs({ Es.Marco().Area:GetChildren() }) do
    if x.Cab and not x.alfaContado then
      local orig = x.IsMouseOver
      x.IsMouseOver = function(...) preguntas = preguntas + 1 return orig(...) end
      x.alfaContado = true
    end
  end
end

PASO("con el ratón quieto no se recorren los paneles", function()
  contarPreguntas()
  latir(0.5) -- la primera vuelta tras mostrarse
  local antes = preguntas
  latir(3)   -- 3 s quieto: antes eran 20 vueltas por panel
  REVISA(preguntas == antes, "con el ratón quieto se preguntó a los paneles " .. (preguntas - antes) .. " veces en 3 s")
end)

PASO("al mover el ratón sí se revisa", function()
  local antes = preguntas
  cx, cy = 400, 300
  latir(0.2)
  REVISA(preguntas > antes, "al mover el ratón no se revisaron los paneles")
end)

PASO("si un panel aparece bajo el ratón quieto, se revisa", function()
  local d = Es.Marco()
  local p
  for _, x in pairs({ d.Area:GetChildren() }) do if x.Cab then p = x break end end
  REVISA(p ~= nil, "no hay paneles en el escritorio")
  if not p then return end
  latir(0.5)
  local sobre = p.IsMouseOver
  p.IsMouseOver = function() return true end
  Es.Acomodar() -- el panel se movió bajo el ratón, que sigue quieto
  latir(0.2)
  REVISA(p.Cab.Menu:GetAlpha() == 1, "un panel que quedó bajo el ratón quieto no enseñó «…» y «×»")
  p.IsMouseOver = sobre
  cx = cx + 1
  latir(0.2)
  REVISA(p.Cab.Menu:GetAlpha() == 0, "al irse el ratón «…» y «×» no se escondieron")
end)

PASO("al editar se ven, aunque el ratón no se mueva", function()
  local Ed = Bv.EscritorioEditor
  latir(0.5)
  Ed.Abrir()
  latir(0.2)
  local d = Es.Marco()
  local visto = false
  for _, x in pairs({ d.Area:GetChildren() }) do if x.Cab and x:IsShown() and x.Cab.Menu:GetAlpha() == 1 then visto = true end end
  REVISA(visto, "al editar no se vieron «…» y «×» con el ratón quieto")
  Ed.Cerrar()
end)

GetCursorPosition = cursor
PASO("todo vuelve", function() Es.Volver() TIEMPO(1) end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
