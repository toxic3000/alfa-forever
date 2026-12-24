-- banco: BANCO_FIEL=1
-- 1.9.1 (arreglos): el editor de un plan y los nombres largos. Falla con el código de antes en cada paso.
--   V0  la primera búsqueda termina sola (sin volver a escribir) y, si faltan nombres del juego, lo dice y sale al llegar
--   V1  guardar sin tocar nada conserva el paso de «Conseguir» y el «Hacer» de una misión
--   V2  el punto guardado de un lugar se queda; el botón aparte lo cambia
--   V3  el oro conserva su plata si no tocas el número
--   V4  nombres y notas se cortan por letras, no por bytes
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 arreglos del editor de planes")
FIEL_NOMBRES = { [2840] = "Barra de cobre", [2841] = "Barra de bronce" }
local N = R170.Entrar()
local Ru = R170.Ru
local Pl, VP, L = Ru.Planes, Ru.VistaPlanes, Ru.L
AlfaDatos.CargarObjetos()

local function dentro(f, raiz)
  while f do if f == raiz then return true end f = f:GetParent() end
  return false
end
local function V() return rawget(_G, "AlfaPlanEditor") end
local function boton(texto, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    local t = rawget(f, "Texto")
    if rawget(f, "_kind") == "Button" and not rawget(f, "alfaTarjeta") and type(t) == "table" and t.GetText and t:GetText() == texto
      and f:IsVisible() and dentro(f, raiz or V()) then return f end
  end
end
local function toca(texto, raiz)
  local b = boton(texto, raiz)
  if not REVISA(b, "no está a la vista «" .. texto .. "»") then return end
  FIRE(b, "OnClick", "LeftButton")
  RUN_TIMERS(2)
end
local function seVe(trozo)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and type(rawget(f, "_text")) == "string" and f._text:find(trozo, 1, true)
      and f:IsVisible() and dentro(f, V()) then return f._text end
  end
end
local function campo(i)
  local n = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "EditBox" and f:IsVisible() and dentro(f, V()) then n = n + 1 if n == i then return f end end
  end
end
local function resultado(titulo)
  for _, x in ipairs(ALL_FRAMES()) do
    local d = rawget(x, "alfaDato")
    if type(d) == "table" and d.titulo == titulo and x:IsVisible() and dentro(x, V()) then return x end
  end
end
local function tarjeta(titulo)
  for _, f in ipairs(ALL_FRAMES()) do
    local d = rawget(f, "alfaTarjeta") and rawget(f, "alfaDatos")
    if d and d.titulo == titulo and f:IsVisible() and dentro(f, V()) then return f end
  end
end
-- Un plan con esa meta; abre su renglón -> la meta de ahora
local function abre(meta)
  local p = Pl.Nuevo("Prueba", { meta })
  VP.Abrir(p.id)
  RUN_TIMERS(2)
  FIRE(VP._filas[1], "OnClick", "LeftButton")
  RUN_TIMERS(2)
  return function() return Pl.De(p.id).metas[1] end
end
local E = AlfaEnciclopedia
local pide, E0 = 0, E.Resultados
E.Resultados = function(...) pide = pide + 1 return E0(...) end

PASO("V0: la primera búsqueda termina sola", function()
  VP.Nuevo()
  RUN_TIMERS(2)
  FIRE(tarjeta(Pl.NOMBRE.objeto), "OnClick", "LeftButton")
  RUN_TIMERS(2)
  campo(1):SetText("barra de cobre")
  R170.Cuadros(function() return seVe(L["Buscando…"]) end, 5)
  REVISA(seVe(L["Buscando…"]), "no empezó buscando (la prueba no prueba nada)")
  R170.Cuadros(function() return not seVe(L["Buscando…"]) end, 40)
  REVISA(not seVe(L["Buscando…"]), "se quedó en «Buscando…»")
  -- el juego aún no da el nombre de 2840: se dice, y no se vuelve a buscar sin motivo
  REVISA(seVe("Aún no lo encuentro"), "no dice que faltan nombres: " .. tostring(seVe("Nada con") or "?"))
  local n = pide
  R170.Cuadros(nil, 10)
  REVISA(pide - n == 0, "sin nombres nuevos repitió la búsqueda " .. (pide - n) .. " veces en 10 s")
  -- llega (lo pidió la Enciclopedia o tus bolsas)
  C_Item.RequestLoadItemDataByID(2840)
  R170.Cuadros(function() return resultado("Barra de cobre") end, 10)
  REVISA(resultado("Barra de cobre"), "llegó el nombre y no salió en la lista")
end)

PASO("V0: cambiar el texto o cerrar la ventana para la repetición", function()
  campo(1):SetText("zzqx")
  R170.Cuadros(nil, 2)
  REVISA(seVe("Aún no lo encuentro"), "«zzqx» no quedó esperando nombres")
  campo(1):SetText("z")
  R170.Cuadros(nil, 5)
  REVISA(not N.HayTarea("rutas.planNombres"), "con otro texto sigue mirando")
  campo(1):SetText("zzqx")
  R170.Cuadros(nil, 2)
  REVISA(N.HayTarea("rutas.planNombres"), "no quedó mirando")
  V():Cerrar()
  local n = pide
  C_Item.RequestLoadItemDataByID(2589)
  R170.Cuadros(nil, 8)
  REVISA(pide == n and not N.HayTarea("rutas.planNombres"), "con la ventana cerrada sigue buscando")
end)

PASO("V0: lo que dice el aviso funciona: la Enciclopedia trae el nombre y sale aquí", function()
  VP.Nuevo()
  RUN_TIMERS(2)
  FIRE(tarjeta(Pl.NOMBRE.objeto), "OnClick", "LeftButton")
  RUN_TIMERS(2)
  campo(1):SetText("barra de bronce")
  R170.Cuadros(function() return seVe("Aún no lo encuentro") end, 40)
  REVISA(seVe("Aún no lo encuentro"), "no quedó esperando el nombre")
  E.Buscar("barra de bronce")
  R170.Cuadros(nil, 1)
  REVISA(V():IsShown(), "abrir la Enciclopedia cerró el editor")
  local s = R170.Cuadros(function() return resultado("Barra de bronce") end, 400, 10)
  REVISA(resultado("Barra de bronce"), "el nombre no llegó al editor en " .. s .. " s")
  print("   salió en el editor a los " .. math.floor(s) .. " s de abrir la Enciclopedia")
  E.Cerrar()
  V():Cerrar()
end)

PASO("V0: esperando nombres, no rearma el catálogo que la Enciclopedia soltó", function()
  local Cat = NS_OF("Alfa_Enciclopedia").Cat
  VP.Nuevo()
  RUN_TIMERS(2)
  FIRE(tarjeta(Pl.NOMBRE.objeto), "OnClick", "LeftButton")
  RUN_TIMERS(2)
  campo(1):SetText("zzqx")
  R170.Cuadros(function() return seVe("Aún no lo encuentro") end, 40)
  REVISA(seVe("Aún no lo encuentro"), "«zzqx» no quedó esperando nombres")
  local n = pide
  Cat.Soltar()
  REVISA(not Cat.Listo("objeto"), "el catálogo no se soltó: el paso no prueba nada")
  R170.Cuadros(nil, 30)
  REVISA(pide == n and not Cat.Listo("objeto"), "volvió a armar el catálogo sin que nadie lo pidiera")
  REVISA(seVe("Aún no lo encuentro"), "el aviso cambió")
  V():Cerrar()
end)

PASO("V0: cerrada mientras se arma el catálogo, no busca al terminar", function()
  local Cat = NS_OF("Alfa_Enciclopedia").Cat
  Cat.Soltar()
  REVISA(not Cat.Listo("objeto"), "no se soltó el catálogo")
  VP.Nuevo()
  RUN_TIMERS(2)
  FIRE(tarjeta(Pl.NOMBRE.objeto), "OnClick", "LeftButton")
  RUN_TIMERS(2)
  campo(1):SetText("barra de cobre")
  R170.Cuadros(function() return seVe(L["Buscando…"]) end, 5)
  V():Cerrar()
  local n = pide
  R170.Cuadros(function() return Cat.Listo("objeto") end, 40)
  R170.Cuadros(nil, 4)
  REVISA(Cat.Listo("objeto") and pide == n, "buscó con la ventana cerrada")
end)

PASO("V1: guardar sin tocar conserva el paso", function()
  local m = abre({ tipo = "objeto", item = 2840, cantidad = 40, paso = "fundir", oficio = 186, receta = 2657, como = "trainer", veces = 40, equivale = { [2770] = 1 }, base = { [2770] = 3 } })
  local t = Pl.Titulo(m())
  toca("Guardar")
  local x = m()
  REVISA(x.paso == "fundir" and x.oficio == 186 and x.receta == 2657 and x.como == "trainer" and x.veces == 40, "perdió su paso u oficio")
  REVISA(x.equivale and x.equivale[2770] == 1 and x.base and x.base[2770] == 3, "lo ya fundido deja de contar")
  REVISA(Pl.Titulo(x) == t, "el título cambió: " .. t .. " -> " .. Pl.Titulo(x))
  -- solo la cantidad
  FIRE(VP._filas[1], "OnClick", "LeftButton") RUN_TIMERS(2)
  campo(2):SetText("12")
  toca("Guardar")
  REVISA(m().cantidad == 12 and m().paso == "fundir", "cambiar la cantidad no la cambió o le quitó el paso")
  -- otro objeto: una meta limpia
  FIRE(VP._filas[1], "OnClick", "LeftButton") RUN_TIMERS(2)
  local f
  campo(1):SetText("barra de cobre")
  R170.Cuadros(function() f = resultado("Barra de cobre") return f end, 40)
  if REVISA(f, "no salió el resultado") then
    f.alfaDato = { id = 2589, kind = "item", titulo = "Paño de lino" }
    FIRE(f, "OnClick", "LeftButton") RUN_TIMERS(1)
    toca("Guardar")
    REVISA(m().item == 2589 and m().paso == nil and m().equivale == nil, "otro objeto heredó el paso del anterior")
  end
end)

PASO("V1: una misión de «Hacer» sigue siéndolo", function()
  local m = abre({ tipo = "mision", quest = 322, verbo = "hacer" })
  toca("Guardar")
  REVISA(m().verbo == "hacer", "quedó en " .. tostring(m().verbo))
  FIRE(VP._filas[1], "OnClick", "LeftButton") RUN_TIMERS(2)
  REVISA(boton("Hacerla entera"), "no enseña qué tiene elegido")
  toca("Entregarla") toca("Guardar")
  REVISA(m().verbo == "turnin", "no deja cambiarla a entregar")
  FIRE(VP._filas[1], "OnClick", "LeftButton") RUN_TIMERS(2)
  REVISA(not boton("Hacerla entera"), "la opción de más se quedó a la vista")
end)

PASO("V2: el punto guardado se queda", function()
  local m = abre({ tipo = "lugar", modo = "punto", mapa = 1429, x = 30, y = 30, nombre = "Casa" })
  REVISA(seVe("Punto guardado: "), "no enseña el punto guardado: " .. tostring(seVe("Aquí: ")))
  campo(1):SetText("Mi casa")
  toca("Guardar")
  REVISA(m().mapa == 1429 and m().x == 30 and m().y == 30 and m().nombre == "Mi casa", "cambiar el nombre movió el punto a " .. tostring(m().mapa))
  FIRE(VP._filas[1], "OnClick", "LeftButton") RUN_TIMERS(2)
  toca("Usar donde estoy ahora")
  REVISA(seVe("Se guarda este punto") and not boton("Usar donde estoy ahora"), "el botón no enseña el punto nuevo")
  toca("Guardar")
  REVISA(m().mapa == 1417 and math.abs(m().x - 50.6) < 0.2 and m().nombre == "Mi casa", "el botón no lo movió a donde estás")
  -- un nombre que era solo su zona no se queda con la de antes
  m = abre({ tipo = "lugar", modo = "punto", mapa = 1429, x = 30, y = 30, nombre = Ru.Zona(1429) })
  toca("Usar donde estoy ahora") toca("Guardar")
  REVISA(m().nombre == Ru.Zona(1417), "se quedó con el nombre de la otra zona: " .. tostring(m().nombre))
  -- una nueva: sin el botón
  VP.Nuevo() RUN_TIMERS(2)
  FIRE(tarjeta(Pl.NOMBRE.lugar), "OnClick", "LeftButton") RUN_TIMERS(2)
  toca("Aquí")
  REVISA(seVe("Se guarda este punto") and not boton("Usar donde estoy ahora"), "una meta nueva enseña el botón")
end)

PASO("V3: el oro conserva su plata", function()
  local m = abre({ tipo = "oro", cobre = 125000 })
  toca("Guardar")
  REVISA(m().cobre == 125000, "12 de oro y 50 de plata quedó en " .. m().cobre)
  FIRE(VP._filas[1], "OnClick", "LeftButton") RUN_TIMERS(2)
  campo(1):SetText("13") toca("Guardar")
  REVISA(m().cobre == 130000, "cambiar el número no lo cambió")
  m = abre({ tipo = "oro", cobre = 5000 })
  toca("Guardar")
  REVISA(not seVe("Escribe cuánto oro") and m().cobre == 5000, "50 de plata no se deja guardar")
end)

PASO("V4: los nombres se cortan por letras", function()
  local enie, ya = "\195\177", "\209\143"
  local p = Pl.Nuevo("x")
  Pl.Renombrar(p.id, "a" .. enie:rep(59))
  REVISA(p.nombre == "a" .. enie:rep(59), "60 letras con ñ se cortaron a " .. #p.nombre .. " bytes")
  Pl.Renombrar(p.id, "a" .. enie:rep(80))
  REVISA(p.nombre == "a" .. enie:rep(59), "80 no quedaron en 60 letras enteras")
  local m = Pl.NuevaMeta({ tipo = "nota", texto = "a" .. ya:rep(250) })
  REVISA(m.texto == "a" .. ya:rep(199), "la nota no quedó en 200 letras enteras")
  -- al importar una ruta
  local r = Ru.NuevaRuta("a" .. enie:rep(59), { { rama = "xp", cantidad = 3 } })
  local nombre = Ru.LeerImportacion(Ru.Exportar(r))
  REVISA(nombre == "a" .. enie:rep(59), "la ruta importada perdió letras: " .. tostring(nombre and #nombre))
end)

PASO("V4: la ventana del nombre de una ruta", function()
  local menu
  R170.K.Menu = function(_, op, _, elegir) menu = { op = op, elegir = elegir } end
  N.Emitir("SHOW_OPTIONS", "misiones")
  R170.Correr()
  local r = Ru.RutaEditada()
  if not boton(r.nombre, UIParent) then Ru.VerPagina() R170.Correr() RUN_TIMERS(3) end
  toca(r.nombre, UIParent)
  for _, o in ipairs(menu and menu.op or {}) do if o.texto == "Cambiar nombre…" then menu.elegir(o.valor) end end
  RUN_TIMERS(3)
  local vt = rawget(_G, "AlfaRutaTexto")
  if not REVISA(vt and vt:IsShown(), "no abrió la ventana del nombre") then return end
  vt.Campo:SetText("b" .. ("\195\177"):rep(70))
  toca("Guardar", vt)
  REVISA(Ru.RutaEditada().nombre == "b" .. ("\195\177"):rep(59), "el nombre de la ruta no quedó en 60 letras enteras: " .. #Ru.RutaEditada().nombre .. " bytes")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
