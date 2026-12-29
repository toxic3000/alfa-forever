-- Prueba de la 1.9.7 (3): «¿Puedo con esto?» que sí avisa.
--
-- En el juego de Toxic la línea salió 40 veces y ninguna en rojo: el juego no da el lugar de la placa y sin él nunca decía
-- «peligroso». Ahora el enemigo por sí mismo cuenta (nivel, élite, calavera), y lo que aguantas se aprende de tus peleas.
-- Con el código de antes: falla.
PRUEBA_AREA("1.9.7 puedo avisa")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local M = NS_OF("Alfa_Combate")
local Pc = M.PuedoCon
local yo, grupo, dentro = 38, 1, false
local E = {}
UnitExists = function(u) return u == "player" or E[u] ~= nil end
UnitCanAttack = function(_, u) return E[u] ~= nil end
UnitIsDead = function() return false end
UnitIsPlayer = function() return false end
UnitName = function(u) return E[u] and E[u].n or "Lobato" end
UnitLevel = function(u) if u == "player" then return yo end return E[u] and E[u].nv end
UnitClassification = function(u) return E[u] and E[u].clase or "normal" end
UnitReaction = function(u) return E[u] and E[u].neutral and 4 or 2 end
UnitGUID = function(u) return "Creature-0-0-0-0-1-" .. (E[u] and E[u].id or u) end
UnitIsUnit = function(a, b) return a == b or (E[a] ~= nil and E[a] == E[b]) end
UnitAffectingCombat = function() return false end
InCombatLockdown = function() return false end
IsInGroup = function() return grupo > 1 end
GetNumGroupMembers = function() return grupo end
IsInInstance = function() return dentro, dentro and "party" or "none" end
C_NamePlate = { GetNamePlateForUnit = function() return nil end, GetNamePlates = function() return {} end } -- (el juego no da su lugar)
local id = 0
local function pon(nv, clase, otros)
  for k in pairs(E) do E[k] = nil end
  id = id + 1
  E.nameplate1 = { n = "Bicho", nv = nv, clase = clase, id = id }
  E.target = E.nameplate1
  for i = 1, otros or 0 do id = id + 1 E["nameplate" .. (i + 1)] = { n = "Otro", nv = yo, id = id } end
end
local function ver(u)
  Pc.Olvidar()
  local g = { l = {}, c = {} }
  g.AddLine = function(self, t, r, gg, b) self.l[#self.l + 1] = tostring(t) self.c[#self.c + 1] = { r, gg, b } end
  Pc.AlGlobo(g, u or "target")
  local tono = "nada"
  if g.c[1] then
    for _, t in ipairs({ "peligro", "aviso", "textoTenue" }) do
      local r, gg, b = K.Color(t)
      if math.abs(r - g.c[1][1]) + math.abs(gg - g.c[1][2]) + math.abs(b - g.c[1][3]) < 0.01 then tono = t break end
    end
  end
  REVISA(#g.l <= 1, "puso " .. #g.l .. " líneas")
  return g.l[1], tono
end

PASO("los casos: fáciles sin alarma, al límite en ámbar, malos en rojo", function()
  local casos = { -- nivel del enemigo, clase, otros a la vista, tono
    { 30, nil, 0, "nada" }, { 36, nil, 0, "nada" }, { 38, nil, 0, "nada" }, { 39, nil, 0, "nada" },
    { 38, nil, 1, "textoTenue" }, { 38, nil, 3, "textoTenue" }, { 39, nil, 2, "textoTenue" }, { 33, nil, 4, "textoTenue" }, { 30, "elite", 0, "nada" },
    { 40, nil, 0, "aviso" }, { 36, "elite", 0, "aviso" }, { 37, "elite", 0, "aviso" }, { 40, nil, 2, "aviso" },
    { 41, nil, 0, "peligro" }, { 45, nil, 0, "peligro" }, { 38, "elite", 0, "peligro" }, { -1, nil, 0, "peligro" }, { 40, "rareelite", 1, "peligro" },
  }
  for _, c in ipairs(casos) do
    pon(c[1], c[2], c[3])
    local l, tono = ver()
    print(string.format("   nivel %s %s, %d a la vista: %s [%s]", c[1], c[2] or "", c[3], tostring(l), tono))
    REVISA(tono == c[4], "nivel " .. c[1] .. " " .. (c[2] or "normal") .. " con " .. c[3] .. ": " .. tono .. " en vez de " .. c[4])
    REVISA((tono == "peligro") == (tostring(l):find("peligroso", 1, true) ~= nil), "el rojo y la palabra no van juntos: " .. tostring(l))
    REVISA(not tostring(l):lower():find("fácil", 1, true), "dice «fácil»")
  end
end)
PASO("dice por qué, y a la vista no afirma que estén juntos", function()
  pon(41)
  REVISA(ver() == "3 niveles más que tú · peligroso", tostring(ver()))
  pon(38, "elite", 2)
  REVISA(ver() == "Es élite · otros a la vista: 2 · peligroso", tostring(ver()))
  pon(-1)
  REVISA(tostring(ver()):find("Te pasa por mucho", 1, true) and not ver():find("%d"), "con calavera inventa un nivel: " .. tostring(ver()))
  pon(38, nil, 3)
  REVISA(tostring(ver()):find("jala de uno en uno", 1, true), "con tres a la vista no aconseja: " .. tostring(ver()))
  pon(39, nil, 1)
  REVISA(tostring(ver()):find("uno sí; dos, no", 1, true), "uno sobre tu nivel con otro: " .. tostring(ver()))
  pon(38, nil, 1)
  REVISA(ver() == "Otros a la vista: 1 (nivel 38)", "uno más de tu nivel alarma: " .. tostring(ver()))
end)
PASO("en grupo el mismo élite no alarma", function()
  grupo = 5
  dentro = true
  pon(38, "elite")
  local l, tono = ver()
  REVISA(tono == "nada", "en grupo de 5 dice: " .. tostring(l))
  grupo, dentro = 1, false
end)
PASO("una calavera avisa en rojo también en grupo", function()
  for g = 2, 5 do
    grupo = g
    for _, clase in ipairs({ "normal", "elite" }) do
      pon(-1, clase)
      local l, tono = ver()
      REVISA(tono == "peligro", "calavera " .. clase .. " en grupo de " .. g .. ": " .. tostring(l))
    end
  end
  grupo = 1
end)
PASO("lo que aguantas: con pocas peleas, lo de siempre; con 20, se mueve solo con pruebas", function()
  local Qu = M.Quienes
  if not REVISA(Qu and Qu.Aguante, "no aprende lo que aguantas") then return end
  local q = Qu.Datos()
  local function peleas(n, suma, gana) for i = 1, n do Qu.AnotarPelea(suma, i <= gana) end end
  peleas(19, 3, 0)
  REVISA(Qu.Aguante(2.2) == 2.2, "se movió con 19 peleas")
  q.peleas = {}
  peleas(20, 1, 20)
  REVISA(Qu.Aguante(2.2) == 2.2, "sin haber probado con más, cambió: " .. Qu.Aguante(2.2))
  peleas(5, 3, 5)
  REVISA(Qu.Aguante(2.2) == 3, "ganando de a tres no subió: " .. Qu.Aguante(2.2))
  q.peleas = {}
  peleas(20, 1, 20)
  peleas(4, 2, 1)
  REVISA(Qu.Aguante(2.2) == 1.5, "perdiendo de a dos no bajó: " .. Qu.Aguante(2.2))
  pon(38, nil, 1)
  REVISA(tostring(ver()):find("uno sí; dos, no", 1, true), "la línea no usa lo aprendido: " .. tostring(ver()))
  peleas(200, 9, 200)
  REVISA(#q.peleas <= 60 and Qu.Aguante(2.2) <= 3.5, "sin tope")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
