-- banco: BANCO_FIEL=1
-- Pruebas de la 1.7.2 (2): cambiar de estilo no congela (426-688 ms tras una sesión larga).
--   1. En el clic se pinta lo que se ve; lo oculto (textos incluidos) después, en el fondo, y acaba en unos segundos.
--   2. En pelea, el fondo espera.
--   3. Un texto oculto que se mide o cuya página se abre antes de que el fondo acabe, ya trae su letra.
--   4. Abrir una página justo tras el cambio se ve igual que abrirla con el fondo acabado.
--   5. La página de los estilos no se acomoda en el clic, y después una sola vez.
--   6. Las esquinas: entre estilos de la casa no se cortan otra vez; al entrar y salir de Clásico, todas (también las ocultas).
PRUEBA_AREA("1.7.2 cambiar de estilo")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
RELOJ_FIEL()
CUADROS_JUEGO(5, 60)
local N = AlfaNucleo
local K = N.Kit
local fmt = string.format
K.SetEstilo("alfa")
CUADROS_JUEGO(3, 60)

PASO("el clic pinta lo que se ve; lo oculto, en el fondo", function()
  local vista, tapada = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
  tapada:Hide()
  local ya, luego, caja = 0, 0, 0
  local fs = {}
  for i = 1, 300 do
    fs[i] = tapada:CreateFontString()
    K.Fuente(fs[i], "titulo")
    K.Pintar(fs[i], function() luego = luego + 1 end)
  end
  K.Pintar(vista:CreateTexture(), function() ya = ya + 1 end)
  local pieza = { marco = tapada }
  K.Pintar(pieza, function() caja = caja + 1 end)
  ya, luego, caja = 0, 0, 0
  K.SetEstilo("fogata")
  REVISA(ya == 1, "lo que se ve no se pintó en el clic: " .. ya)
  REVISA(luego == 0, fmt("%d textos que no se ven se pintaron en el clic", luego))
  REVISA(caja == 0, "una pieza del Kit que no se ve se pintó en el clic")
  -- 2. en pelea espera
  local combate = InCombatLockdown
  InCombatLockdown = function() return true end
  CUADROS_JUEGO(1, 60)
  REVISA(luego == 0, "el fondo del Kit corrió en plena pelea")
  InCombatLockdown = combate
  local n = 0
  while n < 600 and (K.FaltaFondo and K.FaltaFondo() or 0) > 0 do CUADROS_JUEGO(1 / 60, 60) n = n + 1 end
  print(fmt("lo oculto quedó pintado en %d cuadros", n))
  REVISA(luego == 300 and n < 600, fmt("el fondo no terminó: %d de 300 textos en %d cuadros", luego, n))
  REVISA(caja == 0, "lo oculto que no es texto espera a que se abra")
  tapada:Show()
  REVISA(caja == 1, "al abrirla no se pintó su pieza: " .. caja)
  REVISA(luego == 300, "los textos se pintaron otra vez al abrir: " .. luego)
  vista:Hide() tapada:Hide()
end)

PASO("medir un texto oculto justo tras el cambio: con la letra nueva", function()
  local tapada = CreateFrame("Frame", nil, UIParent)
  tapada:Hide()
  local function nuevo() local f = K.Texto(tapada, "cuerpo", "texto") f:SetText("La manada caza junta en las colinas") return f end
  local f1, f2, f3 = nuevo(), nuevo(), nuevo()
  local antes = f1:GetFont()
  K.SetEstilo("clasico")
  K.AnchoTexto(f1) K.AltoTexto(f2) K.Parrafo(f3, 120)
  for i, f in ipairs({ f1, f2, f3 }) do
    local t = f:GetFont()
    REVISA(t ~= antes, fmt("el texto %d se midió con la letra de antes (%s)", i, tostring(t)))
  end
  -- Cambiarle el color a uno que espera no le quita su letra.
  local f4 = tapada:CreateFontString()
  K.SetEstilo("alfa") CUADROS_JUEGO(3, 60)
  K.Letra(f4, "label") K.Colorear(f4, "text") f4:SetText("Avisos")
  local deAlfa = f4:GetFont()
  K.SetEstilo("clasico")
  K.Colorear(f4, "textDim")
  CUADROS_JUEGO(3, 60)
  REVISA(f4:GetFont() ~= deAlfa, "un texto al que le cambió el color se quedó con la letra del estilo anterior")
  K.SetEstilo("alfa")
  CUADROS_JUEGO(3, 60)
end)

-- Una foto de la ventana: lo que dibuja, dónde y con qué letra y color.
local function plano()
  local m = N.Ventana.frame
  local e, l0, b0 = DUMP(m)
  local out = {}
  for i, x in ipairs(e) do
    out[i] = fmt("%s|%s|%d|%d|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%s|%s", x.kind, tostring(x.tex or x.text), math.floor(x.l - l0 + 0.5),
      math.floor(x.b - b0 + 0.5), math.floor(x.w + 0.5), math.floor(x.h + 0.5), x.r or 0, x.g or 0, x.bb or 0, x.a or 0, x.alpha or 0,
      tostring(x.fontpath), tostring(x.size))
  end
  table.sort(out)
  return out
end

PASO("abrir una página justo tras el cambio: igual que con todo ya pintado", function()
  local paginas = { "bienvenida", "comodidades", "combate", "questing", "manada" }
  for _, p in ipairs(paginas) do Alfa.Fire("SHOW_OPTIONS", p) CUADROS_JUEGO(0.5, 60) end
  for _, id in ipairs({ "clasico", "fogata" }) do
    for _, p in ipairs(paginas) do
      local otra = p == "lya" and "manada" or "lya"
      Alfa.Fire("SHOW_OPTIONS", otra) CUADROS_JUEGO(0.5, 60)
      K.SetEstilo("alfa") CUADROS_JUEGO(3, 60)
      K.SetEstilo(id)
      Alfa.Fire("SHOW_OPTIONS", p)
      CUADROS_JUEGO(0.5, 60)
      local recien = plano()
      -- (la misma página con todo lo demás ya al día)
      CUADROS_JUEGO(3, 60)
      Alfa.Fire("SHOW_OPTIONS", otra) CUADROS_JUEGO(0.5, 60)
      Alfa.Fire("SHOW_OPTIONS", p) CUADROS_JUEGO(0.5, 60)
      local despues = plano()
      local mal = 0
      for i = 1, math.max(#recien, #despues) do
        if recien[i] ~= despues[i] then
          mal = mal + 1
          if mal == 1 then REVISA(false, fmt("%s en %s: %s\n   recién:  %s\n   después: %s", p, id, "distinta al abrirla justo tras el cambio", tostring(recien[i]), tostring(despues[i]))) end
        end
      end
      REVISA(#recien > 40, p .. ": la ventana no dibujó nada")
    end
  end
  K.SetEstilo("alfa") CUADROS_JUEGO(3, 60)
end)

PASO("la página de los estilos se acomoda después del clic, una vez", function()
  Alfa.Fire("SHOW_OPTIONS", "bienvenida") CUADROS_JUEGO(1, 60)
  local vista = NS_OF("Alfa_Bienvenida").vista
  REVISA(vista and vista:IsVisible(), "la página de Configuración no está a la vista")
  local veces, ref = 0, vista.Refresh
  vista.Refresh = function(...) veces = veces + 1 return ref(...) end
  K.SetEstilo("cristal")
  REVISA(veces == 0, fmt("el clic acomodó la página entera %d veces", veces))
  CUADROS_JUEGO(0.5, 60)
  REVISA(veces == 1, fmt("después del clic se acomodó %d veces", veces))
  vista.Refresh = ref
  K.SetEstilo("alfa") CUADROS_JUEGO(3, 60)
end)

PASO("las esquinas: solo al entrar o salir de Clásico WoW", function()
  local a, b = CreateFrame("Frame", nil, UIParent), CreateFrame("Frame", nil, UIParent)
  for _, f in ipairs({ a, b }) do f:SetSize(120, 60) f:SetPoint("CENTER") end
  b:Hide()
  local ca, cb = K.Caja(a, {}), K.Caja(b, {})
  local fa, fb = K.Forma(a, 8, "ARTWORK", 1), K.Forma(b, 8, "ARTWORK", 1)
  local cortes = 0
  for _, x in ipairs({ ca.fondo, cb.fondo, fa, fb }) do
    local c = x.Corte
    x.Corte = function(...) cortes = cortes + 1 return c(...) end
  end
  K.SetEstilo("cristal") CUADROS_JUEGO(2, 60)
  REVISA(cortes == 0, fmt("pasar a Cristal cortó otra vez %d formas (sus esquinas son las mismas)", cortes))
  K.SetEstilo("clasico")
  REVISA(fa.tl == 0, "en Clásico, una forma a la vista conservó su esquina: " .. tostring(fa.tl))
  CUADROS_JUEGO(3, 60)
  REVISA(fb.tl == 0, "en Clásico, una forma oculta conservó su esquina: " .. tostring(fb.tl))
  K.SetEstilo("alfa")
  b:Show()
  fb:Color("acento") cb:Estilo({ fondo = "panel" })
  REVISA(fa.tl == 8 and fb.tl == 8, fmt("al volver de Clásico las esquinas quedaron en %s y %s", tostring(fa.tl), tostring(fb.tl)))
  REVISA(cb.fondo.tl > 0 and ca.fondo.tl == cb.fondo.tl, fmt("las cajas quedaron distintas: %s y %s", tostring(ca.fondo.tl), tostring(cb.fondo.tl)))
  a:Hide() b:Hide()
end)
PRUEBA_FIN()
