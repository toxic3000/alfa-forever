-- Prueba de la 1.7.7: cuadritos que se distinguen (frente G).
--
-- Lo que dijo Toxic (13/12): «Se ven muy parecidos; con 20 personas todo se
-- vería igual». El color de los marcos de Curación salía solo de la clase:
-- dos cazadores eran el mismo cuadrito (y el banco no lo podía ver: 8 de 9
-- clases tenían el mismo color). Aquí, con los colores de clase de Forever y
-- un grupo de verdad (tools/banco/banda.lua):
--   * dos de la misma clase se ven distintos (ΔE00 >= 5) y nadie del grupo se
--     parece tanto a otro;
--   * tú llevas siempre el 1.er tono del guerrero, casi el color de siempre;
--   * nadie cambia de tono mientras siga en el grupo: con entradas, salidas,
--     cambios de grupo en la banda y en plena pelea (nada protegido);
--   * con la identidad secreta (la ficha de respaldo) o la clase secreta (el
--     color de antes, que llega secreto como en el juego), nada truena;
--   * en bandas de 20 y 40: nunca dos casi iguales en la misma columna;
--   * el modo prueba (20) sin pares iguales y «Así se ven» con dos guerreros.
PRUEBA_AREA("1.7.7 cuadritos")
BANDA_COLORES()
BANDA_LEER_BARRAS()
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Cu = NS_OF("Alfa_Curacion")
local combate = false
local icl = InCombatLockdown
InCombatLockdown = function() return combate or icl() end

local function hoy(clase)
  local c = RAID_CLASS_COLORS[clase]
  return { c.r * 0.5 + 0.04, c.g * 0.5 + 0.04, c.b * 0.5 + 0.04 }
end
local function colorDe(B, nombre)
  local b = B:Boton(nombre)
  return b and b.cuerpo and BANDA_COLOR(b.cuerpo.barra)
end
local function txt(c) return c and string.format("(%.2f, %.2f, %.2f)", c[1], c[2], c[3]) or "(sin color)" end
-- Todos los pares del grupo: -> el par más parecido (d, a, b)
local function masParecidos(B, nombres)
  local peor
  for i = 1, #nombres do
    for j = i + 1, #nombres do
      local a, b = colorDe(B, nombres[i]), colorDe(B, nombres[j])
      if a and b then
        local d = BANDA_DE(a, b)
        if not peor or d < peor[1] then peor = { d, nombres[i], nombres[j] } end
      end
    end
  end
  return peor
end
local function nombresDe(B) local t = {} for i, m in ipairs(B.miembros) do t[i] = m.nombre end return t end
local function foto(B)
  local t = {}
  for _, m in ipairs(B.miembros) do t[m.nombre] = colorDe(B, m.nombre) end
  return t
end
local function igual(a, b) return a and b and math.abs(a[1] - b[1]) < 1e-6 and math.abs(a[2] - b[2]) < 1e-6 and math.abs(a[3] - b[3]) < 1e-6 end
local function mismosColores(antes, B, momento)
  for _, m in ipairs(B.miembros) do
    local a = antes[m.nombre]
    if a then
      local ahora = colorDe(B, m.nombre)
      REVISA(igual(a, ahora), momento .. ": " .. m.nombre .. " cambió de color " .. txt(a) .. " -> " .. txt(ahora))
    end
  end
end

local B
PASO("dos cazadores en tu grupo ya no son el mismo cuadrito", function()
  REVISA(Cu.ModoColor() == "clase", "de fábrica el color no es «Por clase»")
  B = BANDA({ { "Lobato", "WARRIOR" }, { "Garra", "HUNTER" }, { "Eco", "HUNTER" }, { "Aullido", "MAGE" }, { "Escudo", "PALADIN" } })
  B:Botones(Cu.PrepararBoton, 5)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  TIEMPO(1)
  local g, e = colorDe(B, "Garra"), colorDe(B, "Eco")
  REVISA(g and e, "los marcos de los cazadores no tienen color")
  local d = g and e and BANDA_DE(g, e) or 0
  REVISA(d >= 5, string.format("los dos cazadores se ven iguales (ΔE00 %.1f): %s y %s", d, txt(g), txt(e)))
  local peor = masParecidos(B, nombresDe(B))
  REVISA(peor and peor[1] >= 5, string.format("en tu grupo de 5, %s y %s se ven casi iguales (ΔE00 %.1f)",
    peor and peor[2] or "?", peor and peor[3] or "?", peor and peor[1] or 0))
  -- El cazador que llegó primero lleva el color de su clase de siempre (casi igual).
  REVISA(g and BANDA_DE(g, hoy("HUNTER")) <= 10, "el 1.er cazador no lleva el color de su clase " .. txt(g))
  REVISA(B:Boton("Garra").cuerpo.nombre:GetText() == "Garra", "el marco de Garra no dice su nombre")
end)

PASO("tú siempre llevas el 1.er tono del guerrero, aunque llegue otro guerrero", function()
  local yo = colorDe(B, "Lobato")
  REVISA(yo and BANDA_DE(yo, hoy("WARRIOR")) <= 10, "tu marco no lleva el color del guerrero de siempre " .. txt(yo))
  local antes = foto(B)
  B:Sale("Escudo")
  B:Entra({ "Acero", "WARRIOR" })
  B:Botones(Cu.PrepararBoton, 5)
  TIEMPO(1)
  mismosColores(antes, B, "llegó otro guerrero")
  local a = colorDe(B, "Acero")
  REVISA(a and BANDA_DE(a, colorDe(B, "Lobato")) >= 5, "el otro guerrero se ve igual que tú " .. txt(a))
end)

PASO("nadie cambia de tono mientras siga en el grupo (salen y entran)", function()
  local antes = foto(B)
  B:Sale("Garra") -- Eco pasa de party2 a party1: su ficha cambia, su color no
  TIEMPO(1)
  mismosColores(antes, B, "salió un cazador")
  REVISA(B:Unidad("Eco") == "party1", "la banda del banco no recorrió las fichas: " .. tostring(B:Unidad("Eco")))
  B:Entra({ "Lince", "HUNTER" })
  TIEMPO(1)
  mismosColores(antes, B, "entró otro cazador")
  local l, e = colorDe(B, "Lince"), colorDe(B, "Eco")
  REVISA(l and e and BANDA_DE(l, e) >= 5, "el cazador nuevo se ve igual que el que se quedó " .. txt(l))
  -- El de la cabecera antes que el aviso del grupo (el juego no promete el orden).
  B.op.eventoPrimero = true
  local antes2 = foto(B)
  B:Sale("Aullido")
  B:Entra({ "Vela", "MAGE" })
  TIEMPO(1)
  mismosColores(antes2, B, "con el aviso antes que la cabecera")
  B.op.eventoPrimero = nil
end)

PASO("quien sale y vuelve en menos de 30 minutos recupera su tono", function()
  local m = B:_por("Eco")
  local guid, antes = m.guid, colorDe(B, "Eco")
  local otro = colorDe(B, "Lince")
  B:Sale("Eco")
  TIEMPO(1)
  REVISA(igual(colorDe(B, "Lince"), otro), "al salir Eco, Lince cambió de color")
  -- Vuelve la misma persona (el mismo GUID), un rato después.
  TIEMPO(60)
  local v = B:_nuevo({ "Eco", "HUNTER" })
  v.guid = guid
  B:_cambio()
  TIEMPO(1)
  REVISA(igual(colorDe(B, "Eco"), antes), "Eco volvió y no recuperó su tono " .. txt(colorDe(B, "Eco")) .. " (era " .. txt(antes) .. ")")
  REVISA(igual(colorDe(B, "Lince"), otro), "al volver Eco, Lince cambió de color")
end)

PASO("en plena pelea: entra alguien, solo cambian colores (nada protegido)", function()
  local antes = foto(B)
  combate = true
  local set = 0
  for _, b in ipairs(B.botones) do
    local orig = b.SetAttribute
    b.SetAttribute = function(self, k, v)
      if k ~= "unit" then set = set + 1 end
      return orig(self, k, v)
    end
  end
  local errores = #ERRORS
  B:Sale("Lince")
  B:Entra({ "Brasa", "HUNTER" })
  TIEMPO(1)
  combate = false
  for _, b in ipairs(B.botones) do b.SetAttribute = nil end
  REVISA(set == 0, "Alfa puso atributos de un botón seguro en plena pelea: " .. set)
  REVISA(#ERRORS == errores, "algo tronó o se bloqueó al entrar alguien en pelea")
  mismosColores(antes, B, "en pelea")
  local p = masParecidos(B, nombresDe(B))
  REVISA(p and p[1] >= 5, "en pelea quedaron dos casi iguales: " .. tostring(p and p[2]) .. " y " .. tostring(p and p[3]))
end)

PASO("si la identidad llega secreta: la ficha de respaldo; si la clase llega secreta: el color de antes", function()
  local yo = colorDe(B, "Lobato")
  B:Secretos({ guid = true })
  Cu.RepintarColor()
  TIEMPO(1)
  local p = masParecidos(B, nombresDe(B))
  REVISA(p and p[1] >= 5, "con el GUID secreto quedaron dos casi iguales: " .. tostring(p and p[2]) .. " y " .. tostring(p and p[3]))
  REVISA(igual(colorDe(B, "Lobato"), yo), "con el GUID secreto cambió tu color")
  B:Secretos({ guid = true, clase = true })
  Cu.RepintarColor()
  TIEMPO(1)
  for _, m in ipairs(B.miembros) do
    if not m.yo then
      local c, sec = BANDA_COLOR(B:Boton(m.nombre).cuerpo.barra)
      REVISA(c and sec, m.nombre .. ": con la clase secreta no se pintó con el color secreto del juego " .. txt(c))
      local v = Cu.VERDE
      REVISA(not (c and math.abs(c[1] - v[1]) < 0.01 and math.abs(c[2] - v[2]) < 0.01), m.nombre .. ": con la clase secreta salió verde")
    end
  end
  REVISA(igual(colorDe(B, "Lobato"), yo), "con la clase secreta cambió tu color")
  B:Secretos(nil)
  Cu.RepintarColor()
  TIEMPO(1)
  REVISA(Cu.Tonos and (Cu.Tonos.secretos or 0) > 0, "la sonda de la identidad secreta no contó nada")
end)

PASO("sin GUID (JcJ): nada truena y cada uno con su tono", function()
  B:Quitar()
  local C = BANDA({ { "Lobato", "WARRIOR" }, { "Uno", "ROGUE" }, { "Dos", "ROGUE" }, { "Tres", "ROGUE" } }, { sinGuid = true })
  C:Botones(Cu.PrepararBoton, 4)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  TIEMPO(1)
  local p = masParecidos(C, nombresDe(C))
  REVISA(p and p[1] >= 5, "sin GUID quedaron dos casi iguales: " .. tostring(p and p[2]) .. " y " .. tostring(p and p[3]))
  C:Quitar()
end)

-- Bandas de 20 y 40 al azar con la mezcla de tus compañeros: nunca dos casi iguales en la misma columna.
local function banda(n, semilla)
  local lista = BANDA_AZAR(n, semilla)
  local R = BANDA(lista)
  R:Botones(Cu.PrepararBoton, n)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  TIEMPO(1)
  local mal, pares = 0, 0
  for i = 1, #R.miembros do
    for j = i + 1, #R.miembros do
      local a, b = R.miembros[i], R.miembros[j]
      local d = BANDA_DE(colorDe(R, a.nombre), colorDe(R, b.nombre))
      if d < 5 then
        pares = pares + 1
        if a.grupo == b.grupo then mal = mal + 1 end
      end
    end
  end
  return R, mal, pares
end
PASO("banda de 10, 20 y 40: nunca dos casi iguales en la misma columna", function()
  local total20, total40 = 0, 0
  for s = 1, 6 do
    local R, mal, pares = banda(20, 1770 + s)
    REVISA(mal == 0, "banda de 20 (" .. s .. "): " .. mal .. " pares casi iguales en la misma columna")
    -- Tu columna sale de tu ficha de banda (raid1), no de «player».
    local yo = Cu.Tonos.Estado()[R.miembros[1].guid]
    REVISA(yo and yo.i == 1 and yo.columna == R.miembros[1].grupo, "en la banda no se sabe en qué columna estás tú: " .. tostring(yo and yo.columna))
    total20 = total20 + pares
    -- Mover a alguien de grupo y sacar a otro: nadie más cambia.
    local antes = foto(R)
    R:Mover(R.miembros[7].nombre, 4)
    R:Sale(R.miembros[3].nombre)
    TIEMPO(1)
    mismosColores(antes, R, "banda de 20 (" .. s .. ")")
    R:Quitar()
  end
  for s = 1, 3 do
    local R, mal = banda(10, 1070 + s)
    REVISA(mal == 0, "banda de 10 (" .. s .. "): " .. mal .. " pares casi iguales en la misma columna")
    R:Quitar()
  end
  for s = 1, 3 do
    local R, mal, pares = banda(40, 4070 + s)
    REVISA(mal == 0, "banda de 40 (" .. s .. "): " .. mal .. " pares casi iguales en la misma columna")
    total40 = total40 + pares
    R:Quitar()
  end
  print(string.format("MEDIDA CUADRITOS banda20 pares<5 por banda %.2f; banda40 %.2f", total20 / 6, total40 / 3))
  REVISA(total20 / 6 <= 1.5, string.format("en bandas de 20 quedan %.2f pares casi iguales (meta <= 1,5)", total20 / 6))
end)

PASO("el modo prueba de 20 y «Así se ven»", function()
  Cu.Prueba(20)
  TIEMPO(1)
  -- Los marcos de prueba los pinta ColorFalso con el tono repartido.
  local EJ = Cu.EJEMPLOS
  REVISA(EJ and Cu.TonoEjemplo, "el modo prueba no reparte tonos")
  if EJ and Cu.TonoEjemplo then
    local iguales = 0
    local c = {}
    for i, e in ipairs(EJ) do
      local r, g, b = Cu.ColorPara(e[2], e[3], Cu.TonoEjemplo(e))
      c[i] = { r, g, b }
    end
    for i = 1, #c do for j = i + 1, #c do if BANDA_DE(c[i], c[j]) < 5 then iguales = iguales + 1 end end end
    REVISA(iguales == 0, "en la prueba de 20 hay " .. iguales .. " pares casi iguales (antes 13)")
  end
  Cu.Prueba(nil)
  local g = Cu.GrupoColor(UIParent, function() return true end)
  g:Refrescar()
  local vista
  for _, f in ipairs(g.filas or {}) do if f.Control and f.Control.minis then vista = f.Control end end
  REVISA(vista and #vista.minis == 3, "falta «Así se ven»")
  if vista then
    local function col(m) local r, gg, b = m.vida:GetVertexColor() return { r, gg, b } end
    local d = BANDA_DE(col(vista.minis[1]), col(vista.minis[2]))
    REVISA(d >= 5, string.format("«Así se ven» no enseña dos guerreros distintos (ΔE00 %.1f)", d))
  end
  g:Hide()
end)

PASO("el modo de daltonismo y las intensidades: cada uno con su tono", function()
  for _, int in ipairs({ "apagado", "vivo" }) do
    N.Set("curacion", "colorIntensidad", int)
    TIEMPO(1)
    local r, g, b = Cu.ColorPara("HUNTER", 1, 1)
    local r2, g2, b2 = Cu.ColorPara("HUNTER", 1, 2)
    REVISA(BANDA_DE({ r, g, b }, { r2, g2, b2 }) >= 5, int .. ": los dos cazadores se ven iguales")
  end
  N.Set("curacion", "colorIntensidad", nil)
  local D = BANDA({ { "Lobato", "WARRIOR" }, { "Garra", "HUNTER" }, { "Eco", "HUNTER" } })
  D:Botones(Cu.PrepararBoton, 3)
  FIRE_EVENT("GROUP_ROSTER_UPDATE")
  TIEMPO(1)
  N.Set("nucleo", "daltonico", true)
  TIEMPO(1)
  -- Las barras de verdad toman la tabla de daltonismo al momento (sin volver a entrar).
  local yo = colorDe(D, "Lobato")
  local t = Cu.TONOS_DALTONICO and Cu.TONOS_DALTONICO.normal and Cu.TONOS_DALTONICO.normal.WARRIOR[1]
  REVISA(yo and t and math.abs(yo[1] - t[1]) < 1e-6 and math.abs(yo[2] - t[2]) < 1e-6 and math.abs(yo[3] - t[3]) < 1e-6,
    "al prender el modo de daltonismo tu barra no tomó su tono " .. txt(yo))
  D:Quitar()
  local r, g, b = Cu.ColorPara("HUNTER", 1, 1)
  local r2, g2, b2 = Cu.ColorPara("HUNTER", 1, 2)
  REVISA(BANDA_DE({ r, g, b }, { r2, g2, b2 }) >= 5, "con el modo de daltonismo los dos cazadores se ven iguales")
  REVISA(Cu.TONOS_DALTONICO ~= nil, "falta la tabla de tonos para el modo de daltonismo")
  N.Set("nucleo", "daltonico", nil)
  TIEMPO(1)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
