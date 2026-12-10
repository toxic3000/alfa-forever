-- Prueba de la 1.7.0 (frente G: G2, G3 y G6): «¿quién hace esta misión?» por la Red y la ventana
-- «Cazan contigo». Con el código de antes no existen: falla entera.
--   * 5 lobos: cerca, de otra zona, de la otra facción, silenciado y sin permiso (cazarJuntos apagado);
--   * en una instancia no se pregunta ni se contesta;
--   * una búsqueda cada 30 s, una respuesta por persona cada 30 s, 10 en 5 min (a todos);
--   * KPI de la Red: 15 min sin tocar nada = 0 preguntas y 0 respuestas;
--   * G6: anunciar a tu zona por la Red (cada 5 min por misión) o escribirlo en tu chat SIN mandarlo.
PRUEBA_AREA("1.7.0 buscador")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N, K = AlfaNucleo, AlfaNucleo.Kit
local T = M170
local MN = T.MN
local Bu, Cc, J = MN.Buscador, MN.CazanContigo, MN.Juntos
if not REVISA(Bu and Cc, "falta Buscador.lua o CazanContigo.lua") then PRUEBA_FIN() return end
local U = MN.U
local espera = Bu.CADA_BUSQUEDA

T.Compartir(true)
T.Diario()

PASO("KPI: sin tocar nada, 15 minutos sin una sola pregunta ni respuesta", function()
  T.salidos = {}
  for _ = 1, 15 do NOW = NOW + 60 FIRE(MN.Red.motor, "OnUpdate", 1) RUN_TIMERS(1) end
  T.vaciar()
  REVISA(T.cuantos("^1m|") == 0 and T.cuantos("^1n|") == 0, "salieron mensajes de la búsqueda sin pedirla")
end)

-- Los lobos y sus respuestas (por susurro).
T.lobo("Ana Smith", 0.43, 0.66, 13, "ROGUE")
T.lobo("Beto Ruiz", 0.50, 0.50, 14, "PRIEST", 1436)
T.lobo("Dana Ruiz", 0.42, 0.64, 12, "WARRIOR")
T.llega("1M|101,102", "Ana Smith")
T.llega("1M|101,999", "Beto Ruiz")
MN.Callados.Poner("Dana Ruiz", true)

PASO("buscar: una pregunta a la manada y su marca de misión", function()
  T.salidos = {}
  local ok = Bu.Buscar(101)
  T.vaciar()
  REVISA(ok, "no dejó buscar")
  REVISA(T.cuantos("^1m|%d+|101$") == 1, "la pregunta no salió (o salió de más): " .. tostring(T.salidos[1] and T.salidos[1][1]))
  local por = select(2, Bu.Buscar(101))
  REVISA(por == "espera", "dejó buscar otra vez antes de 30 s (" .. tostring(por) .. ")")
end)

PASO("las respuestas: 5 lobos, solo entran los que deben", function()
  local cid = Bu.Consulta().cid
  local function contesta(quien, texto, canal) T.llega(("1n|%s|101|%s"):format(cid, texto), quien, canal or "WHISPER") end
  contesta("Ana Smith", "4/10,2/5|13|1429|ROGUE|enUS")
  contesta("Beto Ruiz", "ok|14|1436|PRIEST|esMX")
  contesta("Caro Vega", "5/10|12|1429|MAGE|esMX" .. T.otra)                 -- otra facción
  contesta("Dana Ruiz", "1/10|12|1429|WARRIOR|esMX")                        -- silenciada
  T.llega(("1n|%s|101|7/10|12|1429|MAGE|esMX"):format("999"), "Elsa Mora", "WHISPER") -- sin permiso: no le preguntamos (otro número)
  contesta("Fede Luna", "3/10|12|1429|MAGE|esMX", "GUILD")                  -- no por hermandad
  contesta("Gabo Sol", "0/10,0/5|11|1429|<script>|xx")                      -- basura en clase e idioma
  local r = Bu.Resultados()
  local nombres = {}
  for i, x in ipairs(r) do nombres[i] = x.nombre end
  contesta("Ines Ruiz", "8/10|12|1436|MAGE|esMX")                           -- otra zona, sin dejarse ver
  r = Bu.Resultados()
  nombres = {}
  for i, x in ipairs(r) do nombres[i] = x.nombre end
  REVISA(table.concat(nombres, ",") == "Ana Smith,Gabo Sol,Beto Ruiz,Ines Ruiz",
    "entraron lobos de más o de menos, o no van por cercanía: " .. table.concat(nombres, ", "))
  local ana = r[1]
  REVISA(ana and ana.lugar == "cerca" and ana.yardas and ana.yardas > 10 and ana.yardas < 200, "Ana no salió con sus yardas: " .. tostring(ana and ana.yardas))
  local beto
  for _, x in ipairs(r) do if x.nombre == "Beto Ruiz" then beto = x end end
  REVISA(beto and beto.lugar == "otra" and beto.nombreZona == "Páramos de Poniente" and beto.yardas, "Beto no salió en otra zona: " .. tostring(beto and beto.lugar))
  REVISA(beto and beto.listo, "«ok» no dice que ya la puede entregar")
  REVISA(ana and ana.mas == 1 and beto and beto.mas == 0, "«+1 misión más contigo» mal contado")
  for _, x in ipairs(r) do if x.nombre == "Gabo Sol" then REVISA(x.clase == nil and x.idioma == nil, "tomó una clase o un idioma que no lo son") end end
  local secas = 0
  for _, x in ipairs(T.dichos) do if x:find("Dana", 1, true) then secas = secas + 1 end end
  REVISA(secas == 0, "habló de una loba silenciada")
end)

PASO("la ventana «Cazan contigo» con lo que llegó", function()
  Bu.Olvidar()
  REVISA(Cc.Abrir(101), "no abrió la ventana")
  local v = Cc.Ventana()
  REVISA(v and v:IsShown(), "la ventana no se ve")
  local cid = Bu.Consulta() and Bu.Consulta().cid
  REVISA(cid, "abrirla no buscó")
  T.llega(("1n|%s|101|4/10,2/5|13|1429|ROGUE|enUS"):format(cid), "Ana Smith", "WHISPER")
  T.llega(("1n|%s|101|ok|14|1436|PRIEST|esMX"):format(cid), "Beto Ruiz", "WHISPER")
  RUN_TIMERS(2)
  local f = Cc.Filas()[1]
  REVISA(f and f:IsShown() and f.r and f.r.nombre == "Ana Smith", "la primera fila no es la de cerca")
  REVISA(f and f.Cabeza:GetText():find("13", 1, true) and f.Cabeza:GetText():find("EN", 1, true), "no dice nivel e idioma: " .. tostring(f and f.Cabeza:GetText()))
  REVISA(f and f.Avance:GetText():find("4/10 Raptor del Risco", 1, true), "no dice su avance con tus objetivos: " .. tostring(f and f.Avance:GetText()))
  REVISA(f and f.Mas:IsShown() and f.Mas:GetText() == "+1 misión más contigo", "no dice «+1 misión más contigo»: " .. tostring(f and f.Mas:GetText()))
  REVISA(f and f.Lugar:GetText():find("%d"), "el de cerca no dice su distancia")
  local f2 = Cc.Filas()[2]
  REVISA(f2 and f2.Lugar:GetText():find("^Páramos de Poniente · "), "el de otra zona dice: " .. tostring(f2 and f2.Lugar:GetText()))
  REVISA(Cc.Lugar({ lugar = "zona" }) == "misma zona" and Cc.Lugar({ lugar = "otra", nombreZona = "Páramos de Poniente" }) == "otra zona: Páramos de Poniente",
    "quien no se deja ver no dice solo su zona")
  CLIC(f.Susurrar) CLIC(f.Invitar)
  REVISA(T.susurros[1] and T.susurros[1][1]:find("Ana", 1, true), "«Susurrar» no abrió el chat con su nombre")
  REVISA(T.invitados[1] and T.invitados[1]:find("Ana", 1, true), "«Invitar» no invitó")
  REVISA(Cc.grupoPara[101], "no recordó que el grupo es para esta misión")
  CLIC(v.Dejar)
  REVISA(not Bu.Buscando(101) and #Bu.Resultados() == 0, "«Dejar de buscar» sigue buscando")
  Cc.Cerrar()
  RUN_TIMERS(2)
  local fuera = {}
  for _, f3 in ipairs(ALL_FRAMES()) do if f3 == v or f3:GetParent() == v then if f3:IsMouseEnabled() and f3:IsVisible() then fuera[#fuera + 1] = "x" end end end
  REVISA(#fuera == 0 and not v:IsShown(), "la ventana cerrada sigue tomando el ratón")
end)

PASO("en una instancia ni se pregunta ni se contesta", function()
  Bu.Olvidar()
  NOW = NOW + 60
  T.salidos = {}
  local inst = IsInInstance
  IsInInstance = function() return true, "party" end
  local ok, por = Bu.Buscar(101)
  REVISA(not ok and por == "instancia", "dejó buscar dentro de una mazmorra")
  T.llega("1m|7|101", "Hugo Paz")
  RUN_TIMERS(8) T.vaciar()
  REVISA(T.cuantos("^1n|") == 0, "contestó dentro de una mazmorra")
  IsInInstance = inst
end)

PASO("contestar: solo lo que llevas, una vez por persona y con topes", function()
  Bu.Olvidar()
  T.salidos = {}
  T.llega("1m|7|555", "Hugo Paz") -- (no la llevo)
  RUN_TIMERS(8) T.vaciar()
  REVISA(T.cuantos("^1n|") == 0, "contestó por una misión que no llevas")
  T.llega("1m|8|101", "Hugo Paz")
  T.llega("1m|8|101", "Dana Ruiz") -- (silenciada)
  T.llega("1m|9|101", "Hugo Paz") -- (otra vez, enseguida)
  RUN_TIMERS(8) T.vaciar()
  local m = T.salio("^1n|8|101|")
  REVISA(m and m[2] == "WHISPER" and tostring(m[3]):find("Hugo", 1, true), "no contestó por susurro a quien preguntó")
  REVISA(m and m[1]:find("^1n|8|101|4/10,1/5|12|1429|"), "la respuesta no lleva tu avance, nivel y zona: " .. tostring(m and m[1]))
  REVISA(T.cuantos("^1n|") == 1, "contestó " .. T.cuantos("^1n|") .. " veces (silenciada, o dos veces al mismo)")
  for i = 1, 14 do T.llega("1m|" .. (20 + i) .. "|101", "Lobo" .. i .. " Prueba") end
  RUN_TIMERS(8) T.vaciar()
  REVISA(T.cuantos("^1n|") == Bu.TOPE_RESPUESTAS, "no puso tope a las respuestas: " .. T.cuantos("^1n|"))
  -- Con «Cazar juntos» apagado no contestas (ni buscas).
  N.PonerAjuste("manada.cazarJuntos", false)
  NOW = NOW + 400
  local antes = T.cuantos("^1n|")
  T.llega("1m|60|101", "Ines Ruiz")
  RUN_TIMERS(8) T.vaciar()
  REVISA(T.cuantos("^1n|") == antes, "contestó con «Cazar juntos» apagado")
  REVISA(select(2, Bu.Buscar(101)) == "compartir", "buscó con «Cazar juntos» apagado")
  N.PonerAjuste("manada.cazarJuntos", true)
end)

PASO("G6: anunciar a la zona por la Red, con su tope, y la tarjeta de quien lo recibe", function()
  Bu.Olvidar()
  NOW = NOW + 60
  T.salidos, T.avisos = {}, {}
  REVISA(Bu.Anunciar(101), "no dejó anunciar")
  T.vaciar()
  REVISA(T.cuantos("^1m|%d+|101|a|1429$") == 1, "el anuncio no salió con su zona: " .. tostring(T.salidos[1] and T.salidos[1][1]))
  NOW = NOW + 60
  REVISA(select(2, Bu.Anunciar(101)) == "anuncio", "dejó anunciar la misma misión dos veces en 5 min")
  -- Lo recibe un lobo de tu zona: una tarjeta con «Susurrar» (nada sale solo).
  T.susurros = {}
  T.llega("1m|3|102|a|1429", "Joel Mar")
  local a = T.AVISO("busca grupo")
  REVISA(a and a.titulo:find("Joel Mar", 1, true) and a.texto:find("Piel de jabalí", 1, true), "no salió la tarjeta del anuncio")
  REVISA(a and a.accion and a.accion.texto == "Susurrar", "la tarjeta no trae «Susurrar»")
  local n = #T.avisos
  T.llega("1m|4|102|a|1429", "Joel Mar")
  REVISA(#T.avisos == n, "el mismo lobo puso dos tarjetas en 5 min")
  T.llega("1m|5|102|a|1436", "Karla Sol")
  REVISA(#T.avisos == n, "salió la tarjeta de alguien de otra zona")
  if a then a.accion.alClic() end
  REVISA(T.susurros[1] and T.susurros[1][1]:find("Joel", 1, true), "«Susurrar» de la tarjeta no abre el chat")
end)

PASO("G6: escribirlo en tu chat no lo manda", function()
  local abiertos, mandados = {}, 0
  local cf, sm, cm = ChatFrameUtil, SendChatMessage, C_ChatInfo.SendChatMessage
  ChatFrameUtil = { OpenChat = function(t) abiertos[#abiertos + 1] = t end }
  SendChatMessage = function() mandados = mandados + 1 end
  C_ChatInfo.SendChatMessage = SendChatMessage
  Cc.Abrir(101)
  REVISA(Cc.AnunciarChat(), "no lo escribió en el chat")
  REVISA(abiertos[1] and abiertos[1]:find("Colmillos del Risco", 1, true), "el texto no dice la misión: " .. tostring(abiertos[1]))
  REVISA(mandados == 0, "lo mandó solo al chat")
  ChatFrameUtil, SendChatMessage, C_ChatInfo.SendChatMessage = cf, sm, cm
  Cc.Cerrar()
end)

PASO("en una pelea la ventana espera", function()
  Cc.Olvidar()
  local ic = InCombatLockdown
  local peleando = true
  InCombatLockdown = function() return peleando end
  REVISA(Cc.Abrir(102) == false, "se abrió en una pelea")
  REVISA(not (Cc.Ventana() and Cc.Ventana():IsShown()), "la ventana se ve en una pelea")
  peleando = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(5)
  REVISA(Cc.Ventana() and Cc.Ventana():IsShown() and Cc.Mision() == 102, "al terminar la pelea no se abrió")
  InCombatLockdown = ic
  Cc.Cerrar()
end)

-- Los textos del pie en un idioma, de sus traducciones de verdad (textos/<idioma>/Alfa_1.7.0-grupos.json).
local function delIdioma(loc, clave)
  local f = io.open("textos/" .. loc .. "/Alfa_1.7.0-grupos.json", "rb")
  if not f then return nil end
  local t = f:read("*a")
  f:close()
  local a, b = t:find('"' .. clave .. '": "', 1, true)
  return b and t:match('^([^"]*)"', b + 1) or nil
end
PASO("el pie no se encima: con la cuenta corriendo, en español, alemán, ruso y los demás", function()
  local CLAVES = { "Buscar otra vez", "Buscar otra vez (%d s)", "Dejar de buscar", "Anunciar" }
  local L = MN.L
  local antes = {}
  for _, c in ipairs(CLAVES) do antes[c] = rawget(L, c) end
  local puestos = 0
  for _, loc in ipairs({ "esMX", "deDE", "ruRU", "frFR", "ptBR", "koKR", "zhCN", "zhTW" }) do
    for _, c in ipairs(CLAVES) do
      local t = loc == "esMX" and c or delIdioma(loc, c)
      if REVISA(t, loc .. ": falta la traducción de «" .. c .. "»") then rawset(L, c, t) puestos = puestos + 1 end
    end
    Bu.Olvidar()
    Cc.Olvidar()
    Cc.Abrir(101)
    local v = Cc.Ventana()
    v.Dejar:SetTexto(L["Dejar de buscar"])
    v.Anunciar:SetTexto(L["Anunciar"])
    local lugar
    -- 30, 29... 9 y al acabar la cuenta: el de en medio no se mueve ni se encima.
    for _, s in ipairs({ 0, 1, 2, 21, 8 }) do
      NOW = NOW + s
      Cc.Pintar()
      local pie = { { "Anunciar", v.Anunciar }, { "Dejar", v.Dejar }, { "Buscar", v.Buscar } }
      for i = 1, #pie do
        local b = pie[i][2]
        REVISA(b:GetLeft() >= v:GetLeft() + 8 and b:GetRight() <= v:GetRight() - 8, loc .. ": «" .. pie[i][1] .. "» se sale de la ventana")
        REVISA(b.Texto:GetStringWidth() <= b:GetWidth() - 8, loc .. ": el texto de «" .. pie[i][1] .. "» no cabe en su botón: " .. tostring(b.Texto:GetText()))
        local sig = pie[i + 1] and pie[i + 1][2]
        if sig then
          REVISA(b:GetRight() <= sig:GetLeft() - 4, ("%s: «%s» se encima %d px con «%s» (cuenta en %d s)"):format(loc, tostring(b.Texto:GetText()),
            math.ceil(b:GetRight() - sig:GetLeft()), tostring(sig.Texto:GetText()), Bu.Espera()))
        end
      end
      lugar = lugar or v.Dejar:GetLeft()
      REVISA(math.abs(v.Dejar:GetLeft() - lugar) < 0.5, loc .. ": el pie brinca cuando baja la cuenta")
    end
    Cc.Cerrar()
  end
  REVISA(puestos == 32, "no se probaron los 8 idiomas: " .. puestos .. " textos")
  for _, c in ipairs(CLAVES) do rawset(L, c, antes[c]) end
  local v = Cc.Ventana()
  v.Dejar:SetTexto(L["Dejar de buscar"])
  v.Anunciar:SetTexto(L["Anunciar"])
end)

PASO("lo que compartes: dice qué sale al contestar", function()
  local t = MN.LoQueCompartes.Texto()
  REVISA(t:find("tu avance, tu nivel, tu zona y tu idioma en una misión", 1, true), "no dice lo de la respuesta: " .. t)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
