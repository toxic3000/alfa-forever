-- Prueba de la 1.4.7, paquete C (Bienvenida, Inicio, Lya, Vista, Curación).
--
-- Cada paso es una mejora de docs/MEJORAS-1.4.7-1.5.0.md y falla con el código
-- de la 1.4.6 (tools/falla_antes.py prueba_147_c.lua):
--   U1  la portada y el título dicen la misma duración del asistente
--   U3  el aviso final trae «Ver mi configuración»
--   U9  la primera vez de recolección, paisaje, comodidades, dos pantallas y estilo
--   U13 «Con el ratón» en tus atajos
--   U16 el «‹» dice a dónde vuelve con su atajo
--   U17 «Recargar ahora» cuando no se pudo respaldar
--   R62 «Revisar Alfa» revisa Alfa_Datos (falta, apagado, otra versión)
--   R27 «Tus personajes» se poda (90 días) y se repara
--   C32 el descanso de más de un nivel   C33 el promedio sin pausas
--   C34 el druida en forma sube de maná
--   R28 el historial de Lya sobrevive al /reload
--   U39 las respuestas de Lya con botón   U40 «Lo nuevo» de la 1.4.6 con «Ver»
--   U41 «Callada 42 min más · Quitar»     U66 un solo estilo de «Reiniciar gráficos»
--   R50 Curación: botón nuevo en combate, sin SetAttribute, se aplica al salir
--   O30 eventos por unidad solo con Curación prendida
--   O31 UNIT_HEALTH solo del jugador para la escala   O32 Listos oye auras solo a la vista
PRUEBA_AREA("1.4.7 paquete C")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local Bv = NS_OF("Alfa_Bienvenida")
local In = NS_OF("Alfa_Inicio")
local Ly = NS_OF("Alfa_Lya")
local Vi = NS_OF("Alfa_Vista")
local Cu = NS_OF("Alfa_Curacion")

local function textosDe(f)
  local t = {}
  local function ver(x, d)
    if d > 40 or not x:IsShown() then return end
    if x._kind == "FontString" and type(x._text) == "string" then t[#t + 1] = x._text end
    for _, h in ipairs(rawget(x, "_children") or {}) do ver(h, d + 1) end
  end
  if f then ver(f, 0) end
  return table.concat(t, "\n")
end
-- Junta los avisos que salen mientras corre fn.
local function avisosDe(fn)
  local lista, antes = {}, K.Aviso
  K.Aviso = function(o, ...) lista[#lista + 1] = o return antes(o, ...) end
  local ok, e = pcall(fn)
  K.Aviso = antes
  if not ok then error(e, 0) end
  return lista
end
local function conBoton(o, texto)
  if type(o) ~= "table" then return false end
  if type(o.accion) == "table" and o.accion.texto == texto then return true end
  for _, b in ipairs(type(o.acciones) == "table" and o.acciones or {}) do
    if type(b) == "table" and b.texto == texto then return true end
  end
  return false
end

PASO("U1: la portada y el título dicen lo mismo de cuánto dura", function()
  local pend = Bv.Pendiente
  Bv.Pendiente = function() return true end
  local ok, e = pcall(function()
    Bv.AbrirVentana("portada") RUN_TIMERS(1)
    local v = rawget(_G, "AlfaBienvenidaVentana")
    local t = textosDe(v)
    REVISA(t:find("3 pasos, como un minuto", 1, true), "la portada no dice «3 pasos, como un minuto» (la bienvenida corta)")
    REVISA(not t:find("3 pasos, unos 2 minutos", 1, true), "la portada dice «3 pasos, unos 2 minutos» y la bienvenida corta dura un minuto")
    Bv.AbrirVentana("asistente") RUN_TIMERS(1)
    local t2 = textosDe(v)
    REVISA(t2:find("3 pasos, como un minuto", 1, true), "el título del asistente no dice lo mismo que la portada")
    v:Cerrar()
  end)
  Bv.Pendiente = pend
  if not ok then error(e, 0) end
end)

PASO("U3: el aviso final trae «Ver mi configuración»", function()
  local pend = Bv.Pendiente
  local hecho = false
  Bv.Pendiente = function() return not hecho end
  local lista = avisosDe(function()
    Bv.AbrirVentana("asistente") RUN_TIMERS(1)
    local v = rawget(_G, "AlfaBienvenidaVentana")
    local c = v.alfaCorto
    c:Ir(#c.pasos) RUN_TIMERS(1)
    c:Siguiente() -- «Listo»
    hecho = true
    RUN_TIMERS(2)
  end)
  Bv.Pendiente = pend
  local final
  for _, o in ipairs(lista) do if o.titulo == "¡Listo! Alfa ya es tuyo" then final = o end end
  REVISA(final, "no salió el aviso final de la configuración")
  REVISA(conBoton(final, "Ver mi configuración"), "el aviso final no trae el botón «Ver mi configuración»")
  local v = rawget(_G, "AlfaBienvenidaVentana")
  if v and v:IsShown() then v:Cerrar() end
end)

PASO("U9: la primera vez de cinco páginas que decían lo de siempre", function()
  local Pv = Bv.PrimeraVez
  REVISA(Pv and type(Pv.Principal) == "function", "falta lo principal de cada página (PrimeraVez.Principal)")
  if not (Pv and Pv.Principal) then return end
  local general = Pv.Principal("noexiste")
  for _, k in ipairs({ "recoleccion", "vista", "comodidades", "pantallas", "bienvenida" }) do
    REVISA(Pv.Principal(k) ~= general, "la página «" .. k .. "» dice lo de siempre en su primera vez")
  end
end)

PASO("U13: «Con el ratón» en tus atajos", function()
  local Tc = Bv.Teclas
  Tc.Abrir() RUN_TIMERS(1)
  local v = rawget(_G, "AlfaTeclas")
  local t = textosDe(v)
  REVISA(t:find("Con el ratón", 1, true), "tus atajos no tienen la sección «Con el ratón»")
  REVISA(t:find("Mayús + arrastrar", 1, true), "«Con el ratón» no cuenta Mayús + arrastrar")
  REVISA(Tc.FilasRaton and #Tc.FilasRaton() >= 4, "«Con el ratón» trae muy pocos gestos")
  if v and v:IsShown() then v:Cerrar() end
end)

PASO("U16: el «‹» dice a dónde vuelve y su atajo", function()
  local O = A.UI and A.UI.Options
  local Vt = Bv.Ventana
  N.Emitir("SHOW_OPTIONS", "inicio") RUN_TIMERS(2)
  O.Select("rutas") RUN_TIMERS(1)
  local info = Vt.BotonVolver and Vt.BotonVolver.alfaInfo
  REVISA(info and type(info[1]) == "string" and info[1]:find("Inicio", 1, true), "«‹» no dice a dónde vuelve: " .. tostring(info and info[1])) -- (1.5.9: Hoy se llama Inicio)
  REVISA(info and type(info[1]) == "string" and info[1]:find("(Alt+←)", 1, true), "«‹» no dice su atajo (Alt+←): " .. tostring(info and info[1]))
  if O.frame then O.frame:Hide() end
end)

PASO("U17: «Recargar ahora» cuando no se pudo respaldar", function()
  local antes = rawget(N, "Respaldar")
  rawset(N, "Respaldar", nil)
  local lista = avisosDe(function() Bv.Respaldos.Ahora() end)
  rawset(N, "Respaldar", antes)
  local o = lista[#lista]
  REVISA(o and o.titulo == "No pude respaldar", "no avisó que no pudo respaldar")
  REVISA(conBoton(o, "Recargar ahora"), "el aviso pide escribir /reload en vez de dar «Recargar ahora»")
end)

PASO("R62: «Revisar Alfa» revisa los datos de Alfa (Alfa_Datos)", function()
  local Dg = Bv.Diagnostico
  local function hay(id)
    for _, x in ipairs(Dg.Revisar()) do if x.id == id then return x end end
    return nil
  end
  BANCO_SIN_ADDON.Alfa_Datos = "falta"
  REVISA(hay("datos.falta"), "no dice que faltan los datos de Alfa")
  BANCO_SIN_ADDON.Alfa_Datos = "apagado"
  local x = hay("datos.apagado")
  REVISA(x and x.arreglo, "no dice que los datos de Alfa están apagados (con «Activar»)")
  BANCO_SIN_ADDON.Alfa_Datos = nil
  local v = tostring(N.version or "dev")
  if v ~= "dev" then
    ADDON_META.Alfa_Datos = ADDON_META.Alfa_Datos or {}
    local antes = ADDON_META.Alfa_Datos.Version
    ADDON_META.Alfa_Datos.Version = "1.0.0"
    REVISA(hay("datos.version"), "no dice que los datos de Alfa son de otra versión")
    ADDON_META.Alfa_Datos.Version = antes
  end
end)

PASO("R27: «Tus personajes» se poda y se repara", function()
  local Fi = In.Ficha
  REVISA(type(Fi.Podar) == "function", "«Tus personajes» no se poda nunca")
  if type(Fi.Podar) ~= "function" then return end
  local ahora = time()
  local db = N.Datos("inicio")
  db.ficha = db.ficha or {}
  db.ficha["Viejo-Reino"] = { nombre = "Viejo", nivel = 12, oro = 5, visto = ahora - 100 * 86400 }
  db.ficha["Roto-Reino"] = { nivel = "doce", oro = "40", oficios = "nada", visto = ahora - 86400 }
  db.ficha["Malo-Reino"] = "texto suelto"
  db.ficha["Reciente-Reino"] = { nombre = "Reciente", nivel = 30, oro = 1, visto = ahora - 10 * 86400 }
  Fi.Podar(ahora)
  REVISA(db.ficha["Viejo-Reino"] == nil, "un personaje de hace 100 días sigue en «Tus personajes»")
  REVISA(db.ficha["Malo-Reino"] == nil, "una entrada rota sigue en «Tus personajes»")
  REVISA(db.ficha["Reciente-Reino"] ~= nil, "se borró un personaje de hace 10 días")
  local r = db.ficha["Roto-Reino"]
  REVISA(r and r.nombre == "Roto" and r.oro == 40 and r.nivel == nil and type(r.oficios) == "table", "una entrada con cifras rotas no se reparó")
  local ok = pcall(Fi.Personajes)
  REVISA(ok, "«Tus personajes» truena con lo guardado")
  db.ficha["Roto-Reino"], db.ficha["Reciente-Reino"] = nil, nil
end)

PASO("C32: el descanso de más de un nivel", function()
  local Sb = In.Subir
  -- 500 de 1000 y 2000 de descanso: termina a la mitad de dos niveles más.
  local t = Sb.Descanso({ nivel = 10, xpAhora = 500, xpMax = 1000, descanso = 2000 })
  REVISA(t and t:find("del nivel 12", 1, true) and t:find("50", 1, true), "el descanso de 1,5 niveles dice: " .. tostring(t))
end)

PASO("C33: el promedio de la sesión resta las pausas", function()
  local S = In.Sesion
  local a = S.Actual()
  local guardado = {}
  for _, k in ipairs({ "inicio", "xp", "pausa", "parado" }) do guardado[k] = a[k] end
  a.inicio, a.xp, a.pausa, a.parado = time() - 3600, 3600, 1800, 1800
  local e = S.Estado()
  REVISA(e.prom and math.abs(e.prom - 7200) < 50, "media hora ausente o volando sigue contando en el promedio: " .. tostring(e.prom))
  for k, v in pairs(guardado) do a[k] = v end
  -- Ausente: la sesión se pausa y dice por qué.
  local afk = UnitIsAFK
  UnitIsAFK = function() return true end
  local p, motivo = S.Pausado()
  UnitIsAFK = afk
  REVISA(p and motivo == "ausente", "ausente no cuenta como pausa: " .. tostring(motivo))
end)

PASO("C34: el druida en forma sube de maná", function()
  local Nv = In.Nivel
  REVISA(type(Nv.TipoPoder) == "function", "el festejo no sabe el poder de tu clase")
  if type(Nv.TipoPoder) ~= "function" then return end
  local uc, upt = UnitClass, UnitPowerType
  UnitClass = function(u) if u == "player" then return "Druida", "DRUID", 11 end return uc(u) end
  UnitPowerType = function() return 1, "RAGE" end -- en oso
  local tp = Nv.TipoPoder()
  local linea = Nv.Linea({ tipoPoder = tp, poder = 35 })
  UnitClass, UnitPowerType = uc, upt
  REVISA(tp == 0, "un druida en oso cuenta ira: " .. tostring(tp))
  REVISA(linea and linea:find("maná", 1, true) and not linea:find("ira", 1, true), "el festejo del druida dice: " .. tostring(linea))
end)

PASO("R28: el historial de Lya sobrevive al /reload", function()
  local Ce = Ly.Cerebro
  local texto = "Prueba 147: lo que te dije antes de recargar."
  Ce.Decir({ texto = texto, pedido = true, segundos = 2 })
  RUN_TIMERS(1)
  local d = type(AlfaNucleoCharDB) == "table" and AlfaNucleoCharDB.lya
  local guardado = false
  for _, h in ipairs(d and d.historial or {}) do if h.texto == texto then guardado = true end end
  REVISA(guardado, "lo que dijo Lya no se guarda por personaje")
  -- Como un /reload: la memoria de la sesión se va; lo guardado vuelve.
  Ce.historial = {}
  Ce.historialCargado = nil
  if Ce.CargarHistorial then Ce.CargarHistorial() end
  local vuelve = false
  for _, h in ipairs(Ce.historial) do if h.texto == texto then vuelve = true end end
  REVISA(vuelve, "tras recargar, Lya olvidó lo que te dijo")
end)

PASO("U39: las respuestas de Lya con botón, sin «Escribe /alfa…»", function()
  local Gi = Ly.Guia
  REVISA(type(Gi.Pregunta) == "function", "no se puede leer una pregunta de Lya")
  if type(Gi.Pregunta) ~= "function" then return end
  for _, id in ipairs({ "dia", "semana", "llamar", "comandos" }) do
    local p = Gi.Pregunta(id)
    REVISA(p and not tostring(p.respuesta):find("Escribe /alfa", 1, true) and not tostring(p.respuesta):find("escribe /alfa", 1, true),
      "la respuesta «" .. id .. "» manda a escribir un comando")
    REVISA(p and type(p.boton) == "string" and p.abrir, "la respuesta «" .. id .. "» no trae su botón")
  end
end)

PASO("U40: «Lo nuevo para ti» de la 1.4.6 con podio, nivel y botín, cada uno con «Ver»", function()
  local Ln = Ly.LoNuevo
  local conVer = 0
  for _, p in ipairs(Ln.Todos("1.4.6")) do if p.propio and type(p.ver) == "function" then conVer = conVer + 1 end end
  REVISA(conVer >= 3, "«Lo nuevo para ti» de la 1.4.6 trae " .. conVer .. " puntos con «Ver»")
  local de147 = Ln.Todos("1.4.7")
  REVISA(#de147 >= 3, "«Lo nuevo para ti» de la 1.4.7 trae " .. #de147 .. " puntos")
end)

PASO("U41: «Callada 42 min más · Quitar»", function()
  local Ce = Ly.Cerebro
  Ce.Silenciar(true)
  local t = Ly.TextoSilencio and Ly.TextoSilencio()
  Ce.Silenciar(false)
  REVISA(t and t:find("^Callada %d.* más · Quitar$"), "el menú de Lya no dice cuánto le queda callada: " .. tostring(t))
end)

PASO("U66: «Reiniciar gráficos» con un solo estilo", function()
  local V = Vi.Ventana
  REVISA(V and type(V.BotonReiniciar) == "function", "los dos «Reiniciar gráficos» se arman cada uno a su modo")
  if not (V and V.BotonReiniciar) then return end
  local a = V.BotonReiniciar(UIParent)
  local b = V.BotonReiniciar(UIParent)
  REVISA(a.alfaTipo == b.alfaTipo and a.alfaTipo == "secundario", "«Reiniciar gráficos» no tiene un solo estilo")
  a:Hide() b:Hide()
end)

PASO("R50: un compañero nuevo en plena pelea, sin SetAttribute en combate", function()
  Cu.AplicarPreajuste("curar", true)
  local enPelea = false
  local icl = InCombatLockdown
  InCombatLockdown = function() return enPelea end
  local b = CreateFrame("Button", "AlfaPrueba147Curacion", UIParent, "SecureUnitButtonTemplate")
  b:SetSize(80, 30)
  b:SetAttribute("unit", "party1")
  local enCombate = 0
  local poner = b.SetAttribute
  b.SetAttribute = function(self, k, v) if enPelea then enCombate = enCombate + 1 end return poner(self, k, v) end
  enPelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  Cu.PrepararBoton(b)
  RUN_TIMERS(1)
  REVISA(enCombate == 0, enCombate .. " SetAttribute en combate")
  enPelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  InCombatLockdown = icl
  REVISA(b:GetAttribute("type1") ~= nil, "el botón del compañero que entró en la pelea no tiene sus clics al terminarla")
  b:Hide()
end)

PASO("O30: los eventos de cada unidad, solo con Curación prendida", function()
  REVISA(type(Cu.EscucharUnidades) == "function", "Curación oye la vida y las auras de todo aunque esté apagada")
  if type(Cu.EscucharUnidades) ~= "function" then return end
  N.PonerAjuste("curacion.activo", false) RUN_TIMERS(1)
  REVISA(Cu.oyeUnidades == false, "con Curación apagada sigue oyendo los eventos de cada unidad")
  N.PonerAjuste("curacion.activo", true) RUN_TIMERS(1)
  REVISA(Cu.oyeUnidades == true, "al prenderla no volvió a oír los eventos de cada unidad")
end)

PASO("O31: la escala de la vida solo con la vida del jugador", function()
  local f = Cu.oyeEscala
  REVISA(f ~= nil, "la escala de la vida oye UNIT_HEALTH de todas las unidades")
  if not f then return end
  local u = rawget(f, "_unidades") and f._unidades.UNIT_HEALTH
  local oye = f:IsEventRegistered("UNIT_HEALTH")
  REVISA(not oye or (u and u.player and not u.party1), "la escala de la vida no se limita al jugador")
  if Cu.escalaVista then REVISA(not oye, "ya sabe la escala y sigue oyendo UNIT_HEALTH") end
end)

PASO("O32: «¿Listos?» oye las auras solo con la placa a la vista", function()
  local Li = Cu.Listos
  REVISA(type(Li.EscucharAuras) == "function", "la placa de «¿Listos?» oye todas las auras aunque no se vea")
  if type(Li.EscucharAuras) ~= "function" then return end
  REVISA(not Li.oyeAuras, "oye UNIT_AURA sin la placa a la vista")
  Li.Mostrar("manual") -- (sin RUN_TIMERS: el banco correría su cierre de 60 s al instante)
  REVISA(Li.oyeAuras == true, "con la placa a la vista no oye las auras")
  Li.Ocultar()
  REVISA(not Li.oyeAuras, "al cerrar la placa sigue oyendo las auras")
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
