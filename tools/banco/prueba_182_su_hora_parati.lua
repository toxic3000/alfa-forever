-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.2: «Para ti» lee «Su hora» (mejora 7).
--
-- Toxic, 18/12: en mazmorras sube mucho más rápido que con misiones sueltas, y «Para ti» le seguía poniendo primero
-- las misiones. Con lo que mediste (N.SuHora), lo que mejor te funciona va arriba y cada renglón de una actividad
-- que ya hiciste lleva tu ritmo. El caso: su guerrero de la Alianza, nivel 37, en Arathi (ruta170.lua).
--   H1  sin nada medido, «Para ti» queda como en la 1.8.1 (nada inventado)
--   H2  con la mazmorra 4 veces mejor que tus misiones: la mazmorra de tu nivel va arriba de «Subir de nivel» y dice
--       «en mazmorras haces 4 veces más»; no se repite en «Mazmorras y oro»
--   H3  KPI: todas las sugerencias de una actividad que ya mediste llevan tu ritmo (0 -> todas), también en el globo
--   H4  «Mazmorras y oro» va por el oro por hora que mediste
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.2 su hora en para ti")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt = Ru.ParaTi
local Sh = N.SuHora
local fmt = string.format

local function listo() return Pt and Pt.Estado() == "listo" end
local function sembrar(t)
  -- lo guardado de «Su hora» tal cual (lo que cuenta cada rato lo prueba prueba_182_su_hora)
  AlfaNucleoCharDB.suhora = { v = 1, dias = { ["20261218"] = t }, zonas = {} }
end

PASO("H1: sin nada medido, «Para ti» no cambia", function()
  REVISA(type(Sh) == "table" and Sh.Ritmo, "no existe N.SuHora")
  if Sh then Sh.Olvidar() end
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  REVISA(listo(), "la cuenta no terminó: " .. tostring(Pt.Estado()))
  local f = (Pt.Lista("nivel") or {})[1]
  REVISA(f and f.tipo ~= "mazmorra", "sin nada medido ya subió una mazmorra")
  local hayMazmorra = false
  for _, x in ipairs(Pt.Lista("oro") or {}) do
    if x.tipo == "mazmorra" then hayMazmorra = true end
    REVISA(x.suHora == nil, "sin nada medido un renglón trae ritmo")
  end
  REVISA(hayMazmorra, "«Mazmorras y oro» no trae la mazmorra de tu nivel")
end)

PASO("H2: con la mazmorra 4 veces mejor, va arriba de «Subir de nivel» y no se repite", function()
  -- 20 min de misiones a 12 000 XP/h y 20 min de mazmorra a 48 000 XP/h
  sembrar({ misiones = { s = 1200, x = 4000, c = 3000 }, mazmorra = { s = 1200, x = 16000, c = 9000 }, caza = { s = 1200, x = 3000, c = 12000 } })
  local l = Pt.Lista("nivel") or {}
  local f = l[1]
  REVISA(f and f.tipo == "mazmorra", "la mazmorra no subió a «Subir de nivel»: " .. tostring(f and f.tipo))
  REVISA(f and f.veces and math.abs(f.veces - 4) < 0.01, "no dice cuántas veces más: " .. tostring(f and f.veces))
  local linea = f and Ru.LineaParaTi(f) or ""
  print("LINEA " .. linea:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
  REVISA(linea:find("en mazmorras haces 4 veces más", 1, true), "el renglón no dice «en mazmorras haces 4 veces más»")
  REVISA(l[2] and l[2].tipo ~= "mazmorra", "la segunda también es mazmorra")
  for _, x in ipairs(Pt.Lista("oro") or {}) do
    REVISA(not (f and x.tipo == "mazmorra" and x.key == f.key), "la mazmorra sale en «Subir de nivel» y en «Mazmorras y oro»")
  end
  local c = Pt.Cuentas()
  REVISA(c.nivel == #l, fmt("la cuenta de «Subir de nivel» dice %s y hay %d", tostring(c.nivel), #l))
  -- lo que se ve
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  local ui = Ru.ParaTiUI
  local fila = ui and ui.lista and ui.lista.filas[1]
  REVISA(fila and (fila.Sub:GetText() or ""):find("4 veces", 1, true), "la pestaña no enseña «4 veces más»")
end)

PASO("H3: KPI, todas las sugerencias de lo que ya mediste llevan tu ritmo", function()
  local con, total = 0, 0
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas", "oro" }) do
    for _, f in ipairs(Pt.Lista(filtro) or {}) do
      total = total + 1
      if f.suHora then con = con + 1 end
    end
  end
  print(fmt("MEDIDA CON SU RITMO %d de %d sugerencias", con, total))
  REVISA(total > 0 and con == total, fmt("solo %d de %d sugerencias llevan tu ritmo", con, total))
  local f = (Pt.Lista("nivel") or {})[2]
  local ui = Ru.ParaTiUI
  local fila = ui and ui.lista and ui.lista.filas[2]
  local globo = fila and fila.Ir and (fila.Ir.alfaInfoTexto or fila.Ir.alfaInfo or "")
  if type(globo) == "table" then globo = globo.texto or globo[2] or "" end
  REVISA(f and f.suHora and f.suHora.act == "misiones", "una misión no lleva el ritmo de tus misiones")
  REVISA(tostring(globo):find("Tú, en misiones:", 1, true), "el globo de «Ir» no dice tu ritmo en misiones")
end)

PASO("H4: «Mazmorras y oro» va por el oro por hora que mediste", function()
  -- cazar te da 36 plata por hora y la mazmorra 27: la vuelta de oro primero
  local l = Pt.Lista("oro") or {}
  local oro
  for i, f in ipairs(l) do if f.tipo == "oro" then oro = i end end
  print("ORO en el lugar " .. tostring(oro) .. " de " .. #l)
  REVISA(oro == nil or oro == 1, "la vuelta de oro, que te da más por hora, no va primero: lugar " .. tostring(oro))
  -- y si la mazmorra no es el doble que tus misiones, se queda donde estaba
  sembrar({ misiones = { s = 1200, x = 12000 }, mazmorra = { s = 1200, x = 16000 } })
  local f = (Pt.Lista("nivel") or {})[1]
  REVISA(f and f.tipo ~= "mazmorra", "subió la mazmorra sin ser el doble")
  Sh.Olvidar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
