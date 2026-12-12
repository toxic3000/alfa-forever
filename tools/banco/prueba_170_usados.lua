-- Prueba de la 1.7.0 (E5): qué se usa en Oficios y oro, solo en tu PC.
--
-- En la 1.6.1 Planes empezó a contar sus botones (Alfa_Rutas/UsoPlanes.lua) y
-- así se supo qué sobraba. Oficios y oro (Mis oficios, Juntar, Pescar, Vender y
-- subastar) no contaba nada: para decidir qué quitar había que adivinar.
-- Ahora cada botón del Kit dice su clic (N.Uso, Alfa_Nucleo/Uso.lua) y cada
-- página, al verse, anota los suyos con 0. Lo dice `/alfa rendimiento`.
-- 1.7.1 (U1): ya son todas las páginas (prueba_171_uso): lo de Hoy también se
-- cuenta, en su página; y el detalle por página pasó a `/alfa uso` (Us.Detalle).
--   1. Al ver cada página de Oficios y oro se anotan todos sus botones.
--   2. Un clic cuenta una vez, en su página (y el botón hace lo suyo igual).
--   3. «Armar la ruta con 5» y «… con 7» son el mismo botón; lo de otra
--      página va en la suya y lo de ninguna no se cuenta.
--   4. `/alfa uso` dice por página lo usado y lo que nunca se tocó.
PRUEBA_AREA("1.7.0 qué se usa")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local format = string.format
local PAGINAS = { "oficios", "recoleccion", "pesca", "comercio" }
local Us = rawget(N, "Uso")

local function abrir(clave) N.Emitir("SHOW_OPTIONS", clave) RUN_TIMERS(3) end
local function vistaDe(clave)
  local hallada
  local function buscar(f, nivel)
    if hallada or nivel > 14 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      if rawget(h, "alfaPagina") == clave then hallada = h return end
      buscar(h, nivel + 1)
    end
  end
  buscar(UIParent, 1)
  return hallada
end
-- Los botones del Kit que se ven en una vista.
local function botonesDe(vista)
  local out = {}
  local function recorrer(f, nivel)
    if nivel > 12 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      if h:IsShown() then
        if (Us and Us.EsBoton) and Us.EsBoton(h) or (not Us and rawget(h, "alfaBoton")) then out[#out + 1] = h end
        recorrer(h, nivel + 1)
      end
    end
  end
  recorrer(vista, 1)
  return out
end
local function clicSinEfecto(b)
  local hizo = false
  if rawget(b, "alfaTarjeta") then
    local d = b.alfaDatos
    local f = d.alClic
    d.alClic = function() hizo = true end
    FIRE(b, "OnClick", "LeftButton")
    d.alClic = f
  else
    local f = b.alClic
    b.alClic = function() hizo = true end
    FIRE(b, "OnClick", "LeftButton")
    b.alClic = f
  end
  return hizo
end
PASO("1. al ver cada página de Oficios y oro se anotan todos sus botones", function()
  if not REVISA(type(Us) == "table" and type(Us.Pagina) == "function", "no existe N.Uso (nada cuenta qué se usa)") then return end
  Us.Olvidar()
  local total, anotados = 0, 0
  for _, p in ipairs(PAGINAS) do
    abrir(p)
    local v = vistaDe(p)
    if REVISA(v and v:IsVisible(), "no se ve la página " .. p) then
      local x = Us.Pagina(p)
      REVISA((x.n or 0) >= 1, format("la visita a %s no se contó", p))
      local bs = botonesDe(v)
      -- (Juntar, sin oficio de recolección ni ruta posible, solo enseña textos)
      if p ~= "recoleccion" then REVISA(#bs > 0, "la página " .. p .. " no tiene botones del Kit a la vista") end
      for _, b in ipairs(bs) do
        local clave = Us.Clave(b)
        total = total + 1
        if clave and x.b[clave] then anotados = anotados + 1
        else REVISA(false, format("en %s el botón «%s» no quedó anotado", p, tostring(clave or (b.Texto and b.Texto:GetText())))) end
      end
    end
  end
  print(format("  %d botones a la vista en las 4 páginas, %d anotados", total, anotados))
  REVISA(total > 0 and anotados == total, format("anotados %d de %d botones", anotados, total))
end)

PASO("2. un clic cuenta una vez, en su página, y el botón hace lo suyo", function()
  if not Us then return end
  abrir("comercio")
  local v = vistaDe("comercio")
  local b = v and botonesDe(v)[1]
  if not REVISA(b, "no hay un botón en Vender y subastar") then return end
  local clave = Us.Clave(b)
  local antes = (Us.Pagina("comercio").b[clave] or {}).n or 0
  REVISA(clicSinEfecto(b), "el botón dejó de hacer lo suyo")
  local despues = (Us.Pagina("comercio").b[clave] or {}).n or 0
  REVISA(despues == antes + 1, format("un clic en «%s» contó %d (debía contar 1)", tostring(clave), despues - antes))
end)

PASO("3. los números no hacen otro botón; lo de otras páginas, en la suya", function()
  if not Us then return end
  local v = CreateFrame("Frame", nil, UIParent)
  v:SetSize(300, 200) v:SetPoint("CENTER") v:Show()
  Us.Vigilar(v, "oficios")
  local b = K.Boton(v, "Armar la ruta con 5", function() end)
  b:SetPoint("CENTER")
  clicSinEfecto(b)
  b:SetTexto("Armar la ruta con 7")
  clicSinEfecto(b)
  local e = Us.Pagina("oficios").b["Armar la ruta con #"]
  REVISA(e and e.n == 2, format("«con 5» y «con 7» no son el mismo botón (%s)", tostring(e and e.n)))
  -- Otra página (Hoy), en la suya; ningún lado, nada.
  local otra = CreateFrame("Frame", nil, UIParent)
  Us.Vigilar(otra, "inicio")
  local b2 = K.Boton(otra, "Algo de Hoy", function() end)
  clicSinEfecto(b2)
  local b3 = K.Boton(UIParent, "Suelto", function() end)
  clicSinEfecto(b3)
  REVISA(Us.Pagina("oficios").b["Algo de Hoy"] == nil, "un botón de Hoy se contó en Mis oficios")
  REVISA((Us.Pagina("inicio").b["Algo de Hoy"] or {}).n == 1, "un botón de Hoy no se contó en Hoy (1.7.1: todas las páginas)")
  for p, x in pairs(Us.Datos().p) do
    REVISA(x.b["Suelto"] == nil, "un botón fuera de toda página se contó en " .. p)
  end
  -- Uno con su clave propia.
  local b4 = K.Boton(v, "Llévame", function() end, { uso = "oro.llevame" })
  clicSinEfecto(b4)
  REVISA((Us.Pagina("oficios").b["oro.llevame"] or {}).n == 1, "la clave propia (opts.uso) no se usó")
  v:Hide() otra:Hide()
end)

PASO("4. /alfa uso dice lo usado y lo que nunca se tocó", function()
  if not Us then return end
  local nombre = {}
  for _, p in ipairs(N.Ventana.Paginas()) do nombre[p.key] = p.name end
  local de = {}
  for _, l in ipairs(Us.Detalle()) do
    for _, p in ipairs(PAGINAS) do
      if l:sub(1, #nombre[p] + 11) == nombre[p] .. ", desde el " then de[p] = l end
    end
  end
  for _, p in ipairs(PAGINAS) do
    REVISA(de[p], "/alfa uso no dice nada de " .. p)
  end
  REVISA(de.comercio and de.comercio:find("botones usados", 1, true) and de.comercio:find("sin usar", 1, true),
    "la línea de Vender y subastar no dice lo usado y lo que no: " .. tostring(de.comercio))
  print("  " .. tostring(de.oficios))
  -- Nada crece sin fin: tope de claves por página.
  local v = CreateFrame("Frame", nil, UIParent)
  Us.Vigilar(v, "pesca")
  for i = 1, Us.TOPE + 20 do
    local b = K.Boton(v, "Botón " .. string.char(65 + i % 26) .. string.char(65 + math.floor(i / 26)), function() end)
    clicSinEfecto(b)
  end
  -- Un texto largo en otro idioma: la clave no parte una letra a la mitad.
  for _, texto in ipairs({ "Продать то, что возьмёт торговец, и поставить остальное", "상인에게 팔 수 있는 모든 것을 지금 바로 판매하기 버튼", "把商人要的东西全部卖掉并把剩下的放到拍卖行去出售吧" }) do
    local clave = Us.Clave(K.Boton(v, texto, function() end))
    REVISA(clave and #clave <= 48, "la clave pasa de 48 bytes: " .. tostring(clave and #clave))
    -- (el banco no trae la biblioteca utf8, como el juego: se cuenta a mano)
    local resto = clave and clave:gsub("[\192-\244][\128-\191]+", function(c)
      local b1 = c:byte()
      local largo = b1 >= 240 and 4 or b1 >= 224 and 3 or 2
      return #c == largo and "" or nil
    end) or "\128"
    REVISA(not resto:find("[\128-\255]"), "la clave parte una letra: " .. texto)
    REVISA(clave and texto:sub(1, #clave) == clave, "la clave no es el principio del texto: " .. tostring(clave))
  end
  local k = 0
  for _ in pairs(Us.Pagina("pesca").b) do k = k + 1 end
  REVISA(k <= Us.TOPE + 1, format("la página de pesca guarda %d claves (tope %d)", k, Us.TOPE))
  v:Hide()
  N.Emitir("HIDE_OPTIONS")
  if N.Ventana and N.Ventana.frame then N.Ventana.frame:Hide() end
  TIEMPO(2)
  RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
