-- banco: BANCO_FIEL=1
-- Capturas del frente G de la 1.7.0 (lobos inventados): el rastreador con el botón de la manada, el %
-- y el avance del grupo; y «Cazan contigo» llevando el grupo, también con los textos en alemán y ruso
-- (de textos/<idioma>/Alfa_1.7.0-grupos.json), con la cuenta corriendo.
PRUEBA_AREA("galería 1.7.0 grupos")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local T = M170
local MN = T.MN
local Bu, Cc = MN.Buscador, MN.CazanContigo
SNAPSHOTS = SNAPSHOTS or {}
local function SNAP(nombre, root)
  if not (root and root:IsShown()) then NOTE("galeria170", "no salió «" .. nombre .. "»") return end
  local entries, l, b, w, h = DUMP(root)
  SNAPSHOTS["170-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
T.Compartir(true)
local G, Rs = T.Guia()
T.lobo("Lyara", 0.43, 0.66, 13, "ROGUE")
T.lobo("Brisa", 0.45, 0.61, 12, "MAGE")
T.llega("1M|33,101", "Lyara")
T.llega("1M|33", "Brisa")

PASO("el rastreador", function()
  local function marco() local f = Rs.FilasMeta()[1] while f and f:GetParent() and f:GetParent() ~= UIParent and f:GetParent():GetParent() ~= UIParent do f = f:GetParent() end return f end
  RUN_TIMERS(3) Rs.Pintar() RUN_TIMERS(2)
  SNAP("rastreador-manada", marco())
  T.enGrupo({ lider = true }, function()
    T.grupoDice("1R|33:5/8", "Ana")
    T.grupoDice("1R|33:8/8", "Leo")
    RUN_TIMERS(3) Rs.Pintar()
    SNAP("rastreador-grupo", marco())
  end)
end)

PASO("«Cazan contigo» llevando el grupo, en tres idiomas", function()
  local CLAVES = { "Buscar otra vez", "Buscar otra vez (%d s)", "Dejar de buscar", "Anunciar" }
  local L = MN.L
  for _, loc in ipairs({ "esMX", "deDE", "ruRU" }) do
    if loc ~= "esMX" then
      local f = io.open("textos/" .. loc .. "/Alfa_1.7.0-grupos.json", "rb")
      local t = f:read("*a") f:close()
      for _, c in ipairs(CLAVES) do
        local _, b = t:find('"' .. c .. '": "', 1, true)
        rawset(L, c, t:match('^([^"]*)"', b + 1))
      end
    end
    T.enGrupo({ lider = true }, function()
      T.grupoDice("1R|101:3/10,0/5", "Ana")
      Bu.Olvidar() Cc.Olvidar()
      Cc.Abrir(101)
      local v = Cc.Ventana()
      v.Dejar:SetTexto(L["Dejar de buscar"]) v.Anunciar:SetTexto(L["Anunciar"])
      local cid = Bu.Consulta().cid
      T.llega(("1n|%s|101|4/10,2/5|13|1429|ROGUE|esMX"):format(cid), "Lyara", "WHISPER")
      T.llega(("1n|%s|101|7/10,1/5|12|1429|MAGE|enUS"):format(cid), "Brisa", "WHISPER")
      NOW = NOW + 2
      Cc.Pintar()
      SNAP("cazan-grupo-" .. loc, v)
    end)
  end
  Cc.Cerrar()
end)
PRUEBA_FIN()
