-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.5 (4): tiempos creíbles por parada, con UNA sola cuenta.
--
-- Hasta la 1.9.4 la misma misión tardaba distinto según dónde la vieras (Cerrar.lua 60 + 25 por cosa; «Para ti» y Planes,
-- 45 + 22 o 30), lo que viste caer no movía nada hasta recargar, y una que pide lo que sueltan 3 de cada 100 decía 20 min.
--   T1  «Para ti», la tanda, Planes y «Tu ruta» dicen los mismos segundos de la misma misión
--   T2  matas 20 y cae menos de lo que dicen los datos: el tiempo y la experiencia suben en ese momento, sin recargar
--   T3  con 5 cuerpos no se cambia nada (unos pocos mienten mucho)
--   T4  un objeto que solo cae con la misión: los cuerpos de antes no lo hacen parecer más raro de lo que dicen los datos
--   T5  lo muy raro ya no se corta en 45 intentos, y la experiencia y el tiempo se cortan juntos
--   T6  a tu ritmo medido, en todos lados
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.5 tiempos")
local N = R170.Entrar()
local Ru = R170.Ru
local Ri, Cr, I, BD, Ho = Ru.Rinde, Ru.Cerrar, Ru.Indice, Ru.BD, Ru.Hora
local Ap = N.Aprende
local idx
I.Pedir(function(x) idx = x end) R170.Correr()

local e, q, pm, g, base, raro
for _, y in ipairs(idx.lista) do
  local m = not (q and raro) and not I.Mazmorra(y.id) and BD.Mision(y.id)
  local o = m and #m.objectives == 1 and m.objectives[1]
  if o and o.type == "item" and o.id then
    local p = I.PasosMision(m, Ru.Aqui())
    local h = p and p.objetivos[1]
    if h and h.fromKind == "npc" and h.fromId then
      local n = tonumber(o.count) or 1
      for _, s in ipairs(BD.Objeto(o.id).sources) do
        if s.npc == h.fromId and (s.chance or 0) > 0 then
          if y.lvl >= 28 and y.lvl <= 44 and n >= 4 and n <= 10 and s.chance >= 30 and s.chance <= 60 and not q then e, q, pm, g, base = y, m, p, h, s.chance end
          if n * 100 / s.chance > 60 and not raro then raro = { q = m, pm = p, veces = n * 100 / s.chance } end
        end
      end
    end
  end
end
if not REVISA(q, "sin misión que probar") then PRUEBA_FIN() return end
pm.q = q
local ITEM, NPC, PIDE = g.item, g.fromId, q.objectives[1].count
local function ruta(p) Cr.OlvidarRitmo() return Cr.Trabajo({ tipo = "O", pm = p or pm }) end
local function visto(k, n) Ap.Datos().b[NPC] = { k = k, [ITEM] = n } Ap.CambioBotin(NPC) end
local clase = nil
local viejo = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(x)
  if tonumber(x) == ITEM and clase then return ITEM, "x", "x", "", 134400, clase, 0 end
  return viejo(x)
end

PASO("T1: los mismos segundos en todos lados", function()
  local t = ruta()
  local cuerpos = math.floor(PIDE * 100 / base + 0.5)
  print(string.format("MEDIDA %d de %.0f %%: %d cuerpos, %d s en «Tu ruta», %d s en «Para ti» y Planes", PIDE, base, cuerpos, t, I.Esfuerzo(e)))
  REVISA(math.abs(t - (60 + 25 * cuerpos)) < 1, "«Tu ruta» cambió su cuenta: " .. t)
  REVISA(math.abs(I.Esfuerzo(e) - t) < 1, "Planes dice " .. I.Esfuerzo(e) .. " s y «Tu ruta» " .. t)
  REVISA(Ri.Completa(q.id, pm).seg and math.abs(Ri.Completa(q.id, pm).seg - t) < 1, "la experiencia completa no trae ese mismo tiempo")
end)

PASO("T3: con 5 cuerpos no cambia", function()
  local antes = ruta()
  visto(5, 1)
  REVISA(ruta() == antes, "con 5 cuerpos ya cambió el tiempo: " .. ruta())
end)

PASO("T2: lo que viste caer cuenta en ese momento", function()
  local antes, x0 = ruta(), Ri.Completa(q.id, pm)
  visto(20, 4) -- (20 %)
  local x = Ri.Completa(q.id, pm)
  REVISA(ruta() > antes and math.abs(ruta() - (60 + 25 * PIDE * 5)) < 1, "viste 4 de 20 y el tiempo es " .. ruta() .. " s (antes " .. antes .. ")")
  REVISA(x.enemigos > x0.enemigos and x.cosas == PIDE * 5, "la experiencia no sube con el tiempo: " .. x.cosas .. " enemigos")
end)

PASO("T4: lo que solo cae con la misión", function()
  clase = 12
  visto(40, 2)
  local cuerpos = math.floor(PIDE * 100 / base + 0.5)
  REVISA(math.abs(ruta() - (60 + 25 * cuerpos)) < 1, "los cuerpos de antes de tomarla lo hacen parecer más raro: " .. ruta() .. " s")
  visto(40, 36) -- (cae más de lo que dicen: eso sí vale)
  REVISA(ruta() < 60 + 25 * cuerpos, "cae más seguido de lo que dicen los datos y no se nota")
  clase = nil
  Ap.Datos().b[NPC] = nil Ap.CambioBotin(NPC)
end)

PASO("T5: lo muy raro", function()
  if not REVISA(raro, "sin misión rara que probar") then return end
  raro.pm.q = raro.q
  local x = Ri.Completa(raro.q.id, raro.pm)
  print(string.format("MEDIDA rara (%d): %.0f cuerpos según los datos, cuenta %d, %d s", raro.q.id, raro.veces, x.cosas, ruta(raro.pm)))
  REVISA(x.cosas > 45, "se corta en " .. x.cosas .. " y hacen falta unos " .. math.floor(raro.veces))
  REVISA(math.abs(ruta(raro.pm) - (60 + 25 * x.cosas)) < 1, "la experiencia y el tiempo no se cortan juntos")
end)

PASO("T6: a tu ritmo", function()
  Ru.Personaje().ritmo = nil
  local antes = ruta()
  for _ = 1, 6 do Ho.Muestra(120, 60) end
  REVISA(math.abs(ruta() - 2 * antes) < 1, "a la mitad de paso, «Tu ruta» dice " .. ruta())
  REVISA(math.abs(I.Esfuerzo(e) - 2 * antes) < 1, "a la mitad de paso, Planes sigue diciendo " .. I.Esfuerzo(e))
  Ru.Personaje().ritmo = nil
  Cr.OlvidarRitmo()
end)
C_Item.GetItemInfoInstant = viejo
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
