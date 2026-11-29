-- Prueba de la 1.5.0, paquete 2 (ventana), parte C: el armazón propio.
--
-- La ventana de Alfa ya no se arma con los Widgets del motor: el armazón es del
-- Kit (src/Alfa_Nucleo/Kit/Armazon.lua, K.Armazon). Aquí se arma la misma
-- ventana dos veces, una con el motor (Alfa.Widgets.Shell) y otra con el Kit
-- (K.Armazon.Ventana), con las mismas secciones, pastillas, pestañas, pie,
-- título e ícono, y se compara todo lo que se dibuja (DUMP), pieza por pieza:
-- en los 5 estilos, con «Letra más grande», texto al 130 %, acento de clase,
-- escala de los menús, con barra lateral, con la fila de arriba y la ventana
-- clásica (barra, riel, escala en la cabecera); con el ratón encima y la
-- elegida; con títulos largos que deben caber. Y lo que hace: elegir una
-- sección, pastilla, pestaña o fila llama con lo mismo; arrastrar mueve la
-- ventana; Esc la cierra; la escala de la cabecera guarda el ajuste.
PRUEBA_AREA("1.5.0 ventana C (armazón)")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local A = N.A
local K = N.Kit
local Ar = K.Armazon
local W = A.Widgets
-- puente 1.5.0: esta escena comparaba, pieza por pieza, el Kit con su gemelo
-- de Widgets/Theme del motor. Sin el motor no hay gemelo: lo que se ve igual lo
-- vigilan ahora las capturas.
if not (type(W) == "table" and rawget(W, "Shell") and rawget(W, "Button")) then
  RETIRADO("los gemelos del motor (Widgets/Theme) para comparar el Kit", "las capturas de tools/banco/vistas.lua (tools/regresion.py), prueba_140_ventana.lua, prueba_botones.lua")
  PRUEBA_FIN()
  return
end

local function conAjustes(aj, fn)
  local antes = {}
  for k, v in pairs(aj) do antes[k] = { v = N.Ajuste(k) } N.PonerAjuste(k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do N.PonerAjuste(k, a.v) end
  if not ok then error(e, 0) end
end

-- La letra del juego: en el banco STANDARD_TEXT_FONT es un comodín (el motor lo
-- guarda tal cual, el Kit cae a FRIZQT): en el juego son la misma.
local function letra(f)
  if type(f) ~= "string" or f == "Fonts\\FRIZQT__.TTF" then return "letra-del-juego" end
  return f
end

-- Lo que se dibuja bajo `m`, relativo a `m` (lugar, tamaño, color, letra, nivel).
local function plano(m)
  local e, l0, b0 = DUMP(m)
  local out = {}
  local base = m:GetFrameLevel()
  for i, x in ipairs(e) do
    out[i] = string.format("%s|%s|%d|%d|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%s|%s|%s|%s|%s|%s|%s",
      x.kind, tostring(x.tex or x.text), math.floor((x.l - l0) + 0.5), math.floor((x.b - b0) + 0.5),
      math.floor(x.w + 0.5), math.floor(x.h + 0.5), x.r or 0, x.g or 0, x.bb or 0,
      x.a or 0, x.alpha or 0, tostring(x.layer), tostring(x.sub), letra(x.fontpath), tostring(x.size), tostring(x.jh),
      tostring(x.level and (x.level - base)), tostring(x.tc and table.concat(x.tc, ",")))
  end
  table.sort(out)
  return out
end

local function comparar(que, mw, mk)
  local a, b = plano(mw), plano(mk)
  local enA, enB = {}, {}
  for _, s in ipairs(a) do enA[s] = (enA[s] or 0) + 1 end
  for _, s in ipairs(b) do enB[s] = (enB[s] or 0) + 1 end
  local faltan, sobran = {}, {}
  for s, n in pairs(enA) do if (enB[s] or 0) < n then faltan[#faltan + 1] = s end end
  for s, n in pairs(enB) do if (enA[s] or 0) < n then sobran[#sobran + 1] = s end end
  table.sort(faltan) table.sort(sobran)
  if #faltan > 0 or #sobran > 0 then
    for i = 1, math.min(6, #faltan) do print("      motor: " .. faltan[i]) end
    for i = 1, math.min(6, #sobran) do print("      kit:   " .. sobran[i]) end
  end
  REVISA(#a > 20, que .. ": casi nada que comparar (" .. #a .. " piezas)")
  REVISA(#faltan == 0 and #sobran == 0, que .. ": el armazón del Kit no se ve igual que el del motor (" .. #faltan .. " piezas del motor sin pareja, " .. #sobran .. " del Kit de más)")
end

-- Las mismas llamadas a las dos ventanas.
local SECCIONES = {
  { key = "hoy", label = "Hoy", icon = "home" },
  { key = "rutas", label = "Rutas", icon = "route", dot = true },
  { key = "mundo", label = "Mundo y mapas con un nombre bastante largo", icon = "map" },
  { key = "avisos", label = "Avisos", icon = "bell", right = true },
  { key = "ajustes", label = "Ajustes", icon = "settings", right = true, tip = "Ajustes de Alfa" },
}
local PASTILLAS = {
  { key = "a", label = "General", icon = "settings" },
  { key = "b", label = "Misiones", dot = true },
  { key = "c", label = "Una pastilla con un nombre largo para ver si baja de fila" },
  { key = "d", label = "Vista" }, { key = "e", label = "Sonido" }, { key = "f", label = "Mapa del mundo" },
  { key = "g", label = "Mazmorras" }, { key = "h", label = "Comercio y oficios" },
}
local PESTANAS = { { key = "x", label = "Lo básico" }, { key = "y", label = "Más" }, { key = "z", label = "Оружие и доспехи" } }
local LISTA = {
  { heading = true, label = "Guías" },
  { key = "l1", label = "Elwynn", icon = "route", count = 12 },
  { key = "l2", label = "Una guía de nombre muy largo que necesita dos líneas para caber", icon = "route", count = 0 },
  { separator = true },
  { key = "l3", label = "Con aviso", icon = "bell", dot = true },
}
local RIEL = { { key = "r1", label = "Guías", icon = "route" }, { key = "r2", label = "Nachschlagen", icon = "search" } }
local RIEL_ABAJO = { { key = "r9", label = "Opciones", icon = "settings" } }

local function llenar(f, fs, op, elegido)
  local ctx = op.estado or {}
  fs.Secciones(f, SECCIONES, ctx.seccion or "rutas", function(k) elegido[#elegido + 1] = "seccion:" .. tostring(k) end)
  if op.sinPastillas then fs.Pildoras(f, nil) else fs.Pildoras(f, PASTILLAS, ctx.pastilla or "b", function(k) elegido[#elegido + 1] = "pastilla:" .. tostring(k) end) end
  fs.IconoPagina(f, op.icono)
  fs.Titulo(f, op.titulo or "Rutas", op.subtitulo or "Lo que sigue en tu camino, paso a paso, con la flecha y el mapa.")
  fs.Pestanas(f, op.pestanas or PESTANAS, "y", function(k) elegido[#elegido + 1] = "pestana:" .. tostring(k) end)
  fs.Pie(f,
    { { label = "Restablecer", onClick = function() elegido[#elegido + 1] = "pie:izq" end, opts = { ghost = true, icon = "undo" } } },
    { { label = "Cerrar", onClick = function() elegido[#elegido + 1] = "pie:der" end, opts = { primary = true } },
      { label = "Borrar todo", onClick = function() elegido[#elegido + 1] = "pie:borrar" end, opts = { confirm = true } } })
  fs.Nav(f, LISTA, "l1", function(k) elegido[#elegido + 1] = "lista:" .. tostring(k) end)
  fs.Riel(f, RIEL, RIEL_ABAJO, "r2", function(k) elegido[#elegido + 1] = "riel:" .. tostring(k) end)
  fs.Cuerpo(f, 900)
  fs.MarcaAgua(f, op.grabado)
  if f.psTop then fs.EstadoArriba(f) else fs.Estado(f) end
  fs.Personaje(f)
end

-- Los nombres del motor con la firma de los de Alfa.
local DEL_MOTOR = {
  Ventana = W.Shell, Secciones = W.ShellSections, Pildoras = W.ShellPills, IconoPagina = W.ShellPageIcon,
  Titulo = W.ShellTitle, Pestanas = W.ShellTabs, Pie = W.ShellFooter, Nav = W.ShellNav, Riel = W.ShellRail,
  Cuerpo = W.ShellBody, MarcaAgua = W.ShellWatermark, EstadoArriba = W.TopStatus, Estado = W.ShellStatus,
  Personaje = W.ShellCharacter,
}

local cuenta = 0
local function gemelos(op)
  cuenta = cuenta + 1
  local opciones = {
    top = op.top, lateral = op.lateral, rail = op.rail, title = "", scalePath = "ui.menuScale",
    searchPlaceholder = { "Buscar en Alfa", "Buscar" }, onSearch = function() end,
  }
  local fw = DEL_MOTOR.Ventana("AlfaPruebaArmazonW" .. cuenta, opciones)
  local fk = Ar.Ventana("AlfaPruebaArmazonK" .. cuenta, opciones)
  local ew, ek = {}, {}
  fw:Show() fk:Show()
  llenar(fw, DEL_MOTOR, op, ew)
  llenar(fk, Ar, op, ek)
  TIEMPO_CORTO(0.3)
  return fw, fk, ew, ek
end

local ESTILOS = {
  { "Alfa", {}, todas = true },
  { "Clásico WoW", { ["ui.skin"] = "classic" }, todas = true },
  { "Cristal", { ["ui.skin"] = "cristal" } },
  { "Nocturno", { ["ui.skin"] = "nocturno" } },
  { "Fogata", { ["ui.skin"] = "fogata" } },
  { "Alfa con letra grande", { ["nucleo.letraGrande"] = true } },
  { "Fogata con letra grande", { ["ui.skin"] = "fogata", ["nucleo.letraGrande"] = true } },
  { "texto al 130 %", { ["ui.textSize"] = 1.3 } },
  { "acento de tu clase", { ["ui.classAccent"] = true } },
  { "escala de los menús 120 %", { ["ui.menuScale"] = 1.2 } },
}
local FORMAS = {
  { "con barra lateral", { top = true, lateral = true, icono = "route" } },
  { "con barra lateral, sin pastillas ni ícono", { top = true, lateral = true, sinPastillas = true } },
  { "con la fila de arriba", { top = true } },
  { "con la fila de arriba, sin pastillas", { top = true, sinPastillas = true, titulo = "Un título de página bastante largo para la fila de arriba" } },
  { "clásica con riel", { rail = true, grabado = true } },
  { "clásica sin riel, subtítulo largo", { subtitulo = string.rep("Un subtítulo que no cabe en dos líneas y se corta con puntos. ", 6) } },
}

PASO("el armazón es del Kit (sin los Widgets del motor)", function()
  REVISA(type(Ar) == "table" and type(Ar.Ventana) == "function", "no hay armazón en el Kit (K.Armazon)")
  if type(Ar) ~= "table" then return end
  for _, n in ipairs({ "Ventana", "Pildoras", "Pestanas", "Secciones", "Pie", "Titulo", "Cuerpo", "IconoPagina",
    "TituloArriba", "EstadoArriba", "Estado", "PonerEtapa", "Memoria", "EscalaCabecera", "AjustarPartes",
    "Personaje", "AjustarEscala", "MarcaAgua", "Riel", "Nav", "AltoNav" }) do
    REVISA(type(Ar[n]) == "function", "falta Ar." .. n)
  end
  REVISA(type(rawget(Ar, "MEDIDAS")) == "table" and type(rawget(Ar, "ARRIBA")) == "table" and type(rawget(Ar, "LADO")) == "table",
    "las medidas del armazón no son del Kit")
  -- Sin las piezas del armazón del motor, la ventana del Kit se arma igual.
  local guardado = {}
  for k, v in pairs(W) do if type(k) == "string" and (k:find("^Shell") or k == "TOP" or k == "SIDE" or k == "SHELL"
    or k == "HeaderScale" or k == "TopTitle" or k == "TopStatus" or k == "FitScale" or k == "FitParts") then guardado[k] = v end end
  for k in pairs(guardado) do W[k] = nil end
  local ok, err = pcall(function()
    local f = Ar.Ventana("AlfaPruebaArmazonSolo", { top = true, lateral = true, title = "", scalePath = "ui.menuScale" })
    f:Show()
    Ar.Secciones(f, SECCIONES, "hoy", function() end)
    Ar.Pildoras(f, PASTILLAS, "a", function() end)
    Ar.Pestanas(f, PESTANAS, "x", function() end)
    Ar.Cuerpo(f, 400)
    f:Hide()
    local g = Ar.Ventana("AlfaPruebaArmazonSolo2", { rail = true, scalePath = "ui.menuScale" })
    g:Show()
    Ar.Nav(g, LISTA, "l1", function() end)
    Ar.Riel(g, RIEL, RIEL_ABAJO, "r1", function() end)
    g:Hide()
  end)
  for k, v in pairs(guardado) do W[k] = v end
  REVISA(ok, "sin el armazón del motor, la ventana del Kit no se arma: " .. tostring(err))
  -- El archivo no usa el motor.
  local fh = io.open((os.getenv("ALFA_DIST") or "dist") .. "/Alfa_Nucleo/Kit/Armazon.lua", "r")
  local texto = fh and fh:read("*a") or ""
  if fh then fh:close() end
  local sin = texto:gsub("%-%-[^\n]*", "")
  REVISA(texto ~= "" and not sin:find("N%.A[%.%s]") and not sin:find("Widgets") and not sin:find("%f[%w_]Theme%.") and not sin:find("%f[%w_]ns%.") and not sin:find("%f[%w_]Alfa%."),
    "Kit/Armazon.lua todavía le pide algo al motor")
end)

for _, est in ipairs(ESTILOS) do
  PASO("se ve igual que el del motor: " .. est[1], function()
    if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
    conAjustes(est[2], function()
      -- Todas las formas en los estilos que cambian de piezas (Alfa y Clásico WoW);
      -- en los demás, la que usa la ventana de Alfa (barra lateral) y la clásica.
      local todas = est.todas
      for i, forma in ipairs(FORMAS) do
        if todas or i == 1 or i == 5 then
        local fw, fk = gemelos(forma[2])
        comparar(est[1] .. ", " .. forma[1], fw, fk)
        -- Con el ratón sobre una pastilla y una sección.
        for _, par in ipairs({ { fw, fk } }) do
          for _, f in ipairs(par) do
            local p = f.pillButtons and f.pillButtons[2]
            if p and p:IsShown() and p:GetScript("OnEnter") then p:GetScript("OnEnter")(p) end
          end
        end
        comparar(est[1] .. ", " .. forma[1] .. ", con el ratón sobre una pastilla", fw, fk)
        for _, f in ipairs({ fw, fk }) do
          local p = f.pillButtons and f.pillButtons[2]
          if p and p:IsShown() and p:GetScript("OnLeave") then p:GetScript("OnLeave")(p) end
        end
        fw:Hide() fk:Hide()
        end
      end
    end)
  end)
end

PASO("al cambiar de estilo con la ventana abierta, las dos se repintan igual", function()
  if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
  local fw, fk = gemelos({ top = true, lateral = true, icono = "route" })
  -- Con otra letra (Clásico WoW) el pie del Kit mide sus botones otra vez; el
  -- del motor se quedaba con el ancho de antes (el texto se salía). Para
  -- comparar lo demás, los dos arman su pie de nuevo tras cada cambio.
  local function pieOtraVez()
    for _, par in ipairs({ { DEL_MOTOR, fw }, { Ar, fk } }) do
      par[1].Pie(par[2],
        { { label = "Restablecer", onClick = function() end, opts = { ghost = true, icon = "undo" } } },
        { { label = "Cerrar", onClick = function() end, opts = { primary = true } },
          { label = "Borrar todo", onClick = function() end, opts = { confirm = true } } })
      par[1].EstadoArriba(par[2])
    end
  end
  conAjustes({ ["ui.skin"] = "nocturno" }, function()
    comparar("abierta y pasada a nocturno", fw, fk)
    conAjustes({ ["ui.skin"] = "classic" }, function()
      pieOtraVez()
      comparar("abierta y pasada a Clásico WoW", fw, fk)
    end)
  end)
  pieOtraVez()
  comparar("abierta y de vuelta a Alfa", fw, fk)
  fw:Hide() fk:Hide()
end)

PASO("elegir una sección, pastilla, pestaña, fila o botón del pie llama con lo mismo", function()
  if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
  for _, forma in ipairs({ { top = true, lateral = true }, { top = true }, { rail = true } }) do
    local fw, fk, ew, ek = gemelos(forma)
    for _, f in ipairs({ fw, fk }) do
      for _, lista in ipairs({ "sectionButtons", "pillButtons", "tabButtons", "navButtons", "railButtons" }) do
        for _, b in ipairs(f[lista] or {}) do
          if b:IsShown() and b:GetScript("OnClick") and (not b.IsEnabled or b:IsEnabled()) then b:GetScript("OnClick")(b, "LeftButton") end
        end
      end
      for _, lado in ipairs({ "left", "right" }) do
        for _, b in ipairs(f.footerButtons[lado]) do
          if b:IsShown() and b:GetScript("OnClick") then b:GetScript("OnClick")(b, "LeftButton") end
        end
      end
    end
    REVISA(#ek > 5, "casi nada respondió al clic en el armazón del Kit (" .. #ek .. ")")
    REVISA(table.concat(ew, ",") == table.concat(ek, ","), "los clics no llaman con lo mismo: motor «" .. table.concat(ew, ",") .. "», Kit «" .. table.concat(ek, ",") .. "»")
    fw:Hide() fk:Hide()
  end
end)

PASO("arrastrar mueve la ventana, la X y Esc la cierran", function()
  if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
  for _, forma in ipairs({ { top = true, lateral = true }, { rail = true } }) do
    local _, fk = gemelos(forma)
    local mueve, suelta = 0, 0
    rawset(fk, "StartMoving", function() mueve = mueve + 1 end)
    rawset(fk, "StopMovingOrSizing", function() suelta = suelta + 1 end)
    for _, nombre in ipairs({ "Header", "Side", "PageHead", "Sidebar", "Rail" }) do
      local zona = rawget(fk, nombre)
      if zona then
        local ini, fin = zona:GetScript("OnDragStart"), zona:GetScript("OnDragStop")
        REVISA(ini and fin, "una parte de la ventana no se puede arrastrar")
        if ini then ini(zona) fin(zona) end
      end
    end
    REVISA(mueve >= 2 and mueve == suelta, "arrastrar no mueve la ventana del Kit")
    local esta = false
    for _, n in ipairs(UISpecialFrames or {}) do if n == fk:GetName() then esta = true end end
    REVISA(esta, "Esc no cierra la ventana del Kit")
    REVISA(fk.Close and fk.Close:GetScript("OnClick"), "la ventana del Kit no tiene X")
    if fk.Close and fk.Close:GetScript("OnClick") then fk.Close:GetScript("OnClick")(fk.Close, "LeftButton") end
    REVISA(not fk:IsShown(), "la X no cierra la ventana del Kit")
  end
end)

PASO("la escala de la cabecera guarda el ajuste al soltar y la rueda la mueve", function()
  if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
  local antes = N.Ajuste("ui.menuScale")
  local _, fk = gemelos({ rail = true })
  local t = fk.HeaderTools
  REVISA(t and t.Slider, "la ventana clásica no tiene la escala en su cabecera")
  if not (t and t.Slider) then return end
  local s = t.Slider
  s:GetScript("OnValueChanged")(s, 1.13, true)
  REVISA(t.Value:GetText() == "115%", "el valor no sigue al arrastre (" .. tostring(t.Value:GetText()) .. ")")
  s:GetScript("OnMouseUp")(s, "LeftButton")
  REVISA(math.abs((N.Ajuste("ui.menuScale") or 0) - 1.15) < 0.001, "soltar no guardó la escala")
  s:GetScript("OnMouseWheel")(s, -1)
  REVISA(math.abs((N.Ajuste("ui.menuScale") or 0) - 1.10) < 0.001, "la rueda no movió la escala")
  s:GetScript("OnMouseUp")(s, "RightButton")
  REVISA(N.Ajuste("ui.menuScale") == N.AjusteDeFabrica("ui.menuScale"), "clic derecho no la devolvió a la de fábrica")
  N.PonerAjuste("ui.menuScale", antes)
  fk:Hide()
end)

PASO("medidas, partes y escala que cabe, como el motor", function()
  if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
  for _, k in ipairs({ "width", "height", "sidebar", "header", "tabs", "footer", "pad", "side", "top", "rail", "brand", "foot" }) do
    REVISA(Ar.MEDIDAS[k] == W.SHELL[k], "Ar.MEDIDAS." .. k .. " no es la del motor")
  end
  conAjustes({ ["ui.skin"] = "classic" }, function()
    for _, k in ipairs({ "width", "sidebar", "tabs", "pad", "top" }) do
      REVISA(Ar.MEDIDAS[k] == W.SHELL[k], "Clásico WoW: Ar.MEDIDAS." .. k .. " no es la del motor")
    end
  end)
  for k, v in pairs(W.TOP) do REVISA(Ar.ARRIBA[k] == v, "Ar.ARRIBA." .. k .. " no es la del motor") end
  for k, v in pairs(W.SIDE) do REVISA(Ar.LADO[k] == v, "Ar.LADO." .. k .. " no es la del motor") end
  local fw, fk = gemelos({ top = true, lateral = true })
  for _, q in ipairs({ 0.5, 1, 1.4, 3 }) do
    REVISA(Ar.AjustarEscala(fk, q) == W.FitScale(fw, q), "Ar.AjustarEscala(" .. q .. ") no es la del motor")
  end
  local a = fk.Character.Line
  for _, ancho in ipairs({ 60, 140, 400 }) do
    a:SetWidth(ancho) fw.Character.Line:SetWidth(ancho)
    local partes = { "Lobato", "Guerrero", "Armas", "Nivel 23" }
    Ar.AjustarPartes(a, partes, { 3, 2 })
    W.FitParts(fw.Character.Line, partes, { 3, 2 })
    REVISA(a:GetText() == fw.Character.Line:GetText(), "Ar.AjustarPartes a " .. ancho .. " no da lo mismo")
  end
  REVISA(Ar.PonerEtapa(fk.Stage) == 0 and not fk.Stage:IsShown(), "Alfa estable no lleva insignia de etapa")
  local m = Ar.Memoria()
  REVISA(m == nil or type(m) == "number", "Ar.Memoria no da un número")
  REVISA(Ar.AltoNav(fk) == 0, "la ventana principal no tiene lista lateral")
  fw:Hide() fk:Hide()
end)

-- 1.5.0 (galería de accesibilidad): con el texto al 140 % (y con todo junto: alto
-- contraste, daltónico, letra grande y 140 %) «Restablecer página» se salía de su
-- botón en el pie. Ahora el pie se acomoda: los botones miden su texto con la letra
-- de ahora, y si los de la izquierda no caben, los fantasmas quedan con su ícono solo
-- (el nombre en su globo). Nunca un texto cortado ni encimado.
local function pieCabe(f, que)
  local pie = f.Footer
  local pl, pr = pie:GetLeft(), pie:GetRight()
  local cajas = {}
  for _, lado in ipairs({ "left", "right" }) do
    for _, b in ipairs(f.footerButtons[lado]) do
      if b:IsShown() then
        local l, r = b:GetLeft(), b:GetRight()
        REVISA(l and r and l >= pl - 0.5 and r <= pr + 0.5, que .. ": un botón del pie se sale de la ventana")
        if b.Label:IsShown() then
          local icono = rawget(b, "Icon")
          local pide = b.Label:GetStringWidth() + ((icono and icono:IsShown()) and 19 or 0)
          REVISA(pide <= (r - l) + 0.5, que .. ": «" .. tostring(b.Label:GetText()) .. "» se sale de su botón (" .. math.floor(pide) .. " en " .. math.floor(r - l) .. ")")
        else
          REVISA(b.psTip ~= nil, que .. ": un botón del pie con su ícono solo no dice qué es")
        end
        cajas[#cajas + 1] = { l, r, tostring(b.Label:GetText()) }
      end
    end
  end
  -- La versión y el Discord, a la derecha de los botones de la izquierda.
  for _, x in ipairs({ f.Discord, f.Status }) do
    if x and x:IsShown() and x:GetLeft() then cajas[#cajas + 1] = { x:GetLeft(), x:GetRight(), "versión/Discord" } end
  end
  table.sort(cajas, function(a, b) return a[1] < b[1] end)
  for i = 2, #cajas do
    REVISA(cajas[i][1] >= cajas[i - 1][2] - 0.5, que .. ": «" .. cajas[i - 1][3] .. "» y «" .. cajas[i][3] .. "» se enciman en el pie")
  end
end

PASO("el pie de la ventana cabe con letra grande y con todo junto", function()
  if type(Ar) ~= "table" then REVISA(false, "no hay armazón en el Kit") return end
  local function pie(f)
    Ar.Pie(f,
      { { label = "Restablecer página", opts = { icon = "reset", ghost = true }, onClick = function() end },
        { label = "Recargar", opts = { icon = "reload", ghost = true }, onClick = function() end },
        { label = "Deshacer", opts = { icon = "reset", ghost = true }, onClick = function() end } },
      { { label = "Cerrar", onClick = function() end } })
  end
  local ok = 0
  for _, caso in ipairs({
    { "texto al 140 %", { ["ui.textSize"] = 1.4 } },
    { "todo junto", { ["ui.textSize"] = 1.4, ["nucleo.altoContraste"] = true, ["nucleo.daltonico"] = true, ["nucleo.letraGrande"] = true } },
  }) do
    -- Abierta antes del cambio (la letra crece con la ventana a la vista)...
    local f = Ar.Ventana("AlfaPruebaArmazonPie" .. caso[1]:gsub("%W", ""), { top = true, lateral = true, title = "" })
    f:Show()
    pie(f)
    pieCabe(f, caso[1] .. " (antes del cambio)")
    conAjustes(caso[2], function()
      TIEMPO_CORTO(0.3)
      pieCabe(f, caso[1] .. ", con la ventana abierta")
      -- ...y armada ya con la letra grande.
      local g = Ar.Ventana("AlfaPruebaArmazonPieB" .. caso[1]:gsub("%W", ""), { top = true, lateral = true, title = "" })
      g:Show()
      pie(g)
      TIEMPO_CORTO(0.3)
      pieCabe(g, caso[1] .. ", armada así")
      -- El de «Deshacer» sale y se va: el pie se acomoda otra vez.
      local d = g.footerButtons.left[3]
      d:Hide() pieCabe(g, caso[1] .. ", sin Deshacer")
      d:Show() pieCabe(g, caso[1] .. ", con Deshacer de vuelta")
      g:Hide()
      ok = ok + 1
    end)
    -- De vuelta al tamaño normal: los nombres vuelven.
    TIEMPO_CORTO(0.3)
    pieCabe(f, caso[1] .. ", de vuelta a lo normal")
    for _, b in ipairs(f.footerButtons.left) do
      REVISA(not b:IsShown() or b.Label:IsShown(), caso[1] .. ": de vuelta a lo normal, «" .. tostring(b.Label:GetText()) .. "» sigue sin su nombre")
    end
    f:Hide()
  end
  REVISA(ok == 2, "no se probaron los dos casos")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
