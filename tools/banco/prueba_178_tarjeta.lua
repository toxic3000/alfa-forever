-- banco: BANCO_ESCALA=1
-- banco: BANCO_RECARGA=3
-- Prueba de la 1.7.8: las cifras de la tarjeta «¡Completaste ...!» no se enciman.
--
-- Toxic (foto, El Salón de Señores Feudales, vuelta 2, récord): las tres cifras
-- salían en columnas sin ancho: el tiempo en letra grande («33 min 32 s») se
-- montaba sobre el daño («33 min 32 s106mil») y el daño salía sin espacio
-- («106mil»). Se revisa, en tres vueltas (esMX, deDE y ruRU, con /reload en
-- medio, como lo elige el jugador) y con la escala de verdad (BANCO_ESCALA):
--   1. La vuelta de la foto (33:32, 106 mil, 102 objetos).
--   2. Lo más largo: 1 h 59 min 59 s, 9 999 999 de daño y 999 objetos.
--   3. Con curación en vez de daño, y con solo dos cifras.
--   En cada caso: cada cifra y su nombre caben en su columna (nunca se salen ni
--   se cortan), ninguna toca a la de al lado, todas dentro de la tarjeta, el
--   nombre debajo de su cifra y alineado a ella, y las cifras del mismo tamaño.
--   4. El tiempo corto («33:32»; con más de una hora, «1 h 59 min») y el número
--      con espacio («106 mil»), también en el podio («106 mil de daño»).
PRUEBA_AREA("1.7.8 tarjeta")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local MM = NS_OF("Alfa_Mazmorras")
local Rs = MM.ResumenVuelta
local VUELTA = rawget(_G, "BANCO_FASE_RECARGA") or 0
local LOC = (type(AlfaIdioma) == "function" and AlfaIdioma()) or "esMX"
print("vuelta", VUELTA, "idioma", LOC)

-- (la mazmorra de la foto de Toxic; si el banco no la conoce, la primera que haya)
local key = "the-hall-of-thanes"
-- (el banco no trae los nombres de los mapas de Forever: el de la foto, que además es largo)
local nombreMazmorra = MM.D.Nombre
MM.D.Nombre = function(k) if k == "the-hall-of-thanes" then return "El Salón de Señores Feudales" end return nombreMazmorra(k) end
if not (MM.D.Nombre and MM.D.Nombre(key)) then
  local lista = MM.D.Lista and MM.D.Lista() or {}
  key = lista[1] and (lista[1].key or lista[1].clave or lista[1].id) or key
end

-- Como el juego en español (la foto de Toxic: «106mil», pegado): Alfa ya no lo usa para la tarjeta.
if not rawget(_G, "AbbreviateLargeNumbers") then
  AbbreviateLargeNumbers = function(v)
    if v >= 1e6 then return ("%dM"):format(math.floor(v / 1e6)) end
    if v >= 1e4 then return ("%dmil"):format(math.floor(v / 1e3)) end
    return tostring(v)
  end
end

local danoAhora, curaAhora
local danoReal = Rs.Dano
Rs.Dano = function() return danoAhora, curaAhora end

local function pintar(seg, antes, dano, cura, objetos, papel, sinRecord)
  danoAhora, curaAhora = dano and (dano + 1000) or nil, cura and (cura + 500) or nil
  local EV = MM.EnVivo
  local papelReal = EV and EV.Papel
  if EV then EV.Papel = function() return papel or "dano" end end
  local v = { key = key, dano0 = 1000, cura0 = 500, objetos = objetos, botin = {} }
  local ok, e = pcall(Rs.Pintar, key, { seg = seg, record = antes ~= nil and not sinRecord, antes = antes, vuelta = v }, 2, { texto = "Ver la mazmorra", alClic = function() end })
  if EV then EV.Papel = papelReal end
  REVISA(ok, "la tarjeta no se pintó: " .. tostring(e))
  return Rs.Marco()
end

local function izq(fs) return fs:GetLeft() end
-- (lo que de verdad ocupa el texto, aunque su caja sea más angosta; un párrafo, lo de su caja)
local function der(fs, parrafo)
  local l = fs:GetLeft()
  if not l then return nil end
  local w = (not parrafo and fs.GetUnboundedStringWidth) and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
  return l + w
end
-- Fotos solo si se piden (BANCO_178_FOTO=1): quedan en BANCO_CAPTURAS o en tools/banco.
local FOTO = os and os.getenv and os.getenv("BANCO_178_FOTO")
local function SNAP(nombre, raiz)
  if not (FOTO and FOTO ~= "" and raiz and DUMP) then return end
  SNAPSHOTS = SNAPSHOTS or {}
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS["178-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end

local function revisar(nombre, cuantas)
  local t = Rs.Marco()
  if not REVISA(t and t:IsShown(), nombre .. ": la tarjeta no se ve") then return end
  local tl, tr = t:GetLeft(), t:GetRight()
  local vistas = {}
  for _, c in ipairs(t.Cifras) do if c:IsShown() then vistas[#vistas + 1] = c end end
  REVISA(#vistas == cuantas, ("%s: se ven %d cifras, no %d"):format(nombre, #vistas, cuantas))
  local tam
  local dice = {}
  for _, c in ipairs(vistas) do
    local _, sz = c.Valor:GetFont()
    dice[#dice + 1] = ("%s [%s] %s"):format(tostring(c.Valor:GetText()), tostring(sz), tostring(c.Nombre:GetText()))
  end
  print(nombre .. ": " .. table.concat(dice, " | "))
  for i, c in ipairs(vistas) do
    local v, n = c.Valor, c.Nombre
    local cl, cr = c:GetLeft(), c:GetRight()
    local txt = tostring(v:GetText())
    REVISA(cl >= tl - 0.5 and cr <= tr + 0.5, ("%s: la columna %d (%s) se sale de la tarjeta"):format(nombre, i, txt))
    local vl, vr = izq(v), der(v)
    REVISA(vl >= cl - 0.5 and vr <= cr + 0.5,
      ("%s: la cifra «%s» se sale de su columna (%.0f-%.0f, columna %.0f-%.0f)"):format(nombre, txt, vl, vr, cl, cr))
    local ancho = v.GetUnboundedStringWidth and v:GetUnboundedStringWidth() or v:GetStringWidth()
    REVISA(ancho <= (cr - cl) + 0.5, ("%s: la cifra «%s» no cabe y se corta (%.0f de %.0f)"):format(nombre, txt, ancho, cr - cl))
    local nl, nr = izq(n), der(n, true)
    REVISA(nl >= cl - 0.5 and nr <= cr + 0.5, ("%s: el nombre «%s» se sale de su columna"):format(nombre, tostring(n:GetText())))
    REVISA(math.abs(nl - vl) <= 0.5, ("%s: el nombre «%s» no está alineado a su cifra"):format(nombre, tostring(n:GetText())))
    REVISA(n:GetTop() <= v:GetBottom() + 0.5, ("%s: el nombre «%s» se encima con su cifra"):format(nombre, tostring(n:GetText())))
    local _, sz = v:GetFont()
    if tam and sz and math.abs(sz - tam) > 0.01 then
      REVISA(false, ("%s: las cifras salen de tamaños distintos (%s y %s)"):format(nombre, tostring(tam), tostring(sz)))
    end
    tam = tam or sz
    local sig = vistas[i + 1]
    if sig then
      REVISA(vr <= izq(sig.Valor) - 4, ("%s: «%s» se encima con «%s» (%.0f > %.0f)"):format(nombre, txt, tostring(sig.Valor:GetText()), vr, izq(sig.Valor)))
      REVISA(nr <= izq(sig.Nombre) - 4, ("%s: el nombre «%s» se encima con el de al lado"):format(nombre, tostring(n:GetText())))
    end
  end
  return vistas
end

local function texto(i) local t = Rs.Marco() return t and tostring(t.Cifras[i].Valor:GetText()) or "" end

PASO("La vuelta de la foto: 33:32, 106 mil y 102 objetos", function()
  pintar(33 * 60 + 32, 42 * 60 + 20, 106000, nil, 102)
  revisar("foto", 3)
  REVISA(texto(1) == "33:32", "el tiempo de la vuelta no sale corto: «" .. texto(1) .. "»")
  REVISA(texto(2):find("^106%s") ~= nil, "el daño no sale como «106 mil» (con espacio): «" .. texto(2) .. "»")
  REVISA(texto(3) == "102", "los objetos: «" .. texto(3) .. "»")
  SNAP("tarjeta-foto-" .. LOC, Rs.Marco())
end)

PASO("Lo más largo: 1 h 59 min 59 s, 9 999 999 de daño y 999 objetos", function()
  pintar(7199, 7300, 9999999, nil, 999)
  revisar("lo más largo", 3)
  if LOC == "esMX" then
    REVISA(texto(1) == "1 h 59 min", "más de una hora no sale «1 h 59 min»: «" .. texto(1) .. "»")
    REVISA(texto(2) == "10 M", "9 999 999 no sale «10 M»: «" .. texto(2) .. "»")
  end
  REVISA(not texto(2):find("%d[^%d%s,%.]"), "el daño va pegado a su unidad: «" .. texto(2) .. "»")
  SNAP("tarjeta-larga-" .. LOC, Rs.Marco())
end)

PASO("Curación y récord viejo; y solo dos cifras", function()
  pintar(65 * 60, nil, 50, 1234567, 1, "cura")
  revisar("curación", 3)
  if LOC == "esMX" then REVISA(texto(1) == "1 h 05 min", "1 h 5 min no sale «1 h 05 min»: «" .. texto(1) .. "»") end
  -- (revisor: sin récord, el nombre más largo: «Tu tiempo (récord: 1 h 01 min)», en dos líneas)
  pintar(7199, 3660, 9999999, nil, 999, nil, true)
  revisar("sin récord", 3)
  pintar(59, nil, nil, nil, 0)
  revisar("dos cifras", 2)
  REVISA(texto(1) == "0:59", "59 s no sale «0:59»: «" .. texto(1) .. "»")
end)

PASO("El podio dice el daño igual («106 mil de daño»)", function()
  local Po = MM.Podio
  if not (Po and Po.Cifra) then return end
  local s = tostring(Po.Cifra("dano", 106000))
  REVISA(not s:find("%d[^%d%s,%.]"), "el podio pega el número a su unidad: «" .. s .. "»")
  if LOC == "esMX" then REVISA(s:find("106 mil", 1, true) ~= nil, "el podio no dice «106 mil»: «" .. s .. "»") end
end)

Rs.Dano = danoReal
Rs.Ocultar()
-- La siguiente vuelta (tras el /reload), en otro idioma largo.
if VUELTA == 1 and AlfaPonerIdioma then AlfaPonerIdioma("deDE") end
if VUELTA == 2 and AlfaPonerIdioma then AlfaPonerIdioma("ruRU") end
PASO("el ratón sigue siendo del jugador", function() TIEMPO(1) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
