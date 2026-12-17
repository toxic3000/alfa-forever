-- Prueba de la 1.8.0 (frente 2, la voz de Lya): habla tan poco como antes, pero con su voz.
--
-- Toxic pidió mejorar cómo habla Lya. Lo que se revisa (docs/notas-1.8.0/lya-voz.md):
--   4. Los avisos de Alfa que dice Lya: una entrada suya (cambia de una vez a otra) y abajo el dato
--      (número, nombre) con sus botones de siempre, en dos renglones; el aviso completo, en su historial.
--      Antes repetía «título. texto» tal cual y perdía los botones con alClic.
--   5. Ninguna categoría de Frases.lua que se repite tiene menos de 6 frases; ninguna frase sale dos
--      veces en la misma semana sin pedirla; «cuándo la dijo» se anota solo si de verdad salió.
--   6. *mueve la cola* ya no se escribe: es su pose. Con «Menos movimiento» el texto lo vuelve a decir.
--      La cara triste se sienta con las orejas caídas (triste) y la feliz menea la cola (feliz):
--      las poses nuevas del dibujo de la 1.8.0 (prueba_180_lya_aspecto.lua).
--   7. Ningún globo pasa de 120 letras (español e inglés): lo largo sigue con «¿Y luego?».
PRUEBA_AREA("1.8.0 voz de Lya")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local Ly = NS_OF("Alfa_Lya")
local Ce, UI, Vz, F = Ly.Cerebro, Ly.UI, Ly.Voz, Ly.FRASES
local L = Ly.L
-- (con el código de antes no hay Voz.lua ni UI.PoseAhora: lo demás se revisa igual y falla)
local VOCES = Vz and Vz.AVISOS or {}
local function poseAhora() return UI.PoseAhora and UI.PoseAhora() or "?" end
local datos = function() return N.DatosPersonaje("lya") end
TIEMPO(5)

-- Lya a la vista (como con el juego abierto) y su globo de verdad.
Ce.Activa = function() return true end
UI.Visible = function() return true end
local g -- el globo
local function globo()
  g = UI.Globo()
  return g and g:IsShown() and g.Texto and g.Texto:GetText() or nil
end
local function callar() if UI.Callar then UI.Callar(true) end TIEMPO_CORTO(0.5) end
-- Lo que dice, sin «Lya:» ni colores.
local function dice()
  local t = globo()
  if type(t) ~= "string" then return nil end
  t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  return (t:gsub("^[^:]*:%s*", ""))
end
local function letras(s)
  local n = 0
  for ch in s:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
    local b = ch:byte()
    n = n + ((b >= 0xE3 and b <= 0xED) and 2 or 1)
  end
  return n
end
local function boton(i)
  local b = g and g["B" .. i]
  return b and b:IsShown() and b.alfaAccion or nil
end

PASO("los archivos nuevos están cargados", function()
  REVISA(type(Vz) == "table" and Vz.Aviso and Vz.Cuerpo and Vz.Partir, "falta Alfa_Lya/Voz.lua (la voz de Lya)")
  REVISA(UI.PoseAhora, "falta UI.PoseAhora (la pose que se ve)")
end)

---------------------------------------------------------------------------
-- 5. Menos repetición
---------------------------------------------------------------------------
PASO("5: toda categoría que se repite tiene 6 frases o más", function()
  local pocas = {}
  for cat, lista in pairs(F) do
    -- (los hitos y la presentación salen una sola vez en la vida)
    if type(lista) == "table" and not cat:find("^hito") and cat ~= "presentacion" and #lista < 6 then
      pocas[#pocas + 1] = cat .. "=" .. #lista
    end
  end
  table.sort(pocas)
  print("PRUEBA: categorías con menos de 6 frases: " .. #pocas)
  REVISA(#pocas == 0, "categorías con menos de 6 frases: " .. table.concat(pocas, ", "))
end)

PASO("5: «cuándo la dijo» se anota solo si de verdad salió", function()
  local d = datos()
  d.cuando = {}
  local visible = UI.Visible
  UI.Visible = function() return false end -- (escondida: no puede decir nada)
  local dijo = Ce.DecirDe("carino", { pedido = true })
  UI.Visible = visible
  REVISA(not dijo, "escondida dijo algo")
  local n = 0
  for _ in pairs(d.cuando) do n = n + 1 end
  REVISA(n == 0, "anotó «cuándo» de una frase que no salió (" .. n .. ")")
  callar()
  REVISA(Ce.DecirDe("carino", { pedido = true }) == true, "a la vista no dijo la frase de cariño")
  n = 0
  for k in pairs(d.cuando) do if k:find("^carino") then n = n + 1 end end
  REVISA(n == 1, "dijo una frase y anotó " .. n)
  callar()
end)

PASO("5: una semana sin repetir una frase (lo importante incluido); si ya dijo todas, se calla", function()
  local Me = Ly.Memoria
  Me.Olvidar()
  datos().cuando = {}
  local vistas, repetidas, calladas = {}, 0, 0
  for vez = 1, #F.muerte + 2 do
    callar()
    local ok = Ce.DecirDe("muerte", { importante = true, tope = false, cara = "atenta" })
    local t = ok == true and dice() or nil
    if t then
      if vistas[t] then repetidas = repetidas + 1 end
      vistas[t] = true
    else
      calladas = calladas + 1
    end
    NOW = NOW + 3600 -- (una caída cada hora, la misma semana)
  end
  print(("PRUEBA: %d caídas en la semana: %d frases distintas, %d repetidas, %d calladas"):format(#F.muerte + 2, #F.muerte - calladas + 2, repetidas, calladas))
  REVISA(repetidas == 0, "repitió " .. repetidas .. " frases de ánimo en la misma semana")
  REVISA(calladas == 2, "tras decir las " .. #F.muerte .. " frases no se calló (" .. calladas .. ")")
  -- Pedida con clic, sí la repite.
  callar()
  REVISA(Ce.DecirDe("muerte", { pedido = true }) == true, "pedida con clic no la dijo")
  callar()
end)

---------------------------------------------------------------------------
-- 6. El cuerpo
---------------------------------------------------------------------------
local conAsteriscos = {}
for cat, lista in pairs(F) do
  for i, t in ipairs(lista) do if t:find("%*") then conAsteriscos[#conAsteriscos + 1] = { cat, i } end end
end
table.sort(conAsteriscos, function(a, b) return a[1] .. a[2] < b[1] .. b[2] end)

PASO("6: las acciones entre asteriscos son su pose, no texto", function()
  local mal, poses = {}, {}
  for _, x in ipairs(conAsteriscos) do
    callar()
    local id = x[1] .. x[2]
    Ce.Decir({ id = id, texto = L[F[x[1]][x[2]]], pedido = true })
    local t = dice() or ""
    if t:find("%*") or t == "" then mal[#mal + 1] = id .. ": " .. t end
    local a = UI.Actual and UI.Actual()
    poses[#poses + 1] = id .. "=" .. tostring(poseAhora()) .. (a and a.accion and "" or " (sin acción)")
  end
  print("PRUEBA: " .. #conAsteriscos .. " frases con acción: " .. table.concat(poses, " "))
  REVISA(#conAsteriscos > 0, "no hay frases con acción que probar")
  REVISA(#mal == 0, "con asteriscos o vacías en el globo: " .. table.concat(mal, " | "))
  -- Una en particular: se echa un ratito = dormida (con los ojos cerrados, como dice).
  callar()
  Ce.Decir({ id = "ambiente12", texto = L[F.ambiente[12]], pedido = true })
  REVISA(poseAhora() == "dormir", "«se echa un ratito» no se echa: " .. tostring(poseAhora()))
  REVISA(dice() == "No estoy dormida, estoy vigilando con los ojos cerrados.", "el texto quedó: " .. tostring(dice()))
  callar()
end)

PASO("6: con «Menos movimiento» no hay pose y el texto dice la acción", function()
  local menos = K.MenosMovimiento
  K.MenosMovimiento = function() return true end
  callar()
  Ce.Decir({ id = "ambiente12", texto = L[F.ambiente[12]], pedido = true })
  local t = dice() or ""
  K.MenosMovimiento = menos
  REVISA(t:find("(se echa un ratito)", 1, true) and not t:find("%*"), "con Menos movimiento no dice la acción: " .. t)
  REVISA(poseAhora() ~= "dormir", "con Menos movimiento hizo la pose")
  callar()
end)

PASO("6: la cara: triste se sienta con las orejas caídas, feliz menea la cola", function()
  callar()
  Ce.Decir({ texto = "Prueba triste.", pedido = true, cara = "triste" })
  REVISA(poseAhora() == "triste", "triste no se puso triste: " .. tostring(poseAhora()))
  callar()
  Ce.Decir({ texto = "Prueba feliz.", pedido = true, cara = "feliz" })
  REVISA(poseAhora() == "feliz", "feliz: " .. tostring(poseAhora()))
  callar()
end)

---------------------------------------------------------------------------
-- 7. 120 letras por globo
---------------------------------------------------------------------------
-- Todos los textos de Lya (español e inglés), de su Textos.lua.
local textos = {}
do
  local f = io.open("src/Alfa_Lya/Textos.lua", "rb")
  local s = f and f:read("*a") or ""
  if f then f:close() end
  for es, en in s:gmatch('%["(.-[^\\])"%]%s*=%s*"(.-[^\\])"') do
    textos[#textos + 1] = { es, en }
  end
end

PASO("7: ningún texto de Lya pasa de 120 letras por globo (español e inglés)", function()
  local largosEs, largosEn, partidos, malEs, malEn = 0, 0, 0, {}, {}
  for _, p in ipairs(textos) do
    for k = 1, 2 do
      local t = p[k]:gsub('\\"', '"')
      if letras(t) > 120 then
        if k == 1 then largosEs = largosEs + 1 else largosEn = largosEn + 1 end
        local partes = Vz and Vz.Partir(t) or { t }
        partidos = partidos + 1
        for _, x in ipairs(partes) do
          if letras(x) > 120 then
            local m = k == 1 and malEs or malEn
            m[#m + 1] = letras(x) .. ": " .. x
            break
          end
        end
      end
    end
  end
  print(("PRUEBA: textos de más de 120 letras: %d en español, %d en inglés; partidos: %d; que siguen largos: %d y %d")
    :format(largosEs, largosEn, partidos, #malEs, #malEn))
  REVISA(#textos > 1000, "no leí los textos de Lya (" .. #textos .. ")")
  REVISA(#malEs == 0, "en español siguen largos: " .. table.concat(malEs, " | ", 1, math.min(3, #malEs)))
  REVISA(#malEn == 0, "en inglés siguen largos: " .. table.concat(malEn, " | ", 1, math.min(3, #malEn)))
end)

PASO("7: lo largo sale en dos globos con «¿Y luego?» y los botones al final", function()
  callar()
  local largo = "Los cinco Aspectos Dragón recibieron su poder de los titanes: Alexstrasza la vida, Ysera el sueño, Nozdormu el tiempo, Malygos la magia y Neltharion la tierra."
  local hecho = false
  Ce.Decir({ texto = largo, pedido = true, acciones = { { texto = "Otro dato", fn = function() hecho = true end } } })
  local t1 = dice() or ""
  REVISA(letras(t1) <= 120, "el primer globo tiene " .. letras(t1) .. " letras")
  local b = boton(1)
  REVISA(b and b.texto == L["¿Y luego?"], "el primer globo no trae «¿Y luego?»: " .. tostring(b and b.texto))
  REVISA(Ce.historial[1] and Ce.historial[1].texto == largo, "el historial no guardó el texto completo")
  if not b then return end
  FIRE(g.B1, "OnClick", "LeftButton")
  TIEMPO_CORTO(0.3)
  local t2 = dice() or ""
  print("PRUEBA: «" .. t1 .. "» + ¿Y luego? + «" .. t2 .. "»")
  REVISA(t2 ~= "" and t2 ~= t1 and letras(t2) <= 120, "el segundo globo: " .. t2)
  local b2 = boton(1)
  REVISA(b2 and b2.texto == "Otro dato", "el último globo no trae su botón: " .. tostring(b2 and b2.texto))
  callar()
end)

---------------------------------------------------------------------------
-- 4. Los avisos con su voz
---------------------------------------------------------------------------
local function fn() end
-- Como los arman sus módulos (los textos, los mismos de cada aviso).
local AVISOS = {
  { "lista", "Guardia Thomas", { titulo = L["¡Lista para entregar!"], texto = "«Los kobolds de la mina»: se entrega con Guardia Thomas.",
    acciones = { { texto = "Llévame a entregarla", alClic = fn } } } },
  { "lista", "«Lobos a la vista»", { titulo = string.format(L["%d misiones listas para entregar"], 3), texto = "«Lobos a la vista», «Pieles», «Carne»" } },
  { "bolsas", "2 casillas", { id = "bolsasLlenas", titulo = "Tus bolsas se están llenando",
    texto = "Te quedan 2 casillas libres. Lo primero que puedes soltar: Piel ligera (5 c). En total, 4 cosas por unos 12 c.",
    acciones = { { texto = "Tu siguiente bolsa", alClic = fn } } } },
  { "bolsas", "3 de 80", { titulo = "Tus bolsas están casi llenas", texto = "Te quedan 3 de 80 espacios Vende lo gris con cualquier comerciante.",
    lyaVoz = "hoy.bolsas", lyaDato = "Te quedan 3 de 80 espacios", acciones = { { texto = "Abrir bolsas", fn = fn } } } },
  { "reparar", "18 %", { titulo = "¡Repara tu equipo!", texto = "Pecho: 18 % Pasa con un herrero antes de la siguiente pelea.",
    lyaVoz = "hoy.durabilidad", lyaDato = "Pecho: 18 %", acciones = { { texto = "Llévame a reparar", fn = fn } } } },
  { "entrenar", "3 habilidades", { id = "inicio.entrenar", titulo = "Tienes habilidades nuevas",
    texto = "3 habilidades por aprender  ·  1 o 20 p. Tu entrenador: Ilsa Corbin (Ventormenta).", accion = { texto = "Llévame", alClic = fn } } },
  { "descanso", "45 %", { titulo = "Estás descansando", texto = "XP descansada: 45 % de un nivel Sigue en la posada y crece sola.",
    lyaVoz = "hoy.descanso", lyaDato = "XP descansada: 45 % de un nivel" } },
  { "descansoBajo", "XP normal", { titulo = "Se acabó tu XP descansada", texto = "Ahora ganas la XP normal Duerme en una posada para juntar más.",
    lyaVoz = "hoy.descansoBajo", lyaDato = "Ahora ganas la XP normal" } },
  { "bolsaNueva", "Bolsa de lino", { id = "bolsas.bolsaNueva", titulo = "Ponte la bolsa",
    texto = "Bolsa de lino (6 casillas) está dentro de tus bolsas. Póntela y gana espacio.", acciones = { { texto = "Ponérmela", alClic = fn } } } },
  { "mazmorra", "Minas de la Muerte", { id = "mazmorras.entrada", titulo = "Entraste a Minas de la Muerte",
    texto = "Tiene 6 jefes.\nTe faltan 2 misiones de aquí.", acciones = { { texto = "Ver sus jefes", alClic = fn } } } },
  { "jefe", "Rhahk'Zor", { titulo = string.format(L["Descubriste a %s"], "Rhahk'Zor"), texto = "Minas de la Muerte",
    accion = { texto = "Ver su botín", alClic = fn } } },
  { "alSalir", "Tus bolsas", { id = "nucleo.alSalirMazmorra", titulo = "Mientras cazabas adentro",
    texto = "• ¡Lista para entregar!\n• Tus bolsas están llenas\n• Ponte la bolsa\ny 2 más", acciones = { { texto = "Ver", alClic = fn } } } },
  { "oficio", "Minería 75", { id = "recoleccion.nuevo.mineria", titulo = "¡Minería 75!",
    texto = "Ya puedes minar Estaño. «Llévame» te lleva a la zona más cercana de tu nivel.", acciones = { { texto = "Llévame", alClic = fn } } } },
}
local function unir(o)
  local t, x = o.titulo or "", o.texto or ""
  if t:find("[%.!?:…]$") then return t .. " " .. x end
  return t .. ". " .. x
end
local function esVoz(tipo, t)
  for _, v in ipairs(VOCES[tipo] or {}) do
    if t:sub(1, #L[v]) == L[v] then return true end
  end
  return false
end

PASO("4: los avisos con su voz, el dato y sus botones, en dos renglones", function()
  local conVoz, antes, despues, mal, lineas = 0, 0, 0, {}, {}
  local tipos = {}
  for _, x in ipairs(AVISOS) do
    local tipo, dato, o = x[1], x[2], x[3]
    callar()
    local dijo = K.AvisoPorLya(o)
    local t = dice() or ""
    if not dijo or t == "" then
      mal[#mal + 1] = tipo .. ": no lo dijo"
    else
      if esVoz(tipo, t) then conVoz = conVoz + 1 tipos[tipo] = true else mal[#mal + 1] = tipo .. " sin su voz: " .. t end
      if not t:find(dato, 1, true) then mal[#mal + 1] = tipo .. " perdió el dato «" .. dato .. "»: " .. t end
      local ac = o.accion or (o.acciones and o.acciones[1])
      local b = boton(1)
      if ac and not (b and b.texto == ac.texto) then mal[#mal + 1] = tipo .. " perdió su botón «" .. ac.texto .. "»" end
      local n = g.Texto:GetNumLines()
      lineas[#lineas + 1] = n
      if n > 2 then mal[#mal + 1] = tipo .. " en " .. n .. " renglones: " .. t end
      if Ce.historial[1].texto ~= unir(o) then mal[#mal + 1] = tipo .. ": el historial no guardó el aviso completo" end
      antes = antes + letras(unir(o))
      despues = despues + letras(t)
      print("PRUEBA: " .. tipo .. " → " .. t:gsub("\n", " / "))
    end
  end
  local nt = 0
  for _ in pairs(tipos) do nt = nt + 1 end
  print(("PRUEBA: tipos de aviso con su voz: %d; largo medio %.1f → %.1f letras; renglones: %s")
    :format(nt, antes / #AVISOS, despues / #AVISOS, table.concat(lineas, " ")))
  REVISA(nt >= 10, "tipos de aviso con su voz: " .. nt .. " (son 10 o más)")
  REVISA(despues <= antes, ("el largo medio subió: %.1f → %.1f"):format(antes / #AVISOS, despues / #AVISOS))
  REVISA(#mal == 0, table.concat(mal, " | "))
  callar()
end)

PASO("4: la misma clase de aviso cambia de entrada (y anota la que dijo, no la que eligió)", function()
  local vistas, n = {}, 0
  for vez = 1, 3 do
    callar()
    local o = { titulo = "¡Repara tu equipo!", texto = "Pecho: " .. (20 - vez) .. " % Pasa con un herrero.", lyaVoz = "hoy.durabilidad",
      lyaDato = "Pecho: " .. (20 - vez) .. " %" }
    K.AvisoPorLya(o)
    local t = (dice() or ""):match("^[^\n]+") or ""
    if not vistas[t] then n = n + 1 end
    vistas[t] = true
    NOW = NOW + 120
  end
  REVISA(n == 3, "tres avisos de reparar y solo " .. n .. " entradas distintas")
  callar()
end)

PASO("4: el aviso de Hoy le pasa a Lya su renglón con el dato", function()
  local I = NS_OF("Alfa_Inicio")
  local visto
  local porLya = K.PorLya
  K.PorLya = function(o) visto = o return porLya(o) end
  callar()
  I.Aviso.Mostrar({ clave = "durabilidad", tipo = "peligro", alEntrar = true, titulo = "¡Repara tu equipo!", linea = "Pecho: 12 %",
    texto = "Pasa con un herrero antes de la siguiente pelea.", segundos = 10 })
  K.PorLya = porLya
  REVISA(visto and visto.lyaVoz == "hoy.durabilidad" and visto.lyaDato == "Pecho: 12 %", "Hoy no le pasó lyaVoz/lyaDato: "
    .. tostring(visto and visto.lyaVoz) .. " / " .. tostring(visto and visto.lyaDato))
  local t = dice() or ""
  REVISA(esVoz("reparar", t) and t:find("Pecho: 12 %", 1, true), "el aviso de Hoy salió sin su voz: " .. t)
  callar()
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
