-- Prueba de la 1.9.1 (mejora 47): lo del mapa y la recolección que ninguna escena nombraba.
--   Emergente (los paneles de un botón), PanelCapas (el panel de capas), MetasMapa (las otras metas del paso) y
--   Deteccion (qué recolectaste y dónde).
PRUEBA_AREA("1.9.1 mapa y recolección")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Mu = NS_OF("Alfa_Mundo")

PASO("Emergente: uno solo abierto, junto a su botón", function()
  local cerrados = 0
  local a = Mu.Emergente({ nombre = "Prueba191A", titulo = "Uno", ancho = 300, alCerrar = function() cerrados = cerrados + 1 end })
  local b = Mu.Emergente({ nombre = "Prueba191B", titulo = "Dos" })
  local boton, otro = CreateFrame("Button", nil, UIParent), CreateFrame("Button", nil, UIParent)
  REVISA(not a:IsShown() and a:GetWidth() == 300 and b:GetWidth() == 320, "nace abierto o de otro ancho")
  REVISA(a:Alternar(boton) == true and a:IsShown() and select(2, a:GetPoint(1)) == boton, "no abre junto a su botón")
  REVISA(a:Alternar(otro) == true and a:IsShown() and select(2, a:GetPoint(1)) == otro, "desde otro botón debe mudarse, no cerrarse")
  b:Abrir()
  REVISA(b:IsShown() and not a:IsShown() and cerrados == 1 and b:GetPoint(1) == "CENTER", "quedaron dos abiertos")
  a:Abrir(boton, { punto = "LEFT", relativo = "RIGHT", x = 4, y = 2 })
  local p, _, rp, x, y = a:GetPoint(1)
  REVISA(p == "LEFT" and rp == "RIGHT" and x == 4 and y == 2, "no respeta el lugar pedido")
  a:SetCuenta(7) REVISA(a.Cuenta:GetText() == "7", "la cuenta") a:SetCuenta(nil) REVISA(a.Cuenta:GetText() == "", "la cuenta vacía")
  REVISA(a:Alternar(boton) == false and not a:IsShown(), "el segundo clic no lo cierra")
  a:Abrir() a.Cerrar:Click() REVISA(not a:IsShown(), "la X no cierra")
  a:Abrir() Mu.CerrarEmergentes() REVISA(not a:IsShown() and not b:IsShown(), "no se cerraron con el mapa")
end)

PASO("PanelCapas: las capas de otro módulo, su clic y la que no se puede", function()
  local Panel, Capas = Mu.Panel, Mu.Capas
  local avisos = {}
  REVISA(Capas.Registrar({ id = "p191.uno", nombre = "Uno 191", grupo = "Grupo 191", icono = "x", activa = true, alCambiar = function(v) avisos[#avisos + 1] = v end }) == "p191.uno", "no se registró")
  Capas.Registrar({ id = "p191.dos", nombre = "Dos 191", grupo = "Grupo 191", activa = false, pines = "p191.pines" })
  local cuentas = { ["p191.uno"] = 0, ["p191.pines"] = 4 }
  local libre = true
  local disponible = Capas.Disponible
  local function fila(nombre) for _, r in ipairs((Panel._Filas())) do if r:IsShown() and r.amCapa and r.amCapa.nombre == nombre then return r end end end
  CON(Capas, { Disponible = function(e) if e.id == "p191.dos" and not libre then return false, "Prende otra antes" end return disponible(e) end }, function()
    CON(N.Pines, { Cuenta = function(id) return cuentas[id] end }, function()
      Panel.Alternar(UIParent, { mapa = 1411 })
      TIEMPO_CORTO(0.3)
      REVISA(Panel.Visible() and Panel.MapaALaVista() == 1411, "no abre con el mapa pedido")
      local uno, dos = fila("Uno 191"), fila("Dos 191")
      REVISA(uno and uno.Cuenta:GetText() == "0" and dos and dos.Cuenta:GetText() == "4", "las cuentas de las capas de un módulo")
      dos:Click()
      TIEMPO_CORTO(0.3)
      local e = dos.amCapa
      REVISA(Capas.Valor(e) == true, "el clic en la fila no la prende")
      libre = false
      Panel.Refrescar()
      dos = fila("Dos 191")
      dos:GetScript("OnClick")(dos)
      REVISA(Capas.Valor(e) == true and dos.amPorque == "Prende otra antes" and math.abs(dos.Interruptor:GetAlpha() - 0.4) < 0.01, "una capa que no se puede cambió o no lo dice")
      -- (todas en cero: el grupo se pliega, y un clic lo abre)
      cuentas["p191.pines"] = 0
      Panel.Refrescar()
      REVISA(fila("Uno 191") == nil, "un grupo sin nada aquí no se plegó")
      for _, t in ipairs(select(2, Panel._Filas())) do if t.amGrupo == "Grupo 191" then t.Plegar:Click() end end
      REVISA(fila("Uno 191") ~= nil, "el clic en el grupo no lo abre")
      Panel.Alternar(UIParent, { mapa = 1411 })
      REVISA(not Panel.Visible(), "el segundo clic no lo cierra")
    end)
  end)
  REVISA(Panel.Cuantos({ id = "p191.uno", tipo = "modulo" }, nil) == nil and Panel.Cuantos({ id = "x", minimapa = true, tipo = "modulo" }, 1411) == nil, "contó sin mapa o lo del minimapa")
  CON(N.Pines, { Cuenta = function(id) return id == "nav.spots" and 2 or id == "nav.goals" and 3 or nil end }, function()
    REVISA(Panel.Cuantos({ id = "guia.mapa" }, 1411) == 5, "no suma las capas de la guía")
  end)
end)

PASO("MetasMapa: un pin por cada otra meta abierta del paso", function()
  local Mm = NS_OF("Alfa_Rutas").MetasMapa
  local function meta(i, x, o) local m = { indice = i, estado = "abierta", mapa = 1411, x = x, y = 50, tipo = "hacer", texto = "Meta " .. i } for k, v in pairs(o or {}) do m[k] = v end return m end
  local v = { actual = 1, objetivos = { meta(1, 10), meta(2, 20), meta(3, 30, { estado = "hecha" }), meta(4, 40, { tipo = "comprar" }), meta(5, 10.01), "rota", meta(7, "x"), meta(8, 80, { tipo = "raro" }) } }
  local destino
  local G = { PasoVivo = function() return 1, v end, Destino = function() if destino then return unpack(destino) end end }
  local capa, opts, limpias, veces = nil, nil, 0, 0
  local function indices() local t = {} for _, m in ipairs(Mm.Lista()) do t[#t + 1] = m.indice end return table.concat(t, ",") end
  CON(_G, { AlfaGuia = G }, function()
    CON(N.Pines, { Capa = function(id, p, o) if id == "nav.goals" then capa, opts, veces = p, o, veces + 1 end end, Limpiar = function(id) if id == "nav.goals" then limpias = limpias + 1 end end }, function()
      REVISA(indices() == "2,4,8", "las otras metas: " .. indices())
      destino = { 1411, 40, 50, nil, { indice = 4 } }
      REVISA(indices() == "1,2,5,8", "con la flecha en la que elegiste: " .. indices())
      destino = nil
      Mm.Actualizar()
      REVISA(capa and #capa == 3 and capa[1].icon == "map:kill" and capa[2].icon == "map:vendor" and capa[3].icon == "map:pin" and capa[1].label == "Meta 2", "los pines")
      REVISA(opts.minimapa == false and capa[1].priority > capa[2].priority, "salen en el minimapa o sin orden")
      Mm.Actualizar() REVISA(veces == 1, "publicó lo mismo otra vez")
      N.PonerAjuste("nav.worldPins", false) TIEMPO(2) Mm.Actualizar()
      REVISA(veces == 2 and opts.mundo == false, "apagado, siguen en el mapa del juego")
      N.PonerAjuste("nav.worldPins", nil) TIEMPO(2)
      v.objetivos[2].x = 25 N.Emitir("ALFA_GUIA_AVANCE") TIEMPO(2)
      REVISA(capa[1].x == 25, "la guía cambió y el pin no")
      v.objetivos = {} Mm.Actualizar()
      REVISA(limpias == 1, "sin otras metas no quitó los pines")
      G.PasoVivo = function() error("rota") end
      REVISA(#Mm.Lista() == 0, "la guía falla y tronó")
    end)
  end)
  CON(_G, { AlfaGuia = CON_NADA }, function() REVISA(#Mm.Lista() == 0, "sin guía inventó metas") end)
end)

local Re = NS_OF("Alfa_Recoleccion")
local R = Re.R
local instancia, botin = false, {}
R.EnInstancia = function() return instancia end
R.PosicionJugador = function() return 1411, 0.4, 0.5 end
GetNumLootItems = function() return #botin end
GetLootSourceInfo = function(i) return botin[i].guid end
GetLootSlotLink = function(i) return botin[i].link end
GetLootSlotInfo = function(i) return 1, "x", botin[i].n end
local function objeto(oid) return "GameObject-0-1-1-1-" .. oid .. "-000ABC" end
local function da(oid, item, n) botin = { { guid = oid and objeto(oid) or nil, link = "|Hitem:" .. item .. "::|h[x]|h", n = n } } end
local cast = 0
local function lanza(nombre, hechizo, como)
  cast = cast + 1
  local id = "Cast-191-" .. cast
  FIRE_EVENT("UNIT_SPELLCAST_SENT", "player", nombre, id, hechizo or 2575)
  FIRE_EVENT(como or "UNIT_SPELLCAST_SUCCEEDED", "player", id, hechizo or 2575)
end
local anotados = {}
local registrar = R.Registrar
R.Registrar = function(g, m, x, y, oid) anotados[#anotados + 1] = { g = g, m = m, oid = oid } return registrar(g, m, x, y, oid) end
local function nuevos() local n = #anotados local u = anotados[n] anotados = {} return n, u end
local cobre
for g, gr in ipairs(Re.GRUPOS) do if gr.tipo == "mineria" and not gr.mapa and gr.es then cobre = g break end end

PASO("Deteccion: el nombre dice qué era", function()
  local gr = Re.GRUPOS[cobre]
  REVISA(R.Normalizar(" |cff00ff00ÁRBOL Ñandú|r ") == "árbol ñandú" and R.Normalizar("L\226\128\153a") == "l'a", "no normaliza: " .. R.Normalizar(" |cff00ff00ÁRBOL Ñandú|r "))
  REVISA(R.GrupoPorNombre("mineria", gr.es:upper()) == cobre and R.GrupoPorNombre("hierbas", gr.es) ~= cobre, "no lo encuentra por su nombre")
  REVISA(R.GrupoPorNombre("mineria", nil) == nil and R.GrupoPorNombre("nada", gr.es) == nil and R.GrupoPorNombre("mineria", SECRETO(gr.es)) == nil, "aceptó basura")
end)
PASO("Deteccion: minar, fallar, y lo que da el botín", function()
  CON(R, { Dormido = function() return false end }, function() R.Avisar("sueno") end)
  REVISA(Re.DeteccionEscucha() == true, "despierta y no escucha")
  local gr = Re.GRUPOS[cobre]
  local P = R.Personaje()
  local antes, obj = tonumber(P.total) or 0, tonumber(P.objetos[2770]) or 0
  lanza(gr.es)
  local n, u = nuevos()
  REVISA(n == 1 and u.g == cobre and u.m == 1411 and P.total == antes + 1, "minar no contó una vez")
  da(gr.ids and gr.ids[1], 2770, 3) FIRE_EVENT("LOOT_OPENED")
  REVISA(nuevos() == 0 and P.objetos[2770] == obj + 3, "el botín contó el nodo otra vez o no sumó lo que dio")
  lanza(gr.es, nil, "UNIT_SPELLCAST_FAILED") REVISA(nuevos() == 0, "contó uno fallado")
  lanza(gr.es, 133) REVISA(nuevos() == 0, "contó otro hechizo")
  FIRE_EVENT("UNIT_SPELLCAST_SENT", "player", SECRETO(gr.es), "Cast-191-s", 2575) FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-191-s", 2575)
  REVISA(nuevos() == 0, "usó un nombre secreto")
  FIRE_EVENT("UNIT_SPELLCAST_SENT", "player", gr.es, "Cast-191-a", 2575) FIRE_EVENT("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-191-b", 2575)
  REVISA(nuevos() == 0, "contó otro lanzamiento")
  instancia = true lanza(gr.es) FIRE_EVENT("LOOT_OPENED") instancia = false
  REVISA(nuevos() == 0, "contó dentro de una instancia")
end)
PASO("Deteccion: un nombre desconocido se aprende del botín", function()
  local gr = Re.GRUPOS[cobre]
  REVISA(R.GrupoPorNombre("mineria", "Veta rara 191") == nil, "ya lo conocía")
  lanza("Veta rara 191") REVISA(nuevos() == 0, "contó sin saber qué era")
  da(gr.ids[1], 2770, 1) FIRE_EVENT("LOOT_OPENED")
  local n, u = nuevos()
  REVISA(n == 1 and u.g == cobre and u.oid == gr.ids[1] and R.GrupoPorNombre("mineria", "veta RARA 191") == cobre, "el botín no dijo qué era")
  -- (un objeto que nadie conoce, solo de WoW Forever)
  NOW = NOW + 10
  lanza("Mena de Alfa 191") da(9919191, 5555, 2) FIRE_EVENT("LOOT_OPENED")
  local g = Re.porObjeto[9919191]
  n, u = nuevos()
  REVISA(g and n == 1 and u.g == g and Re.GRUPOS[g].item == 5555 and R.GrupoPorNombre("mineria", "mena de alfa 191") == g, "no aprendió el recurso nuevo")
  local guardado = R.Datos().recursos[9919191]
  REVISA(guardado and guardado.t == "mineria" and guardado.n == "Mena de Alfa 191" and guardado.i == 5555, "no lo guardó")
  REVISA(R.AprenderRecurso(9919192, "mineria", "") == nil and R.AprenderRecurso(9919192, "mineria", SECRETO("x")) == nil and R.AprenderRecurso(9919192, "nada", "x") == nil and Re.porObjeto[9919192] == nil, "aprendió basura")
end)
PASO("Deteccion: un botín sin hechizo, y dormida no escucha", function()
  local pesca
  for g, gr in ipairs(Re.GRUPOS) do if gr.tipo == "pesca" and gr.ids and gr.ids[1] then pesca = gr.ids[1] break end end
  NOW = NOW + 10
  da(pesca, 6291, 1) FIRE_EVENT("LOOT_OPENED")
  local n, u = nuevos()
  REVISA(n == 1 and u.oid == pesca, "un banco de peces no contó")
  FIRE_EVENT("LOOT_OPENED") REVISA(nuevos() == 0, "el mismo botín abierto otra vez contó de nuevo")
  NOW = NOW + 10
  botin = { { guid = "Creature-0-1-1-1-" .. pesca .. "-000ABC", link = "|Hitem:1::|h[x]|h", n = 1 } } FIRE_EVENT("LOOT_OPENED")
  da(nil, 1, 1) FIRE_EVENT("LOOT_OPENED")
  REVISA(nuevos() == 0, "el botín de una criatura contó como nodo")
  CON(R, { Dormido = function() return true end }, function() R.Avisar("sueno") end)
  lanza(Re.GRUPOS[cobre].es) da(pesca, 6291, 1) FIRE_EVENT("LOOT_OPENED")
  REVISA(Re.DeteccionEscucha() == false and nuevos() == 0, "dormida y sigue contando")
  CON(R, { Dormido = function() return false end }, function() R.Avisar("sueno") end)
  NOW = NOW + 10
  lanza(Re.GRUPOS[cobre].es) REVISA(nuevos() == 1, "despertó y no cuenta")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
