-- Prueba de la 1.5.0: tu ficha más pulida y el lobo de Hoy que la señala (UX).
--
-- Toxic, tras jugar la 1.5.0: la ficha (/alfa ficha, Alfa_Inicio/Ficha.lua)
-- tiene que verse pulida y servir más; y nadie sabe que el lobo de la portada
-- de Hoy se clica para abrirla. Se revisa:
--   1. En su tamaño de fábrica cabe entera, sin desplazar: «Lo que sigue» ya
--      no queda medio tapado por el pie (antes sí), con tres cosas que seguir
--      y cuatro oficios.
--   2. El mismo margen a los dos lados.
--   3. Las cuatro cifras en su recuadro y del mismo tamaño de letra.
--   4. «Arrastra para girar» se ve (antes quedaba debajo del cielo de la escena).
--   5. Lo que aún no se sabe dice cómo saberlo, a la vista: sin /played, cómo
--      tenerlo; sin oficios, dónde se aprenden, con su botón.
--   6. «Tus personajes» con uno solo no dice «tus 1 personajes»; el tuyo lleva
--      «Tú»; los nombres en el color de su clase se leen (4.5:1; el azul del chamán no).
--   7. El lobo de Hoy señala la ficha hasta que la abres la primera vez (la
--      etiqueta «Tu ficha» y su halo), y su ayuda dice qué abre. Al abrirla se
--      calma, y queda así en la cuenta (AlfaNucleoDB, no por personaje).
--   8. Nada tapa el ratón al final.
PRUEBA_AREA("1.5.0 ux ficha")

GetMoney = function() return 1530676 end
UnitName = function() return "Lobato" end
UnitLevel = function() return 34 end
UnitXP = function() return 31000 end
UnitXPMax = function() return 52000 end
GetXPExhaustion = function() return 12000 end
GetGuildInfo = function() return "La Jauría" end
GetRealZoneText = function() return "Loch Modan" end
GetInventoryItemDurability = function(r) if r <= 10 then return 30, 100 end return nil end
C_Container.GetContainerNumSlots = function(b) return b == 0 and 16 or 22 end
C_Container.GetContainerNumFreeSlots = function(b) return b == 0 and 1 or 0, 0 end
C_SkillInfo = C_SkillInfo or {}
local OFICIOS = { { skillID = 164, skillName = "Herrería", rank = 255, maxRank = 300 }, { skillID = 186, skillName = "Minería", rank = 300, maxRank = 300 },
  { skillID = 185, skillName = "Cocina", rank = 180, maxRank = 225 }, { skillID = 356, skillName = "Pesca", rank = 159, maxRank = 225 } }
local oficios = OFICIOS
C_SkillInfo.GetNumSkillLines = function() return #oficios end
C_SkillInfo.GetSkillLineInfo = function(i) return oficios[i] end
RAID_CLASS_COLORS.SHAMAN = { r = 0.0, g = 0.44, b = 0.87 }
RAID_CLASS_COLORS.WARRIOR = { r = 0.78, g = 0.61, b = 0.43 }

PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local In = NS_OF("Alfa_Inicio")
local Fi = In and In.Ficha
if In and In.Jugado then In.Jugado.Datos = function() return { total = 810000 } end end
-- Una cuenta que nunca abrió la ficha.
local db = N.Datos("inicio")
db.fichaConocida, db.fichaVista = nil, nil

local function lineal(c)
  c = math.max(0, math.min(1, c or 0))
  return c <= 0.03928 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
end
local function razon(a, b)
  local la = 0.2126 * lineal(a[1]) + 0.7152 * lineal(a[2]) + 0.0722 * lineal(a[3])
  local lb = 0.2126 * lineal(b[1]) + 0.7152 * lineal(b[2]) + 0.0722 * lineal(b[3])
  if la < lb then la, lb = lb, la end
  return (la + 0.05) / (lb + 0.05)
end
-- Los textos visibles de la ficha (FontStrings bajo la ventana).
local function textos(v)
  local out = {}
  local function bajar(f, d)
    if d > 20 or not f:IsShown() then return end
    for _, c in ipairs(rawget(f, "_children") or {}) do
      if c._kind == "FontString" then
        if c._shown and (c._text or "") ~= "" then out[#out + 1] = c end
      elseif c._kind ~= "Texture" then
        bajar(c, d + 1)
      end
    end
  end
  bajar(v, 0)
  return out
end
local function buscar(v, patron)
  for _, fs in ipairs(textos(v)) do
    if tostring(fs._text):find(patron, 1, true) then return fs end
  end
  return nil
end
-- ¿f cuelga de raiz (hasta 8 niveles)?
local function dentroDe(f, raiz, raiz2)
  local p = f
  for _ = 1, 8 do
    p = p and rawget(p, "_parent")
    if not p then return false end
    if p == raiz or (raiz2 and p == raiz2) then return true end
  end
  return false
end
-- ¿Lo tapa algo que se dibuja encima? (el orden de tools/banco/render.py)
local function tapado(v, fs)
  local entradas = DUMP(v)
  local suya
  for _, e in ipairs(entradas) do
    if e.kind == "FontString" and e.text == fs._text then suya = e end
  end
  if not suya then return true, "no se dibuja" end
  local function antes(a, b)
    for _, k in ipairs({ "strata", "level", "layer", "sub", "seq" }) do
      if (a[k] or 0) ~= (b[k] or 0) then return (a[k] or 0) < (b[k] or 0) end
    end
    return false
  end
  local cx, cy = suya.l + suya.w / 2, suya.b + suya.h / 2
  for _, e in ipairs(entradas) do
    if e.kind == "Texture" and antes(suya, e) and (e.a or 1) * (e.alpha or 1) >= 0.5
      and cx >= e.l and cx <= e.l + e.w and cy >= e.b and cy <= e.b + e.h then
      return true, tostring(e.tex)
    end
  end
  return false
end

PASO("la portada de Hoy señala tu ficha hasta abrirla", function()
  local P = In and In.Pagina
  A.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(1)
  local s = P and P.saludo
  REVISA(s and s.Toque, "la portada no tiene el lobo que abre la ficha")
  if not (s and s.Toque) then return end
  REVISA(s.Etiqueta and s.Etiqueta:IsVisible(), "el lobo no dice que se clica (sin la etiqueta «Tu ficha»)")
  REVISA(s.Etiqueta and tostring(s.Etiqueta.Texto and s.Etiqueta.Texto._text) == "Tu ficha", "la etiqueta del lobo no dice «Tu ficha»")
  REVISA(s.Halo and s.Halo:IsShown(), "sin el halo que señala al lobo")
  local info = rawget(s.Toque, "alfaInfo")
  local ayuda = type(info) == "table" and tostring(info[2] or "") or ""
  REVISA(ayuda:find("Clic", 1, true) and ayuda:find("abrir tu ficha", 1, true), "la ayuda del lobo no dice qué abre: " .. ayuda)
  -- La etiqueta no tapa el ratón por su cuenta (el clic es del lobo).
  REVISA(not (s.Etiqueta and s.Etiqueta:IsMouseEnabled()), "la etiqueta del lobo toma el ratón")
  -- Ni se encima con las cifras de la portada ni se sale de ella.
  if s.Etiqueta then
    local el, eb, ew, eh = s.Etiqueta:GetRect()
    REVISA(eb >= s:GetBottom() - 0.5, "la etiqueta «Tu ficha» se sale de la portada")
    for _, c in ipairs(s.cifras or {}) do
      if c:IsShown() then
        local cl, cb, cw, ch = c:GetRect()
        REVISA(not (el < cl + cw and el + ew > cl and eb < cb + ch and eb + eh > cb), "la etiqueta «Tu ficha» se encima con una cifra de la portada")
      end
    end
  end
  s.Toque:Click()
  TIEMPO(0.5)
  REVISA(Fi.Ventana() and Fi.Ventana():IsShown(), "el lobo no abrió la ficha")
  REVISA(not (s.Etiqueta and s.Etiqueta:IsShown()) and not (s.Halo and s.Halo:IsShown()), "tras abrir la ficha, el lobo sigue señalándola")
  REVISA(type(AlfaNucleoDB) == "table" and type(AlfaNucleoDB.inicio) == "table" and AlfaNucleoDB.inicio.fichaConocida == true,
    "no quedó guardado en la cuenta que ya abriste tu ficha")
  Fi.Ventana():Cerrar()
  local o = A.UI and A.UI.Options and A.UI.Options.frame
  if o and o:IsShown() then o:Hide() end
  -- Otra vez en Hoy: ya calmado.
  A.Fire("SHOW_OPTIONS", "inicio")
  TIEMPO(1)
  REVISA(not (s.Etiqueta and s.Etiqueta:IsShown()), "al volver a Hoy, el lobo vuelve a señalar la ficha")
  if o and o:IsShown() then o:Hide() end
end)

PASO("en su tamaño de fábrica cabe entera, sin desplazar", function()
  if not Fi then REVISA(false, "no está la ficha") return end
  local v = Fi.Abrir("yo")
  TIEMPO(1)
  local sigue = Fi.LoQueSigue(Fi.Datos())
  REVISA(#sigue >= 3, "la escena no tiene tres cosas que seguir (" .. #sigue .. ")")
  -- Con un solo espacio libre, en singular.
  for _, s in ipairs(sigue) do
    REVISA(not tostring(s.texto):find(" 1 espacios", 1, true), "dice «" .. tostring(s.texto) .. "» (en singular: 1 espacio)")
  end
  local d = v.Desplazable
  local alto, visible = d and d.alfaAltoContenido or 0, d and d:GetHeight() or 0
  REVISA(alto <= visible + 0.5, ("la ficha no cabe: pide %d de alto y se ven %d (hay que desplazar)"):format(alto, visible))
  -- Cada fila de «Lo que sigue» y de los oficios, entera arriba del pie.
  local pie = v.Pie and v.Pie:GetTop() or v:GetBottom()
  local n = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and RATON_DE_ALFA(f) and (rawget(f, "Boton") or rawget(f, "Barra")) and (rawget(f, "Texto") or rawget(f, "Cuenta")) then
      if dentroDe(f, v, v.Cuerpo) then
        n = n + 1
        REVISA(f:GetBottom() >= pie - 0.5, "una fila de la ficha queda tapada por el pie: " .. tostring((rawget(f, "Texto") or rawget(f, "Nombre") or {})._text))
      end
    end
  end
  REVISA(n >= 5, "no encontré las filas de «Lo que sigue» y los oficios (" .. n .. ")")
end)

PASO("el mismo margen a los dos lados", function()
  local v = Fi and Fi.Ventana()
  if not v then return end
  local izq, der = math.huge, -math.huge
  for _, fs in ipairs(textos(v.Cuerpo)) do
    local l = fs:GetLeft()
    if l then izq = math.min(izq, l) end
  end
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and rawget(f, "caja") and f ~= v then
      if dentroDe(f, v.Cuerpo) then der = math.max(der, f:GetRight()) izq = math.min(izq, f:GetLeft()) end
    end
  end
  local mi, md = izq - v:GetLeft(), v:GetRight() - der
  REVISA(math.abs(mi - md) <= 8, ("los márgenes no son iguales: %d a la izquierda, %d a la derecha"):format(mi, md))
end)

PASO("las cuatro cifras en su recuadro y del mismo tamaño", function()
  local v = Fi and Fi.Ventana()
  if not v then return end
  for _, ancho in ipairs({ 900, 640 }) do
    v:SetTamano(ancho, Fi.TAMANO and Fi.TAMANO[2] or 640)
    Fi.Pintar()
    TIEMPO_CORTO(0.3)
    local tams, n = {}, 0
    for _, f in ipairs(ALL_FRAMES()) do
      if f:IsVisible() and rawget(f, "Valor") and rawget(f, "Titulo") and rawget(f, "caja") then
        if dentroDe(f, v.Cuerpo) then
          n = n + 1
          local _, tam = f.Valor:GetFont()
          tams[tam] = true
          local fw = f.Valor:GetWidth()
          local visible = (fw and fw > 0) and math.min(K.AnchoTexto(f.Valor), fw) or K.AnchoTexto(f.Valor)
          REVISA(f.Valor:GetLeft() + visible <= f:GetRight() + 0.5, ("a %d: «%s» se sale de su cifra"):format(ancho, tostring(f.Valor._text)))
        end
      end
    end
    local distintos = 0
    for _ in pairs(tams) do distintos = distintos + 1 end
    REVISA(n == 4, ("a %d de ancho no encontré las cuatro cifras (%d)"):format(ancho, n))
    REVISA(distintos == 1, ("a %d de ancho las cifras van en %d tamaños de letra distintos"):format(ancho, distintos))
  end
  v:SetTamano(Fi.TAMANO and Fi.TAMANO[1] or 900, Fi.TAMANO and Fi.TAMANO[2] or 640)
  Fi.Pintar()
end)

PASO("«Arrastra para girar» se ve", function()
  local v = Fi and Fi.Ventana()
  if not v then return end
  local fs = buscar(v, "Arrastra para girar")
  REVISA(fs, "no está «Arrastra para girar»")
  if fs then
    local si, que = tapado(v, fs)
    REVISA(not si, "«Arrastra para girar» queda debajo de " .. tostring(que))
  end
end)

PASO("lo que aún no se sabe dice cómo saberlo", function()
  if not Fi then return end
  oficios = {}
  if In and In.Jugado then In.Jugado.Datos = function() return nil end end
  local v = Fi.Abrir("yo")
  TIEMPO(1)
  local pj = buscar(v, "/played")
  REVISA(pj and pj:IsVisible(), "sin tiempo jugado, la ficha no dice a la vista cómo tenerlo (solo al pasar el ratón)")
  local sin = buscar(v, "Aún no tienes oficios")
  REVISA(sin and sin:IsVisible(), "sin oficios, la sección desaparece sin decir nada")
  local abierto
  local abrir = N.Abrir
  N.Abrir = function(id) abierto = id end
  local boton
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and f.SetTexto and tostring(rawget(f, "Texto") and f.Texto._text or ""):find("Ver oficios", 1, true) then boton = f end
  end
  REVISA(boton, "sin oficios, no hay botón para ver dónde aprenderlos")
  if boton then boton:Click() end
  N.Abrir = abrir
  REVISA(abierto == "comercio", "«Ver oficios» no abre la página de oficios")
  oficios = OFICIOS
  if In and In.Jugado then In.Jugado.Datos = function() return { total = 810000 } end end
  v:Cerrar()
end)

PASO("«Tus personajes»: uno solo, el tuyo con «Tú» y nombres legibles", function()
  if not Fi then return end
  UnitClass = function() return "Chamán", "SHAMAN" end
  db.ficha = {}
  local v = Fi.Abrir("todos")
  TIEMPO(1)
  for _, fs in ipairs(textos(v)) do
    REVISA(not tostring(fs._text):find("tus 1 personajes", 1, true), "con un solo personaje dice «" .. tostring(fs._text) .. "»")
  end
  local tu = buscar(v, "Tú")
  REVISA(tu and tu:IsVisible(), "tu personaje no lleva «Tú»")
  -- El nombre del chamán, legible sobre su fila.
  local nombre = buscar(v, "Lobato")
  if nombre then
    local c = nombre._tc or { 1, 1, 1 }
    local pr, pg, pb = K.Color("panel")
    local r = razon({ c[1], c[2], c[3] }, { pr, pg, pb })
    REVISA(r >= 4.5, ("el nombre en el color de su clase se lee a %.2f:1 (mínimo 4.5)"):format(r))
  else
    REVISA(false, "no encontré el nombre de tu personaje en la lista")
  end
  v:Cerrar()
  UnitClass = function() return "Guerrero", "WARRIOR" end
end)

PASO("al final, nada tapa el ratón", function() TIEMPO(5) RATON_LIMPIO("tras la ficha") end)

PRUEBA_FIN()
