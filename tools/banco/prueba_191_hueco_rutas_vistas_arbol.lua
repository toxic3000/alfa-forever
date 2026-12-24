-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos): «Mis rutas» (Misiones, «Más para tus misiones»), hecha a clics.
--   A1  sin rutas salen las plantillas; una la crea, la arma y dice cuántas misiones
--   A2  abrir un tramo: sus misiones; «Fijar», «Quitar» y «Cambiar» → «Usar esta» cambian lo que Alfa elige
--   A3  más, menos, bajar, quitar y agregar un tramo; el material del tramo de profesión
--   A4  el menú: cambiar nombre, duplicar, compartir e importar (un texto cortado dice por qué) y borrar
--   A5  «Seguir esta ruta» la pone en marcha
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 mis rutas")
local N = R170.Entrar()
local K, Ru = N.Kit, R170.Ru
local P = Ru.Plan
AlfaDatos.CargarObjetos()

local function dentro(f, raiz)
  while f do if f == raiz then return true end f = f:GetParent() end
  return false
end
local function boton(texto, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    local t = rawget(f, "Texto")
    if rawget(f, "_kind") == "Button" and not rawget(f, "alfaTarjeta") and type(t) == "table" and t.GetText and t:GetText() == texto
      and f:IsVisible() and (not raiz or dentro(f, raiz)) then return f end
  end
end
local function clic(b, que)
  if not REVISA(b, "no está a la vista «" .. tostring(que) .. "»") then return false end
  FIRE(b, "OnClick", "LeftButton")
  RUN_TIMERS(3) R170.Correr() RUN_TIMERS(3)
  return true
end
local function toca(texto, raiz) return clic(boton(texto, raiz), texto) end
local function tarjeta(titulo)
  for _, f in ipairs(ALL_FRAMES()) do
    local d = rawget(f, "alfaTarjeta") and rawget(f, "alfaDatos")
    if d and d.titulo == titulo and f:IsVisible() then return f end
  end
end
-- Los tramos y las misiones del abierto, de arriba abajo.
local function tramos()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do if rawget(f, "Nodo") and rawget(f, "Contenido") and rawget(f, "uid") and f:IsVisible() then out[#out + 1] = f end end
  return out
end
local function misiones(f)
  local out = {}
  for _, m in ipairs(f and f.misiones or {}) do if m:IsVisible() then out[#out + 1] = m end end
  return out
end
local menu
K.Menu = function(_, op, _, elegir) menu = { op = op, elegir = elegir } end
local function delMenu(texto)
  menu = nil
  local r = Ru.RutaEditada()
  clic(boton(r.nombre), r.nombre)
  for _, o in ipairs(menu and menu.op or {}) do
    if o.texto == texto then menu.elegir(o.valor) RUN_TIMERS(3) R170.Correr() RUN_TIMERS(3) return true end
  end
  return REVISA(false, "el menú de la ruta no trae «" .. texto .. "»")
end
local function vt() return rawget(_G, "AlfaRutaTexto") end
local function contiene(l, x) for _, v in ipairs(l or {}) do if v == x then return true end end return false end
local function plan() return P.De(Ru.RutaEditada()) end

PASO("A1: una plantilla crea la ruta y la arma", function()
  for _, r in ipairs(Ru.Rutas()) do Ru.BorrarRuta(r.id) end
  N.Emitir("SHOW_OPTIONS", "misiones")
  R170.Correr()
  if not tarjeta("Subir rápido") then Ru.VerPagina() R170.Correr() RUN_TIMERS(3) end
  REVISA(not boton("Recalcular"), "sin rutas sale la barra de una ruta")
  clic(tarjeta("Subir rápido"), "Subir rápido")
  local r = Ru.RutaEditada()
  REVISA(r and #r.tramos == 3 and #tramos() == 3, "la plantilla no salió con sus tres tramos")
  local p = plan()
  REVISA(p and p.misiones > 0, "no se armó")
  if p then REVISA(tarjeta(("%d misiones  \194\183  +%s XP"):format(p.misiones, Ru.Miles(p.xp))), "la tarjeta no dice cuántas misiones y XP") end
end)

PASO("A2: fijar, quitar y cambiar una misión del tramo", function()
  clic(tramos()[1], "el primer tramo")
  local t = Ru.RutaEditada().tramos[1]
  local pt = plan().tramos[t.uid]
  local f = tramos()[1]
  if not REVISA(#pt.quests >= 3 and #misiones(f) == #pt.quests, "abierto no enseña sus misiones: " .. #misiones(f) .. " de " .. #pt.quests) then return end
  local q1 = pt.quests[1]
  REVISA(misiones(f)[1].Titulo:GetText() == Ru.TituloMision(q1), "el renglón no es la misión elegida")
  clic(misiones(f)[1].B2, "Fijar")
  REVISA(contiene(t.fijas, q1) and misiones(tramos()[1])[1].B2.Texto:GetText() == "Fija", "«Fijar» no la dejó fija")
  clic(misiones(tramos()[1])[1].B2, "Fija")
  REVISA(not contiene(t.fijas, q1), "otro clic no la suelta")
  local q2 = plan().tramos[t.uid].quests[2]
  clic(misiones(tramos()[1])[2].B3, "Quitar")
  REVISA(plan() and not contiene(plan().tramos[t.uid].quests, q2) and contiene(t.quitar, q2), "la que quitaste sigue en el tramo")
  -- otra en su lugar
  local antes = plan().tramos[t.uid].quests
  local viejo = antes[1]
  clic(misiones(tramos()[1])[1].B1, "Cambiar")
  local otras = misiones(tramos()[1])
  if REVISA(#otras > 0 and otras[1].B1.Texto:GetText() == "Usar esta", "«Cambiar» no ofrece otras") then
    local titulo = otras[1].Titulo:GetText()
    clic(otras[1].B1, "Usar esta")
    local ahora = plan().tramos[t.uid].quests
    local esta = false
    for _, q in ipairs(ahora) do if Ru.TituloMision(q) == titulo then esta = true end end
    REVISA(esta and not contiene(ahora, viejo), "«Usar esta» no la cambió por «" .. titulo .. "»")
    for i = 2, #antes do REVISA(contiene(ahora, antes[i]), "cambiar una movió otra del tramo") end
  end
  -- mirar otras y arrepentirse
  local n = #misiones(tramos()[1])
  clic(misiones(tramos()[1])[1].B1, "Cambiar")
  toca("Volver", tramos()[1])
  REVISA(#misiones(tramos()[1]) == n and misiones(tramos()[1])[1].B1.Texto:GetText() == "Cambiar", "«Volver» no regresa a las del tramo")
end)

PASO("A3: cantidad, orden, quitar y agregar tramos", function()
  local r = Ru.RutaEditada()
  local a, b, c = r.tramos[1].uid, r.tramos[2].uid, r.tramos[2].cantidad
  clic(tramos()[2].Mas, "+")
  REVISA(r.tramos[2].cantidad == c + 1 and tramos()[2].Cant:GetText() == tostring(c + 1), "«+» no sumó una")
  clic(tramos()[2].Menos, "-")
  REVISA(r.tramos[2].cantidad == c, "«-» no quitó una")
  clic(tramos()[1].Bajar, "Bajar")
  REVISA(r.tramos[1].uid == b and r.tramos[2].uid == a and tramos()[1].uid == b, "«Bajar» no lo bajó")
  REVISA(not tramos()[1].Subir:IsShown() and not tramos()[3].Bajar:IsShown(), "el primero sube o el último baja")
  clic(tramos()[3].Quitar, "Quitar")
  REVISA(#r.tramos == 2 and #tramos() == 2, "no quitó el tramo")
  toca(Ru.RAMA.prof.nombre)
  local t = r.tramos[3]
  local f = tramos()[3]
  if REVISA(t and t.rama == "prof" and f and f.Contenido:IsShown() and f.Material:IsVisible(), "agregar un tramo de profesión no lo abre con su material") then
    menu = nil
    clic(f.Material, "el material")
    local otro
    for _, o in ipairs(menu and menu.op or {}) do if o.valor ~= t.item then otro = o.valor end end
    if REVISA(otro, "no hay materiales que elegir") then
      menu.elegir(otro) RUN_TIMERS(3) R170.Correr() RUN_TIMERS(3)
      REVISA(t.item == otro and tramos()[3].Titulo:GetText() == Ru.TituloTramo(t), "elegir el material no lo cambió")
    end
  end
end)

PASO("A4: el menú de la ruta", function()
  local r = Ru.RutaEditada()
  delMenu("Cambiar nombre…")
  REVISA(vt() and vt():IsShown() and vt().Campo:GetText() == r.nombre, "no abre con su nombre")
  vt().Campo:SetText("  Mi martes  ")
  toca("Guardar", vt())
  REVISA(r.nombre == "Mi martes" and not vt():IsShown() and boton("Mi martes"), "no cambió el nombre")
  delMenu("Duplicar")
  REVISA(#Ru.Rutas() == 2 and Ru.RutaEditada().nombre == "Mi martes (copia)" and #Ru.RutaEditada().tramos == #r.tramos, "no la duplicó entera")
  delMenu("Compartir…")
  local texto = vt().Campo:GetText()
  REVISA(texto:find("!ALFARUTA1!", 1, true) == 1, "no enseña el texto para copiar")
  toca("Cerrar", vt())
  delMenu("Importar…")
  vt().Campo:SetText(texto:sub(1, #texto - 6))
  toca("Importar", vt())
  REVISA(vt():IsShown() and (vt().Error:GetText() or "") ~= "" and #Ru.Rutas() == 2, "un texto cortado no dice por qué no entró")
  vt().Campo:SetText(texto)
  toca("Importar", vt())
  local nueva = Ru.RutaEditada()
  REVISA(#Ru.Rutas() == 3 and not vt():IsShown() and nueva.nombre == "Mi martes (copia)" and Ru.FirmaTramos(nueva.tramos) == Ru.FirmaTramos(r.tramos), "la importada no es igual a la compartida")
  delMenu("Borrar esta ruta")
  REVISA(K.DialogoAbierto() and #Ru.Rutas() == 3, "borra sin preguntar")
  toca("Borrar")
  REVISA(#Ru.Rutas() == 2 and not Ru.Ruta(nueva.id), "no la borró")
  delMenu("Mi martes")
  REVISA(Ru.RutaEditada().id == r.id, "elegir otra ruta en el menú no la abre")
end)

PASO("A5: «Seguir esta ruta» la pone en marcha", function()
  local r = Ru.RutaEditada()
  REVISA(plan(), "no está armada")
  toca("Seguir esta ruta")
  REVISA(Ru.Personaje().activa == r.id and AlfaGuia.Actual() and AlfaGuia.Total() > 0, "no quedó en marcha")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
