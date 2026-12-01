-- Prueba de la 1.5.0 (mapa, tercera ronda; paridad con la 1.4.6 en el banco fiel): el mapa de
-- Alfa con los rectángulos de verdad (tools/mapas.json, que se enciman como en el juego), las
-- conversiones de verdad y la escala de verdad del lienzo.
-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
--   1. Al abrir el mapa (de cerca, sobre ti) el arte del mundo y del continente nunca sale
--      estirado de más (FIEL_ARTE_ESTIRADO), ni en el primer cuadro ni ya cargado.
--   2. «Ir a» Elwynn llega a su detalle y la tierra de la vista queda cubierta por el arte de
--      sus zonas (máscaras de verdad sobre rectángulos de verdad): no asoma el agua.
--   4. Ningún nombre del mapa es un número («Zona 2548»): en los cuatro continentes.
--   5. Tu marca no tapa el nombre de tu zona («Durotar» se leía «D…r»).
--   (de cerca, ninguna zona a la vista se estira de más: el tope del zoom las mira todas)
--   6. Las salidas de zona (Entradas.lua) se arman una vez por sesión y repartidas entre cuadros.
--   3. El título del mapa dice dónde estás mirando (la zona y sus niveles), aunque el juego no
--      conteste qué hay en el punto (la rejilla que Alfa midió viaja en RejillaDatos.lua).
-- Con BANCO_FOTOS_MAPA=sufijo deja tools/banco/shot-150-mapa-fiel-<vista>-<sufijo>.png.
PRUEBA_AREA("1.5.0 mapa fiel")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")
local Lz, Geo = Mu.Lienzo, Mu.Geo
local foto = os.getenv("BANCO_FOTOS_MAPA")
local dist = os.getenv("ALFA_DIST") or "dist"
SNAPSHOTS = SNAPSHOTS or {}
local function snap(nombre, raiz)
  if not foto or not raiz then return end
  local entries, l, b, w, h = DUMP(raiz)
  SNAPSHOTS["150-mapa-fiel-" .. nombre .. "-" .. foto] = { entries = entries, l = l, b = b, w = w, h = h }
end

N.Datos("mundo").atajosVistos = true -- (la tarjeta «Así se usa» no tapa las capturas)
N.PonerAjuste("mundo.detalle", true)
local W

-- El arte del mundo (947) o de un continente (1414, 1415) estirado de más (FIEL_ARTE_ESTIRADO).
-- (El de las zonas lo limita el zoom del mapa, NITIDEZ en Ventana.lua, por el punto del centro.)
local function estirados(et)
  if not rawget(_G, "FIEL_ARTE_ESTIRADO") then return end
  local lista = FIEL_ARTE_ESTIRADO(W)
  local grandes = {}
  for _, l in ipairs(lista) do
    local mapa = tonumber(tostring(l):match("%(mapa (%d+)%)"))
    if mapa == 947 or mapa == 1414 or mapa == 1415 then grandes[#grandes + 1] = l end
  end
  REVISA(#grandes == 0, ("%s: %d piezas del arte del mundo o del continente estiradas de más: %s"):format(et, #grandes, tostring(grandes[1])))
end

PASO("al abrir, ni el mundo ni el continente salen estirados", function()
  REVISA(rawget(_G, "BANCO_FIEL"), "esta prueba es del banco fiel (BANCO_FIEL=1)")
  Mu.Ventana.Abrir()
  W = rawget(_G, "AlfaMundoMapa")
  REVISA(W and W:IsShown(), "no se abrió el mapa de Alfa")
  TIEMPO_CORTO(0.05)
  estirados("en el primer cuadro")
  TIEMPO(1.5)
  estirados("ya cargado")
  snap("abrir", W)
end)

-- La máscara de una zona (Media/Territorios/<zona>.tga): alfa(u, v) con u, v en 0..1.
local mascaras = {}
local function mascara(id)
  if mascaras[id] ~= nil then return mascaras[id] or nil end
  local f = io.open(dist .. (id == "orilla" and "/Alfa_Mundo/Media/Borde/borde-ciudad.tga" or ("/Alfa_Mundo/Media/Territorios/" .. id .. ".tga")), "rb")
  if not f then mascaras[id] = false return nil end
  local d = f:read("*a") f:close()
  local w, h = d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256
  local arriba = math.floor((d:byte(18) or 0) / 32) % 2 == 1
  local base = 19 + d:byte(1)
  local fn = function(u, v)
    local x, y = math.min(w - 1, math.max(0, math.floor(u * w))), math.min(h - 1, math.max(0, math.floor(v * h)))
    if not arriba then y = h - 1 - y end
    return d:byte(base + (y * w + x) * 4 + 3) / 255
  end
  mascaras[id] = fn
  return fn
end

PASO("«ir a» Elwynn: su detalle y la tierra cubierta por el arte de sus zonas", function()
  -- (el estilo clásico: el arte de las zonas con sus máscaras. Con el terreno, el de fábrica, la
  -- tierra la cubren los mosaicos del minimapa: prueba_150_terreno.lua)
  N.PonerAjuste("mundo.estiloMapa", "clasico")
  Mu.Ventana.IrAZona(1429)
  TIEMPO(1.5)
  local a = Lz.Ahora()
  REVISA(a.z >= 3.6, ("«ir a» Elwynn se quedó en el zoom %.1f: no entra el arte de las zonas"):format(a.z))
  local t = Lz.Tapa and Lz.Tapa()
  REVISA(t == 1, "de cerca sobre Elwynn, el arte de las zonas no terminó de tapar al continente (" .. tostring(t) .. ")")
  -- La tierra de la vista (la rejilla que midió el juego) y lo que la cubre: el arte base
  -- a la vista de cada zona armada, con su máscara, sobre su rectángulo de verdad.
  local R = Mu.REJILLA
  REVISA(type(R) == "table" and R[1415], "falta la rejilla de zonas en el paquete (RejillaDatos.lua)")
  if not (type(R) == "table" and R[1415]) then snap("elwynn", W) return end
  local Wl, Hl = Lz.Tamano()
  local l, r, tt, b = Geo.Rect(1415)
  local g = R[1415]
  local lado = g.lado
  local cubren = {}
  for _, z in ipairs(Lz.Zonas()) do
    if z.base and z.base:IsVisible() and mascara(z.id) then cubren[#cubren + 1] = z end
  end
  local tierra, huecos, ejemplo, porZona = 0, 0, nil, {}
  -- (una zona sin arte del juego, como las de Forever que el banco no dibuja, no cuenta)
  local sinArte = {}
  for _, z in ipairs(Lz.Zonas()) do if z.sinArte then sinArte[z.id] = true end end
  for j = 0, lado - 1 do
    for i = 0, lado - 1 do
      local u, v = l + (i + 0.5) / lado * (r - l), tt + (j + 0.5) / lado * (b - tt)
      local x, y = u * Wl, v * Hl
      if x > a.x0 and x < a.x1 and y > a.y0 and y < a.y1 then
        local zona = N.Mapas.ZonaEn(g, lado, (i + 0.5) / lado, (j + 0.5) / lado)
        if zona and zona > 0 and not sinArte[zona] then
          tierra = tierra + 1
          local vacio = 1
          for _, z in ipairs(cubren) do
            if x >= z.l and x < z.l + z.w and y >= z.t and y < z.t + z.h then
              vacio = vacio * (1 - mascara(z.id)((x - z.l) / z.w, (y - z.t) / z.h))
            end
          end
          -- y el mapa de una ciudad a la vista, con su orilla (Media/Borde/borde-ciudad.tga)
          local orilla = mascara("orilla")
          for _, c in ipairs(Lz.Ciudades()) do
            if orilla and c.visible and c.marco:IsVisible() and x >= c.l and x < c.l + c.w and y >= c.t and y < c.t + c.h then
              vacio = vacio * (1 - orilla((x - c.l) / c.w, (y - c.t) / c.h) * (c.marco:GetAlpha() or 1))
            end
          end
          if 1 - vacio < 0.9 then
            huecos = huecos + 1
            porZona[zona] = (porZona[zona] or 0) + 1
            ejemplo = ejemplo or ("zona %d en %.3f, %.3f (cubre %.2f)"):format(zona, u, v, 1 - vacio)
          end
        end
      end
    end
  end
  REVISA(tierra > 50, "casi no hay tierra en la vista (" .. tierra .. " casillas)")
  local cuales = {}
  for z, n in pairs(porZona) do cuales[#cuales + 1] = z .. "×" .. n end
  table.sort(cuales)
  -- (queda ~1 %: la orilla del rectángulo de una ciudad que se sale del dibujo de su zona,
  -- p. ej. el oeste de Ventormenta; solo la cubre el mapa de la ciudad, que ahí se desvanece)
  REVISA(huecos <= tierra * 0.015, ("%d de %d casillas de tierra de la vista sin arte de zona (se ve el agua): %s; por zona %s"):format(huecos, tierra, tostring(ejemplo), table.concat(cuales, " ")))
  snap("elwynn", W)
end)
-- (de vuelta al terreno, el de fábrica, para lo que sigue)
N.PonerAjuste("mundo.estiloMapa", nil)
TIEMPO(1.5)

PASO("el título dice la zona que miras", function()
  local hay, visto = false, {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and f:IsVisible() then
      local txt = tostring(rawget(f, "_text") or "")
      local p, dentro = f, false
      for _ = 1, 30 do if not p then break end if p == W then dentro = true break end p = rawget(p, "_parent") end
      if dentro and txt:find("·", 1, true) then visto[#visto + 1] = txt end
      if dentro and txt:find("^Bosque de Elwynn  ·") then hay = true end
    end
  end
  REVISA(hay, "sobre Elwynn el título no dice «Bosque de Elwynn · niveles» (se ve: " .. table.concat(visto, " | ") .. ")")
end)

-- de cerca, como la rueda del ratón (o el botón «+» de paridad.lua) tres veces
PASO("de cerca sobre Elwynn, sin arte estirado", function()
  for _ = 1, 3 do
    Mu.Ventana.Rueda(nil, 1)
    TIEMPO_CORTO(0.5)
  end
  TIEMPO(1.5)
  estirados("de cerca")
  -- y tampoco el de ninguna zona a la vista (el tope del zoom mira todas, no solo la del
  -- centro: antes una vecina de arte más chico salía a 2,2 veces)
  if rawget(_G, "FIEL_ARTE_ESTIRADO") then
    local lista, peor = FIEL_ARTE_ESTIRADO(W)
    REVISA(#lista == 0, ("de cerca: %d piezas de arte de zona estiradas de más (la peor a %.1f veces): %s"):format(#lista, peor or 0, tostring(lista[1])))
  end
  REVISA(Lz.Tapa and Lz.Tapa() == 1, "de cerca, el arte de las zonas no tapa al continente")
  snap("cerca", W)
end)

-- Ningún número de mapa a la vista: cada nombre de zona y de pin, en los cuatro
-- continentes, a varios zooms, y el título.
PASO("ningún nombre del mapa es un número («Zona 2548»)", function()
  local Mc = Mu.Marcas
  REVISA(Mc.TextosVisibles, "falta Marcas.TextosVisibles")
  if not Mc.TextosVisibles then return end
  local malos, vistos = {}, 0
  local function revisar(donde)
    local textos = Mc.TextosVisibles()
    local cab = rawget(W, "Cabecera")
    if cab and cab.Subtitulo then textos[#textos + 1] = cab.Subtitulo:GetText() end
    for _, t in ipairs(textos) do
      vistos = vistos + 1
      t = tostring(t)
      if t:find("%d%d%d") or t:find("Zona %d") then malos[#malos + 1] = donde .. ": «" .. t .. "»" end
    end
  end
  local a = Lz.Ahora()
  for _, cont in ipairs({ 1414, 1415, 1463, 1464 }) do
    local l, r, t, b = Geo.Rect(cont)
    if l then
      for _, z in ipairs({ 1.4, 2.5, 4, 7 }) do
        local Wl = Lz.Tamano()
        local k = a.vw / ((r - l) * Wl) * z * 0.9
        Lz.Colocar((l + r) / 2, (t + b) / 2, k, a.vw, a.vh, z)
        Mu.Marcas.Colocar((l + r) / 2, (t + b) / 2, k, a.vw, a.vh, z)
        revisar(cont .. " a " .. z)
      end
    end
  end
  for _, zona in ipairs(Lz.Zonas()) do
    Mu.Ventana.IrAZona(zona.id)
    TIEMPO_CORTO(0.2)
    revisar("zona " .. zona.id)
  end
  REVISA(vistos > 20, "casi no hubo nombres que revisar (" .. vistos .. ")")
  REVISA(#malos == 0, #malos .. " nombres que son un número: " .. table.concat(malos, ", ", 1, math.min(#malos, 6)))
end)

PASO("tu marca no tapa el nombre de tu zona", function()
  local Mc = Mu.Marcas
  REVISA(Mc.Encimados, "falta Marcas.Encimados")
  if not Mc.Encimados then return end
  -- como al abrir: sobre ti, en Durotar (estás en su centro)
  Mu.Ventana.IrAZona(1411)
  TIEMPO(1)
  local a = Lz.Ahora()
  for _, z in ipairs({ a.z, a.z * 0.6, a.z * 0.35 }) do
    local k = a.k * z / a.z
    local u, v = (a.x0 + a.x1) / 2 / Lz.Tamano(), (a.y0 + a.y1) / 2 / select(2, Lz.Tamano())
    Lz.Colocar(u, v, k, a.vw, a.vh, z)
    Mc.Colocar(u, v, k, a.vw, a.vh, z)
    local tapados = Mc.Encimados()
    REVISA(#tapados == 0, ("a zoom %.1f tu marca tapa: %s"):format(z, table.concat(tapados, ", ")))
  end
  snap("durotar", W)
end)

PASO("las salidas de zona se arman una vez y por partes", function()
  local E = Mu.Entradas
  if not (E and E.Olvidar and E.Refrescar and E.Salidas) then REVISA(false, "falta Entradas") return end
  -- ya armadas por lo de antes: pedirlas otra vez no las rehace
  for _ = 1, 40 do if E.Salidas() then break end RUN_TIMERS(1) end
  local hechas = E.Salidas()
  REVISA(hechas, "las salidas de zona no se terminaron de armar")
  E.Refrescar() E.Preparar() RUN_TIMERS(3)
  REVISA(E.Salidas() == hechas, "pedirlas otra vez (abrir el mapa, la página Mundo) las volvió a armar")
  -- desde cero: una vuelta del reloj no alcanza (se arman de a PRESUPUESTO_MS por cuadro)
  E.Olvidar()
  E.Refrescar()
  RUN_TIMERS(1)
  REVISA(E.Salidas() == nil, "las salidas se armaron de una sola vez (sin repartir entre cuadros)")
  for _ = 1, 400 do if E.Salidas() then break end RUN_TIMERS(1) end
  REVISA(E.Salidas(), "las salidas de zona no se terminaron de armar por partes")
end)

if Mu.Ventana.Cerrar then Mu.Ventana.Cerrar() elseif W then W:Hide() end
N.PonerAjuste("mundo.detalle", nil)
PRUEBA_FIN()
