-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.8.3 (frente compañía, mejora 27): Mi manada sin huecos.
--
-- Nadie más de la hermandad de Toxic tiene Alfa: en «Mi manada» había 16 botones a la vista que no hacen nada sin
-- otros lobos (guarida, llamado, plano, citas, tablón, ¿quién tiene…?, encargos, mentor) y «Seguir» se usó 5 veces.
-- Ahora, sin ningún lobo a la vista, ni en el censo, ni en el marcador, ni una respuesta en la sesión:
--   A  los bloques que necesitan a otros lobos no salen y ningún botón suyo queda a la vista (aun con «Más de la
--      manada» abierto): un renglón dice «Nadie de tu hermandad usa Alfa todavía»
--   B  lo que sirve solo (la tarjeta de arriba, tu clan, Lya) sigue
--   C  la página se arma según cuántos lobos hay: al llegar el primero (se oye uno) los bloques vuelven solos
-- Falla con el código de antes: no hay renglón y los botones de la manada siguen a la vista.
PRUEBA_AREA("1.8.3 manada sin huecos")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
dofile("tools/banco/manada170.lua")
local T = M170
local MN = T.MN
local fmt = string.format

T.Compartir(true)
RUN_TIMERS(3)
if MN.Red.OlvidarCerca then MN.Red.OlvidarCerca() end
if MN.Red.diag then MN.Red.diag.recibidoEn = nil end

local P = MN.Pagina
local NECESITAN = { "citas", "tablon", "guaridasVivo", "quienTiene", "encargos", "mentor" }

-- Cuántos botones se ven dentro de un bloque (él y sus padres a la vista).
local function botones(f, hondo)
  local n = 0
  if not f or not f.GetChildren then return 0 end
  for _, h in ipairs({ f:GetChildren() }) do
    if h.IsShown and h:IsShown() and h.GetObjectType and h:GetObjectType() == "Button" then n = n + 1 end
    if (hondo or 0) < 3 then n = n + botones(h, (hondo or 0) + 1) end
  end
  return n
end
local function visible(b) return b and b.IsShown and b:IsShown() and not b.alfaOculto end
local function cuentaVisibles(ui)
  local total, quienes = 0, {}
  for _, k in ipairs(NECESITAN) do
    local b = ui[k]
    if visible(b) then
      local n = botones(b)
      total = total + n
      quienes[#quienes + 1] = k .. "=" .. n
    end
  end
  return total, table.concat(quienes, " ")
end

PASO("A: sin lobos, lo que necesita lobos no se ve y no deja botones", function()
  if P.PlegarMas then P.PlegarMas(true) end
  A.Fire("SHOW_OPTIONS", "manada")
  RUN_TIMERS(3)
  local ui = P.ui
  if not REVISA(ui and ui.guaridas and ui.citas, "la página de la manada no se armó") then return end
  REVISA(type(P.SinLobos) == "function" and P.SinLobos() == true, "la página no sabe que no hay otros lobos con Alfa")
  local total, quienes = cuentaVisibles(ui)
  print(fmt("MEDIDA BOTONES SIN LOBOS (de lo que los necesita): %d  [%s]", total, quienes))
  REVISA(total == 0, "a la vista sin lobos: " .. total .. " botones que no hacen nada (" .. quienes .. ")")
  REVISA(ui.sinLobos and visible(ui.sinLobos), "falta el renglón «Nadie de tu hermandad usa Alfa todavía»")
  local t = ui.sinLobos and ui.sinLobos.Texto and ui.sinLobos.Texto:GetText() or ""
  -- (sin hermandad, que es el caso del banco, el renglón dice que hace falta una; con hermandad, que nadie la usa todavía)
  REVISA(t:find("Nadie de tu hermandad usa Alfa", 1, true) or t:find("necesitas una hermandad", 1, true), "el renglón no lo dice: " .. tostring(t))
end)

PASO("B: lo que sirve solo sigue", function()
  local ui = P.ui
  if not ui then return end
  REVISA(visible(ui.clan), "tu clan se fue: no necesita a nadie")
  REVISA(visible(ui.lya), "Lya se fue: no necesita a nadie")
  REVISA(ui.tablero and ui.tablero.Accion, "la tarjeta de arriba (seguir, invitar) se fue")
end)

PASO("C: al oír al primer lobo, los bloques vuelven solos", function()
  T.lobo("Beto Ruiz", 0.4, 0.6, 12, "MAGE", 1429)
  RUN_TIMERS(5)
  local ui = P.ui
  if not ui then return end
  REVISA(P.SinLobos() == false, "con un lobo cerca sigue creyendo que no hay nadie")
  REVISA(not visible(ui.sinLobos), "el renglón «Nadie de tu hermandad…» sigue con un lobo cerca")
  REVISA(visible(ui.citas), "las citas no volvieron con un lobo cerca")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
