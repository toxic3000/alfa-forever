-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (41, 42 y 43): Estilo y sonido, Mi manada y el mapa, con lo que se usa.
--
--   41: «Estilo y sonido», 8 renglones a la vista; «Más ajustes» trae los demás y el buscador llega a cualquiera.
--   42: «Mi manada», sin nadie más con Alfa, una tarjeta y tres renglones (tenía 56 botones); al oír al primer lobo la
--       completa vuelve sola.
--   43: el mapa en reposo, tres botones (buscar, centrar en ti y cerrar); al acercar el ratón salen los demás.
PRUEBA_AREA("1.9.1 paginas en reposo")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
SNAPSHOTS = SNAPSHOTS or {}
local N, O = AlfaNucleo, Alfa.UI.Options
local K, Us = N.Kit, N.Uso
local MB, MN, MM = NS_OF("Alfa_Bienvenida"), NS_OF("Alfa_Manada"), NS_OF("Alfa_Mundo")
local function foto(clave, f)
  if not os.getenv("BANCO_CAPTURAS") then return end
  local e, x, y, w, h = DUMP(f or O.frame)
  SNAPSHOTS["p191-" .. clave] = { entries = e, l = x, b = y, w = w, h = h }
end
local function cuenta(vista)
  local n, filas = 0, 0
  local function mira(f, prof)
    if prof > 14 or not f:IsVisible() then return end
    if rawget(f, "Control") and type(rawget(f, "alfaDatos")) == "table" then filas = filas + 1 end
    if Us.EsBoton(f) or (f.GetScript and f:GetScript("OnClick") and f:IsMouseClickEnabled()) then n = n + 1 return end
    for _, h in ipairs({ f:GetChildren() }) do mira(h, prof + 1) end
  end
  mira(vista, 0)
  return n, filas
end

PASO("41: ocho renglones, y «Más ajustes» trae todo", function()
  N.Abrir("bienvenida") TIEMPO(1)
  local n, filas = cuenta(O.view)
  print("KPI Estilo y sonido: " .. n .. " botones, " .. filas .. " renglones")
  foto("estilo")
  REVISA(filas == 8 and n <= 9, "a la vista: " .. filas .. " renglones y " .. n .. " botones")
  MB.masResto = true MB.alCambiar() TIEMPO(1)
  local n2, f2 = cuenta(O.view)
  print("KPI con todo: " .. n2 .. " botones, " .. f2 .. " renglones")
  REVISA(f2 >= 25, "«Más ajustes» trajo solo " .. f2 .. " renglones")
  MB.masResto = false MB.alCambiar() TIEMPO(1)
end)

PASO("41: el buscador llega a un ajuste guardado", function()
  for _, c in ipairs({ "nucleo.altoContraste", "bienvenida.aullido", "nucleo.letraGrande" }) do
    MB.masResto, MB.masRuido = false, false
    MB.alCambiar() TIEMPO(1)
    REVISA(O.IrAlAjuste({ key = c, label = c }, "bienvenida") ~= false, "el buscador no llegó a " .. c)
    TIEMPO(1)
  end
  MB.masResto, MB.masRuido = false, false
end)

PASO("42: sin nadie más, una tarjeta y tres renglones", function()
  local R = MN.Red
  if R.OlvidarCerca then R.OlvidarCerca() end
  if R.diag then R.diag.recibidoEn = nil end
  N.Datos("manada").verCompleta = nil
  N.Abrir("manada") TIEMPO(1)
  local n, filas = cuenta(O.view)
  print("KPI Mi manada sin nadie: " .. n .. " botones, " .. filas .. " renglones")
  foto("manada")
  REVISA(n <= 6 and filas == 3, "sin nadie quedan " .. n .. " botones y " .. filas .. " renglones")
  N.Datos("manada").verCompleta = true MN.Avisar() TIEMPO(2)
  local n2 = cuenta(O.view)
  print("KPI Mi manada completa: " .. n2)
  REVISA(n2 > 30, "«Ver la página completa» no la trajo")
  N.Datos("manada").verCompleta = nil MN.Avisar() TIEMPO(2)
  R.diag.recibidoEn = GetTime()
  TIEMPO(12)
  REVISA(cuenta(O.view) > 30, "al responder alguien, la página completa no volvió sola")
end)

PASO("43: el mapa en reposo, tres botones", function()
  O.frame:Hide()
  local V = MM.Ventana
  V.Abrir() TIEMPO(2)
  local F = AlfaMundoMapa
  local function visibles()
    local l = {}
    for _, k in ipairs({ "BBuscar", "Centrar", "BMarcas", "BCapas", "BCerca", "BAjustes", "Mas", "Menos" }) do if F[k] and F[k]:IsShown() then l[#l + 1] = k end end
    return l
  end
  local l = visibles()
  print("KPI mapa en reposo: " .. #l + 1 .. " con la X (" .. table.concat(l, ", ") .. ")")
  foto("mapa", F)
  REVISA(#l == 2 and F.BBuscar:IsShown() and F.Centrar:IsShown(), "en reposo: " .. table.concat(l, ", "))
  F.Cabecera.IsMouseOver = function() return true end
  TIEMPO(1)
  l = visibles()
  print("KPI mapa con el ratón: " .. #l + 1 .. " (" .. table.concat(l, ", ") .. ")")
  foto("mapa-raton", F)
  REVISA(#l >= 7, "al acercar el ratón salen: " .. table.concat(l, ", "))
  F.Cabecera.IsMouseOver = nil
  TIEMPO(2)
  REVISA(#visibles() == 2, "al quitar el ratón no se guardaron: " .. table.concat(visibles(), ", "))
  V.Cerrar()
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
