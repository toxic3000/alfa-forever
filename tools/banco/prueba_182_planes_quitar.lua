-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2: planes que no se tiran (mejora 8).
--
-- Toxic, del 12 al 18/12: en Planes tocó «Ya no lo quiero» 5 veces y «Quitar» 2; el aviso «Plan quitado» se fue solo
-- 2 de 2. Ahora quitar no avisa; la primera vez de cada clase Alfa pregunta UNA vez por qué (se puede saltar) y deja
-- de ofrecer los parecidos. El caso: su guerrero de la Alianza, nivel 37, en Arathi (ruta170.lua).
--   Q1  quitar desde Planes («Ya no lo quiero») no avisa y pregunta por qué, con «Deshacer» y «Mejor no digo»
--   Q2  «Está lejos»: «Para ti» ya no ofrece misiones más lejos que eso
--   Q3  quitar otra de la misma clase no avisa; 1.9.1 (30 y 31): sale otra vez la pregunta, con su «Deshacer» (antes,
--       la segunda se quedaba sin él)
--   Q4  «Deshacer» en la pregunta te devuelve el plan; «Ya no me interesa» quita esa clase de Planes y de «Para ti»
--   Q5  en pelea no pregunta (y se pregunta la próxima vez)
--   Q6  a los 30 días todo vuelve a ofrecerse
--   Q7  KPI: la cuenta de lo de Alfa que quitas (la base de la primera semana), y lo guardado es chico
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.2 planes que no se tiran")
local N = R170.Entrar()
local K = N.Kit
local Ru = R170.Ru
local Pt, EC, Pl, Rz = Ru.ParaTi, Ru.EnCurso, Ru.Planes, Ru.Rechazos
local fmt = string.format

local dichos = {}
local avisoOrig = K.Aviso
K.Aviso = function(o) dichos[#dichos + 1] = o return avisoOrig(o) end
local function avisoDeQuitar()
  for _, o in ipairs(dichos) do
    if type(o) == "table" and (o.titulo == "Plan quitado" or o.titulo == "Dejaste de seguir tu plan") then return o end
  end
  return nil
end
local function menuAbierto()
  local m = rawget(_G, "AlfaKitMenu")
  return m and m:IsShown() and m or nil
end
local function textosMenu()
  local out = {}
  for _, o in ipairs((Ru.RechazosUI and Ru.RechazosUI.menu) or {}) do if o.texto then out[#out + 1] = o.texto end end
  return table.concat(out, " | ")
end
local function elegir(v)
  local m = rawget(_G, "AlfaKitMenu")
  local fn = m and m.alElegir
  K.CerrarMenu()
  if fn then fn(v) end
end
local function listo() return Pt and Pt.Estado() == "listo" end
local function abrirPlanes()
  N.Emitir("SHOW_OPTIONS", "planes")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
end
local function tarjeta(pred)
  local ui = Ru.PlanesUI
  for _, c in ipairs(ui and ui.ahora and ui.ahora.pool or {}) do
    if c:IsShown() and c.alfaDatos and pred(c.alfaDatos) then return c end
  end
  return nil
end
local function seguirMision(i)
  local f = (Pt.Lista("nivel") or {})[i or 1]
  if f and f.tipo ~= "mazmorra" then Pt.Ir(f) end
  R170.Correr()
  RUN_TIMERS(3)
  return f
end
local function misionesLejos(umbral)
  local n = 0
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas" }) do
    for _, f in ipairs(Pt.Lista(filtro) or {}) do
      if (f.tipo == "mision" or f.tipo == "cadena") and f.seg and f.seg > umbral then n = n + 1 end
    end
  end
  return n
end

PASO("Q1: quitar desde Planes no avisa y pregunta por qué", function()
  REVISA(type(Rz) == "table" and Rz.Ofrece and Rz.AlQuitar, "no existe la cuenta de lo que quitas (Rechazos.lua)")
  if Rz then Rz.Olvidar() end
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  REVISA(listo(), "«Para ti» no terminó: " .. tostring(Pt.Estado()))
  local f = seguirMision(1)
  REVISA(f, "«Para ti» no trae misiones")
  abrirPlanes()
  local c = tarjeta(function(d) return d.alfaIt and d.alfaIt.plan end)
  REVISA(c and c.Tercera and c.Tercera:IsShown(), "Planes no enseña «Ya no lo quiero» en tu plan para llegar a la misión")
  if not (c and c.Tercera) then return end
  REVISA(Rz.Familia(c.alfaDatos.alfaIt) == "mision", "el plan de llegar a una misión no es de la clase «mision»")
  dichos = {}
  c.Tercera:Click("LeftButton")
  RUN_TIMERS(2)
  REVISA(avisoDeQuitar() == nil, "quitar todavía avisa «" .. tostring(avisoDeQuitar() and avisoDeQuitar().titulo) .. "»")
  REVISA(menuAbierto(), "no preguntó por qué lo quitaste")
  local t = textosMenu()
  print("PREGUNTA " .. t)
  for _, x in ipairs({ "¿Por qué lo quitaste?", "Está lejos", "Es difícil", "Ya no me interesa", "Deshacer", "Mejor no digo" }) do
    REVISA(t:find(x, 1, true), "a la pregunta le falta «" .. x .. "»")
  end
end)

local UMBRAL
PASO("Q2: «Está lejos»: «Para ti» ya no ofrece misiones más lejos", function()
  local antes = misionesLejos(Rz.CERCA)
  elegir("lejos")
  REVISA(Rz.Razon("mision") == "lejos", "no quedó «lejos»: " .. tostring(Rz.Razon("mision")))
  local x = Ru.Personaje().rechazos.f.mision
  UMBRAL = math.max(Rz.CERCA, (x and x.s) or Rz.LEJOS)
  print(fmt("LEJOS lo que quitaste estaba a %s s", tostring(x and x.s)))
  local despues = misionesLejos(UMBRAL)
  print(fmt("MEDIDA LEJOS umbral %d s: %d misiones más lejos antes, %d después", UMBRAL, antes, despues))
  REVISA(despues == 0, despues .. " misiones más lejos que lo que quitaste siguen en «Para ti»")
  REVISA(#(Pt.Lista("nivel") or {}) > 0, "«Subir de nivel» se quedó vacío")
end)

PASO("Q3: otra de la misma clase no avisa y trae su «Deshacer»", function()
  local f = seguirMision(1)
  abrirPlanes()
  local c = tarjeta(function(d) return d.alfaIt and d.alfaIt.plan end)
  REVISA(f and c and c.Tercera, "no hay otra misión que quitar")
  if not (c and c.Tercera) then return end
  dichos = {}
  c.Tercera:Click("LeftButton")
  RUN_TIMERS(2)
  REVISA(avisoDeQuitar() == nil, "quitar la segunda avisó")
  REVISA(menuAbierto() and textosMenu():find("Deshacer", 1, true), "la segunda se quedó sin «Deshacer»")
  K.CerrarMenu()
  REVISA(Rz.Razon("mision") == "lejos", "saltar la segunda pregunta borró lo que dijiste antes")
  REVISA(Rz.Cuenta(7) == 2, "la cuenta de quitados dice " .. tostring(Rz.Cuenta(7)) .. " (eran 2)")
end)

PASO("Q4: «Deshacer» te devuelve el plan; «Ya no me interesa» quita esa clase", function()
  -- (1.9.6: el Monasterio va por partes y la primera, la Armería, no tiene misiones que recoger: «Ir» solo pone la flecha a su
  -- entrada, sin plan. El plan lo arma la que sí tiene.)
  local d
  for _, f in ipairs(Pt.Lista("oro") or {}) do
    if f.tipo == "mazmorra" and not Pl.Activo() then
      d = f
      REVISA(Pt.Ir(d), "«Ir» no hizo nada en " .. tostring(d.key))
      R170.Correr()
      RUN_TIMERS(3)
    end
  end
  REVISA(d, "«Mazmorras y oro» no trae la mazmorra de tu nivel")
  if not d then return end
  local pl = Pl.Activo()
  REVISA(pl, "no quedó el plan de la mazmorra")
  abrirPlanes()
  local function suya(x) return x.tercera ~= nil and pl and x.titulo == pl.nombre end
  local c = tarjeta(suya)
  REVISA(c and c.Tercera and c.Tercera:IsShown(), "Planes no enseña «Dejar de seguir» en el plan de la mazmorra")
  if not (pl and c) then return end
  dichos = {}
  c.Tercera:Click("LeftButton")
  RUN_TIMERS(2)
  REVISA(avisoDeQuitar() == nil, "dejar de seguir avisó")
  REVISA(Pl.Activo() == nil, "no dejó de seguir el plan")
  REVISA(menuAbierto(), "no preguntó por qué (es otra clase: mazmorra)")
  elegir("deshacer")
  RUN_TIMERS(2)
  REVISA(Pl.Activo() and Pl.Activo().id == pl.id, "«Deshacer» no te devolvió el plan de la mazmorra")
  REVISA(Rz.Razon("mazmorra") == nil, "«Deshacer» dejó anotada la pregunta")
  REVISA(Rz.Cuenta(7) == 2, "«Deshacer» contó un quitado")
  -- y ahora sí: ya no me interesa
  abrirPlanes()
  c = tarjeta(suya)
  if c then c.Tercera:Click("LeftButton") end
  RUN_TIMERS(2)
  REVISA(menuAbierto(), "no volvió a preguntar después de «Deshacer»")
  elegir("nointeresa")
  REVISA(Rz.Razon("mazmorra") == "nointeresa", "no quedó «Ya no me interesa»")
  for _, f in ipairs(Pt.Lista("oro") or {}) do REVISA(f.tipo ~= "mazmorra", "«Para ti» sigue ofreciendo mazmorras") end
  for _, p in ipairs(Pl.Ofrecidas()) do REVISA(p.clave ~= "mazmorra", "Planes sigue ofreciendo «Preparar la mazmorra»") end
  REVISA(Pl.Ofrece({ clave = "montura" }), "se dejó de ofrecer otra clase (montura)")
end)

PASO("Q5: en pelea no pregunta (y se pregunta la próxima vez)", function()
  Rz.Olvidar()
  seguirMision(1)
  local it
  for _, x in ipairs(EC.Lista()) do if x.plan or x.tipo == "plan" then it = x end end
  REVISA(it, "no hay plan que quitar")
  if not it then return end
  local cl = InCombatLockdown
  InCombatLockdown = function() return true end
  dichos = {}
  EC.Quitar(it, { dueno = Ru.PlanesUI.secAhora })
  RUN_TIMERS(1)
  InCombatLockdown = cl
  REVISA(not menuAbierto(), "en pelea abrió la pregunta")
  REVISA(avisoDeQuitar() == nil, "en pelea avisó")
  REVISA(Rz.Razon(Rz.Familia(it) or "mision") == nil, "en pelea se dio por preguntado")
end)

PASO("Q6: a los 30 días todo vuelve a ofrecerse", function()
  Rz.Olvidar()
  local p = Ru.Personaje()
  p.rechazos = { f = { mazmorra = { r = "nointeresa", t = time() } }, n = {} }
  REVISA(not Rz.Ofrece({ familia = "mazmorra" }), "«Ya no me interesa» no quitó las mazmorras")
  local t0 = time
  time = function(x) if x then return t0(x) end return t0() + 31 * 86400 end
  local vuelve = Rz.Ofrece({ familia = "mazmorra" })
  time = t0
  REVISA(vuelve, "a los 31 días la mazmorra sigue sin ofrecerse")
end)

PASO("Q7: KPI y lo guardado es chico", function()
  Rz.Olvidar()
  local p = Ru.Personaje()
  -- 40 días quitando uno de cada clase
  local d0 = date
  local dia = 0
  date = function(f, t) if f == "%Y%m%d" and not t then return fmt("2026%02d%02d", 11 + math.floor(dia / 30), 1 + dia % 30) end return d0(f, t) end
  for i = 1, 40 do
    dia = i
    Rz.AlQuitar({ tipo = "guia", id = "mis-rutas/recoger" }, {})
  end
  date = d0
  K.CerrarMenu()
  local nd, nf = 0, 0
  for _ in pairs(p.rechazos.n) do nd = nd + 1 end
  for _ in pairs(p.rechazos.f) do nf = nf + 1 end
  print(fmt("MEDIDA GUARDADO %d días de cuenta, %d clases", nd, nf))
  REVISA(nd <= Rz.CUENTA_DIAS, "la cuenta guardó " .. nd .. " días")
  REVISA(nf <= 9, "se guardaron " .. nf .. " clases")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
