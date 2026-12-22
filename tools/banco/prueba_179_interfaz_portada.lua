-- Prueba de la 1.7.9 (interfaz, mejoras 62 y 63): la portada de Inicio dice más sin mandarte a otra página.
--
-- 62. Tu montura a la vista cuando ya casi toca: la tarjeta «camino a tu montura» vivía en «Cómo voy», que nunca
--     abriste (nivel 37, y tocaste «Mi primera montura» desde la Enciclopedia). Del 36 al 39, sin montura, la
--     portada usa un renglón libre de abajo: lo que te falta y «Ver» (la guía de la montura). Solo si sobra un
--     renglón (lo urgente va antes) y se va sola al tenerla.
-- 63. «Mientras entrabas: Ver» abría «Cómo voy» (0 visitas). Ahora abre ahí mismo un menú con lo guardado al entrar
--     (lo más nuevo primero, cinco como mucho), cada cosa con su acción, y al final «Ver todo en Lo que me perdí».
PRUEBA_AREA("1.7.9 interfaz portada")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local O = N.Ventana
local Ini = NS_OF("Alfa_Inicio")
local Po, P, Mo = Ini.Portada, Ini.Pagina, Ini.Montura

local function abrir(clave)
  N.Emitir("SHOW_OPTIONS", clave)
  RUN_TIMERS(3)
end

-- Todo sano (el banco arranca con las bolsas llenas): lo urgente no ocupa los renglones.
local st = Ini.Rec and Ini.Rec.Estado
local roto = false
if st then
  Ini.Rec.Estado = function()
    local e = st()
    e.equipo.pct, e.equipo.slot, e.equipo.gastadas = roto and 8 or 100, 5, roto and 3 or 0
    e.bolsas.libres, e.bolsas.total = roto and 0 or 30, 40
    return e
  end
end
local function repintar()
  if P.OlvidarAlertas then P.OlvidarAlertas() end
  if Po.view then N.RehacerPagina(Po.view) end
  RUN_TIMERS(2)
end
-- 1.8.2 (35): la montura ya no ocupa un renglón de «lo urgente»: va debajo de la franja del lobo (Po.Vamos).
local function renglon(titulo)
  for _, u in ipairs(Po.Vamos()) do if u.titulo == titulo then return u end end
end

-- El jugador de Toxic: nivel 37, sin equitación, 66 de oro (le faltan 3 niveles y 34 de oro).
local nivel, equitacion, oro = 37, 0, 66 * 10000
local ul, gm = UnitLevel, GetMoney
UnitLevel = function(u) if u == "player" then return nivel end return ul(u) end
GetMoney = function() return oro end
local eq = Mo and Mo.Equitacion
if Mo then Mo.Equitacion = function() return equitacion end end

PASO("62. del 36 al 39, sin montura, la portada dice lo que te falta", function()
  if not REVISA(Mo and Mo.Estado, "no hay Montura.lua") then return end
  N.OlvidarAlEntrar()
  abrir("inicio")
  repintar()
  local r = renglon("Tu montura")
  if not REVISA(r, "nivel 37 sin montura: la portada no dice nada de tu montura") then return end
  -- 1.9.1 (32): el renglón dice los niveles y la meta de oro de hoy; lo que falta en total (34) pasó a su ayuda.
  REVISA(tostring(r.texto):find("3 niveles", 1, true) and tostring(r.texto):find("hoy", 1, true) and tostring(r.ayuda):find("34", 1, true),
    "el renglón no dice los niveles y el oro que faltan: " .. tostring(r.texto))
  REVISA(r.accion and r.accion.texto == "Ver" and r.accion.alClic, "el renglón de la montura no lleva «Ver»")
  REVISA(type(r.ayuda) == "string" and r.ayuda:find("reputación", 1, true), "no dice que el precio es aproximado")
  -- (se ve en la portada y su «Ver» abre la guía de la montura)
  local b
  for _, x in ipairs(Po.ui.vamos.filas) do if x:IsShown() and x.alfaDatos and x.alfaDatos.titulo == "Tu montura" then b = x end end
  if REVISA(b, "el renglón de la montura no se ve en la portada") then
    local E = AlfaEnciclopedia
    local abrio
    local antes = E.Abrir
    E.Abrir = function(t, id) abrio = tostring(t) .. "/" .. tostring(id) end
    FIRE(b.Boton, "OnClick", "LeftButton")
    RUN_TIMERS(1)
    E.Abrir = antes
    REVISA(abrio == "guia/montura", "«Ver» no abre la guía de tu montura: " .. tostring(abrio))
  end
  -- La portada sigue cabiendo sin bajar.
  REVISA(Po.view:GetHeight() <= N.AltoPagina() + 1, "con el renglón de la montura hay que bajar (" .. Po.view:GetHeight() .. " > " .. N.AltoPagina() .. ")")
end)

PASO("62. fuera del 36 al 39, con montura o sin lugar, no sale", function()
  nivel = 35
  REVISA(not renglon("Tu montura"), "a nivel 35 ya sale la montura en la portada")
  nivel = 40
  REVISA(not renglon("Tu montura"), "a nivel 40 sale en la portada (ahí ya va en Cómo voy)")
  nivel, equitacion = 38, 75
  REVISA(not renglon("Tu montura"), "con montura sigue el renglón")
  equitacion = 0
  REVISA(renglon("Tu montura"), "a nivel 38 sin montura no sale")
  N.PonerAjuste("inicio.montura", false)
  REVISA(not renglon("Tu montura"), "con el ajuste de la montura apagado sale igual")
  N.PonerAjuste("inicio.montura", true)
  -- Lo urgente va aparte: con dos cosas urgentes, la montura ya no les quita el lugar ni se repite en ellas.
  roto = true
  repintar()
  local u = Po.Urgentes()
  REVISA(#u == 2, "con el equipo roto y las bolsas llenas faltan sus dos renglones urgentes")
  for _, x in ipairs(u) do REVISA(x.titulo ~= "Tu montura", "la montura sigue en lo urgente, repetida") end
  REVISA(renglon("Tu montura"), "con lo urgente a la vista, la montura se fue")
  roto = false
  repintar()
end)

PASO("63. «Ver» de «Mientras entrabas» abre ahí mismo lo guardado", function()
  nivel = 30 -- (sin la montura, para ver solo esto)
  local hecho = {}
  for i = 1, 7 do
    N.GuardarAlEntrar({ id = "p" .. i, titulo = "Cosa " .. i, texto = "Lo que pasó " .. i, icono = "ic-hoy",
      accion = i % 2 == 1 and { texto = "Ir", alClic = function() hecho[#hecho + 1] = i end } or nil })
  end
  abrir("inicio")
  repintar()
  local b = Po.ui.urgentesPool[1]
  if not REVISA(b and b:IsShown() and tostring(b.Titulo:GetText()):find("Mientras entrabas", 1, true), "no sale «Mientras entrabas»") then return end
  if not REVISA(type(Po.MenuEntrabas) == "function", "«Ver» todavía manda a Cómo voy (no hay menú)") then return end
  FIRE(b.Boton, "OnClick", "LeftButton")
  RUN_TIMERS(1)
  REVISA(O.Pagina().key == "inicio", "«Ver» te mandó a otra página: " .. tostring(O.Pagina().key))
  REVISA(AlfaKitMenu and AlfaKitMenu:IsShown(), "«Ver» no abrió el menú")
  if AlfaKitMenu then AlfaKitMenu:Hide() end
  local ops = Po.OpcionesEntrabas()
  local cosas = 0
  for _, o in ipairs(ops) do if not o.separador and o.valor ~= "_todo" then cosas = cosas + 1 end end
  REVISA(cosas == 5, "el menú trae " .. cosas .. " cosas (cinco como mucho)")
  REVISA(ops[1].texto == "Cosa 7", "lo más nuevo no va primero: " .. tostring(ops[1].texto))
  REVISA(ops[#ops].texto == "Ver todo en Lo que me perdí", "al final no va «Ver todo en Lo que me perdí»: " .. tostring(ops[#ops].texto))
  -- Una con su acción: la hace y se da por vista.
  Po.ElegirEntrabas("p7")
  RUN_TIMERS(1)
  REVISA(hecho[1] == 7, "elegir «Cosa 7» no hizo su acción")
  REVISA(#N.AlEntrar() == 6, "lo que elegiste sigue guardado (" .. #N.AlEntrar() .. ")")
  -- Una sin acción: dice lo que decía.
  local dijo
  local aviso = K.Aviso
  K.Aviso = function(o) dijo = o return aviso(o) end
  Po.ElegirEntrabas("p6")
  K.Aviso = aviso
  REVISA(dijo and dijo.titulo == "Cosa 6" and dijo.texto == "Lo que pasó 6", "elegir una sin acción no dice lo que decía")
  REVISA(#N.AlEntrar() == 5, "la que leíste sigue guardada")
  -- «Ver todo en Lo que me perdí»: tus avisos, pestaña «Al entrar», con lo guardado.
  local pestana
  local ver = N.VerAvisos
  N.VerAvisos = function(p) pestana = p return ver(p) end
  Po.ElegirEntrabas("_todo")
  N.VerAvisos = ver
  RUN_TIMERS(1)
  REVISA(pestana == "deentrada", "«Ver todo» no abre tus avisos en «Al entrar»: " .. tostring(pestana))
  local deEntrada = 0
  for _, e in ipairs(N.Perdidos()) do if e.origen == "entrada" then deEntrada = deEntrada + 1 end end
  REVISA(deEntrada == 5, "en «Al entrar» hay " .. deEntrada .. " de las 5 que quedaban")
  -- Otra vez no las duplica.
  N.AlEntrarAAvisos()
  deEntrada = 0
  for _, e in ipairs(N.Perdidos()) do if e.origen == "entrada" then deEntrada = deEntrada + 1 end end
  REVISA(deEntrada == 5, "«Ver todo» dos veces las duplica (" .. deEntrada .. ")")
  if N.VerAvisos then local v = N.VerAvisos() if v and v.Cerrar then v:Cerrar() end end
  N.OlvidarAlEntrar()
end)

UnitLevel, GetMoney = ul, gm
if Mo then Mo.Equitacion = eq end
if st then Ini.Rec.Estado = st end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
