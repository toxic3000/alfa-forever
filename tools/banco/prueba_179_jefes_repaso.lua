-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: lo que falló al revisar el botín por jefe. Las mazmorras de 5 llenaban el lugar de las bandas,
-- un jefe de una banda de Forever se colaba en la otra, el chat apuntaba lo ya sabido y lo que no es botín, el cuerpo
-- abierto enseguida no contaba, la ficha y la lista decían cuentas distintas, una mazmorra nueva salía como banda y el
-- título de un objeto de Forever salía gris.
PRUEBA_AREA("1.7.9 botín por jefe, repaso")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N, E, V, D, AD = J.N, J.E, J.E.V, J.Mz.D, AlfaDatos
local Be, A = J.Mz.BotinEnc, AlfaMazmorras
if not REVISA(Be and A.QuienLoSolto, "no hay botín por jefe") then PRUEBA_FIN() return end
local function guardado() return N.Datos("mazmorras").porEncuentro or {} end
local function cuantos() local n = 0 for _ in pairs(guardado()) do n = n + 1 end return n end
local function vaciar() N.Datos("mazmorras").porEncuentro = {} Be.indice = nil J.historial = {} end
local t0, MAS = N.Cliente.Ahora, 0
N.Cliente.Ahora = function() return 1800000000 + MAS + math.floor(GetTime()) end

-- (primero: pide los datos sin cargar)
PASO("el número del encuentro se acomoda aunque ya se haya preguntado", function()
  local l0 = AD.Listo
  AD.Listo = function() return false end
  J.Entrar(533)
  Be.Cayo(1107, 241800, 4)
  REVISA(A.QuienLoSolto(241800) and A.QuienLoSolto(241800).enc == 1107, "sin datos no guardó el número del juego")
  AD.Listo = l0
  AD.Cargar()
  local w = A.QuienLoSolto(241800)
  REVISA(w and w.enc == 673, "sigue con el número viejo: " .. tostring(w and w.enc))
  J.Entrar(nil)
end)

PASO("las mazmorras de siempre no ocupan lugar; una banda sí se guarda", function()
  vaciar()
  local i0 = IsInInstance
  for _, mapa in ipairs(AD.Mazmorras()) do
    if AD.Mazmorra(mapa).tipo ~= "raid" and D.CLAVES[mapa] and not D.FOREVER[mapa] then
      J.Entrar(mapa)
      IsInInstance = function() return true, "party" end
      for _, j in ipairs(AD.JefesMazmorra(mapa) or {}) do
        if j.encuentro then FIRE_EVENT("ENCOUNTER_END", j.encuentro, "Jefe", 1, 5, 1) end
      end
      TIEMPO(3)
      IsInInstance = i0
    end
  end
  local s = "" for enc, r in pairs(guardado()) do s = s .. " " .. enc .. "@" .. r.m end
  REVISA(s == "", "las mazmorras dejaron registros:" .. s)
  J.Entrar(2981)
  J.Vencer(3337, { { 241600, 4 } })
  REVISA(A.BotinJefeVisto(2981, 3337) and A.QuienLoSolto(241600), "la banda de Forever no se guardó")
end)

PASO("lleno de mazmorras nuevas, la banda entra y ninguna banda se pierde", function()
  vaciar()
  Be.Cayo(672, 241601, 4, nil, 409)
  local n = 0
  while cuantos() < Be.MAX_ENC do
    n = n + 1
    guardado()[800000 + n] = { m = 4100, k = 1, u = n }
  end
  J.Entrar(2981)
  J.Vencer(3338, { { 241602, 4 } })
  REVISA(A.QuienLoSolto(241602) and A.QuienLoSolto(241601), "lleno: no entró la banda o se perdió otra")
  REVISA(not guardado()[800001] and guardado()[800003], "no cedió la mazmorra más vieja")
  REVISA(cuantos() == Be.MAX_ENC, "pasó del tope: " .. cuantos())
end)

for _, x in ipairs({ { 3052, 3484, 2981 }, { 2981, 3339, 3052 } }) do
  PASO(("lo del %d no se mete en el %d"):format(x[1], x[3]), function()
    vaciar()
    local suyo = "Jefe Del " .. x[2]
    J.nombres[x[2]] = suyo
    J.Entrar(x[1])
    J.Vencer(x[2], { { 241500, 4 } })
    J.Entrar(nil)
    local antes = #A.Jefes(x[3])
    J.Entrar(x[3])
    TIEMPO(15)
    REVISA(#A.Jefes(x[3]) == antes, "la otra banda quedó con " .. #A.Jefes(x[3]) .. " jefes")
    for _, j in ipairs(A.Jefes(x[3])) do REVISA(j.nombre ~= suyo, "el jefe de una salió en la otra") end
    REVISA(guardado()[x[2]].m == x[1], "cambió de banda")
    J.Entrar(nil)
  end)
end

PASO("un encuentro que no se sabe de dónde es no se adivina", function()
  vaciar()
  J.nombres[3777] = "Jefe De Quién Sabe"
  J.historial = { [3777] = { { 241501, 4 } } }
  J.Entrar(2981) TIEMPO(15)
  REVISA(not A.QuienLoSolto(241501) and #A.Jefes(2981) == 13, "se lo puso a La Cima Hyjal")
  J.Entrar(3052) TIEMPO(15)
  REVISA(not A.QuienLoSolto(241501), "se lo puso a las Cavernas, y pudo ser de otra banda")
  J.Entrar(nil)
end)

PASO("el chat: ni lo ya sabido ni lo que no es botín", function()
  vaciar()
  AD.CargarObjetos()
  J.Entrar(409)
  local de = {}
  for _, id in ipairs({ 16901, 16909, 16915, 19017, 21110 }) do
    de[id] = true
    FIRE_EVENT("CHAT_MSG_LOOT", "Fulanito recibe botín: " .. J.Enlace(id, 4) .. ".")
  end
  FIRE_EVENT("CHAT_MSG_LOOT", "Creas: " .. J.Enlace(241700, 4) .. ".")
  FIRE_EVENT("CHAT_MSG_LOOT", "Recibes el objeto: " .. J.Enlace(241701, 4) .. ".")
  FIRE_EVENT("CHAT_MSG_LOOT", "Recibes botín: " .. J.Enlace(241702, 4) .. ".")
  TIEMPO(10)
  local v = A.BotinJefeVisto(409, -409)
  REVISA(v and #v.objetos == 1 and v.objetos[1].id == 241702, "apuntó de más o de menos: " .. tostring(v and #v.objetos))
  -- (lo apuntado antes de tener los datos a la mano se va solo)
  vaciar()
  local o0 = AD.ObjetosListos
  AD.ObjetosListos = function() return false end
  FIRE_EVENT("CHAT_MSG_LOOT", "Fulanito recibe botín: " .. J.Enlace(16901, 4) .. ".")
  FIRE_EVENT("CHAT_MSG_LOOT", "Fulanito recibe botín: " .. J.Enlace(241703, 4) .. ".")
  TIEMPO(10)
  REVISA(#A.BotinJefeVisto(409, -409).objetos == 2, "sin los datos no apuntó los dos")
  AD.ObjetosListos = o0
  v = A.BotinJefeVisto(409, -409)
  REVISA(v and #v.objetos == 1 and v.objetos[1].id == 241703, "lo que los datos ya explican sigue «sin saber»")
  J.Entrar(nil)
end)

PASO("el cuerpo abierto enseguida cuenta", function()
  vaciar()
  J.Entrar(409)
  FIRE_EVENT("ENCOUNTER_END", 672, "Jefe", 9, 40, 1)
  Be.DelCuerpo(A.Clave(409), 11502, { [241010] = true })
  TIEMPO(5)
  local v = A.BotinJefeVisto(409, 672)
  REVISA(v and v.k == 1 and v.objetos[1] and v.objetos[1].n == 1, "el cuerpo no contó: " .. tostring(v and v.objetos[1] and v.objetos[1].n))
  J.Entrar(nil)
end)

PASO("la ficha y la lista dicen la misma cuenta, con la ventana abierta", function()
  vaciar()
  J.Entrar(2981)
  AlfaEnciclopedia.BotinJefe("m2981", 3337)
  J.Quieta()
  J.Vencer(3337, { { 241400, 4 } })
  TIEMPO(5) J.Quieta()
  V.ui.lf:Elegir(1) TIEMPO(2)
  REVISA(V.est.actual and V.est.actual.id == 241400, "no se eligió el objeto")
  local function enFicha(cuenta)
    for _, s in ipairs(V.est.ficha and V.est.ficha.secciones or {}) do
      for _, fl in ipairs(s.filas or {}) do if tostring(fl.texto):find(cuenta, 1, true) then return true end end
    end
    return false
  end
  REVISA(enFicha("visto en 1 de 1 veces"), "la ficha no dice 1 de 1")
  MAS = MAS + 7 * 86400
  J.Vencer(3337, { { 241401, 4 } })
  TIEMPO(5) J.Quieta()
  REVISA(enFicha("visto en 1 de 2 veces"), "la ficha abierta se quedó con la cuenta vieja")
  MAS = MAS + 7 * 86400
  J.Vencer(3337, {})
  TIEMPO(5) J.Quieta()
  local f = J.Fila(241400)
  local _, linea = J.Textos(f)
  REVISA(linea:find("visto en 1 de 3 veces", 1, true), "la lista no dice 1 de 3: " .. linea)
  REVISA(enFicha("visto en 1 de 3 veces"), "la ficha no dice 1 de 3, y la lista sí")
end)

PASO("su título lleva la calidad aunque el juego aún no la diga", function()
  local rec = E.Base.Item(241400)
  REVISA(rec and rec.quality == 4, "la ficha no sabe que es épico: " .. tostring(rec and rec.quality))
  V.Cerrar()
  J.Entrar(nil)
end)

PASO("una mazmorra nueva no sale como banda", function()
  vaciar()
  local i0 = IsInInstance
  J.Entrar(3999)
  IsInInstance = function() return true, "party" end
  J.Vencer(4001, { { 241020, 4 } })
  IsInInstance = i0
  local i = E.Base.Instance(3999)
  REVISA(i and i.kind == "dungeon", "sale como " .. tostring(i and i.kind))
  J.Entrar(3998)
  J.Vencer(4002, { { 241021, 4 } })
  i = E.Base.Instance(3998)
  REVISA(i and i.kind == "raid", "una banda nueva sale como " .. tostring(i and i.kind))
  J.Entrar(nil)
end)
N.Cliente.Ahora = t0
PRUEBA_FIN()
