-- Prueba de la 1.9.1 (huecos): la ayuda de rotación con la sugerencia del juego, y el asistente de Curación con clics.
--   Rotación: el ícono grande es lo que dice el juego; a su derecha, primero lo listo, luego lo que espera recurso y luego lo que
--   recarga (lo que antes sale). Al quedarse sin sugerencia o terminar la pelea, no queda nada a la vista.
--   Asistente: elegir preajuste deja seguir; en los marcos de ejemplo cada clic (y Mayús) dice qué lanzaría; «Listo» los guarda y quita la prueba.
PRUEBA_AREA("1.9.1 hueco: rotacion y asistente")
JUGADOR({ clase = "PRIEST", nivel = 40, bando = "Alianza" })
local pelea = false
InCombatLockdown = function() return pelea end
UnitAffectingCombat = function(u) return u == "player" and pelea end
local NOMBRES = { [585] = "Castigo", [589] = "Palabra de las Sombras: dolor", [8092] = "Explosión mental", [14914] = "Fuego Sagrado", [2944] = "Peste devoradora",
  [2050] = "Sanar inferior", [2054] = "Sanar", [2061] = "Curación relámpago", [139] = "Renovar", [17] = "Palabra de poder: escudo", [527] = "Disipar magia" }
C_Spell.GetSpellName = function(id) return NOMBRES[id] end
C_Spell.GetSpellTexture = function(id) return NOMBRES[id] and 900000 + id or nil end
C_SpellBook = C_SpellBook or {}
C_SpellBook.IsSpellKnown = function(id) return NOMBRES[id] ~= nil end
local sugiere = 585
local usable = { [585] = true, [589] = true, [8092] = true, [14914] = true, [2944] = false }
local recarga = { [8092] = 6, [14914] = 3 } -- segundos que faltan
C_Spell.IsSpellUsable = function(id) return usable[id] == true, id == 2944 end
C_Spell.GetSpellCooldown = function(id)
  local r = recarga[id]
  return { startTime = r and GetTime() - 2 or 0, duration = r and r + 2 or 0, isEnabled = true, modRate = 1 }
end
C_AssistedCombat = { IsAvailable = function() return true end, GetNextCastSpell = function() return sugiere end,
  GetRotationSpells = function() return { 8092, 14914, 2944, 589, 585 } end }
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Cb, Cu = NS_OF("Alfa_Combate"), NS_OF("Alfa_Curacion")
local R = Cb.Rotacion
N.Set("combate", "prioridadAlfa", false) -- (de fábrica manda la prioridad de Alfa: aquí, la del juego)

local function marco()
  for _, f in ipairs(ALL_FRAMES()) do if rawget(f, "Principal") and rawget(f, "Siguientes") and rawget(f, "Porque") then return f end end
end
PASO("en pelea: el grande es el del juego y después lo listo, lo que espera recurso y lo que recarga", function()
  REVISA(R.Fuente() == "blizzard", "la fuente no es la del juego: " .. tostring(R.Fuente()))
  local ids = {}
  for _, c in ipairs(R.Despues(585, 4)) do ids[#ids + 1] = c.id end
  REVISA(table.concat(ids, ",") == "589,2944,14914,8092", "el orden de lo que sigue: " .. table.concat(ids, ","))
  pelea = true
  FIRE_EVENT("PLAYER_REGEN_DISABLED") TIEMPO(1)
  local f = marco()
  if not REVISA(f and f:IsVisible(), "en pelea no se ve la ayuda") then return end
  REVISA(f.Principal:IsVisible() and f.Principal.Icono:GetTexture() == 900585, "el grande no es Castigo: " .. tostring(f.Principal.Icono:GetTexture()))
  local n = 0
  for i, s in ipairs(f.Siguientes) do if s:IsVisible() then
    n = n + 1
    REVISA(s.Icono:GetTexture() == 900000 + ids[i], "el pequeño " .. i .. " no es " .. NOMBRES[ids[i]])
  end end
  print("KPI pequeños a la vista: " .. n)
  REVISA(n >= 1, "no se ve lo que sigue")
end)
PASO("el juego cambia su sugerencia y el ícono la sigue; al acabar la pelea no queda nada", function()
  local f = marco()
  if not f then return end
  sugiere = 589 TIEMPO(1)
  REVISA(f.Principal.Icono:GetTexture() == 900589, "se quedó con la de antes")
  for _, s in ipairs(f.Siguientes) do REVISA(not (s:IsVisible() and s.Icono:GetTexture() == 900589), "repite en los pequeños la que ya va en grande") end
  local gris
  f.Principal.Icono.SetDesaturated = function(_, v) gris = v end
  usable[589] = false TIEMPO(1)
  REVISA(gris == true, "todavía no se puede lanzar y sale a color")
  usable[589] = true
  pelea = false
  FIRE_EVENT("PLAYER_REGEN_ENABLED") TIEMPO(2)
  REVISA(not f:IsVisible(), "terminó la pelea y sigue a la vista")
end)

local function texto(f) return type(rawget(f, "Texto")) == "table" and f.Texto.GetText and f.Texto:GetText() end
local function dentro(que)
  local v = rawget(_G, "AlfaCuracionAsistente")
  local function mira(f)
    for _, r in ipairs({ f:GetRegions() }) do
      if r.GetText and r:IsVisible() and tostring(r:GetText()):find(que, 1, true) then return r:GetText() end
    end
    for _, h in ipairs({ f:GetChildren() }) do if h:IsShown() then local t = mira(h) if t then return t end end end
  end
  return v and mira(v)
end
local function siguiente(que)
  for _, f in ipairs(ALL_FRAMES()) do
    local b = rawget(f, "BotonSiguiente")
    if b and b:IsVisible() then REVISA(texto(b) == que and b:IsEnabled(), "el botón dice " .. tostring(texto(b)) .. " y no " .. que) b:Click() TIEMPO(1) return end
  end
  REVISA(false, "no se ve «" .. que .. "»")
end
PASO("asistente: cada clic en un marco de ejemplo dice qué lanzaría", function()
  Cu.AbrirAsistente(1) TIEMPO(1)
  local pre = Cu.PreajustesDe()[1]
  Cu.UsarPreajuste(pre) TIEMPO(1)
  REVISA(Cu.Datos().preajuste == pre and dentro("Elegido"), "el preajuste no quedó elegido")
  siguiente("Siguiente")
  REVISA(dentro("Acomoda tus marcos") and Cu.EnPrueba() == 5, "el paso 2 no puso los marcos de ejemplo")
  siguiente("Siguiente")
  REVISA(dentro("Haz clic en un marco de ejemplo"), "el paso 3 no pide probar")
  local ej
  for _, f in ipairs(ALL_FRAMES()) do if rawget(f, "alfaEjemplo") and f:IsVisible() then ej = ej or f end end
  if not REVISA(ej, "no hay marcos de ejemplo") then return end
  local mapa = Cu.Mapa()
  local con = 0
  for _, c in ipairs({ { "LeftButton", "1", false }, { "RightButton", "2", false }, { "LeftButton", "shift-1", true } }) do
    local e = mapa[c[2]]
    CON(_G, { IsShiftKeyDown = function() return c[3] end }, function() ej:Click(c[1]) end)
    REVISA(dentro(Cu.NombreRanura(c[2])), "no dice qué clic probaste: " .. c[2])
    if type(e) == "table" and e.t ~= "nada" then
      con = con + 1
      REVISA(dentro("este clic " .. Cu.Frase(e)), c[2] .. " no dice que " .. Cu.Frase(e))
      REVISA(ej.cuerpo.estado:GetText() == Cu.NombreAccion(e), "el marco no enseña " .. Cu.NombreAccion(e))
    else
      REVISA(dentro("Este clic no hace nada"), c[2] .. " está vacío y no lo dice")
    end
  end
  print("KPI clics con acción: " .. con .. " de 3")
  REVISA(con >= 2, "el preajuste casi no tiene clics")
end)
PASO("asistente: «Listo» lo guarda, prende los marcos y quita los de ejemplo", function()
  N.Set("curacion", "activo", false)
  siguiente("Listo") TIEMPO(1)
  local v = rawget(_G, "AlfaCuracionAsistente")
  REVISA(not v:IsVisible() and not Cu.EnPrueba(), "quedó la ventana o la prueba abierta")
  REVISA(Cu.Datos().asistente == true and N.Get("curacion", "activo") == true, "no quedó hecho o los marcos siguen apagados")
end)
PRUEBA_FIN()
