-- Prueba de la 1.7.9: «Acomodo en banda», con un clic y solo para la banda.
--
--   1. Por rol en la banda: filas de 4, tanques, sanadores y daño, por nombre; al pasar a un grupo de 5, el grupo
--      sigue como estaba (antes el orden era uno para todo).
--   2. Una cuenta de antes (medidas guardadas sin su orden) no nota nada.
--   3. En pelea espera a que termine; «Restablecer» deja todo de fábrica; con las medidas por grupo apagadas, también.
--   4. Se llega de verdad: la fila de Curación, el buscador («banda», «raid», «cuadros») y /alfa banda.
--   5. Dos personajes: el «por rol» de la banda de uno no le llega al otro (los ajustes vivos son de la cuenta); una
--      cuenta sin medidas de grupo que entra al juego ya en banda no le pasa al grupo las de la banda.
--   6. Con la página bajada, el buscador empieza arriba, y /alfa banda deja la fila a la vista.
--   7. «Ver con 40» enseña los 40 con el acomodo de la banda, aunque estés solo, y arma solo los que se ven.
PRUEBA_AREA("1.7.9 banda: acomodo")
dofile("tools/banco/banda179.lua")
local R = B179
R.Entrar()
local N, Cu = AlfaNucleo, R.Cu
local Tm = Cu.Tamanos
local function g(k) return N.Get("curacion", k) end
local function medidas() return ("%s x %s, %s, %s, %s"):format(tostring(g("ancho")), tostring(g("alto")), tostring(g("porColumna")), tostring(g("crecer")), tostring(g("orden"))) end
local FABRICA, ROL = "84 x 32, 5, abajo, grupo", "72 x 26, 4, derecha, rol"
local function grupo5() R.Banda(R.Gente(5), { banda = false }) end
local function limpiar()
  R.Banda(nil)
  for _, k in ipairs({ "ancho", "alto", "porColumna", "crecer", "orden", "porTamano", "porGrupos" }) do N.Set("curacion", k, nil) end
  Tm.Restablecer()
  TIEMPO(1)
end

PASO("por rol en tu banda, y tu grupo sigue igual", function()
  REVISA(Tm.Acomodo() == "grupos", "de fábrica no dice «Una columna por grupo»: " .. tostring(Tm.Acomodo()))
  R.Banda(R.Gente(16))
  REVISA(Tm.PonerAcomodo("rol"), "no puso el acomodo por rol")
  TIEMPO(1)
  REVISA(medidas() == ROL, "en la banda quedó " .. medidas())
  REVISA(Tm.Acomodo() == "rol", "no dice que está por rol")
  local x, y = R.Forma()
  REVISA(x == 4 and y == 4, ("16 por rol: %d a lo ancho y %d a lo alto"):format(x, y))
  -- (R.Gente: 1 de cada 8 es tanque y 2 sanan)
  local orden = table.concat(R.Leidos(), " ")
  REVISA(orden:find("^Lobo09 Yo01 Lobo02 Lobo03 Lobo10 Lobo11 Lobo04 Lobo05") ~= nil, "el orden no es tanques, sanadores y daño por nombre: " .. orden)
  grupo5()
  REVISA(medidas() == FABRICA, "el grupo de 5 se quedó con lo de la banda: " .. medidas())
  REVISA(R.Leidos()[1] == "Yo01", "en el grupo tú ya no vas primero: " .. tostring(R.Leidos()[1]))
  R.Banda(R.Gente(16))
  REVISA(medidas() == ROL, "al volver a la banda no volvió por rol: " .. medidas())
end)

PASO("el orden que pones en la banda no se va contigo al grupo", function()
  limpiar()
  grupo5()
  R.Banda(R.Gente(16))
  N.Set("curacion", "orden", "rol")
  grupo5()
  REVISA(g("orden") == "grupo", "el grupo de 5 se quedó con el orden de la banda: " .. tostring(g("orden")))
  R.Banda(R.Gente(16))
  REVISA(g("orden") == "rol", "la banda olvidó su orden: " .. tostring(g("orden")))
end)

PASO("elegido estando solo: no cambia nada hasta la banda", function()
  limpiar()
  Tm.PonerAcomodo("compacta")
  REVISA(medidas() == FABRICA, "solo, cambió lo de ahora: " .. medidas())
  REVISA(Tm.Acomodo() == "compacta", "no recuerda el elegido: " .. Tm.Acomodo())
  R.Banda(R.Gente(16))
  REVISA(medidas() == "72 x 26, 5, abajo, grupo", "en la banda no quedó compacta: " .. medidas())
  N.Set("curacion", "ancho", 90)
  REVISA(Tm.Acomodo() == "medida", "con tu propio ancho no dice «A tu medida»: " .. Tm.Acomodo())
end)

PASO("una cuenta de antes (sin orden guardado) no nota el cambio", function()
  limpiar()
  N.Set("curacion", "orden", "clase")
  Cu.Datos().tamanos = { solo = { ancho = 84, alto = 32, porColumna = 5, crecer = "abajo" }, grupo = { ancho = 100, alto = 40, porColumna = 5, crecer = "abajo" },
    banda = { ancho = 72, alto = 26, porColumna = 5, crecer = "abajo" } }
  grupo5()
  REVISA(medidas() == "100 x 40, 5, abajo, clase", "el grupo de la cuenta vieja: " .. medidas())
  R.Banda(R.Gente(16))
  REVISA(medidas() == "72 x 26, 5, abajo, clase", "la banda de la cuenta vieja: " .. medidas())
  Tm.PonerAcomodo("rol")
  grupo5()
  REVISA(medidas() == "100 x 40, 5, abajo, clase", "tras elegir por rol, el grupo de la cuenta vieja: " .. medidas())
end)

-- Entra otro personaje de la misma cuenta: los ajustes vivos y N.Datos se quedan; lo suyo es `tamanos` (o nada).
local OTRO_VIVOS
local function otroPersonaje(tamanos, lista, op)
  R.Banda(nil)
  local vivos, base = {}, N.Datos("curacion").base
  for _, k in ipairs({ "ancho", "alto", "porColumna", "crecer", "orden" }) do vivos[k] = OTRO_VIVOS[k] end
  Tm.Restablecer() -- (olvida la situación de ahora, como al cargar)
  N.Set("curacion", "porTamano", false) -- (nadie anota mientras se arma la escena)
  for k, v in pairs(vivos) do N.Set("curacion", k, v) end
  if lista then R.Banda(lista, op) end
  Cu.Datos().tamanos = tamanos
  N.Datos("curacion").base = base
  N.Set("curacion", "porTamano", true)
  TIEMPO(1)
end
local function anotarVivos() OTRO_VIVOS = {} for _, k in ipairs({ "ancho", "alto", "porColumna", "crecer", "orden" }) do OTRO_VIVOS[k] = g(k) end end

PASO("el acomodo de la banda de un personaje no le llega a otro", function()
  limpiar()
  grupo5()
  R.Banda(R.Gente(16))
  Tm.PonerAcomodo("rol")
  TIEMPO(1)
  anotarVivos() -- (sale del juego estando en la banda)
  local function vieja() return { ancho = 84, alto = 32, porColumna = 5, crecer = "abajo" } end
  otroPersonaje({ solo = vieja(), grupo = vieja(), banda = vieja() })
  REVISA(medidas() == FABRICA, "el otro, solo: " .. medidas())
  grupo5()
  REVISA(medidas() == FABRICA, "el otro, en grupo: " .. medidas())
  R.Banda(R.Gente(16))
  REVISA(medidas() == FABRICA, "el otro, en banda: " .. medidas())
  otroPersonaje({})
  REVISA(medidas() == FABRICA, "uno nuevo, solo: " .. medidas())
  R.Banda(R.Gente(16))
  REVISA(medidas() == FABRICA, "uno nuevo, en banda: " .. medidas())
  -- el que nunca ha estado fuera de la banda con la versión nueva, y sale del juego ahí
  N.Datos("curacion").base = nil
  OTRO_VIVOS = { ancho = 84, alto = 32, porColumna = 5, crecer = "abajo", orden = "grupo" }
  otroPersonaje({ solo = vieja(), grupo = vieja(), banda = vieja() }, R.Gente(16))
  Tm.PonerAcomodo("rol")
  TIEMPO(1)
  anotarVivos()
  otroPersonaje({})
  REVISA(medidas() == FABRICA, "uno nuevo tras otro que entró en banda: " .. medidas())
end)

PASO("sin medidas de grupo, el grupo no hereda las de la banda", function()
  limpiar()
  N.Datos("curacion").base = nil
  OTRO_VIVOS = { ancho = 72, alto = 26, porColumna = 5, crecer = "abajo", orden = "grupo" }
  otroPersonaje({ solo = { ancho = 84, alto = 32, porColumna = 5, crecer = "abajo" }, banda = { ancho = 72, alto = 26, porColumna = 5, crecer = "abajo" } }, R.Gente(16))
  REVISA(medidas() == "72 x 26, 5, abajo, grupo", "entró a la banda con " .. medidas())
  Tm.PonerAcomodo("rol")
  grupo5()
  REVISA(medidas() == FABRICA, "el grupo heredó lo de la banda: " .. medidas())
end)

PASO("en pelea espera, y no toca nada protegido", function()
  limpiar()
  R.Banda(R.Gente(16))
  R.pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  local antes = R.vueltas
  local puesto, espera = Tm.PonerAcomodo("rol")
  REVISA(puesto and espera, "en pelea no dijo que espera")
  REVISA(medidas() == FABRICA and R.vueltas == antes, "en pelea ya cambió: " .. medidas())
  REVISA(Tm.Acomodo() == "rol", "mientras espera no dice el que elegiste")
  R.pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  TIEMPO(1)
  REVISA(medidas() == ROL, "al terminar la pelea no se puso: " .. medidas())
  REVISA(not R.Encimados(), "al terminar la pelea se enciman: " .. tostring(R.Encimados()))
end)

PASO("«Restablecer» y las medidas por grupo apagadas", function()
  Tm.Restablecer()
  REVISA(medidas() == FABRICA, "restablecer no devolvió lo de fábrica: " .. medidas())
  REVISA(Tm.Acomodo() == "grupos", "tras restablecer dice " .. Tm.Acomodo())
  grupo5()
  REVISA(medidas() == FABRICA, "tras restablecer, el grupo: " .. medidas())
  N.Set("curacion", "porTamano", false)
  N.Set("curacion", "ancho", 100)
  Tm.PonerAcomodo("rol")
  REVISA(g("porTamano") == true, "no prendió las medidas por grupo")
  REVISA(medidas() == "100 x 32, 5, abajo, grupo", "prenderlas cambió tu grupo de ahora: " .. medidas())
  R.Banda(R.Gente(16))
  REVISA(medidas() == ROL, "en la banda no quedó por rol: " .. medidas())
end)

PASO("«Ver con 40», estando solo, es tu banda", function()
  limpiar()
  Cu.Prueba(5)
  local function hechos() local n = 0 for _, f in ipairs({ Cu.ancla:GetChildren() }) do for _, x in ipairs({ f:GetChildren() }) do if x.alfaEjemplo then n = n + 1 end end end return n end
  REVISA(hechos() == 5, "para ver 5 se armaron " .. hechos())
  Tm.PonerAcomodo("rol")
  Cu.Prueba(40)
  local l = {}
  for _, f in ipairs({ Cu.ancla:GetChildren() }) do for _, x in ipairs({ f:GetChildren() }) do if x.alfaEjemplo and x:IsShown() then l[#l + 1] = x end end end
  REVISA(#l == 40, "se ven " .. #l .. " de 40")
  local xs, nombres, n = {}, {}, 0
  for _, f in ipairs(l) do
    local x, _, w, h = f:GetRect()
    REVISA(w == 72 and h == 26, ("un ejemplo mide %.0f x %.0f"):format(w, h))
    if not xs[math.floor(x)] then xs[math.floor(x)] = true n = n + 1 end
    REVISA(not nombres[f.alfaEjemplo[1]], "dos ejemplos se llaman " .. f.alfaEjemplo[1])
    nombres[f.alfaEjemplo[1]] = true
  end
  REVISA(n == 4, "por rol salieron " .. n .. " a lo ancho")
  REVISA(l[1].alfaEjemplo[4] == "TANK" and l[40].alfaEjemplo[4] == nil, "los ejemplos no van por rol")
  REVISA(medidas() == FABRICA, "ver la banda cambió lo tuyo: " .. medidas())
  Cu.Prueba(nil)
end)

PASO("«Ver con 40» en un grupo no deja los de verdad detrás", function()
  limpiar()
  grupo5()
  local function dibujados() local n = 0 for _, x in ipairs(R.Visibles()) do if x.b.cuerpo:IsVisible() then n = n + 1 end end return n end
  REVISA(dibujados() == 5, "en el grupo se ven " .. dibujados())
  Tm.PonerAcomodo("rol")
  Cu.Prueba(40)
  REVISA(dibujados() == 0, "con la prueba a la vista se dibujan " .. dibujados() .. " de verdad detrás")
  grupo5()
  REVISA(dibujados() == 0, "al cambiar el grupo volvieron " .. dibujados())
  Cu.Prueba(nil)
  REVISA(dibujados() == 5, "al quitar la prueba vuelven " .. dibujados())
  Cu.Prueba(40)
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  REVISA(dibujados() == 5, "al empezar la pelea vuelven " .. dibujados())
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
end)

PASO("la página: la fila nueva está, dice lo puesto y cambia con un clic", function()
  limpiar()
  N.Abrir("curacion")
  TIEMPO(2)
  local fila, vieja
  local function buscar(f, hondo)
    if hondo > 14 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      local d = rawget(h, "alfaDatos")
      if type(d) == "table" and d.titulo == "Acomodo en banda" then fila = h end
      if type(d) == "table" and d.titulo == "Banda compacta" then vieja = h end
      buscar(h, hondo + 1)
    end
  end
  buscar(AlfaBase.Ventana and rawget(_G, "AlfaOptionsWindow") or UIParent, 0)
  if not fila then buscar(UIParent, 0) end
  if not REVISA(fila and fila:IsVisible(), "no está la fila «Acomodo en banda»") then return end
  REVISA(not vieja, "sigue la fila «Banda compacta»")
  local d = fila.Control
  REVISA(d.Texto:GetText() == "Una columna por grupo", "el desplegable dice " .. tostring(d.Texto:GetText()))
  FIRE(d, "OnClick", "LeftButton")
  TIEMPO_CORTO(0.2)
  local clic
  local function opcion(f, hondo, texto)
    if clic or hondo > 12 then return end
    for _, r in ipairs({ f:GetRegions() }) do if r.GetText and f:IsVisible() and r:GetText() == texto and f:GetScript("OnClick") then clic = f return end end
    for _, h in ipairs({ f:GetChildren() }) do opcion(h, hondo + 1, texto) end
  end
  opcion(UIParent, 0, "Por rol: tanques, sanadores y daño")
  if REVISA(clic, "el menú no tiene «Por rol»") then
    FIRE(clic, "OnClick", "LeftButton")
    TIEMPO_CORTO(0.2)
    REVISA(Tm.Acomodo() == "rol", "el clic no lo puso: " .. Tm.Acomodo())
    REVISA(d.Texto:GetText() == "Por rol: tanques, sanadores y daño", "el desplegable se quedó en " .. tostring(d.Texto:GetText()))
    REVISA(d.Texto:GetUnboundedStringWidth() <= d.Texto:GetWidth() + 1, "el texto del desplegable no cabe (" .. d.Texto:GetUnboundedStringWidth() .. " en " .. d.Texto:GetWidth() .. ")")
  end
  local menu
  local function enMenu(f, hondo)
    if menu or hondo > 14 then return end
    for _, r in ipairs({ f:GetRegions() }) do if r.GetText and r:IsVisible() and r:GetText() == "Grupo y curación" then menu = true end end
    for _, h in ipairs({ f:GetChildren() }) do enMenu(h, hondo + 1) end
  end
  enMenu(UIParent, 0)
  REVISA(menu, "el menú no dice «Grupo y curación»")
end)

PASO("el buscador: banda, raid y cuadros te lo dan, y sirve", function()
  local O = N.Ventana
  for _, q in ipairs({ "banda", "raid", "cuadros" }) do
    limpiar()
    local hay
    for _, a in ipairs(O.BuscarAcciones(q)) do if a.psAccion == "curacion.banda" then hay = a end end
    if REVISA(hay, "«" .. q .. "» no enseña la acción de la banda") then
      hay.onClick()
      REVISA(Tm.Acomodo() == "rol", "la acción de «" .. q .. "» no la puso por rol")
      O.PonerBusqueda(q)
      local salen = {}
      for _, r in ipairs(O.Resultados() or {}) do local x = r.control or r.c or r salen[#salen + 1] = tostring(x.label or x.titulo or (x.control and x.control.label)) end
      print("«" .. q .. "» da:", table.concat(salen, " | "):sub(1, 300))
      O.PonerBusqueda("")
    end
  end
end)

-- ¿la fila `f` cae dentro de lo que enseña la ventana?
local function aLaVista(v, f)
  local s = v.Scroll
  return f:IsVisible() and f:GetTop() <= s:GetTop() + 1 and f:GetBottom() >= s:GetBottom() - 1
end

PASO("con la página bajada, lo primero del buscador se ve", function()
  limpiar()
  local O = N.Ventana
  local v = O.frame
  local function fila()
    for c, f in pairs(O.VistaBusqueda().cache) do if type(c) == "table" and c.psAccion == "curacion.banda" then return f end end
  end
  for _, como in ipairs({ "de una vez", "tecleando", "la misma otra vez" }) do
    N.Abrir("curacion")
    TIEMPO(2)
    v.Scroll:SetVerticalScroll(600)
    if como == "tecleando" then v.Search:SetText("raid") O.SetQuery("raid", true) TIEMPO(2) else O.PonerBusqueda("banda") TIEMPO(1) end
    local f = fila()
    if REVISA(f, como .. ": no está la acción") then
      REVISA(aLaVista(v, f), ("%s: la acción no se ve (arriba en %.0f, la ventana en %.0f; bajado %.0f)"):format(como, f:GetTop(), v.Scroll:GetTop(), v.Scroll:GetVerticalScroll()))
    end
    -- (lo que se repinta con el mismo texto no te regresa arriba)
    v.Scroll:SetVerticalScroll(120)
    O.SetQuery(como == "tecleando" and "raid" or "banda")
    REVISA(v.Scroll:GetVerticalScroll() == 120, como .. ": repintar lo mismo movió la lista")
    O.PonerBusqueda("")
    O.Select("pesca")
    TIEMPO(1)
  end
end)

PASO("/alfa banda", function()
  limpiar()
  SlashCmdList.ALFA("banda compacta")
  REVISA(Tm.Acomodo() == "compacta", "/alfa banda compacta no la puso")
  SlashCmdList.ALFA("banda rol")
  REVISA(Tm.Acomodo() == "rol", "/alfa banda rol no la puso")
  SlashCmdList.ALFA("banda grupos")
  REVISA(Tm.Acomodo() == "grupos", "/alfa banda grupos no la puso")
  SlashCmdList.ALFA("banda prueba")
  REVISA(Cu.EnPrueba() == 40, "/alfa banda prueba no enseña 40")
  Cu.Prueba(nil)
  SlashCmdList.ALFA("banda")
  TIEMPO(1)
  REVISA(Cu.vista and Cu.vista:IsVisible(), "/alfa banda no abrió la página")
  local fila
  local function buscar(f)
    for _, h in ipairs({ f:GetChildren() }) do
      local d = rawget(h, "alfaDatos")
      if type(d) == "table" and d.titulo == "Acomodo en banda" then fila = h return end
      buscar(h)
    end
  end
  buscar(Cu.vista)
  REVISA(fila and aLaVista(N.Ventana.frame, fila), "/alfa banda no deja la fila a la vista")
end)

PASO("el ratón sigue siendo del jugador", function() Cu.Mover(false) TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
