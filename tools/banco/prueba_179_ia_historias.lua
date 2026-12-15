-- Prueba de la 1.7.9 (equipo ia): las historias de Lya ocupan menos (76).
--
-- Lo guardado de Lya pesaba ~180 KB, casi todo los textos de las misiones, que se guardaban siempre, aun
-- con «Historias: nunca». Ahora: con «nunca» solo el título, la zona y quién (sin textos); el tope baja de
-- 150 000 a 60 000 letras, y lo de antes se recorta una vez (la mudanza 1 de los datos de Lya) con una copia
-- antes en AlfaRespaldosDB.limpieza.
PRUEBA_AREA("1.7.9 ia historias")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ly = NS_OF("Alfa_Lya")
local H = Ly.Historias

local function letras(h)
  local n = 0
  for _, r in pairs(h.q) do
    for _, k in ipairs({ "t", "d", "o", "p", "r", "g", "e", "zn" }) do if type(r[k]) == "string" then n = n + #r[k] end end
  end
  return n
end
local function cuantas(h) local n = 0 for _ in pairs(h.q) do n = n + 1 end return n end
local function llenar(n, largo)
  local q = {}
  local texto = string.rep("La historia de siempre. ", math.ceil(largo / 24)):sub(1, largo)
  for i = 1, n do q[1000 + i] = { t = "Misión " .. i, d = texto, o = "Mata 10 lobos.", g = "Alguien", z = 1429, u = i, a = i } end
  return { q = q, zonas = { [1429] = "Bosque de Elwynn" }, v = 2 }
end

PASO("lo de antes baja al tope nuevo, con copia", function()
  N.Set("lya", "historias", "aveces")
  local d = N.Datos("lya")
  d.historias = llenar(300, 500) -- ~154 000 letras, como en el juego de Toxic
  d._v = 0
  local antes = letras(d.historias)
  if AlfaRespaldosDB and type(AlfaRespaldosDB.limpieza) == "table" and AlfaRespaldosDB.limpieza.nucleo then
    AlfaRespaldosDB.limpieza.nucleo["lya.historias"] = nil
  end
  N.CorrerMigracionesDatos("lya")
  local h = N.Datos("lya").historias
  local despues = letras(h)
  print("PRUEBA: letras " .. antes .. " -> " .. despues .. ", historias " .. cuantas(h))
  REVISA(despues <= 60000, "lo guardado de Lya sigue pesando: " .. despues .. " letras (tope 60 000)")
  REVISA(h.q[1300] and h.q[1300].d, "se fue una historia reciente (deben irse las más viejas)")
  REVISA(not h.q[1001], "se quedó la más vieja")
  local copia = type(AlfaRespaldosDB) == "table" and type(AlfaRespaldosDB.limpieza) == "table"
    and AlfaRespaldosDB.limpieza.nucleo and AlfaRespaldosDB.limpieza.nucleo["lya.historias"]
  REVISA(type(copia) == "table" and cuantas(copia) == 300, "no hay copia de las historias antes de recortar")
end)

PASO("con «nunca», lo de antes se queda sin textos", function()
  N.Set("lya", "historias", "nunca")
  local d = N.Datos("lya")
  d.historias = llenar(20, 300)
  local quitadas, textos = H.Mudanza1(d)
  local r = d.historias.q[1005]
  REVISA(r and r.t and r.g and r.z and not r.d and not r.o, "con «nunca» siguen los textos o se fue el título, la zona o quién")
  REVISA(textos and textos >= 40, "no quitó los textos: " .. tostring(textos))
end)

PASO("con «nunca», una misión nueva guarda solo título, zona y quién", function()
  N.Set("lya", "historias", "nunca")
  local g = { GetQuestID = GetQuestID, GetTitleText = GetTitleText, GetQuestText = GetQuestText, GetObjectiveText = GetObjectiveText }
  GetQuestID = function() return 7777 end
  GetTitleText = function() return "La prueba del lobo" end
  GetQuestText = function() return string.rep("Una historia larga. ", 40) end
  GetObjectiveText = function() return "Mata 8 lobos." end
  FIRE_EVENT("QUEST_DETAIL")
  local r = H.Una(7777)
  REVISA(r and r.t == "La prueba del lobo", "no guardó el título de la misión")
  REVISA(r and not r.d and not r.o, "con «nunca» guardó los textos de la misión")
  -- Con «a veces», como siempre.
  N.Set("lya", "historias", "aveces")
  GetQuestID = function() return 7778 end
  FIRE_EVENT("QUEST_DETAIL")
  local r2 = H.Una(7778)
  REVISA(r2 and r2.d and r2.o, "con «a veces» ya no guarda la historia")
  for k, v in pairs(g) do _G[k] = v end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
