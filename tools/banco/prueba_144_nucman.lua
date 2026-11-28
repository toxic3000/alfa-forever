-- Prueba de la 1.4.4: arreglos de la revisión de la 1.4.3, área «nucman»
-- (Núcleo, Bienvenida y La Jauría). Cada paso falla con el código de la 1.4.3
-- (tools/falla_antes.py) y pasa con el de ahora:
--   1. /alfa seguro no apagaba 7 ajustes nuevos de la 1.4.3 (tools/llegadas.py
--      contaba palabras de textos y comentarios viejos como si el ajuste existiera).
--   2. «Solo lo básico» apagaba el ajuste de Dos pantallas sin devolver la
--      pantalla (el mundo y la interfaz seguían movidos); y corría en combate.
--   3. «Busco mentor» de un lobo borraba a todos los demás que lo pedían.
--   4. Un encargo nuevo con la lista llena borraba todos los encargos vigentes.
--   5. Encargos sin freno: el mismo lobo repintaba y avisaba una y otra vez,
--      y en combate se buscaba en tus recetas.
--   6. «Volver como estaban» tras una migración restauraba otro respaldo si
--      se hacía uno nuevo con la lista llena.
--   7. «Lo que me perdí» juntaba en uno todos los «Listo» sin origen.
--   menor: «Diez compañeros de caza» contaba a quien solo tenía una nota.
PRUEBA_AREA("1.4.4 nucman")
function IsInGuild() return true end
function GetNumGuildMembers() return 0 end
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
if N.Entrando then N.Entrando = function() return false end end
local MN = NS_OF("Alfa_Manada")
local Bv = NS_OF("Alfa_Bienvenida")
local R, U = MN.Red, MN.U

local function con(t, campos, fn)
  local antes = {}
  for k, v in pairs(campos) do antes[k] = { v = rawget(t, k) } rawset(t, k, v) end
  local ok, e = pcall(fn)
  for k, a in pairs(antes) do rawset(t, k, a.v) end
  if not ok then error(e) end
end

-- La Red y los avisos (como prueba_143_manada).
local salidos, avisos = {}, {}
local function conRed(fn)
  R.Escuchar()
  local via, envio, av = R.Via, C_ChatInfo.SendAddonMessage, K.Aviso
  R.Via = function() return "hermandad" end
  C_ChatInfo.SendAddonMessage = function(_, t, c, d) salidos[#salidos + 1] = { (t:gsub("|~[HA]$", ""):gsub("|%^%d+$", "")), c, d } end
  K.Aviso = function(o) avisos[#avisos + 1] = o return {} end
  local ok, e = pcall(fn)
  R.Via, C_ChatInfo.SendAddonMessage, K.Aviso = via, envio, av
  if not ok then error(e) end
end
local function vaciarCola() for _ = 1, 60 do FIRE(R.motor, "OnUpdate", 0.2) end end
local function llega(texto, quien, canal) FIRE_EVENT("CHAT_MSG_ADDON", "AlfaManada", texto .. "|~H", canal or "GUILD", quien) end
local function cuantosAvisos(trozo)
  local n = 0
  for _, o in ipairs(avisos) do
    if tostring(o.titulo or ""):find(trozo, 1, true) or tostring(o.texto or ""):find(trozo, 1, true) then n = n + 1 end
  end
  return n
end
local function limpiar() salidos, avisos = {}, {} end
local function sinMemoria() local d = U.AvisosDados and U.AvisosDados() if d then for k in pairs(d) do d[k] = nil end end end

PASO("1. /alfa seguro apaga lo nuevo de la 1.4.3", function()
  local nuevos = { "manada.encargos", "inicio.montura", "lya.animo", "lya.descanso", "lya.jefes", "lya.logros", "nucleo.voz" }
  for _, r in ipairs(nuevos) do
    REVISA(N.LlegoEn(r) == "1.4.3", "Ajustes no dice que " .. r .. " llegó en la 1.4.3 (dice " .. tostring(N.LlegoEn(r)) .. ")")
  end
  -- Lo de antes no pasa a la 1.4.3 por error.
  for _, r in ipairs({ "manada.logros", "combate.jefes", "nav.arrow" }) do
    REVISA(N.LlegoEn(r) ~= "1.4.3", r .. " no es de la 1.4.3 y /alfa seguro lo apagaría")
  end
  -- El jugador de la 1.4.3 escribe /alfa seguro con todo prendido.
  local v = N.version
  N.version = "1.4.3"
  if N.EnModoSeguro() then N.Seguro(false) end
  for _, r in ipairs(nuevos) do A.Set(r, true) end
  N.Seguro(true)
  local siguen = {}
  for _, r in ipairs(nuevos) do if A.Get(r) == true then siguen[#siguen + 1] = r end end
  REVISA(#siguen == 0, "/alfa seguro dejó prendido lo nuevo: " .. table.concat(siguen, ", "))
  N.Seguro(false)
  REVISA(A.Get("lya.animo") == true, "/alfa seguro otra vez no devolvió lo que apagó")
  A.Set("nucleo.voz", false)
  N.version = v
end)

PASO("2. «Solo lo básico» con Dos pantallas puesto", function()
  local Es = Bv.Escritorio
  local Esc = rawget(_G, "AlfaEscritorio")
  REVISA(Es and Esc, "no hay Dos pantallas")
  if not (Es and Esc) then return end
  Es.Encender()
  RUN_TIMERS(2)
  REVISA(Esc.Activo(), "Dos pantallas no se puso para la prueba")
  N.SoloLoBasico()
  RUN_TIMERS(2)
  -- Lo que ve el jugador: o se quedan las dos pantallas (con su ajuste), o se
  -- fueron de verdad. Nunca el ajuste apagado con el mundo todavía movido.
  REVISA((A.Get("pantallas.activo") == true) == (Esc.Activo() == true),
    "«Solo lo básico» apagó Dos pantallas en Ajustes pero el mundo y la interfaz siguen movidos")
  if N.PuedeDeshacer() then N.Deshacer() end
  Es.Apagar(true)
  RUN_TIMERS(2)
  -- En combate espera a que termine la pelea.
  A.Set("lya.avisos", true)
  con(_G, { InCombatLockdown = function() return true end }, function()
    N.SoloLoBasico()
  end)
  REVISA(A.Get("lya.avisos") == true, "«Solo lo básico» cambió los ajustes en plena pelea")
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  RUN_TIMERS(2)
  REVISA(A.Get("lya.avisos") == false, "«Solo lo básico» no se hizo al terminar la pelea")
  if N.PuedeDeshacer() then N.Deshacer() end
  A.Set("lya.avisos", true)
end)

PASO("3. «Busco mentor» de dos lobos: se ven los dos", function()
  local Me = MN.Mentor
  sinMemoria()
  A.Set("manada.mentorAyudo", true)
  conRed(function()
    limpiar()
    con(_G, { UnitLevel = function() return 60 end }, function()
      llega("1a|q|14", "Lobato Uno")
      TIEMPO(2)
      llega("1a|q|15", "Lobato Dos")
    end)
  end)
  REVISA(#Me.Piden() == 2, "un «Busco mentor» nuevo borró a los demás que lo pedían (quedan " .. #Me.Piden() .. ")")
  A.Set("manada.mentorAyudo", false)
end)

PASO("4 y 5. encargos: la lista llena, el freno y el combate", function()
  local En = MN.Encargos
  sinMemoria()
  local com = N.Datos("comercio")
  com.recetas = { ["Lobato-Forever"] = { nombre = "Lobato", rk = "Forever", r = { [3915] = { o = 2580, n = "Capa de lino" } } } }
  conRed(function()
    limpiar()
    for i = 1, 31 do llega("1e|?|" .. i .. "|botas", "Lobo" .. string.char(64 + math.ceil(i / 26)) .. string.char(64 + (i - 1) % 26 + 1)) end
    REVISA(#En.Pedidos() >= 30, "con la lista llena, un encargo nuevo borró todos los vigentes (quedan " .. #En.Pedidos() .. ")")
    -- El mismo lobo, muchas veces seguidas: una sola búsqueda y una sola tarjeta.
    TIEMPO(10)
    limpiar()
    local mios, orig = 0, En.Mios
    En.Mios = function(...) mios = mios + 1 return orig(...) end
    local v0 = En.version
    for i = 1, 10 do llega("1e|?|" .. (40 + i) .. "|capa", "Pesado Lobo") end
    REVISA(mios <= 1, "el mismo lobo te hizo buscar en tus recetas " .. mios .. " veces seguidas")
    REVISA(En.version - v0 <= 1, "el mismo lobo repintó la página " .. (En.version - v0) .. " veces seguidas")
    TIEMPO(6)
    llega("1e|?|60|capa de lino", "Pesado Lobo")
    REVISA(cuantosAvisos("Pesado Lobo busca") <= 1, "el mismo lobo te sacó " .. cuantosAvisos("Pesado Lobo busca") .. " tarjetas en un minuto")
    -- En combate no se busca nada: se contesta al terminar.
    mios = 0
    con(_G, { InCombatLockdown = function() return true end }, function()
      llega("1e|?|70|capa", "Lobo Pelea")
    end)
    REVISA(mios == 0, "en plena pelea buscó en tus recetas un encargo de otro")
    FIRE_EVENT("PLAYER_REGEN_ENABLED")
    REVISA(mios == 1, "el encargo que llegó en la pelea no se vio al terminar")
    En.Mios = orig
  end)
end)

PASO("6. «Volver como estaban» restaura el respaldo de la migración", function()
  local Rs = Bv.Respaldos
  for _ = 1, 3 do N.Respaldar("manual") end -- la lista ya está llena
  local okR, mig = N.Respaldar("migracion")
  REVISA(okR, "no se pudo respaldar")
  local avisoMig
  local av, dlg, rest = K.Aviso, K.Dialogo, N.RestaurarRespaldo
  K.Aviso = function(o) if o.accion and o.accion.texto == "Volver como estaban" then avisoMig = o end return {} end
  Rs.AlMigrar(mig)
  K.Aviso = av
  REVISA(avisoMig, "no salió el aviso de la migración")
  -- El jugador sigue jugando: se hacen más respaldos (la lista se llena y corre).
  N.Respaldar("manual")
  local restaurado
  K.Dialogo = function(o) if o.alAceptar then o.alAceptar() end return {} end
  N.RestaurarRespaldo = function(i, o) restaurado = N.Respaldos()[tonumber(i) or 0] return false end
  K.Aviso = function() return {} end
  if avisoMig then avisoMig.accion.alClic() end
  K.Aviso, K.Dialogo, N.RestaurarRespaldo = av, dlg, rest
  local sigue = false
  for _, x in ipairs(N.Respaldos()) do if x == mig then sigue = true end end
  REVISA((sigue and restaurado == mig) or (not sigue and restaurado == nil),
    "«Volver como estaban» restauró otro respaldo, no el de antes de la migración")
end)

PASO("7. «Lo que me perdí» guarda cada «Listo» distinto", function()
  N.OlvidarPerdidos()
  N.Perdido({ titulo = "Listo", texto = "Tus bolsas quedaron ordenadas." })
  N.Perdido({ titulo = "Listo", texto = "Reparé tu equipo." })
  REVISA(#N.Perdidos() == 2, "dos «Listo» distintos se juntaron en uno en «Lo que me perdí»")
  -- Con el mismo origen sí es el mismo aviso puesto al día (1.4.3).
  N.OlvidarPerdidos()
  N.Perdido({ titulo = "Sigue la cadena", texto = "Te faltan 4 de 5.", origen = "ruta" })
  N.Perdido({ titulo = "Sigue la cadena", texto = "Te faltan 3 de 5.", origen = "ruta" })
  REVISA(#N.Perdidos() == 1, "el mismo aviso puesto al día salió dos veces")
  N.OlvidarPerdidos()
end)

PASO("menor: «Diez compañeros de caza» cuenta solo a quien cazó contigo", function()
  local Cp, Hz = MN.Companeros, MN.Hazanas
  for i = 1, 12 do Cp.Nota("Nota" .. string.char(64 + i), "buen tanque") end
  Hz.Revisar()
  local hecha
  for _, h in ipairs(Hz.Lista()) do if h.clave == "companeros" then hecha = h.hecha end end
  REVISA(not hecha, "«Diez compañeros de caza» se ganó con gente a la que solo le dejaste una nota")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
