-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos de cobertura): tu ruta propia, de punta a punta. Ninguna escena la seguía: solo la armaba.
--   * /alfa rutas seguir: arma los tramos (XP, material y clase), abre su guía y dice cada tramo en su primer paso
--   * «Agregar a mi ruta» (la ficha de un objeto) suma un tramo y la guía que sigues se actualiza sola
--   * «Compartir» e «Importar»: la ruta vuelve igual; un texto cortado, cambiado o de otra cosa dice por qué no
PRUEBA_AREA("1.9.1 huecos: tu ruta propia")
dofile("tools/banco/ruta170.lua")
local T = R170
local N = T.Entrar()
local K, Ru = N.Kit, T.Ru
local G, I = Ru.Guia, Ru.Indice
T.Correr()
local avisos = {}
local avisoReal = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return avisoReal(o) end
local function dijo(titulo) for _, a in ipairs(avisos) do if a.titulo == titulo then return a end end end
local MENA = 2770 -- Mena de cobre
local ruta

local function pasos() return Ru.GuiaP.guias[Ru.Guias.IdRuta(ruta.id)] and Ru.GuiaP.guias[Ru.Guias.IdRuta(ruta.id)].pasos end
local function cabezas() -- los pasos que empiezan un tramo: { [n] = paso }
  local out = {}
  for _, s in ipairs(type(pasos()) == "table" and pasos() or {}) do
    local n, de = tostring(s.nota or s.note or ""):match("Tramo (%d+) de (%d+)")
    if n then out[tonumber(n)] = { paso = s, de = tonumber(de) } end
  end
  return out
end

PASO("/alfa rutas seguir arma tus tramos y abre su guía", function()
  ruta = Ru.NuevaRuta("Mi vuelta", { { rama = "xp", cantidad = 2 }, { rama = "prof", cantidad = 15, item = MENA }, { rama = "clase", cantidad = 2 } })
  SlashCmdList.ALFA("rutas seguir")
  T.Correr(function() return dijo("Ruta en marcha") end)
  T.Correr()
  local plan = Ru.Plan.De(ruta)
  if not REVISA(plan, "no armó el plan") then return end
  local xp, prof, clase = plan.tramos[ruta.tramos[1].uid], plan.tramos[ruta.tramos[2].uid], plan.tramos[ruta.tramos[3].uid]
  REVISA(#xp.quests == 2, "el tramo de XP trae " .. #xp.quests .. " misiones, pediste 2")
  REVISA(prof.item == MENA and prof.zona, "no sabe dónde se junta la mena de cobre")
  print("PRUEBA: xp " .. table.concat(xp.quests, ",") .. " · mena en " .. tostring(prof.zona) .. " · clase " .. table.concat(clase.quests, ",") .. " · " .. table.concat(clase.notas, " | "))
  local vistas = {}
  for _, l in ipairs({ xp.quests, xp.antes or {}, clase.quests, clase.antes or {} }) do
    for _, q in ipairs(l) do
      REVISA(not vistas[q], "la misión " .. q .. " sale dos veces")
      REVISA(not I.Hecha(q), "la misión " .. q .. " ya está hecha")
      vistas[q] = true
    end
  end
  for _, q in ipairs(clase.quests) do
    local ok, m = pcall(AlfaDatos.Mision, q)
    REVISA(ok and m, "la misión de clase " .. q .. " no existe")
  end
  REVISA(#clase.quests > 0 or #clase.notas > 0, "sin misiones de clase y no dice por qué")
  REVISA(Ru.Personaje().activa == ruta.id, "no quedó en marcha")
  local a = G.Actual()
  REVISA(a and a.id == Ru.Guias.IdRuta(ruta.id), "la guía abierta no es la de tu ruta: " .. tostring(a and a.id))
  REVISA(dijo("Ruta en marcha"), "no dijo «Ruta en marcha»")
  local c = cabezas()
  REVISA(c[1] and c[2] and c[3] and c[1].de == 3, "los pasos no dicen de qué tramo son")
end)

PASO("«Agregar a mi ruta» suma un tramo y tu guía se actualiza sola", function()
  avisos = {}
  local antes = #pasos()
  REVISA(AlfaRuta.AgregarObjeto(2589), "no lo agregó") -- (Paño de lino)
  T.Correr(function() return dijo("Tu ruta se actualizó") end)
  T.Correr()
  local t = ruta.tramos[#ruta.tramos]
  REVISA(#ruta.tramos == 4 and t.item == 2589, "no quedó como cuarto tramo")
  local a = dijo("Agregado a tu ruta")
  REVISA(a and a.texto:find("tramo 4 de Mi vuelta", 1, true), "el aviso no dice en qué tramo: " .. tostring(a and a.texto))
  local c = cabezas()
  print("PRUEBA: pasos " .. antes .. " -> " .. #pasos() .. ", tramo 4: " .. t.rama .. " x" .. t.cantidad)
  REVISA(c[4] and c[4].de == 4, "la guía que sigues no trae el tramo nuevo")
  REVISA(dijo("Tu ruta se actualizó"), "no dijo que tu ruta se actualizó")
  REVISA(G.Actual() and G.Actual().id == Ru.Guias.IdRuta(ruta.id), "dejaste de seguir tu ruta")
end)

PASO("compartir e importar: vuelve igual, y un texto malo dice por qué", function()
  local r = Ru.NuevaRuta("Mi día de ñandú: ¡50% más! ;)", { { rama = "xp", cantidad = 3, fijas = { 642, 691 }, quitar = { 204 } },
    { rama = "prof", cantidad = 20, item = MENA }, { rama = "objeto", cantidad = 1, item = 2589 } })
  local texto = Ru.Exportar(r)
  local n, por = Ru.Importar("  " .. texto .. "\n")
  if not REVISA(n, "no la pudo importar: " .. tostring(por)) then return end
  REVISA(n.id ~= r.id and n.nombre == r.nombre, "el nombre cambió: " .. tostring(n.nombre))
  REVISA(Ru.FirmaTramos(n.tramos) == Ru.FirmaTramos(r.tramos), "los tramos cambiaron:\n" .. Ru.FirmaTramos(n.tramos) .. "\n" .. Ru.FirmaTramos(r.tramos))
  local antes = #Ru.Rutas()
  for _, x in ipairs({
    { "", "Ese texto no es una ruta de Alfa." },
    { "hola manada", "Ese texto no es una ruta de Alfa." },
    { texto:sub(1, -7), "Falta el final del texto: cópialo completo." },
    { (texto:gsub("xp,3", "xp,9")), "El texto llegó cortado o cambiado: cópialo otra vez." },
    { texto:sub(1, 11) .. ("a"):rep(6100), "El texto es demasiado largo." },
  }) do
    local ok, m = Ru.Importar(x[1])
    REVISA(not ok and m == x[2], "con «" .. x[1]:sub(1, 30) .. "» dijo: " .. tostring(m) .. " (era: " .. x[2] .. ")")
  end
  REVISA(#Ru.Rutas() == antes, "un texto malo creó una ruta")
end)
PRUEBA_FIN()
