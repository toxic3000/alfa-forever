-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.4 (2): la experiencia completa de cada misión, con su tiempo.
--
-- La tanda decía solo lo de entregarlas, y una de «mata 20» parecía valer lo mismo que una carta. Ahora una sola cuenta
-- (Rinde.Completa) suma lo que matas para hacerla, y si pide juntar algo que sueltan 3 de cada 10, cuenta 3 veces más
-- enemigos: en la experiencia Y en el tiempo. Con el código de antes: no existe, y juntar 10 cosas valía 10 enemigos.
--   X1  una de matar: entregarla + sus enemigos; el tiempo, los mismos enemigos
--   X2  una de juntar algo que casi no sueltan: suben juntos los enemigos, la experiencia y el tiempo
--   X3  lo que ya llevas hecho no cuenta; ya lista, solo entregarla
--   X4  en grupo no se suman los enemigos, y entrar a uno vuelve a calcular «Para ti»
--   X5  «Para ti» y la tanda dicen la misma cuenta, y la tanda la parte en entregar y cazar
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.9.4 xp completa")
local N = R170.Entrar()
local Ru = R170.Ru
local Ri, Cr, I, BD, Pt, Td = Ru.Rinde, Ru.Cerrar, Ru.Indice, Ru.BD, Ru.ParaTi, Ru.Tanda
local grupo = false
IsInGroup = function() return grupo end
if not REVISA(Ri.Completa, "no hay una cuenta de la experiencia completa") then PRUEBA_FIN() return end

local NPC, nivelNpc
local idx
I.Pedir(function(x) idx = x end) R170.Correr()
-- una de juntar algo que suelta un enemigo entre 15 y 45 de cada 100, y una de matar
local junta, mata
for _, e in ipairs(idx.lista) do
  if e.lvl >= 30 and e.lvl <= 42 and not I.Mazmorra(e.id) and not (junta and mata) then
    local q = BD.Mision(e.id)
    local o = #q.objectives == 1 and q.objectives[1]
    if o and o.type == "kill" and (o.count or 0) >= 8 and not mata and (BD.Pnj(o.id) or {}).level and BD.Pnj(o.id).level >= 32 then mata = { q = q, n = o.count } end
    if o and o.type == "item" and (o.count or 0) >= 5 and not junta then
      local pm = I.PasosMision(q, Ru.Aqui())
      local g = pm and pm.objetivos[1]
      if g and g.fromKind == "npc" then
        for _, s in ipairs(BD.Objeto(o.id).sources) do
          if s.npc == g.fromId and s.chance >= 15 and s.chance <= 45 then junta = { q = q, n = o.count, pct = s.chance, pm = pm } end
        end
      end
    end
  end
end
local function trabajo(pm) return Cr.Trabajo({ tipo = "O", pm = pm }) end

PASO("X1: matar", function()
  if not REVISA(mata, "sin misión que probar") then return end
  local pm = I.PasosMision(mata.q, Ru.Aqui())
  pm.q = mata.q
  local x = Ri.Completa(mata.q.id, pm)
  local npc = BD.Pnj(pm.objetivos[1].npc)
  REVISA(x.entregar == Ru.XPMision(mata.q.id), "lo de entregarla no es lo del juego")
  REVISA(math.abs(x.enemigos - mata.n * Ru.XP.Enemigo(37, npc.level, npc.elite)) <= 1, "los enemigos no son " .. mata.n)
  REVISA(x.total == x.entregar + x.enemigos and x.enemigos > 0, "el total no suma")
  REVISA(x.cosas == mata.n, "cuenta " .. x.cosas .. " enemigos y pide " .. mata.n)
end)

PASO("X2: juntar algo que casi no sueltan, la experiencia y el tiempo suben juntos", function()
  if not REVISA(junta, "sin misión que probar") then return end
  junta.pm.q = junta.q
  local x = Ri.Completa(junta.q.id, junta.pm)
  local veces = math.min(45, math.floor(junta.n * 100 / junta.pct + 0.5))
  print(string.format("MEDIDA juntar %d de %.0f %%: %d enemigos, %d XP y %d s", junta.n, junta.pct, x.cosas, x.enemigos, trabajo(junta.pm)))
  REVISA(x.cosas == veces and veces > junta.n * 2, "cuenta " .. x.cosas .. " enemigos, esperaba " .. veces)
  REVISA(math.abs(trabajo(junta.pm) - (60 + 25 * veces)) < 1, "el tiempo no es de esos mismos enemigos: " .. trabajo(junta.pm))
  local e
  for _, y in ipairs(idx.lista) do if y.id == junta.q.id then e = y end end
  REVISA(I.Esfuerzo(e) > 45 + junta.n * 30, "«Para ti» sigue contando un enemigo por cosa en su tiempo")
end)

PASO("X3: lo ya hecho no cuenta", function()
  local q = mata.q
  R170.metas[q.id] = { { "Enemigo", mata.n - 2, mata.n } }
  R170.Poner({ q.id })
  local pm = I.PasosMision(q, Ru.Aqui())
  pm.q = q
  local x = Ri.Completa(q.id, pm)
  REVISA(x.cosas == 2, "te faltan 2 y cuenta " .. x.cosas)
  REVISA(math.abs(trabajo(pm) - 110) < 1, "y el tiempo de 2 no es 110 s: " .. trabajo(pm))
  pm.listo = true
  x = Ri.Completa(q.id, pm)
  REVISA(x.enemigos == 0 and x.total == x.entregar, "ya lista, cuenta enemigos")
  R170.Poner(R170.REGISTRO)
end)

local function lista() return Pt.Estado() == "listo" and Td.Hecha() ~= nil end
local function calcular() N.Emitir("SHOW_OPTIONS", "parati") R170.Cuadros(lista, 120, 30) return lista() end

PASO("X5: «Para ti» y la tanda, la misma cuenta", function()
  if not REVISA(calcular(), "no terminó") then return end
  for _, f in ipairs(Pt.Lista("nivel")) do
    if f.tipo == "mision" then
      local x = Ri.Completa(f.qid, nil, { entregar = I.XPPara(f.cand.e, 37) })
      REVISA(f.xp == x.total, "el renglón dice " .. f.xp .. " y la cuenta da " .. x.total)
    end
  end
  local res = Td.Hecha()
  local suma, ent = 0, 0
  for _, pm in ipairs(res.partes) do local x = Ri.Completa(pm.q.id, pm) suma, ent = suma + x.total, ent + x.entregar end
  REVISA(res.xp == suma and res.entregar == ent and res.enemigos == suma - ent, "la tanda no suma la completa: " .. res.xp .. " y " .. suma)
  local e = Td.Estado()
  print("   " .. e.texto)
  REVISA(e.texto:find("Unos " .. Ru.Miles(suma) .. " XP: " .. Ru.Miles(ent) .. " al entregarlas y " .. Ru.Miles(suma - ent) .. " cazando.", 1, true), "no dice de dónde sale")
  -- se corta al llegar a la meta, con la completa
  local meta = Td.Meta
  Td.Meta = function() local m = meta() m.falta = 9000 return m end
  Td.Olvidar()
  calcular()
  local corta = Td.Hecha()
  Td.Meta = meta
  REVISA(corta.pasos and corta.xp >= 9000 and corta.n < res.n, "con 9,000 por ganar no se corta: " .. corta.n .. " misiones, " .. corta.xp)
  Td.Olvidar()
end)

PASO("X4: en grupo no se suman los enemigos", function()
  if not REVISA(calcular(), "no terminó") then return end
  grupo = true
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  REVISA(Pt.Estado() ~= "listo", "entraste a un grupo y la lista sigue con la cuenta de a solas")
  calcular()
  local res = Td.Hecha()
  REVISA(res.pasos and res.enemigos == 0 and res.xp == res.entregar, "en grupo suma enemigos")
  REVISA(Td.Estado().texto:find("XP al entregarlas, unos", 1, true), "en grupo no dice solo lo de entregarlas: " .. Td.Estado().texto)
  local x = Ri.Completa(mata.q.id)
  REVISA(x.enemigos == 0 and x.cosas == mata.n, "en grupo: el tiempo sigue, la experiencia de matar no")
  REVISA(Ri.Completa(mata.q.id, nil, { sola = true }).enemigos > 0, "comparar contra cazar necesita la de a solas")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
