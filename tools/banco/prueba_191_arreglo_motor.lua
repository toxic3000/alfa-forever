-- banco: BANCO_FIEL=1
-- banco: BANCO_ORDEN_JUEGO=1
-- Prueba de la 1.9.1 (arreglos de los huecos, motor de rutas). Un guerrero de la Alianza de nivel 36, 14/12 (sin fiesta):
--   * lo que los datos ponen en una fiesta del año (el regalo 8767) no se ofrece fuera de ella; durante la fiesta, sí
--   * la que solo se toma con otra en tu registro (1714, con la 1712) no entra a la ruta sola, y Alfa dice cuál falta
--   * /alfa historias abre las que Lya te guarda y /alfa forever, las de Forever; cada texto promete el suyo
PRUEBA_AREA("1.9.1 arreglos: motor de rutas")
dofile("tools/banco/ruta170.lua")
local T = R170
local ensenadas = {} -- (lo que cada módulo le enseña a Lya al conectar)
do
  local orig = AlfaLya.Ensenar
  AlfaLya.Ensenar = function(p) if type(p) == "table" and p.id then ensenadas[p.id] = p end return orig(p) end
end
local N = T.Entrar()
local Ru, AD = T.Ru, AlfaDatos
local D, I, Fi = Ru.Disp, Ru.Indice, Ru.Fiesta
T.Correr()
local REGALO, ESENCIA, CICLON = 8767, 1714, 1712

local function tramoClase()
  local listo
  I.Pedir(function() listo = true end)
  T.Correr(function() return listo end)
  local ruta = Ru.NuevaRuta("Clase", { { rama = "clase", cantidad = 4 } })
  local plan
  Ru.Plan.Armar(ruta, function(p) plan = p end)
  T.Correr(function() return plan end)
  T.Correr()
  local pt = plan and plan.tramos[ruta.tramos[1].uid]
  REVISA(pt, "no armó el tramo de clase")
  local en = {}
  for _, q in ipairs(pt and pt.quests or {}) do en[q] = true end
  print("PRUEBA: tramo de clase " .. table.concat(pt and pt.quests or {}, ","))
  return en, #(pt and pt.quests or {})
end

PASO("fuera de la fiesta, ninguna de sus misiones se ofrece", function()
  REVISA(#Fi.Hoy() == 0, "el banco está en una fiesta")
  D.Olvidar()
  local ok, motivo = D.Estado(REGALO)
  REVISA(not ok and motivo == "fiesta", "la 8767 sin fiesta: " .. tostring(ok) .. ", " .. tostring(motivo))
  REVISA(D.Desbloquear(REGALO).motivo == "fiesta", "Desbloquear la da por buena")
  REVISA(D.Bloqueo(REGALO) == Ru.L["Solo en una fiesta del año"], "no dice que es de una fiesta: " .. tostring(D.Bloqueo(REGALO)))
  local n, mal = 0, {}
  AD.Cada("misiones", function(q)
    if AD.FiestaDeMision(q) then
      n = n + 1
      if (D.Estado(q)) then mal[#mal + 1] = q end
    end
  end)
  REVISA(n > 50, "los datos traen " .. n .. " misiones de fiesta")
  REVISA(#mal == 0, #mal .. " de fiesta se ofrecen hoy: " .. table.concat(mal, ","))
end)

PASO("la ruta de clase no lleva el regalo ni la que pide otra en tu registro", function()
  local en, n = tramoClase()
  REVISA(n > 0, "el tramo de clase quedó vacío")
  REVISA(not en[REGALO], "manda por el regalo de invierno sin fiesta")
  REVISA(not en[ESENCIA], "manda por la 1714 sin la 1712 en el registro")
end)

PASO("la 1714: Desbloquear dice lo mismo que Estado, y con la 1712 en el registro ya se puede", function()
  D.Limpiar()
  local ok, motivo, info = D.Estado(ESENCIA)
  REVISA(not ok and motivo == "previas" and info.faltan[1] == CICLON, "Estado cambió")
  local des = D.Desbloquear(ESENCIA)
  REVISA(des.motivo == "previas" and des.info.faltan[1] == CICLON, "Desbloquear la da por buena: " .. tostring(des.motivo))
  local que, d = D.Faltan(ESENCIA)
  REVISA(que == "no" and d.texto == D.Texto("previas", { faltan = { CICLON } }), "no dice cuál falta: " .. tostring(que) .. ", " .. tostring(d.texto))
  T.log[CICLON] = false T.orden[#T.orden + 1] = CICLON
  FIRE_EVENT("QUEST_ACCEPTED", CICLON)
  D.Limpiar()
  des = D.Desbloquear(ESENCIA)
  REVISA(D.Estado(ESENCIA) and not des.motivo and des.cadena[1] == ESENCIA and #des.cadena == 1, "con la 1712 en el registro sigue cerrada")
  REVISA(D.Faltan(ESENCIA) == "ya", "Faltan no dice «ya»")
  T.Poner(T.REGISTRO)
  D.Limpiar()
end)

PASO("la que pide la misma ya entregada (insignias de Alterac) no se cierra", function()
  local C = N.Cliente
  local hecha = C.MisionHecha
  C.MisionHecha = function(q) return q == 7168 or hecha(q) end
  D.Olvidar()
  local r = D.Resolver(7169, { nivel = 60 })
  REVISA(r.ok and #r.cadena == 1 and r.cadena[1] == 7169, "la 7169 con la 7168 hecha: " .. tostring(r.motivo))
  local ok, motivo = D.Estado(7169, { nivel = 60 })
  REVISA(ok or motivo ~= "previas", "Estado pide una misión ya hecha")
  C.MisionHecha = hecha
  D.Olvidar()
end)

PASO("al contestar el calendario del juego, lo guardado se vuelve a mirar", function()
  local NINOS = 1468 -- (fiesta 201, sin fecha fija)
  local hoy = Fi.Hoy
  Fi.Hoy = function() return {} end
  D.Limpiar()
  REVISA(D.Faltan(NINOS) == "no" and D.Bloqueo(NINOS), "sin calendario no quedó cerrada: el paso no prueba nada")
  Fi.Hoy = function() return { { id = 201 } } end
  FIRE_EVENT("CALENDAR_UPDATE_EVENT_LIST")
  REVISA(not D.Bloqueo(NINOS) and D.Faltan(NINOS) ~= "no", "llegó el calendario y sigue «" .. tostring(D.Bloqueo(NINOS)) .. "»")
  Fi.Hoy = hoy
  D.Limpiar()
end)

PASO("durante la fiesta, sus misiones siguen saliendo", function()
  local hoy = Fi.Hoy
  Fi.Hoy = function() return hoy(12, 25) end
  D.Limpiar()
  REVISA(D.Estado(REGALO) == true, "la 8767 no sale en el Festival de Invierno")
  REVISA(not D.Desbloquear(REGALO).motivo, "Desbloquear la cierra en su fiesta")
  Fi.Hoy = function() return hoy(10, 25) end
  D.Limpiar()
  local ok, motivo = D.Estado(REGALO)
  REVISA(not ok and motivo == "fiesta", "la de invierno sale en Halloween")
  Fi.Hoy = hoy
  D.Limpiar()
end)

PASO("/alfa historias es de Lya y /alfa forever, de las historias de Forever", function()
  local function vista(n) local f = _G[n] return f and f:IsShown() and true or false end
  SlashCmdList.ALFA("historias")
  T.Correr()
  REVISA(vista("AlfaLyaHistorias") and not vista("AlfaHistoriasForever"), "/alfa historias no abrió solo las de Lya")
  if _G.AlfaLyaHistorias then _G.AlfaLyaHistorias:Hide() end
  SlashCmdList.ALFA("forever")
  T.Correr()
  REVISA(vista("AlfaHistoriasForever") and not vista("AlfaLyaHistorias"), "/alfa forever no abrió las de Forever")
  if _G.AlfaHistoriasForever then _G.AlfaHistoriasForever:Hide() end
  local ayuda = {}
  for _, c in ipairs(N.ListaDeComandos()) do ayuda[c.nombre] = c.ayuda end
  REVISA(ayuda.forever == Ru.L["las historias propias de Forever, con su avance y «Llévame»"], "sin su ayuda en /alfa comandos")
  local dicho = ensenadas["rutas.historias"] and ensenadas["rutas.historias"].respuesta
  print("PRUEBA: Lya responde " .. tostring(dicho))
  REVISA(dicho and dicho:find("/alfa forever", 1, true) and not dicho:find("/alfa historias", 1, true), "la respuesta de Lya promete otro comando")
end)
