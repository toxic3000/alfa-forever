-- Prueba de la 1.9.1 (mejora 47): las pestañas de Pesca que ninguna escena nombraba.
--   Estadisticas (y sus logros), VistaCocina, VistaPescador y VistaSesiones. Se arma cada pestaña de verdad y se
--   mira lo que llega a sus tarjetas con sesiones puestas a mano.
PRUEBA_AREA("1.9.1 pestañas de Pesca")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local P = NS_OF("Alfa_Pesca")
local V, Co, Pz = P.V, P.Cocina, P.Pez

-- Cada pieza del Kit que crea la pestaña, con lo último que se le puso.
local function armar(id)
  local h = { Rejilla = {}, Tarjeta = {}, Vacio = {}, Seccion = {}, Segmentos = {}, Desplegable = {} }
  local cambios = {}
  for tipo, lista in pairs(h) do
    local de = K[tipo]
    cambios[tipo] = function(padre, a, b)
      local f = de(padre, a, b)
      lista[#lista + 1] = f
      f.opts191 = a
      for _, como in ipairs({ "Set", "Llenar" }) do
        local orig = f[como]
        if type(orig) == "function" then f[como] = function(self, x, y) self.dato191, self.mas191 = x, y return orig(self, x, y) end end
      end
      return f
    end
  end
  local p
  CON(K, cambios, function() p = V.PESTANAS[id].construir(UIParent) end)
  p:SetSize(900, 600)
  p:Show()
  h.p = p
  h.pinta = function() p.antes() p:Acomodar(900, 600) end
  return h
end
local function visto(f) return not f.alfaOculto end
local function por(lista, titulo) for _, d in ipairs(lista or {}) do if d.titulo == titulo then return d end end end
local hoy = time()
local function sesionLlena()
  local s = P.Sesion()
  s.inicio, s.lanzamientos, s.capturas, s.total, s.escapes, s.activo, s.valor = hoy - 600, 10, 6, 8, 2, 3600, 12345
  s.tiempoCaptura, s.nTiempo = 60, 6
  s.zonas = { Durotar = 6 }
  s.objetos = { a = { id = 6291, nombre = "Pez brillante", cantidad = 5 }, b = { id = 6289, nombre = "Pargo", cantidad = 3 }, c = "roto", d = { id = 1, cantidad = 0 } }
  return s
end
local function limpio()
  local d = N.DatosPersonaje("pesca")
  P.BorrarTodo()
  Co.cola = {}
  return d
end

PASO("Estadisticas: sin pescar nada, no inventa y enseña por dónde empezar", function()
  limpio()
  local h = armar("estadisticas")
  h.pinta()
  local t = h.Rejilla[1].dato191
  REVISA(por(t, "Lanzamientos").valor == "0" and por(t, "Éxito").valor == "—" and por(t, "Por hora").valor == "—" and por(t, "Tiempo hasta que pica").valor == "—",
    "sin datos inventó una cuenta")
  REVISA(visto(h.Vacio[1]) and h.Vacio[1].dato191.titulo:find("Todavía no has pescado", 1, true), "sin nada no enseña el vacío")
  REVISA(not visto(h.Rejilla[#h.Rejilla]) and h.Seccion[#h.Seccion].mas191.enlace == nil, "sin historial enseña «Ver todas»")
end)
PASO("Estadisticas: la sesión de ahora, desde siempre y las tres últimas", function()
  limpio()
  sesionLlena()
  local v = P.Vida() v.lanzamientos, v.capturas, v.sesiones = 200, 50, 7
  local hist = P.Historial()
  for i = 1, 5 do hist[i] = { inicio = hoy - i * 86400, fin = hoy - i * 86400 + 60, lanzamientos = 4, capturas = 2, total = 2, zonas = { Durotar = 2 }, objetos = {} } end
  local h = armar("estadisticas")
  h.pinta()
  local t = h.Rejilla[1].dato191
  REVISA(por(t, "Lanzamientos").valor == "10" and por(t, "Capturas").valor == "6" and por(t, "Capturas").texto == "8 piezas", "lanzamientos y capturas")
  REVISA(por(t, "Éxito").valor == "60 %" and por(t, "Éxito").texto == "se escaparon 2", "el éxito: " .. por(t, "Éxito").valor)
  REVISA(por(t, "Por hora").valor == "6" and por(t, "Tiempo hasta que pica").valor == "10.0 s", "por hora o el tiempo: " .. por(t, "Tiempo hasta que pica").valor)
  REVISA(not visto(h.Vacio[1]), "con pesca sigue el vacío")
  local vida = h.Rejilla[#h.Rejilla - 1].dato191 -- (la penúltima; la última, las sesiones anteriores)
  REVISA(por(vida, "Lanzamientos").valor == "200" and por(vida, "Éxito").valor == "25 %", "desde siempre")
  local sec = h.Seccion[#h.Seccion]
  REVISA(#h.Rejilla[#h.Rejilla].dato191 == 3 and sec.mas191.cuenta == 5 and sec.mas191.enlace.texto == "Ver todas (5)", "no son las tres últimas de cinco")
  local a
  CON(V, { Mostrar = function(id) a = id end }, function() sec.mas191.enlace.alClic() end)
  REVISA(a == "sesiones", "«Ver todas» no lleva a Sesiones")
  -- (con Comercio, lo que vale en la subasta; sin él, no)
  CON(_G, { AlfaComercio = CON_NADA }, function() h.pinta() REVISA(not por(h.Rejilla[1].dato191, "Valor en la subasta"), "sin Comercio habló de la subasta") end)
  CON(_G, { AlfaComercio = { Valor = function() return 1 end } }, function() h.pinta() REVISA(por(h.Rejilla[1].dato191, "Valor en la subasta"), "con Comercio falta la subasta") end)
  -- («Empezar otra» pregunta antes)
  local dialogo
  CON(K, { Dialogo = function(o) dialogo = o end }, function() h.Seccion[1].mas191.enlace.alClic() end)
  REVISA(dialogo and P.Sesion().lanzamientos == 10, "«Empezar otra» no preguntó")
  dialogo.alAceptar()
  REVISA(P.Sesion().lanzamientos == 0 and #P.Historial() == 6, "al aceptar no empezó otra")
end)
PASO("Estadisticas: los logros, hechos y por hacer", function()
  limpio()
  local lg = P.LOGROS[1]
  local h = armar("logros")
  P.Logros()[lg.id] = hoy
  h.pinta()
  REVISA(#h.Rejilla[1].dato191 == 1 and h.Rejilla[1].dato191[1].titulo == lg.nombre and h.Rejilla[1].dato191[1].insignias[1][1] == "Logrado el " .. date("%d/%m/%Y", hoy), "el logrado")
  REVISA(#h.Rejilla[2].dato191 == #P.LOGROS - 1 and h.Tarjeta[1].dato191.progreso.actual == 1, "los que faltan")
  for _, d in ipairs(h.Rejilla[2].dato191) do REVISA(d.progreso and d.progreso.actual <= d.progreso.total, "pasado de la meta: " .. d.titulo) end
  for _, x in ipairs(P.LOGROS) do P.Logros()[x.id] = hoy end
  h.pinta()
  REVISA(not visto(h.Rejilla[2]) and h.Tarjeta[1].dato191.lobo == "aullando", "con todos, sigue diciendo que faltan")
end)

PASO("VistaCocina: las recetas, según lo que sabes y lo que llevas", function()
  limpio()
  local function receta(n, o)
    local d = { r = { hechizo = 7000 + n, crudo = n, receta = 8000 + n, habilidad = 50 }, nombre = "Receta " .. n, aprendida = true, habilidad = 50,
      ingredientes = { { id = n, n = 1, tienes = 9, nombre = "Pez" }, { id = 2, n = 2, tienes = 0 } }, alcanza = 0, puede = false }
    for k, v in pairs(o) do d[k] = v end
    return d
  end
  local lista = { receta(1, { alcanza = 9, puede = true }), receta(2, { alcanza = 3, puede = true }), receta(3, { motivo = "Te faltan ingredientes." }), receta(4, { aprendida = false }) }
  local rango = 60
  CON(Co, { Recetas = function() return lista end, Habilidad = function() if rango then return rango, 75 end end, SabeFogata = function() return false end }, function()
    local h = armar("cocina")
    h.pinta()
    local cola, rejCola, rej = h.Tarjeta[1], h.Rejilla[1], h.Rejilla[2]
    REVISA(cola.dato191.titulo == "Tu cola de cocina está vacía" and cola.dato191.accion == nil and cola.dato191.estado.texto == "Cocina 60/75" and not visto(rejCola), "la cola vacía")
    local r = rej.dato191
    REVISA(r[1].texto == "Pez ×1 (tienes 9) · ? ×2 (tienes 0)", "los ingredientes: " .. r[1].texto)
    REVISA(r[1].accion.texto == "5 a la cola" and r[1].secundaria.texto == "Todas (9)" and r[1].insignias[3][1] == "Alcanza para 9", "la que alcanza para 9")
    REVISA(r[2].accion.texto == "3 a la cola" and r[2].secundaria == nil, "la que alcanza para 3")
    REVISA(r[3].accion == nil and r[3].secundaria == nil and r[3].texto:find("Te faltan ingredientes.", 1, true), "la que no alcanza ofrece cocinar")
    local guia
    CON(V, { Guiar = function(k, id) guia = k .. id end }, function() r[4].secundaria.alClic() end)
    REVISA(r[4].accion == nil and guia == "item8004", "la que no sabes no te guía a la receta")
    r[1].accion.alClic() r[1].secundaria.alClic() r[2].accion.alClic()
    REVISA(#Co.cola == 2 and Co.cola[1].cantidad == 14 and Co.cola[2].cantidad == 3, "la cola no juntó la misma receta")
    Co.cola[1].hechas = 4 rango = nil
    h.pinta()
    REVISA(cola.dato191.titulo == "Siguiente: Receta 1 (4 de 14)" and cola.dato191.progreso.actual == 4 and cola.dato191.estado == nil, "lo que sigue: " .. cola.dato191.titulo)
    REVISA(#rejCola.dato191 == 2 and rejCola.dato191[1].valor == "4/14" and visto(rejCola), "la cola en la lista")
    CON(K, { Aviso = function() end }, function()
      rejCola.dato191[1].alClic()
      REVISA(#Co.cola == 1 and Co.cola[1].nombre == "Receta 2", "el clic no quitó esa")
      h.Seccion[1].mas191.enlace.alClic()
      REVISA(#Co.cola == 0 and Co.Deshacer() and #Co.cola == 1, "«Vaciar» no vació o no se deshace")
    end)
    -- (el botón seguro: con la Cocina cerrada el clic la abre, y no cocina de una vez)
    h.pinta()
    local lotes = 0
    CON(Co, { CocinarLote = function() lotes = lotes + 1 return true end, Abierta = function() return false end }, function() cola.dato191.accion.trasClic() end)
    REVISA(lotes == 0, "cocinó con la Cocina cerrada")
    CON(Co, { CocinarLote = function() lotes = lotes + 1 return true end, Abierta = function() return true end }, function() cola.dato191.accion.trasClic() end)
    REVISA(lotes == 1, "con la Cocina abierta no cocinó")
    local dicho
    CON(K, { Aviso = function(o) dicho = o.texto end }, function()
      CON(Co, { CocinarLote = function() return false, "No hay fuego" end }, function() cola.dato191.accion.alClic() end)
    end)
    REVISA(dicho == "No hay fuego", "no dice por qué no cocinó")
  end)
  Co.cola = {}
end)

PASO("VistaPescador: el nivel, la semana y los récords", function()
  limpio()
  local h = armar("pescador")
  local semana = { id = 6291, mapas = { 1411, 1411, 1413 }, meta = 5, llevas = 9, premiado = false, quedan = 3 * 86400 }
  CON(Pz, { Semana = function() return semana end }, function()
    CON(V, { NombreMapa = function(m) return m == 1411 and "Durotar" or "Los Baldíos" end }, function()
      Pz.Datos().xp = 70
      h.pinta()
      local nivel, sem = h.Tarjeta[1].dato191, h.Tarjeta[2].dato191
      REVISA(nivel.titulo:find("^Nivel 2 · ") and nivel.progreso.texto == "10 de 90" and nivel.texto:find("Te faltan 80 de experiencia para el nivel 3", 1, true), "el nivel: " .. nivel.titulo .. " " .. nivel.progreso.texto)
      REVISA(sem.texto:find("Dónde: Durotar, Los Baldíos.", 1, true) and sem.progreso.actual == 5 and sem.insignias[1][1] == "quedan 3 días", "la semana: " .. sem.texto)
      REVISA(visto(h.Vacio[1]) and not visto(h.Rejilla[1]), "sin récords no lo dice")
      semana.premiado, semana.quedan = true, 3000
      Pz.Datos().xp = 10 ^ 7
      for i = 1, 14 do Pz.Records()["pez" .. i] = { mm = 100, g = i * 100, t = hoy, z = "Durotar" } end
      Pz.Records().roto = "x"
      P.Diario().pez14 = { nombre = "Atún enorme", n = 1 }
      h.pinta()
      nivel, sem = h.Tarjeta[1].dato191, h.Tarjeta[2].dato191
      REVISA(nivel.titulo:find("^Nivel 60 ") and nivel.progreso.texto == "al máximo" and nivel.lobo == "aullando", "el nivel más alto")
      REVISA(sem.progreso.texto == "¡Cumplido!" and sem.insignias[1][1] == "queda 1 hora", "la semana cumplida: " .. sem.insignias[1][1])
      local rec, sec = h.Rejilla[1], h.Seccion[1]
      REVISA(#rec.dato191 == 12 and rec.dato191[1].titulo == "Atún enorme" and rec.dato191[1].texto:find("Durotar", 1, true), "los récords no van del más grande al más chico")
      REVISA(sec.mas191.cuenta == 14 and sec.mas191.enlace.texto == "Ver todos (14)", "cuántos récords")
      CON(V, { Acomodar = function() end }, function() sec.mas191.enlace.alClic() end)
      h.pinta()
      REVISA(#rec.dato191 == 14 and sec.mas191.enlace.texto == "Ver menos", "«Ver todos» no los enseña")
      semana = nil
      h.pinta()
      REVISA(not visto(h.Tarjeta[2]), "sin pez de la semana sigue su tarjeta")
    end)
  end)
end)

PASO("VistaSesiones: la tarjeta de una sesión", function()
  local t = P.TarjetaSesion({ inicio = hoy - 3600, fin = hoy, lanzamientos = 10, capturas = 6, total = 7, activo = 3600, peso = 2500, zonas = { Durotar = 5, Orgrimmar = 1, Mulgore = 1 },
    objetos = { [1] = 1, [2] = 9, [3] = 5, [4] = 7 }, mejor = { nombre = "Atún", g = 1500, mm = 400 } })
  REVISA(t.texto:find("^Durotar y 2 lugares más\n7 peces · 2,5 kg · 6 por hora\nLa mejor: Atún, "), "la tarjeta: " .. t.texto)
  REVISA(#t.insignias == 3 and t.insignias[1][1]:find("×9") and t.insignias[3][1]:find("×5"), "las tres de más piezas")
  t = P.TarjetaSesion({ inicio = hoy, enCurso = true })
  REVISA(t.sobre == "En curso" and t.titulo:find("ahora", 1, true) and t.texto == "0 peces · — por hora", "una sesión vacía: " .. t.texto)
  REVISA(P.TarjetaSesion({ inicio = hoy }).titulo:find("?", 1, true), "sin final conocido")
end)
PASO("VistaSesiones: los filtros por día y por lugar", function()
  limpio()
  sesionLlena()
  local hist = P.Historial()
  local function mete(dias, zona, n) hist[#hist + 1] = { inicio = hoy - dias * 86400, fin = hoy - dias * 86400 + 60, capturas = n, total = n, activo = 1800, zonas = { [zona] = n }, objetos = {} } end
  mete(3, "Durotar", 2) mete(20, "Mulgore", 4) mete(90, "Durotar", 8)
  hist[#hist + 1] = "rota"
  local h = armar("sesiones")
  CON(V, { Acomodar = function() h.pinta() end }, function()
    h.pinta()
    local lista, resumen, seg, lugar = h.Rejilla[1], h.Tarjeta[1], h.Segmentos[1], h.Desplegable[1]
    REVISA(#lista.dato191 == 4 and lista.dato191[1].sobre == "En curso" and resumen.dato191.titulo == "4 sesiones" and resumen.dato191.texto:find("^22 peces"), "todas: " .. resumen.dato191.texto)
    local function filtro(v) seg.opts191.alCambiar(v) return #lista.dato191 end
    REVISA(filtro("hoy") == 1, "hoy") REVISA(filtro("semana") == 2, "la semana") REVISA(filtro("mes") == 3, "el mes")
    lugar.opts191.alCambiar("Mulgore")
    REVISA(#lista.dato191 == 1, "por lugar y mes")
    filtro("hoy")
    REVISA(#lista.dato191 == 0 and visto(h.Vacio[1]) and h.Vacio[1].dato191.titulo == "No hay sesiones con ese filtro" and h.Vacio[1].dato191.texto:find("4 sesiones", 1, true), "el filtro las esconde y no lo dice")
    h.Vacio[1].dato191.accion.alClic()
    REVISA(#lista.dato191 == 4 and not visto(h.Vacio[1]), "«Ver todas» no quitó el filtro")
    lugar.opts191.alCambiar("Mulgore")
    table.remove(hist, 2)
    h.pinta()
    REVISA(#lista.dato191 == 3, "un lugar que ya no existe dejó el filtro puesto")
    limpio()
    h.pinta()
    REVISA(#lista.dato191 == 0 and h.Vacio[1].dato191.titulo == "Todavía no tienes sesiones" and not visto(resumen), "sin ninguna sesión")
  end)
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
