-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.2 (tanda 2, punto 16): Alfa no cuenta como disponible una misión que nadie da, ni una que solo da el otro bando.
--
-- Antes, a una cuenta nueva de la Alianza de nivel 36, Alfa le daba por disponibles 835 clásicas: 113 que nadie da ni recibe
-- (pruebas y versiones que el juego cambió) y 236 de gente de la Horda.
--   1. Nivel 36, la Alianza: 0 y 0.  2. Las que sí existen se quedan.  3. En cuanto alguien la da, vuelve.
-- Falla con HEAD.
local BANDO = os.getenv("ALFA_BANDO") or "Alianza"
JUGADOR({ bando = BANDO, raza = BANDO == "Horda" and "Orco" or "Humano", clase = "WARRIOR", nivel = tonumber(os.getenv("ALFA_NIVEL")) or 36 })
PRUEBA_AREA("1.7.2 nadie la da")
PRUEBA_ENTRAR()
local N, Ru = AlfaNucleo, NS_OF("Alfa_Rutas")
local AD, D = AlfaDatos, Ru.Disp
AD.Cargar() AD.CargarObjetos()
local MIO = BANDO == "Horda" and "H" or "A"
local function delOtro(refs)
  for _, ref in ipairs(refs) do
    local i = ref > 0 and AD.Info(ref)
    if not (i and i.lado) or i.lado == MIO then return false end
  end
  return #refs > 0
end

PASO("ninguna disponible sin nadie que la dé, y ninguna que solo da el otro bando", function()
  local n, nadie, otro = 0, {}, {}
  for _, id in ipairs(AD.Ids("misiones")) do
    local m = AD.Mision(id)
    local ok = D.Estado(id)
    local eleg = AD.Elegible(id)
    if ok then n = n + 1 end
    if (ok or eleg) and id < 30000 and #m.conObjeto == 0 and not m.lugarInicio then
      if #m.inicio == 0 then nadie[#nadie + 1] = id
      elseif delOtro(m.inicio) then otro[#otro + 1] = id end
    end
  end
  REVISA(n > 200, "solo " .. n .. " disponibles: no prueba nada")
  REVISA(#nadie == 0, #nadie .. " que nadie da salen disponibles (la primera, " .. tostring(nadie[1]) .. ")")
  REVISA(#otro == 0, #otro .. " que solo da el otro bando salen disponibles (la primera, " .. tostring(otro[1]) .. ")")
end)

PASO("las que sí existen se quedan", function()
  if not REVISA(AD.HayQuienLaDe ~= nil, "Alfa no sabe si hay quien la dé") then return end
  -- las de Forever, todas: lo que no se sabe cuenta como que sí
  local mal = {}
  for _, id in ipairs(AD.Ids("misiones")) do
    if id >= 30000 and not AD.HayQuienLaDe(id) then mal[#mal + 1] = id end
  end
  REVISA(#mal == 0, "quitó " .. #mal .. " de Forever (la primera, " .. tostring(mal[1]) .. ")")
  -- las que empieza un objeto, las de alguien que se invoca (sin lugar), y las que VMaNGOS trae a medias (de CMaNGOS)
  for _, x in ipairs({ { 7704, "la empieza un objeto" }, { 558, "da un PNJ sin lugar" }, { 925, "da un PNJ sin lugar" }, { 4822, "da un PNJ sin lugar" },
    { 2986, "la recibe Islen Aguavidente" }, { 7462, "la da un ancestro de La Masacre" }, { 8793, "un reclutador" } }) do
    local hay, por = AD.HayQuienLaDe(x[1])
    REVISA(hay, "quitó la " .. x[1] .. " (" .. x[2] .. "): " .. tostring(por))
  end
  -- la que solo da la Horda: para la Horda, sí (872, en Los Baldíos; 176, en Villadorada)
  REVISA(AD.HayQuienLaDe(872, "H") and not AD.HayQuienLaDe(872, "A"), "la 872 es de la Horda")
  REVISA(AD.HayQuienLaDe(176, "A") and not AD.HayQuienLaDe(176, "H"), "la 176 es de la Alianza")
  REVISA(AD.HayQuienLaDe(872), "sin saber el bando, la 872 cuenta")
end)

PASO("dice por qué, y en cuanto alguien la da vuelve", function()
  -- 785: las dos bases la traen sin nadie
  local ok, motivo = D.Estado(785, { nivel = 60 })
  REVISA(not ok and motivo == "nadie", "785: " .. tostring(ok) .. " " .. tostring(motivo))
  REVISA(D.Texto("nadie") == Ru.L["Nadie la da en el juego"], "no dice por qué: " .. tostring(D.Texto("nadie")))
  REVISA(D.Imposible("nadie"), "no cuenta como imposible: se queda en las listas esperando")
  local deVerdad = AD.HayQuienLaDe
  if not deVerdad then return end
  AD.HayQuienLaDe = function(q, ...) if q == 785 then return true end return deVerdad(q, ...) end -- (alguien la acaba de aprender)
  ok, motivo = D.Estado(785, { nivel = 60 })
  AD.HayQuienLaDe = deVerdad
  REVISA(motivo ~= "nadie", "ya hay quien la dé y sigue diciendo que nadie")
end)
PRUEBA_FIN()
