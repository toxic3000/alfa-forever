-- banco: BANCO_FIEL=1
-- banco: BANCO_ESCALA=1
-- Prueba de la 1.9.1 (Toxic, 24/12: «hice una misión y la tuve que quitar de Planes manualmente; además en los motivos no
-- sale que ya se había hecho»). La guía «desbloquear» terminada solo se iba si había otra a la cual volver.
PRUEBA_AREA("1.9.1 misión terminada")
InCombatLockdown = function() return false end
dofile("tools/banco/ruta170.lua")
local T = R170
T.hechas[642] = true
T.Poner({ 1275, 303 })
local N = T.Entrar()
local M, K = T.Ru, T.K
local G, Pl, Rz, EC = M.Guia, M.Planes, M.Rechazos, M.EnCurso
local DES = "mis-rutas/desbloquear"
local function luego() RUN_TIMERS(3) T.Correr() RUN_TIMERS(3) end
local function toma(q) T.log[q] = false FIRE_EVENT("QUEST_ACCEPTED", q) FIRE_EVENT("QUEST_LOG_UPDATE") luego() end
local function entrega(q)
  T.log[q], T.hechas[q] = nil, true
  FIRE_EVENT("QUEST_REMOVED", q) FIRE_EVENT("QUEST_TURNED_IN", q, 100, 0) FIRE_EVENT("QUEST_LOG_UPDATE")
  luego()
end
local function limpiar()
  if Pl.Activo() then Pl.Dejar() end
  for _ = 1, #G.Pestanas() do G.CerrarPestana(1, true) end
  M.Personaje().vuelta = nil
  luego()
end
local function pestanas() local t = {} for _, x in ipairs((G.Pestanas())) do t[#t + 1] = x.id end return table.concat(t, ",") end
local function rechazos() local n = 0 for _ in pairs(M.Personaje().rechazos and M.Personaje().rechazos.q or {}) do n = n + 1 end return n end

PASO("1. sin otra guía: al entregarla se quita sola", function()
  limpiar()
  Rz.Olvidar()
  M.Previas.Plan(690)
  luego()
  REVISA(pestanas():find(DES, 1, true), "la escena no abrió la guía: " .. pestanas())
  toma(690)
  entrega(690)
  REVISA(not pestanas():find(DES, 1, true), "terminada y sigue en Planes: " .. pestanas())
  REVISA(rechazos() == 0 and Rz.Cuenta(7) == 0, "quedó como si la hubieras rechazado")
end)

PASO("2. con otra guía: vuelve a ella, y ni la guía ni su plan se quedan", function()
  limpiar()
  G.Abrir("a/humano/4")
  luego()
  M.Previas.Plan(653)
  luego()
  REVISA(Pl.Activo() and Pl.Activo().mision == 653, "la escena no armó el plan")
  for _, q in ipairs({ 651, 652, 653 }) do toma(q) entrega(q) end
  luego()
  local a = G.Actual()
  REVISA(a and a.id == "a/humano/4", "no volvió a tu guía: " .. tostring(a and a.id))
  REVISA(pestanas() == "a/humano/4", "quedaron: " .. pestanas())
  REVISA(Pl.Activo() == nil, "su plan terminado sigue en «Ahora sigues»")
end)

PASO("3. lo terminado y lo que quitaste no salen en espera; lo tuyo, sí", function()
  local alfa, tuyo
  for _, p in ipairs(Pl.Lista()) do if p.mision == 653 then alfa = p end end
  REVISA(alfa and Pl.Terminado(alfa), "el plan de Alfa no se da por terminado")
  tuyo = Pl.Nuevo("Mi plan", { { tipo = "nota", texto = "algo" } })
  Pl.MarcarHecha(tuyo, tuyo.metas[1], true)
  REVISA(not Pl.Terminado(tuyo), "tu plan se esconde solo")
  -- (aunque lleve una mazmorra, o venga de una plantilla que copiaste)
  local otro = Pl.Nuevo("Mi noche", { { tipo = "nota", texto = "algo", mazmorra = "scarlet-monastery" } }, "mazmorra")
  otro.copia = true
  Pl.MarcarHecha(otro, otro.metas[1], true)
  REVISA(not Pl.Terminado(otro), "tu copia se esconde sola")
end)

PASO("4. quitar algo ya terminado no es un rechazo", function()
  limpiar()
  Rz.Olvidar()
  local antes = Rz.Cuenta(7)
  N.Emitir("SHOW_OPTIONS", "planes")
  luego()
  local salio = Rz.AlQuitar({ tipo = "guia", id = DES }, { familia = "mision", clave = 690, hecha = true, dueno = M.PlanesUI.secAhora, deshacer = function() end })
  REVISA(salio, "no dejó deshacer")
  REVISA(Rz.Cuenta(7) == antes and rechazos() == 0, "se contó como rechazo")
  REVISA(M.RechazosUI.menu[1].texto == "Ya lo habías terminado", "no lo dice")
  K.CerrarMenu()
end)

PASO("5. «Ya lo hice» está entre los motivos y no enseña nada de las parecidas", function()
  Rz.Olvidar()
  Rz.AlQuitar({ tipo = "guia", id = DES }, { familia = "mision", clave = 303, dueno = M.PlanesUI.secAhora, deshacer = function() end })
  local hay
  for _, o in ipairs(M.RechazosUI.menu or {}) do if o.texto == "Ya lo hice" then hay = o.valor end end
  if not REVISA(hay, "falta el motivo «Ya lo hice»") then return end
  local m = rawget(_G, "AlfaKitMenu")
  m.alElegir(hay)
  K.CerrarMenu()
  REVISA(Rz.Razon("mision") == nil, "le puso razón a todas las misiones")
  REVISA(Rz.Cuenta(7) == 0, "contó como rechazo")
  REVISA(Rz.Quitada("mision", 303), "la vuelve a ofrecer")
end)

PASO("6. «Dejar de seguirlo» es una pausa: se queda en espera", function()
  Rz.Olvidar()
  limpiar()
  M.Previas.Plan(1398)
  luego()
  local pl = Pl.Activo()
  if not REVISA(pl and pl.mision == 1398, "la escena no armó el plan") then return end
  EC.Quitar({ tipo = "plan", id = pl.id, nombre = pl.nombre }, { pausa = true })
  luego()
  K.CerrarMenu()
  REVISA(Pl.Activo() == nil and Pl.De(pl.id), "no se pausó")
  REVISA(not Rz.Quitada("mision", 1398), "pausar cuenta como «ya no lo quiero»: se esconde")
end)

PASO("7. la terminada que estaba en espera también se va, sin mover la tuya", function()
  limpiar()
  M.Previas.Plan(206)
  luego()
  G.Abrir("a/humano/4")
  luego()
  REVISA(pestanas():find(DES, 1, true), "la escena no dejó la guía en espera: " .. pestanas())
  for _, q in ipairs({ 207, 205, 206 }) do toma(q) entrega(q) end
  REVISA(not pestanas():find(DES, 1, true), "se quedó en espera: " .. pestanas())
  REVISA(G.Actual() and G.Actual().id == "a/humano/4", "movió tu guía")
end)

PASO("8. «Quitar los planes que no sigo» no deja que la quitada regrese sola", function()
  limpiar()
  G.Abrir("a/humano/4")
  luego()
  M.Previas.Plan(609)
  luego()
  REVISA(M.Personaje().vuelta == "a/humano/4", "la escena no anotó la de antes")
  EC.QuitarOtras(true)
  K.CerrarMenu()
  REVISA(M.Personaje().vuelta == nil, "la que quitaste volvería sola")
  EC.Deshacer()
  REVISA(M.Personaje().vuelta == "a/humano/4", "«Deshacer» no la regresa")
end)
PRUEBA_FIN()
