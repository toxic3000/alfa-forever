-- Prueba de la 1.5.6: el ruido (equipo 3, «se nota al entrar»).
--
-- Del análisis de la 1.5.6 (docs/notas-1.5.6/analisis-experiencia.md H1-H10,
-- analisis-combate-social.md C2/C9, analisis-errores.md E3) y las decisiones de
-- Toxic (rincones cada 30 min; Lya deja de repetir el objetivo de cada misión):
--   H1  actualizar se nota: la versión trae sus notas, «Ver» abre las suyas,
--       la intro dice «Alfa X ya está aquí» y Hoy lleva arriba la franja.
--   N1  un rincón no se repite antes de 30 min (antes 10).
--   N2  «Sigue la cadena» solo cuando falta la última.
--   B4  nunca «Objeto 13958» ni «#1234» en un aviso: se espera el nombre.
--   N3  el anuncio grande no tapa la flecha.
--   N4  al subir de nivel con racha habla uno solo (el anuncio).
--   N6  Lya ya no repite el objetivo de cada misión; su aullido respeta los
--       sonidos apagados, el combate y va uno cada 30 s.
--   N8  «¡Repara!» por Lya con su sonido; el buff una vez por motivo y cada
--       10 min; sin «récord» el primer día; el «¡25 misiones!» no se encima
--       con el reto de la semana.
--   B7  la guía terminada se festeja (ALFA_GUIA_FIN).
--   B8  Hoy no dice «Sigue tu guía» sin un paso para ti, ni repite el paso.
PRUEBA_AREA("1.5.6 ruido")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local B = NS_OF("Alfa_Bienvenida")
local In = NS_OF("Alfa_Inicio")
local Ly = NS_OF("Alfa_Lya")
local Ru = NS_OF("Alfa_Rutas")
local Z = N.Zonas
if N.Entrando then N.Entrando = function() return false end end

local function contiene(s, pat) return type(s) == "string" and s:find(pat, 1, true) ~= nil end
-- Todos los textos a la vista de un marco y sus hijos.
local function textos(f, out)
  out = out or {}
  if not f then return out end
  -- (cuidado: `x and f() or nil` deja solo el primer valor de f)
  local regiones, hijos = {}, {}
  if f.GetRegions then regiones = { f:GetRegions() } end
  if f.GetChildren then hijos = { f:GetChildren() } end
  for _, r in ipairs(regiones) do
    if r and r.GetText and r.IsShown and r:IsShown() then
      local t = r:GetText()
      if type(t) == "string" and t ~= "" then out[#out + 1] = t end
    end
  end
  for _, h in ipairs(hijos) do
    if h and h.IsShown and h:IsShown() then textos(h, out) end
  end
  return out
end
local function rect(f)
  if not (f and f.IsVisible and f:IsVisible() and f.GetLeft and f:GetLeft()) then return nil end
  local s = f.GetEffectiveScale and (f:GetEffectiveScale() / UIParent:GetEffectiveScale()) or 1
  return { f:GetLeft() * s, f:GetBottom() * s, f:GetRight() * s, f:GetTop() * s }
end
local function cruce(a, b)
  local x = math.min(a[3], b[3]) - math.max(a[1], b[1])
  local y = math.min(a[4], b[4]) - math.max(a[2], b[2])
  if x <= 0 or y <= 0 then return 0 end
  return x * y
end
-- Lo que intentó decir Lya (antes de sus frenos): { id, texto }.
local dichos = {}
local Ce = Ly and Ly.Cerebro
if Ce and Ce.Decir then
  local decir = Ce.Decir
  Ce.Decir = function(c, ...)
    if type(c) == "table" then dichos[#dichos + 1] = { id = c.id, texto = c.texto, enMazmorra = c.enMazmorra } end
    return decir(c, ...)
  end
end
local function dijo(fn)
  local n = 0
  for _, d in ipairs(dichos) do if fn(d) then n = n + 1 end end
  return n
end
local function idEmpieza(p) return function(d) return type(d.id) == "string" and d.id:sub(1, #p) == p end end

---------------------------------------------------------------------------
-- H1: actualizar se nota
---------------------------------------------------------------------------
PASO("H1: la versión de ahora trae sus notas y «Ver» abre las suyas", function()
  local v = N.version
  REVISA(type(v) == "string" and v:match("^%d+%.%d+%.%d+$"), "la versión del paquete no se lee: " .. tostring(v))
  local nota = B.NotaDe and B.NotaDe(v)
  REVISA(nota ~= nil, ("la %s no tiene notas en M.NOTAS (Novedades.lua): al actualizar nada dice qué cambió"):format(tostring(v)))
  REVISA(nota and #(nota.puntos or {}) >= 3, "las notas de esta versión tienen menos de 3 puntos")
  -- Las notas de cada versión desde la 1.4.1 (antes terminaban en la 1.4.0).
  for _, x in ipairs({ "1.4.1", "1.4.5", "1.5.0", "1.5.5" }) do
    REVISA(B.NotaDe and B.NotaDe(x) ~= nil, "faltan las notas de la " .. x)
  end
  -- «Lo nuevo en Alfa X › Ver» (Ajustes > Estilo y sonido): abre las de X, no las de la 1.4.0.
  if B.CerrarNotas then B.CerrarNotas() end
  REVISA(B.AbrirNotas and B.AbrirNotas(), "«Ver» no abrió las notas")
  TIEMPO_CORTO(0.4)
  local w = rawget(_G, "AlfaNotasVersion")
  local todo = table.concat(textos(w), " | ")
  REVISA(contiene(todo, v), "«Lo nuevo en Alfa " .. tostring(v) .. " › Ver» abrió otras notas: " .. todo:sub(1, 160))
  REVISA(not contiene(todo, "1.4.0"), "«Ver» abrió las notas de la 1.4.0")
  if B.CerrarNotas then B.CerrarNotas() end
end)

-- Quien actualiza: configuración hecha, vio las notas de la versión de antes y hoy ya vio la intro.
local function quienActualiza()
  local d = N.Datos("bienvenida")
  d.respondio, d.visto, d.versionVista = 2, 2, "1.5.5"
  d.introDia = B.HoyDia and B.HoyDia() or nil
  d.introVersion, d.franjaCerrada, d.franjaDesde = nil, nil, nil
  return d
end

PASO("H1: la intro del día que actualizas dice «Alfa X ya está aquí» (aunque hoy ya hubiera salido)", function()
  quienActualiza()
  local intro = B.Intro
  local vista
  B.Intro = function(fn, o) vista = o or {} if fn then fn() end end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS(10)
  TIEMPO(9)
  B.Intro = intro
  REVISA(vista ~= nil, "al actualizar no salió la intro (hoy ya había salido): nada dice que llegó una versión")
  REVISA(vista and vista.version == N.version, "la intro no dice la versión nueva: " .. tostring(vista and (vista.version or vista.texto)))
  -- Una sola vez por versión.
  vista = nil
  B.Intro = function(fn, o) vista = o or {} end
  FIRE_EVENT("PLAYER_ENTERING_WORLD", true, false)
  RUN_TIMERS(10)
  TIEMPO(9)
  B.Intro = intro
  -- (1.5.9: el lobo te recibe en cada entrada, pero ya sin «Alfa X ya está aquí»)
  REVISA(vista == nil or vista.version == nil, "la intro de la versión salió dos veces")
end)

PASO("H1: Inicio lleva la franja con lo nuevo; un clic abre las notas y se va", function()
  quienActualiza()
  local AB = rawget(_G, "AlfaBienvenida")
  local f = AB and AB.Franja and AB.Franja()
  REVISA(f ~= nil and f.version == N.version, "no hay franja de lo nuevo para quien actualiza")
  N.Abrir("inicio")
  RUN_TIMERS(5)
  TIEMPO(1)
  local P = In and In.Pagina
  local franja = P and P.franja
  REVISA(franja and franja:IsVisible(), "la franja no se ve en Hoy")
  -- (1.5.9: la franja va al final de la portada, que cabe en una pantalla: lo primero es el lobo)
  local t = franja and table.concat(textos(franja), " | ") or ""
  REVISA(contiene(t, N.version), "la franja no dice la versión: " .. t)
  -- La franja cabe: su texto no se corta.
  if franja and franja.Texto then
    REVISA(not franja.Texto.IsTruncated or not franja.Texto:IsTruncated(), "el texto de la franja sale cortado")
  end
  -- Clic: abre las notas y la franja se va.
  if franja then FIRE(franja, "OnClick", "LeftButton") end
  RUN_TIMERS(3)
  REVISA(B.NotasVisibles and B.NotasVisibles(), "el clic en la franja no abrió las notas")
  if B.CerrarNotas then B.CerrarNotas() end
  REVISA(not (AB.Franja and AB.Franja()), "vistas las notas, la franja sigue")
  -- Con su ×, no vuelve en esta versión.
  quienActualiza()
  if AB.CerrarFranja then AB.CerrarFranja() end
  REVISA(not (AB.Franja and AB.Franja()), "cerrada con su ×, la franja vuelve")
  if N.CerrarVentana then N.CerrarVentana() end
  N.Datos("bienvenida").versionVista = N.version
end)

---------------------------------------------------------------------------
-- N1: los rincones
---------------------------------------------------------------------------
local mundo = { zona = "Los Baldíos", sub = "El Cruce" }
GetRealZoneText = function() return mundo.zona end
GetZoneText = function() return mundo.zona end
GetSubZoneText = function() return mundo.sub end
GetMinimapZoneText = function() return mundo.sub ~= "" and mundo.sub or mundo.zona end

local anuncios = {}
do
  local an = K.Anuncio
  K.Anuncio = function(o, ...)
    if type(o) == "table" then anuncios[#anuncios + 1] = { estilo = o.estilo, titulo = o.titulo, sobre = o.sobre } end
    return an(o, ...)
  end
end
local function rinconesDe(nombre)
  local n = 0
  for _, a in ipairs(anuncios) do if a.estilo == "subzona" and a.titulo == nombre then n = n + 1 end end
  return n
end
local function pasarA(sub)
  mundo.sub = sub
  FIRE_EVENT("ZONE_CHANGED")
  RUN_TIMERS(3)
  if K.QuitarAnuncio then K.QuitarAnuncio() end
end

PASO("N1: el mismo rincón no se anuncia otra vez antes de 30 min", function()
  -- (1.5.9: los rincones vienen apagados)
  N.PonerAjuste("anuncios.subzona", true)
  N.PonerAjuste("anuncios.zonaSoloNueva", false)
  if Z and Z.Olvidar then Z.Olvidar() end
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  NOW = NOW + 60
  pasarA("Oasis Estancado")
  REVISA(rinconesDe("Oasis Estancado") == 1, "el rincón no se anunció la primera vez")
  -- A los 11 min: vas a otro rincón y vuelves (como en la primera hora del análisis).
  NOW = NOW + 660
  pasarA("Campamento Taurajo")
  NOW = NOW + 30
  pasarA("Oasis Estancado")
  REVISA(rinconesDe("Oasis Estancado") == 1, "el mismo rincón se anunció otra vez a los 11 minutos")
  -- A los 31 min, sí.
  NOW = NOW + 1260
  pasarA("Campamento Taurajo")
  NOW = NOW + 30
  pasarA("Oasis Estancado")
  REVISA(rinconesDe("Oasis Estancado") == 2, "pasados 30 min el rincón ya no se anuncia")
end)

---------------------------------------------------------------------------
-- N2 y B4: «Sigue la cadena»
---------------------------------------------------------------------------
local Ca = Ru and Ru.Cadena
local nombres = {}
C_Item = C_Item or {}
local cItem = { GetItemNameByID = C_Item.GetItemNameByID, GetItemInfo = C_Item.GetItemInfo,
  IsItemDataCachedByID = C_Item.IsItemDataCachedByID, RequestLoadItemDataByID = C_Item.RequestLoadItemDataByID }
local function objetosDeMentira()
  C_Item.GetItemNameByID = function(id) return nombres[id] end
  C_Item.GetItemInfo = function(id) return nombres[id] end
  C_Item.IsItemDataCachedByID = function(id) return nombres[id] ~= nil end
  C_Item.RequestLoadItemDataByID = function() end
end
local function objetosDeVerdad() for k, v in pairs(cItem) do C_Item[k] = v end end

local function cadena(estados, premio)
  local lista = {}
  for i, e in ipairs(estados) do lista[i] = { qid = 9000 + i, titulo = "Misión " .. i, estado = e } end
  return { lista = lista, final = 9000 + #estados, premio = premio or {}, mirada = 9003 }
end

local avisosCadena = {}
local function conCadena(d, fn)
  local de, bd, aviso = Ca.De, Ru.BD, Ru.Aviso
  Ca.De = function() return d end
  Ru.BD = { Listo = function() return true end, Mision = function() return {} end, Nombre = function() return nil end }
  Ru.Aviso = function(titulo, texto, extra)
    avisosCadena[#avisosCadena + 1] = { titulo = titulo, texto = texto }
    return true
  end
  local ok, e = pcall(fn)
  Ca.De, Ru.BD, Ru.Aviso = de, bd, aviso
  if not ok then error(e) end
end

PASO("N2: «Sigue la cadena» solo cuando falta la última", function()
  -- 1.8.5: con el recuadro a la vista, este aviso es una línea suya (prueba_185_*); aquí se prueba el aviso de la campanita.
  if Ru and Ru.Rastreador and Ru.Rastreador.Ocultar then Ru.Rastreador.Ocultar() RUN_TIMERS(1) end
  REVISA(Ca and Ca.AlEntregar, "no está Cadena.AlEntregar")
  if not (Ca and Ca.AlEntregar) then return end
  avisosCadena = {}
  -- Entregas la 3.ª de 5: faltan 2. Eso ya lo dice el rastreador.
  conCadena(cadena({ "hecha", "hecha", "llevas", "falta", "falta" }), function()
    Ca.AlEntregar(9003)
    RUN_TIMERS(5)
  end)
  REVISA(#avisosCadena == 0, "«Sigue la cadena» salió a media cadena: " .. tostring(avisosCadena[1] and avisosCadena[1].texto))
  -- Entregas la 4.ª de 5: falta la última.
  avisosCadena = {}
  conCadena(cadena({ "hecha", "hecha", "hecha", "llevas", "falta" }), function()
    Ca.AlEntregar(9004)
    RUN_TIMERS(5)
  end)
  REVISA(#avisosCadena == 1, "falta la última y «Sigue la cadena» no salió")
end)

PASO("B4: el aviso de la cadena espera el nombre del premio, nunca «Objeto 13958»", function()
  -- 1.8.5: con el recuadro a la vista, este aviso es una línea suya (prueba_185_*); aquí se prueba el aviso de la campanita.
  if Ru and Ru.Rastreador and Ru.Rastreador.Ocultar then Ru.Rastreador.Ocultar() RUN_TIMERS(1) end
  if not (Ca and Ca.AlEntregar) then return end
  objetosDeMentira()
  -- El juego aún no sabe el nombre: el aviso espera.
  avisosCadena = {}
  nombres[13958] = nil
  conCadena(cadena({ "hecha", "hecha", "hecha", "llevas", "falta" }, { 13958, 4127 }), function()
    Ca.AlEntregar(9004)
    REVISA(#avisosCadena == 0 or not contiene(avisosCadena[1].texto, "13958"), "el aviso salió con el número del objeto: " .. tostring(avisosCadena[1] and avisosCadena[1].texto))
    -- Llega el nombre.
    nombres[13958] = "Capa del lobo gris"
    FIRE_EVENT("ITEM_DATA_LOAD_RESULT", 13958, true)
    FIRE_EVENT("GET_ITEM_INFO_RECEIVED", 13958, true)
    RUN_TIMERS(5)
  end)
  local t = avisosCadena[#avisosCadena] and avisosCadena[#avisosCadena].texto or ""
  REVISA(#avisosCadena == 1, ("el aviso salió %d veces"):format(#avisosCadena))
  REVISA(contiene(t, "Capa del lobo gris"), "el aviso no dice el nombre del premio: " .. t)
  for _, a in ipairs(avisosCadena) do
    REVISA(not (a.texto or ""):find("%d%d%d%d"), "un aviso de la cadena trae un número de objeto: " .. tostring(a.texto))
  end
  -- El nombre nunca llega: el aviso sale sin el premio (y sin número).
  avisosCadena = {}
  nombres[15704] = nil
  conCadena(cadena({ "hecha", "hecha", "llevas", "falta" }, { 15704 }), function()
    Ca.AlEntregar(9003)
    NOW = NOW + 4
    RUN_TIMERS(5)
    TIEMPO(4)
  end)
  t = avisosCadena[1] and avisosCadena[1].texto or ""
  REVISA(#avisosCadena == 1, "sin el nombre del premio, el aviso no salió")
  REVISA(not contiene(t, "15704") and not contiene(t, "Objeto"), "sin el nombre, el aviso dice el número: " .. t)
  -- La línea del rastreador y la ventana de la cadena: sin números tampoco.
  local Cd = cadena({ "hecha", "llevas", "falta" }, { 15704 })
  local premio = Ca.TextoPremio and Ca.TextoPremio(Cd) or ""
  REVISA(not contiene(premio, "15704"), "la ventana de la cadena dice el número del premio: " .. premio)
  objetosDeVerdad()
end)

PASO("B4: el aviso de «¿qué lleva esta receta?» nunca dice «#7777» ni «Objeto 7777»", function()
  local Co = NS_OF("Alfa_Comercio")
  local Rm = Co and Co.RecetasManada
  REVISA(Rm and Rm.Preguntar, "no está RecetasManada.Preguntar")
  if not (Rm and Rm.Preguntar) then return end
  objetosDeMentira()
  nombres[7777] = nil
  local Ma = rawget(_G, "AlfaManada")
  local red = type(Ma) == "table" and Ma.Red or nil
  local envio = red and red.EnviarHermandad
  if red then red.EnviarHermandad = function() return true end end
  local iig = IsInGuild
  IsInGuild = function() return true end
  local mat = Rm.Materiales
  Rm.Materiales = function() return nil end
  local av, titulos = K.Aviso, {}
  K.Aviso = function(o, ...)
    if type(o) == "table" and o.id == "comercio.materiales" then titulos[#titulos + 1] = tostring(o.titulo) end
    return av(o, ...)
  end
  NOW = NOW + 600
  local ok, motivo = Rm.Preguntar(7777)
  RUN_TIMERS(5)
  TIEMPO(4)
  K.Aviso, Rm.Materiales, IsInGuild = av, mat, iig
  if red then red.EnviarHermandad = envio end
  objetosDeVerdad()
  REVISA(ok, "no se pudo preguntar a la manada: " .. tostring(motivo))
  REVISA(#titulos >= 1, "no salió el aviso de la receta")
  for _, t in ipairs(titulos) do REVISA(not contiene(t, "7777"), "el aviso de la receta dice el número del objeto: " .. t) end
end)

---------------------------------------------------------------------------
-- N3: el anuncio grande y la flecha
---------------------------------------------------------------------------
PASO("N3: el anuncio grande ya no tapa la flecha", function()
  local flecha = rawget(_G, "AlfaNavArrow")
  REVISA(flecha ~= nil, "no hay flecha")
  if not flecha then return end
  -- La pantalla de 1080p con la escala automática (1365x768), como en el análisis
  -- (analisis156_experiencia_hud.lua): ahí el anuncio cubría el 100 % de la flecha.
  PANTALLA_SIMULADA(1365, 768)
  -- (la flecha se esconde sola sin un destino: aquí se queda a la vista, como siguiéndolo)
  local alActualizar = flecha:GetScript("OnUpdate")
  flecha:SetScript("OnUpdate", nil)
  flecha:Show()
  flecha:SetAlpha(1)
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  NOW = NOW + 30
  K.Anuncio({ estilo = "zona", titulo = "Los Baldíos", texto = "El Cruce · Niveles 10–25", segundos = 60, prioridad = 1, clave = "prueba156" })
  TIEMPO_CORTO(1.5)
  local a, fl = rect(rawget(_G, "AlfaAnuncio")), rect(flecha)
  flecha:SetScript("OnUpdate", alActualizar)
  PANTALLA_SIMULADA(1920, 1080)
  print(("   N3: anuncio %s · flecha %s"):format(a and ("y %d-%d"):format(a[2], a[4]) or "-", fl and ("y %d-%d"):format(fl[2], fl[4]) or "-"))
  REVISA(a ~= nil, "el anuncio no salió")
  if a and fl then
    local c = cruce(a, fl)
    REVISA(c == 0, ("el anuncio tapa la flecha (%d px²: anuncio y %d-%d, flecha y %d-%d)"):format(c, a[2], a[4], fl[2], fl[4]))
  end
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  TIEMPO_CORTO(1)
end)

---------------------------------------------------------------------------
-- N4: subir de nivel con racha: una sola voz
---------------------------------------------------------------------------
PASO("N4: dos niveles seguidos: lo dice el anuncio y Lya solo aúlla", function()
  local nivel = 23
  local ul = UnitLevel
  UnitLevel = function(u) if u == nil or u == "player" then return nivel end return 20 end
  dichos, anuncios = {}, {}
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  NOW = NOW + 60
  FIRE_EVENT("PLAYER_LEVEL_UP", nivel, 120, 0, 1, 0, 1, 1, 0, 0)
  RUN_TIMERS(10)
  TIEMPO(10)
  if K.QuitarAnuncio then K.QuitarAnuncio() end
  NOW = NOW + 300
  nivel = 24
  FIRE_EVENT("PLAYER_LEVEL_UP", nivel, 120, 0, 1, 0, 1, 1, 0, 0)
  RUN_TIMERS(10)
  TIEMPO(10)
  UnitLevel = ul
  REVISA(dijo(idEmpieza("racha")) == 0, "Lya dijo la racha en su globo y además salió el anuncio: hablan dos")
  local conRacha = false
  for _, x in ipairs(anuncios) do if x.estilo == "nivel" and contiene(x.titulo, "24") and x.sobre ~= "La manada aúlla" then conRacha = true end end
  REVISA(conRacha, "el anuncio del nivel 24 no dice que fueron dos niveles seguidos")
  if K.QuitarAnuncio then K.QuitarAnuncio() end
end)

---------------------------------------------------------------------------
-- N6: Lya en «Acompáñame»
---------------------------------------------------------------------------
PASO("N6: Lya ya no repite el objetivo de cada misión", function()
  N.Set("lya", "frecuencia", "muchos")
  local AL = rawget(_G, "AlfaLya")
  if AL and AL.Mostrar then pcall(AL.Mostrar, true) end
  C_QuestLog = C_QuestLog or {}
  local obj, tit = C_QuestLog.GetQuestObjectives, C_QuestLog.GetTitleForQuestID
  C_QuestLog.GetQuestObjectives = function() return {} end
  C_QuestLog.GetTitleForQuestID = function(q) return "Un recado " .. tostring(q) end
  dichos = {}
  for i = 1, 6 do
    NOW = NOW + 240
    FIRE_EVENT("QUEST_ACCEPTED", 71000 + i)
    RUN_TIMERS(5)
    TIEMPO(6)
  end
  C_QuestLog.GetQuestObjectives, C_QuestLog.GetTitleForQuestID = obj, tit
  local voz = dijo(idEmpieza("mv."))
  REVISA(voz <= 1, ("en 24 min Lya habló %d veces de las misiones que tomaste (repetía su objetivo)"):format(voz))
  REVISA(dijo(function(d) return contiene(d.texto, "hay que llevar el recado y hablar con quien te espera") end) == 0,
    "Lya repite el objetivo de la misión, que ya dice el rastreador")
  N.Set("lya", "frecuencia", nil)
end)

PASO("N6: el aullido al entregar respeta los sonidos apagados, el combate y va uno cada 30 s", function()
  local AB = rawget(_G, "AlfaBienvenida")
  if not (AB and AB.Aullar) then return end
  local aullar, aullidos = AB.Aullar, 0
  AB.Aullar = function(...) aullidos = aullidos + 1 return true end
  N.Set("lya", "aullidoMision", true)
  -- Sonidos de Alfa apagados.
  N.PonerAjuste("nucleo.sonidos", "ninguno")
  NOW = NOW + 60
  FIRE_EVENT("QUEST_TURNED_IN", 72001, 100, 0)
  RUN_TIMERS(3)
  REVISA(aullidos == 0, "con «Sonidos de Alfa» apagados, Lya aulló al entregar")
  N.PonerAjuste("nucleo.sonidos", nil)
  -- En combate.
  local icl = InCombatLockdown
  InCombatLockdown = function() return true end
  NOW = NOW + 60
  FIRE_EVENT("QUEST_TURNED_IN", 72002, 100, 0)
  InCombatLockdown = icl
  RUN_TIMERS(3)
  REVISA(aullidos == 0, "en combate, Lya aulló al entregar")
  -- Dos entregas seguidas: un aullido.
  NOW = NOW + 60
  FIRE_EVENT("QUEST_TURNED_IN", 72003, 100, 0)
  NOW = NOW + 5
  FIRE_EVENT("QUEST_TURNED_IN", 72004, 100, 0)
  RUN_TIMERS(3)
  REVISA(aullidos == 1, ("dos entregas en 5 s: %d aullidos"):format(aullidos))
  AB.Aullar = aullar
  N.Set("lya", "aullidoMision", nil)
end)

---------------------------------------------------------------------------
-- N8: el buff, «¡Repara!» y los festejos de Lya
---------------------------------------------------------------------------
PASO("N8: «¡Repara tu equipo!» dicho por Lya conserva su sonido", function()
  local Av = In and In.Aviso
  if not (Av and Av.Mostrar) then REVISA(false, "no está el aviso de Hoy") return end
  local AL = rawget(_G, "AlfaLya")
  if AL and AL.Mostrar then pcall(AL.Mostrar, true) end
  local porLya = K.PorLya
  K.PorLya = function() return true end -- (Lya a la vista lo dice ella)
  local sonar, sono = N.Sonar, nil
  N.Sonar = function(tipo, p) sono = tipo return true end
  NOW = NOW + 30
  Av.Mostrar({ clave = "durabilidad", tipo = "peligro", icono = "ic-oficios", titulo = "¡Repara tu equipo!", linea = "Cabeza: 8 %",
    texto = "Repara cuanto antes.", sonido = true })
  N.Sonar, K.PorLya = sonar, porLya
  REVISA(sono ~= nil, "«¡Repara tu equipo!» dicho por Lya salió mudo")
end)

PASO("N8: el recordatorio del buff, a lo más cada 10 min y una vez por motivo", function()
  REVISA(N.Get("inicio", "buffCada") == 10, "el buff se recuerda cada " .. tostring(N.Get("inicio", "buffCada")) .. " min de fábrica (va 10)")
  local R = In and In.Rec
  local Av = In and In.Aviso
  if not (R and Av and Av.Mostrar) then return end
  local clase, puesto = UnitClass, false
  UnitClass = function() return "Guerrero", "WARRIOR", 1 end
  local poder = UnitPower
  UnitPower = function() return 50 end
  local ips = IsPlayerSpell
  IsPlayerSpell = function(id) return id == 6673 end
  C_UnitAuras = C_UnitAuras or {}
  local gp = C_UnitAuras.GetPlayerAuraBySpellID
  C_UnitAuras.GetPlayerAuraBySpellID = function(id) if id == 6673 and puesto then return { name = "Grito de batalla", expirationTime = NOW + 120 } end return nil end
  local gn = C_UnitAuras.GetAuraDataBySpellName
  C_UnitAuras.GetAuraDataBySpellName = function() return nil end
  local Cl = N.Cliente
  local conoce = Cl and Cl.ConoceHechizo
  if Cl then Cl.ConoceHechizo = function(id) return id == 6673 end end
  C_Spell = C_Spell or {}
  local gsn = C_Spell.GetSpellName
  C_Spell.GetSpellName = function(id) if id == 6673 then return "Grito de batalla" end return gsn and gsn(id) end
  local mostrar, buffs = Av.Mostrar, 0
  Av.Mostrar = function(spec, ...) if type(spec) == "table" and type(spec.clave) == "string" and spec.clave:sub(1, 4) == "buff" then buffs = buffs + 1 end return mostrar(spec, ...) end
  local function pelea() FIRE_EVENT("PLAYER_REGEN_ENABLED") RUN_TIMERS(5) end
  NOW = NOW + 3600
  pelea()
  local primera = buffs
  REVISA(primera == 1, ("sin tu buff, el primer recordatorio salió %d veces"):format(primera))
  NOW = NOW + 660 pelea()
  NOW = NOW + 660 pelea()
  REVISA(buffs == primera, ("sin volver a ponerte el buff, «Te falta Grito de batalla» salió %d veces más"):format(buffs - primera))
  -- Te lo pones, se acaba y pasan 10 min: un aviso nuevo.
  puesto = true pelea()
  puesto = false
  NOW = NOW + 660 pelea()
  REVISA(buffs == primera + 1, "se te acabó otra vez el buff y no te lo recordó")
  Av.Mostrar = mostrar
  UnitClass, UnitPower, IsPlayerSpell = clase, poder, ips
  C_UnitAuras.GetPlayerAuraBySpellID, C_UnitAuras.GetAuraDataBySpellName = gp, gn
  C_Spell.GetSpellName = gsn
  if Cl then Cl.ConoceHechizo = conoce end
end)

PASO("N8: el primer día con Alfa no hay «¡Nuevo récord!»", function()
  local d = N.DatosPersonaje("lya")
  d.record, d.dia = nil, nil
  dichos = {}
  for i = 1, 6 do
    NOW = NOW + 60
    FIRE_EVENT("QUEST_TURNED_IN", 73000 + i, 100, 0)
    RUN_TIMERS(3)
  end
  REVISA(dijo(function(x) return contiene(x.texto, "récord") end) == 0, "el primer día con Alfa Lya festejó un «récord» de 5 misiones")
end)

PASO("N8: el «¡25 misiones hoy!» de Lya no se encima con el reto de la semana", function()
  local Re = Ly and Ly.Retos
  local d = N.DatosPersonaje("lya")
  d.hoy = { fecha = date("%Y-%m-%d"), n = 24 }
  local fe = Re and Re.Festejando
  if Re then Re.Festejando = function(c) return c == "misiones" end end
  dichos = {}
  NOW = NOW + 60
  FIRE_EVENT("QUEST_TURNED_IN", 74001, 100, 0)
  RUN_TIMERS(5)
  TIEMPO(3)
  if Re then Re.Festejando = fe end
  REVISA(dijo(idEmpieza("misionesHoy")) == 0, "con el reto de 25 misiones cumplido, Lya dijo también «¡25 misiones hoy!»")
end)

---------------------------------------------------------------------------
-- B7: la guía terminada se festeja
---------------------------------------------------------------------------
PASO("B7: al terminar una guía, Lya la festeja (ALFA_GUIA_FIN)", function()
  local Di = Ly and Ly.Diario
  if not (Di and Di.Anotar) then REVISA(false, "no está el diario de Lya") return end
  local anotar, anotadas = Di.Anotar, {}
  Di.Anotar = function(e, ...) if type(e) == "table" then anotadas[#anotadas + 1] = e.clave end return true end
  local R = rawget(_G, "AlfaRuta")
  local term = R and R.GuiaTerminada
  local terminada = true
  if R then R.GuiaTerminada = function() return terminada end end
  -- Un plan de «Mis rutas» no es una guía.
  N.Emitir("ALFA_GUIA_FIN", "mis-rutas/liberar")
  RUN_TIMERS(3) TIEMPO(2)
  REVISA(#anotadas == 0, "«Cerrar mis misiones» terminado se festejó como guía")
  -- Con pasos omitidos no es «completa».
  terminada = false
  N.Emitir("ALFA_GUIA_FIN", "alfa-guias/prueba-1")
  RUN_TIMERS(3) TIEMPO(2)
  REVISA(#anotadas == 0, "una guía con pasos omitidos se festejó como completa")
  terminada = true
  N.Emitir("ALFA_GUIA_FIN", "alfa-guias/prueba-2")
  RUN_TIMERS(3) TIEMPO(2)
  REVISA(anotadas[1] == "guia", "terminaste una guía y nadie la festejó (nadie escucha el fin de la guía)")
  Di.Anotar = anotar
  if R then R.GuiaTerminada = term end
end)

---------------------------------------------------------------------------
-- B8: Hoy no se contradice ni repite
---------------------------------------------------------------------------
PASO("B8: sin un paso para ti, tu plan no dice «Sigue tu guía»", function()
  local T = In and In.Tiempo
  local G = N.Guia
  if not (T and T.Armar and G) then REVISA(false, "no está el plan de Hoy") return end
  local hay, vivo, idx, av, vista = G.Hay, G.PasoVivo, G.Indice, G.Avance, G.Vista
  G.Hay = function() return true end
  G.Actual = G.Actual
  G.PasoVivo = function() return nil end
  G.Indice = function() return nil end
  G.Avance = function() return 12, 40 end
  G.Vista = function() return nil end
  local ok, plan = pcall(T.Armar, 60)
  G.Hay, G.PasoVivo, G.Indice, G.Avance, G.Vista = hay, vivo, idx, av, vista
  REVISA(ok, "armar el plan truena: " .. tostring(plan))
  local conGuia = false
  for _, p in ipairs(ok and plan.pasos or {}) do if p.tipo == "guia" then conGuia = true end end
  REVISA(not conGuia, "Hoy dice «Esta guía no tiene un paso para ti» y debajo «Sigue tu guía»")
end)

PASO("B8: el paso de Hoy no repite su título («Acepta una misión aquí» dos veces)", function()
  local P = In and In.Pagina
  local G = N.Guia
  if not (P and P.TarjetaPaso and G) then REVISA(false, "no está la tarjeta del paso") return end
  local act, av, vivo, idx, txt, vp = G.Actual, G.Avance, G.PasoVivo, G.Indice, G.Texto, N.VistaPaso
  G.Actual = function() return { id = "alfa-guias/prueba", titulo = "Prueba" } end
  G.Avance = function() return 3, 40 end
  G.PasoVivo = function() return 4 end
  G.Indice = function() return 4 end
  G.Texto = function() return "" end
  N.VistaPaso = function() return { tipo = "aceptar", actual = 1, metas = { { tipo = "aceptar", texto = "Acepta una misión aquí", estado = "abierta" } } } end
  local ok, d = pcall(P.TarjetaPaso)
  G.Actual, G.Avance, G.PasoVivo, G.Indice, G.Texto, N.VistaPaso = act, av, vivo, idx, txt, vp
  REVISA(ok and type(d) == "table", "la tarjeta del paso truena: " .. tostring(d))
  if ok and type(d) == "table" then
    REVISA(d.titulo == "Acepta una misión aquí", "el título del paso cambió: " .. tostring(d.titulo))
    REVISA(not contiene(d.texto, "Acepta una misión aquí"), "Hoy repite el paso: «" .. tostring(d.titulo) .. " / " .. tostring(d.texto) .. "»")
  end
end)

PASO("G4: los minutos de caza de tu guía no inflan los minutos por misión de tu plan", function()
  local T = In and In.Tiempo
  local R = rawget(_G, "AlfaRuta")
  local G = N.Guia
  if not (T and T.MinPorMision and R and G) then REVISA(false, "no está el plan de Hoy") return end
  local est, por, av, ses = R.Estimado, R.PorcentajeOficio, G.Avance, In.Sesion
  R.Estimado = function() return 120, 100 end -- 2 h por hacer, 100 min de ellas cazando
  R.PorcentajeOficio = nil
  G.Avance = function() return 10, 40 end
  In.Sesion = nil
  local ok, m, fuente = pcall(T.MinPorMision)
  R.Estimado, R.PorcentajeOficio, G.Avance, In.Sesion = est, por, av, ses
  REVISA(ok and fuente == "guia", "el ritmo no salió de tu guía: " .. tostring(fuente))
  REVISA(ok and m and m < 5, ("con 100 de 120 min cazando, tu plan cuenta %s min por misión"):format(tostring(m)))
end)

---------------------------------------------------------------------------
-- Mazmorras (pedidos del equipo 6, B6 y N7)
---------------------------------------------------------------------------
PASO("B6: lo que Mazmorras le pide decir a Lya dentro de la mazmorra lleva su permiso", function()
  local AL = rawget(_G, "AlfaLya")
  if not (AL and AL.Decir) then REVISA(false, "no está AlfaLya.Decir") return end
  dichos = {}
  AL.Decir("El jefe pega duro: aléjate del fuego.", { enMazmorra = true, id = "prueba156.jefe" })
  local d = dichos[#dichos]
  REVISA(d and d.enMazmorra == true, "AlfaLya.Decir no pasa «enMazmorra»: el consejo de cada jefe no sale adentro")
end)

local function enInstanciaDeGrupo(si, fn)
  local iii, gii = IsInInstance, GetInstanceInfo
  IsInInstance = function() if si then return true, "party" end return false, "none" end
  GetInstanceInfo = function() if si then return "Minas de la Muerte", "party", 1, "Normal", 5, 0, false, 36 end return "Los Baldíos", "none" end
  local ok, e = pcall(fn)
  IsInInstance, GetInstanceInfo = iii, gii
  if not ok then error(e) end
end
local function conMazmorrasFin(hace, fn)
  local Mz = rawget(_G, "AlfaMazmorras")
  local nuevo = type(Mz) ~= "table"
  if nuevo then Mz = {} rawset(_G, "AlfaMazmorras", Mz) end
  local uf = Mz.UltimoFin
  Mz.UltimoFin = function() if hace then return { key = "deadmines", nombre = "Minas de la Muerte", hace = hace } end return nil end
  local ok, e = pcall(fn)
  Mz.UltimoFin = uf
  if nuevo then rawset(_G, "AlfaMazmorras", nil) end
  if not ok then error(e) end
end

PASO("N7: ya adentro, Hoy no revisa otra vez lo que te falta (Mazmorras lo dijo en la entrada)", function()
  local Li = In and In.Listo
  if not (Li and Li.AlEntrar and Li.Revisar) then REVISA(false, "no está Listo.lua") return end
  local revisar, entrar = Li.Revisar, 0
  Li.Revisar = function(motivo, ...) if motivo == "entrar" then entrar = entrar + 1 end return revisar(motivo, ...) end
  conMazmorrasFin(nil, function()
    NOW = NOW + 120
    enInstanciaDeGrupo(false, function() Li.AlEntrar() end)
    enInstanciaDeGrupo(true, function()
      Li.AlEntrar()
      RUN_TIMERS(5)
      TIEMPO(4)
    end)
  end)
  Li.Revisar = revisar
  REVISA(entrar == 0, "al entrar a la mazmorra Hoy revisó otra vez lo que falta (2 avisos y 2 sonidos al entrar)")
end)

PASO("N7: «Tu primera mazmorra» se escribe al salir, y Lya no cuenta otra vez el final que ya contó Mazmorras", function()
  local Fm, Di = Ly and Ly.FinMazmorra, Ly and Ly.Diario
  if not (Fm and Fm.Entrar and Fm.Salir and Di and Di.Anotar) then REVISA(false, "no está FinMazmorra.lua") return end
  local anotar, anotadas = Di.Anotar, {}
  Di.Anotar = function(e, ...) if type(e) == "table" then anotadas[#anotadas + 1] = e.clave end return true end
  N.DatosPersonaje("lya").corrida = nil
  enInstanciaDeGrupo(true, function() Fm.Entrar() end)
  local alEntrar = #anotadas
  local r = Fm.Corrida and Fm.Corrida()
  if r then r.inicio = (tonumber(r.ultimo) or 0) - 900 end -- 15 min adentro
  dichos = {}
  conMazmorrasFin(30, function()
    enInstanciaDeGrupo(false, function() Fm.Salir() end)
  end)
  Di.Anotar = anotar
  REVISA(alEntrar == 0, "al ENTRAR ya se escribió una página de tu historia (una voz más al entrar)")
  local primera = false
  for _, c in ipairs(anotadas) do if c == "mazmorra" then primera = true end end
  REVISA(primera, "al salir no se escribió «Tu primera mazmorra» en tu historia")
  REVISA(#dichos == 0, ("la tarjeta de la vuelta ya contó el final y Lya lo contó otra vez: «%s»"):format(tostring(dichos[1] and dichos[1].texto)))
end)

-- Siempre al final: nada de Alfa se queda tapando el ratón.
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
