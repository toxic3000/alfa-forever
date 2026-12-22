-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.7.9 (interfaz, mejora 65): esconder del menú las páginas que nunca abres.
--
-- En 4 días, 8 páginas del menú tenían 0 visitas, y solo existía Sencillo (una lista fija). Ahora, con 7 días medidos
-- (N.Uso) y Alfa abierta varias veces, una tarjeta en Ajustes > Estilo y sonido ofrece esconderlas con casillas SIN
-- marcar: esconder es tu clic. Escondidas siguen en el buscador y se abren igual; la tarjeta las devuelve con un clic.
-- Con menos de 7 días no se ofrece nada, ni Inicio ni el Mapa se pueden esconder.
PRUEBA_AREA("1.7.9 interfaz menu")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local O = N.Ventana
local Us = N.Uso
local DIA = 86400

-- Lo medido: Alfa abierta 20 veces; todas las páginas del menú con visitas menos Pescar, Curación y Lya.
local SIN = { pesca = true, curacion = true, lya = true }
local function medir(dias)
  local u = Us.Datos()
  u.desde, u.aperturas = time() - dias * DIA, 20
  for _, p in ipairs(O.PaginasDelMenu and O.PaginasDelMenu() or {}) do
    local x = Us.Pagina(p.key)
    x.n = SIN[p.key] and 0 or 3
  end
end
local function abrir()
  A.Fire("SHOW_OPTIONS", "bienvenida")
  RUN_TIMERS(3)
  return O.Vista()
end
local function tarjeta() return N.MenuTarjeta end
local function casillas()
  local por, n = {}, 0
  local t = tarjeta()
  for _, c in ipairs(t and t.Casillas.pool or {}) do
    if c:IsShown() then por[c.alfaClave] = c n = n + 1 end
  end
  return por, n
end
local function enMenu(clave)
  local s = O.SeccionDe(clave)
  for _, p in ipairs(O.PaginasDe(s) or {}) do if p.key == clave then return true end end
  return false
end

PASO("las páginas que se pueden esconder: el menú sin Inicio ni el Mapa", function()
  if not REVISA(type(O.PaginasDelMenu) == "function", "la ventana no dice qué páginas del menú se pueden esconder") then return end
  local hay = {}
  for _, p in ipairs(O.PaginasDelMenu()) do hay[p.key] = true end
  REVISA(hay.pesca and hay.curacion and hay.lya and hay.planes and hay.rutas, "faltan páginas del menú en la lista")
  REVISA(not hay.inicio and not hay.mundo, "Inicio o el Mapa se podrían esconder")
  REVISA(not hay.bienvenida and not hay.comodidades, "una página de Ajustes salió como del menú")
end)

PASO("con 4 días medidos no se ofrece nada", function()
  medir(4)
  local v = abrir()
  if not REVISA(v and O.Pagina().key == "bienvenida", "no abre Estilo y sonido") then return end
  local t = tarjeta()
  REVISA(t ~= nil, "no hay tarjeta «Tu menú, a tu medida» en Estilo y sonido")
  REVISA(not (t and t:IsVisible()), "con 4 días ya ofrece esconder páginas")
end)

PASO("con 8 días: la tarjeta ofrece las 3, sin marcar", function()
  medir(8)
  local v = abrir()
  N.RehacerPagina(v)
  RUN_TIMERS(2)
  local t = tarjeta()
  if not REVISA(t and t:IsVisible() and t.Cabeza:IsVisible(), "con 8 días y 3 páginas sin abrir, la tarjeta no sale") then return end
  local por, n = casillas()
  REVISA(n == 3 and por.pesca and por.curacion and por.lya, "no ofrece justo Pescar, Curación y Lya (" .. n .. ")")
  for _, c in pairs(por) do REVISA(not c.alfaElegida, "una casilla viene marcada: esconder debe ser tu clic") end
  REVISA(not t.Pie:IsVisible(), "sin nada marcado ya sale «Quitar del menú»")
  REVISA(enMenu("pesca") and enMenu("lya"), "antes de decidir ya faltan páginas en el menú")
end)

PASO("marcas dos y «Quitar del menú»: salen de la barra, siguen en el buscador", function()
  local por = casillas()
  if not REVISA(por.pesca and por.lya, "no están las casillas") then return end
  FIRE(por.pesca, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  por = casillas()
  FIRE(por.lya, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  local t = tarjeta()
  REVISA(t.Pie:IsVisible(), "con dos marcadas no sale «Quitar del menú»")
  REVISA((t.Pie.Titulo:GetText() or ""):find("2", 1, true), "el pie no cuenta las marcadas: " .. tostring(t.Pie.Titulo:GetText()))
  FIRE(t.Pie.Boton, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  REVISA(N.PaginaEscondida("pesca") and N.PaginaEscondida("lya") and not N.PaginaEscondida("curacion"),
    "no escondió justo las marcadas")
  REVISA(not enMenu("pesca") and not enMenu("lya") and enMenu("curacion"), "la barra sigue enseñando lo escondido")
  -- El buscador las encuentra y se abren igual.
  local encontrada = false
  O.PonerBusqueda("pescar")
  RUN_TIMERS(2)
  for _, p in ipairs(O.BuscarPaginas() or {}) do if p.key == "pesca" then encontrada = true end end
  O.PonerBusqueda("")
  REVISA(encontrada, "el buscador ya no encuentra Pescar")
  N.Abrir("pesca")
  RUN_TIMERS(3)
  REVISA(O.Pagina() and O.Pagina().key == "pesca", "N.Abrir ya no abre una página escondida")
  REVISA(enMenu("pesca"), "abierta, su pastilla no sale (no sabrías dónde estás)")
  -- La tarjeta: ya no ofrece (lo decidiste) y dice lo que está fuera.
  abrir()
  t = tarjeta()
  REVISA(not t.Cabeza:IsVisible(), "después de decidir sigue ofreciendo")
  REVISA(t.Fuera:IsVisible() and (t.Fuera.Texto:GetText() or ""):find("Pescar", 1, true), "no dice qué quedó fuera del menú")
end)

PASO("un clic las devuelve", function()
  local t = tarjeta()
  if not REVISA(t and t.Fuera:IsVisible(), "no hay «Fuera de tu menú»") then return end
  FIRE(t.Fuera.Boton, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  REVISA(not N.PaginaEscondida("pesca") and not N.PaginaEscondida("lya"), "«Devolverlas» no las devolvió")
  REVISA(enMenu("pesca") and enMenu("lya"), "la barra no las enseña otra vez")
  REVISA(not t:IsVisible(), "sin nada escondido ni que ofrecer, la tarjeta sigue a la vista")
end)

PASO("«Ahora no» deja de ofrecer", function()
  N.MenuDatos().ofertaNo = nil
  local v = abrir()
  N.RehacerPagina(v)
  RUN_TIMERS(2)
  local t = tarjeta()
  if not REVISA(t and t.Cabeza:IsVisible(), "no vuelve a ofrecer tras borrar la decisión") then return end
  FIRE(t.Cabeza.Boton, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  REVISA(not t:IsVisible(), "«Ahora no» no la quitó")
  REVISA(not N.PaginaEscondida("pesca"), "«Ahora no» escondió algo")
end)

PASO("Inicio nunca se esconde", function()
  N.EsconderPaginas({ "inicio", "mundo" })
  REVISA(not N.PaginaEscondida("inicio") and N.PaginaVisible("inicio"), "Inicio se pudo esconder")
  REVISA(N.PaginaVisible("mundo"), "el Mapa se pudo esconder")
  N.DevolverPaginas()
end)

PASO("el ratón sigue siendo del jugador", function()
  if O.Cerrar then O.Cerrar() end
  TIEMPO(5) RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
