-- Prueba de la 1.9.0 (manual y pulido, mejora 1): el salto de versiones.
--
-- Los jugadores van a saltar de la 1.8.1 directo a la 1.9.0 (la 1.8.2 a la 1.8.9 no se publicaron). Antes, la ventana de
-- notas enseñaba SOLO la nota de la versión nueva y una línea con ocho números de versión («también hubo cambios en
-- 1.8.2, 1.8.3, ...»), y «Lo nuevo para ti» de Hoy sacaba dos tarjetas, las dos de la 1.9.0: las ocho versiones de en
-- medio se perdían. Ahora quien trae dos o más versiones sin ver recibe UN resumen, «Lo nuevo desde tu última
-- versión», con lo más importante de todas (hasta 6 puntos, el mejor de cada versión), un solo «Ver todo lo nuevo», una
-- sola tarjeta en Hoy y una franja que dice cuántas versiones junta.
-- KPI: versiones distintas contadas en lo primero que ves: 1 -> 6; tarjetas de «lo nuevo» en Hoy: 2 -> 1; líneas con
-- números de versión sueltos: 1 -> 0.
PRUEBA_AREA("1.9.0 el salto de versiones")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local B = NS_OF("Alfa_Bienvenida")
local In = NS_OF("Alfa_Inicio")
local Ly = NS_OF("Alfa_Lya")
if N.Entrando then N.Entrando = function() return false end end

local function contiene(s, pat) return type(s) == "string" and s:find(pat, 1, true) ~= nil end
local function textos(f, out)
  out = out or {}
  if not f then return out end
  local regiones, hijos = {}, {}
  if f.GetRegions then regiones = { f:GetRegions() } end
  if f.GetChildren then hijos = { f:GetChildren() } end
  for _, r in ipairs(regiones) do
    if r and r.GetText and r.IsShown and r:IsShown() then
      local t = r:GetText()
      if type(t) == "string" and t ~= "" then out[#out + 1] = t end
    end
  end
  for _, h in ipairs(hijos) do
    if h and h.IsShown and h:IsShown() then textos(h, out) end
  end
  return out
end

-- La 1.9.0 de verdad (la nota la agrega la versión); en el banco, si todavía no está, una de mentira.
local AHORA = "1.9.0"
N.version = AHORA
if not B.NotaDe(AHORA) then
  table.insert(B.NOTAS, 1, { version = AHORA, titulo = "Pulido y la batería completa", puntos = {
    { "ic-exito", "Textos que caben en los diez idiomas y un manual al día.", top = 3 },
    { "ic-ajustes", "Letra grande y daltónico en las páginas nuevas." },
    { "ic-alerta", "Más pruebas para encontrar errores antes que tú." },
  } })
end

local function quienViene(desde)
  local d = N.Datos("bienvenida")
  d.respondio, d.visto, d.versionVista = 2, 2, desde
  d.introDia = B.HoyDia and B.HoyDia() or nil
  d.introVersion, d.franjaCerrada, d.franjaDesde = nil, nil, nil
  if N.CerrarVentana then N.CerrarVentana() end
  if B.CerrarNotas then B.CerrarNotas() end
  return d
end

local function versionesDe(nota)
  local vistas, n = {}, 0
  for _, p in ipairs(nota.puntos or {}) do
    if p.de and not vistas[p.de] then vistas[p.de] = true n = n + 1 end
  end
  return n, vistas
end

local function tarjetasDeLoNuevo()
  local P = In.ParaTi
  local n = 0
  if P and P.Tarjetas then
    for _, t in ipairs(P.Tarjetas()) do
      if type(t.clave) == "string" and t.clave:find("^lonuevo") then n = n + 1 end
    end
  end
  return n
end

PASO("1. De la 1.8.1 a la 1.9.0: un solo resumen con lo más importante de las 9 versiones", function()
  quienViene("1.8.1")
  local nota = B.NotasPorVer()
  REVISA(nota ~= nil, "quien viene de la 1.8.1 no tiene notas por ver")
  REVISA(nota and nota.resumen == true, "no es un resumen: trae las notas de la " .. tostring(nota and nota.version) .. " solas")
  local n = nota and #(nota.puntos or {}) or 0
  REVISA(n >= 5 and n <= 7, "el resumen trae " .. n .. " puntos (de 5 a 7; 2.0.0: uno más, prueba_200_salto)")
  local nv = nota and versionesDe(nota) or 0
  print("MEDIDA SALTO: versiones distintas en el resumen:", nv, "puntos:", n)
  REVISA(nv >= 5, "el resumen solo habla de " .. nv .. " versiones (al menos 5)")
  -- Sin un punto repetido ni de una versión que ya viste.
  local textosVistos = {}
  for _, p in ipairs(nota and nota.puntos or {}) do
    REVISA(not textosVistos[p[2]], "un punto repetido: " .. tostring(p[2]):sub(1, 40))
    textosVistos[p[2]] = true
    REVISA(B.CompararVersion(p.de or "0", "1.8.1") > 0, "un punto de una versión que ya viste: " .. tostring(p.de))
  end
  REVISA(nota and nota.nVersiones == 9, "el resumen no cuenta las 9 versiones juntas: " .. tostring(nota and nota.nVersiones))
end)

PASO("2. La ventana de notas: una sola, «Lo nuevo desde tu última versión» y «Ver todo»", function()
  quienViene("1.8.1")
  REVISA(B.AbrirNotas(B.NotasPorVer()), "no abrió las notas")
  TIEMPO_CORTO(0.4)
  local w = rawget(_G, "AlfaNotasVersion")
  REVISA(w and w:IsShown(), "la ventana de notas no se ve")
  local todo = table.concat(textos(w), " | ")
  REVISA(contiene(todo, "Lo nuevo desde tu última versión"), "no dice «Lo nuevo desde tu última versión»: " .. todo:sub(1, 200))
  REVISA(contiene(todo:lower(), "de la 1.8.1 a la 1.9.0"), "no dice de qué versión a cuál: " .. todo:sub(1, 200))
  REVISA(contiene(todo, "Ver todo lo nuevo"), "falta «Ver todo lo nuevo»")
  -- ni la lista de números de versión de antes
  REVISA(not contiene(todo, "Desde tu última visita"), "sigue la línea con los números de versión sueltos")
  REVISA(not contiene(todo, "1.8.2, 1.8.3"), "salen los números de versión sueltos")
  REVISA(B.VersionVista() == "1.9.0", "vistas las notas, la versión vista sigue en " .. tostring(B.VersionVista()))
  REVISA(B.NotasPorVer() == nil, "vistas las notas, todavía hay notas por ver")
  B.CerrarNotas()
end)

PASO("3. La franja de Hoy dice cuántas versiones junta, y «Ver» abre el resumen", function()
  quienViene("1.8.1")
  local AB = rawget(_G, "AlfaBienvenida")
  local f = AB.Franja()
  REVISA(f ~= nil, "no hay franja para quien viene de la 1.8.1")
  REVISA(f and contiene(f.titulo, "9"), "la franja no cuenta las 9 versiones: " .. tostring(f and f.titulo))
  AB.VerFranja()
  TIEMPO_CORTO(0.4)
  local w = rawget(_G, "AlfaNotasVersion")
  local todo = table.concat(textos(w), " | ")
  REVISA(contiene(todo, "Lo nuevo desde tu última versión"), "«Ver lo nuevo» de la franja abrió otra cosa: " .. todo:sub(1, 160))
  B.CerrarNotas()
end)

PASO("4. Hoy: UNA tarjeta de lo nuevo (antes dos)", function()
  quienViene("1.8.1")
  if N.CerrarVentana then N.CerrarVentana() end
  local P = In.ParaTi
  if P and P.DesdeVersion then P.DesdeVersion() end
  local salto = tarjetasDeLoNuevo()
  print("MEDIDA SALTO: tarjetas de lo nuevo en Hoy viniendo de la 1.8.1:", salto)
  REVISA(salto == 1, "Hoy trae " .. salto .. " tarjetas de lo nuevo viniendo de la 1.8.1 (una sola)")
  -- Lya dice una cosa, no una por versión.
  local uno = Ly.LoNuevo.Para(nil, 1, B.Salto().versiones)
  REVISA(#uno == 1, "Lya dice " .. #uno .. " cosas de lo nuevo (una)")
  -- Con solo la 1.9.0 por ver, las dos de siempre.
  quienViene("1.8.9")
  REVISA(B.Salto() == nil, "de la 1.8.9 a la 1.9.0 no es un salto")
  local normal = tarjetasDeLoNuevo()
  REVISA(normal == 2, "con una sola versión nueva Hoy trae " .. normal .. " tarjetas de lo nuevo (dos)")
end)

PASO("5. De la 1.8.8: solo lo de la 1.8.9 y la 1.9.0", function()
  quienViene("1.8.8")
  local nota = B.NotasPorVer()
  REVISA(nota and nota.resumen == true, "de la 1.8.8 no sale el resumen de dos versiones")
  local nv, vistas = versionesDe(nota or { puntos = {} })
  REVISA(nv == 2 and vistas["1.8.9"] and vistas["1.9.0"], "no habla justo de la 1.8.9 y la 1.9.0 (" .. nv .. " versiones)")
  for v in pairs(vistas) do REVISA(v == "1.8.9" or v == "1.9.0", "trae algo de la " .. v) end
  REVISA(nota.nVersiones == 2, "no cuenta dos versiones: " .. tostring(nota.nVersiones))
  REVISA(#nota.puntos <= 7, "el resumen pasa de 7 puntos")
end)

PASO("6. Quien no tiene nada que ver, no ve nada; sin versión vista, la nota de siempre", function()
  quienViene("1.9.0")
  REVISA(B.NotasPorVer() == nil, "con la 1.9.0 vista salen notas")
  REVISA(B.Franja() == nil, "con la 1.9.0 vista sale la franja")
  quienViene(nil)
  local nota = B.NotasPorVer()
  REVISA(nota ~= nil and not nota.resumen and nota.version == "1.9.0", "sin registro de versión vista debe salir la nota de la 1.9.0 sola")
end)

PASO("7. «Ver todo lo nuevo» desde el resumen despliega las versiones de antes", function()
  quienViene("1.8.1")
  B.AbrirNotas(B.NotasPorVer())
  TIEMPO_CORTO(0.4)
  local w = rawget(_G, "AlfaNotasVersion")
  -- el botón «Ver todo lo nuevo» del pie
  local boton
  local function buscar(f)
    if boton or not f then return end
    if f.alfaBoton and f.Texto and f:IsShown() and f.Texto:GetText() == "Ver todo lo nuevo" then boton = f return end
    local hijos = f.GetChildren and { f:GetChildren() } or {}
    for _, h in ipairs(hijos) do buscar(h) end
  end
  buscar(w)
  REVISA(boton ~= nil, "no hay botón «Ver todo lo nuevo»")
  if boton then FIRE(boton, "OnClick", "LeftButton") end
  RUN_TIMERS(3)
  REVISA(B.ViejasPlegadas and B.ViejasPlegadas() == false, "«Ver todo lo nuevo» dejó las versiones de antes plegadas")
  if N.CerrarVentana then N.CerrarVentana() end
end)

print("SALTO listo")
PRUEBA_FIN()
