-- banco: BANCO_FIEL=1
-- Prueba de la 1.8.8 (mazmorras, 3 y 4): la mazmorra se ofrece con el tiempo que tardas TÚ.
--
-- Toxic, 18/12: hizo 4 veces más experiencia que su promedio con una sola misión: lo de mazmorras. «Para ti» ya
-- ofrece la mazmorra de tu nivel (1.8.2), pero sin decir cuánto toma. Alfa guarda tus vueltas (Resumen.lua):
--   T1  AlfaMazmorras.Duracion(key): la mediana de tus vueltas completas (5 min o más); sin ninguna, tu mejor;
--       sin nada, nil (no se inventa un tiempo); las vueltas a medias y las de menos de 5 min no cuentan
--   T2  KPI: renglones de mazmorra de «Para ti» con su tiempo: 0 de 1 antes, 1 de 1 con vueltas; el renglón dice
--       «unos 40 min dentro» (o «tu mejor: ...» si solo hay récord) y sin vueltas no dice nada
--   T4  «Su hora»: la tarjeta dice lo que TÚ haces por hora en mazmorras, solo si ya lo mediste (10 min o más) y,
--       si rinde 2 veces o más que tus misiones, cuántas veces
--   T3  la tarjeta «Para tu nivel ahora» de la página Mazmorras lo dice igual (V.TiempoTexto): la misma cuenta
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.8 mazmorra con su tiempo")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt = Ru.ParaTi
local AM = rawget(_G, "AlfaMazmorras")
local fmt = string.format
local function listo() return Pt and Pt.Estado() == "listo" end
local function sin(t) return (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
local key

PASO("la mazmorra de tu nivel está en «Para ti»", function()
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  REVISA(listo(), "la cuenta no terminó")
  for _, x in ipairs(Pt.Lista("oro") or {}) do if x.tipo == "mazmorra" and not key then key = x.key end end
  REVISA(key, "«Mazmorras y oro» no trae una mazmorra de tu nivel")
end)
if not key then PRUEBA_FIN() return end

local function vueltas(lista, mejor)
  local p = N.DatosPersonaje("mazmorras")
  p.vueltas = { [key] = { n = #lista, objetos = 0, botin = {}, ultimas = lista } }
  p.crono = p.crono or {}
  p.crono[key] = mejor and { mejor = mejor, veces = #lista, ultima = mejor } or nil
end
local function v(seg, motivo) return { t = 1766000000, seg = seg, motivo = motivo or "completa" } end

PASO("T1: tu tiempo sale de tus vueltas, sin inventar", function()
  REVISA(AM and type(AM.Duracion) == "function", "falta AlfaMazmorras.Duracion")
  if not (AM and AM.Duracion) then return end
  vueltas({})
  REVISA(AM.Duracion(key) == nil, "sin vueltas inventó un tiempo")
  vueltas({ v(2400), v(3000), v(2700) })
  local seg, de = AM.Duracion(key)
  REVISA(seg == 2700 and de == "tuyas", "la mediana de 40, 50 y 45 min dio " .. tostring(seg) .. " " .. tostring(de))
  vueltas({ v(2400), v(3000), v(100), v(1800, "aMedias") })
  seg = AM.Duracion(key)
  REVISA(seg == 2700, "una vuelta de 100 s y otra a medias contaron: " .. tostring(seg))
  vueltas({ v(1800, "aMedias") }, 2100)
  seg, de = AM.Duracion(key)
  REVISA(seg == 2100 and de == "mejor", "sin vueltas completas debe dar tu mejor: " .. tostring(seg) .. " " .. tostring(de))
end)

PASO("T2: KPI, el renglón de la mazmorra dice cuánto tardas", function()
  vueltas({})
  Pt.Olvidar()
  R170.Correr(listo)
  local sinTiempo, conTiempo, total = 0, 0, 0
  local function cuenta()
    local con, tot = 0, 0
    for _, nombre in ipairs({ "nivel", "oro" }) do
      for _, x in ipairs(Pt.Lista(nombre) or {}) do
        if x.tipo == "mazmorra" and x.key == key then tot = tot + 1 if x.duracion then con = con + 1 end end
      end
    end
    return con, tot
  end
  conTiempo, total = cuenta()
  REVISA(conTiempo == 0, "sin vueltas el renglón trae tiempo")
  vueltas({ v(2400), v(3000), v(2700) })
  Pt.Olvidar()
  R170.Correr(listo)
  conTiempo, total = cuenta()
  print(fmt("MEDIDA RENGLONES DE MAZMORRA CON TIEMPO %d de %d", conTiempo, total))
  REVISA(total > 0 and conTiempo == total, fmt("con vueltas, %d de %d renglones de TU mazmorra dicen su tiempo", conTiempo, total))
  for _, x in ipairs(Pt.Lista("oro") or {}) do
    if x.tipo == "mazmorra" and x.key == key then
      local linea = sin(Ru.LineaParaTi(x))
      REVISA(linea:find("unos 45 min dentro", 1, true), "la línea no dice «unos 45 min dentro»: " .. linea)
    end
  end
  vueltas({ v(1800, "aMedias") }, 2100)
  Pt.Olvidar()
  R170.Correr(listo)
  for _, x in ipairs(Pt.Lista("oro") or {}) do
    if x.tipo == "mazmorra" and x.key == key then
      local linea = sin(Ru.LineaParaTi(x))
      REVISA(linea:find("tu mejor: 35 min dentro", 1, true), "con solo récord debe decir «tu mejor»: " .. linea)
    end
  end
end)

PASO("T3: la página Mazmorras dice lo mismo, de la misma cuenta", function()
  local V = NS_OF("Alfa_Mazmorras").V
  REVISA(V and type(V.TiempoTexto) == "function", "falta la línea de tiempo en la página Mazmorras (V.TiempoTexto)")
  if not (V and V.TiempoTexto) then return end
  vueltas({})
  REVISA(V.TiempoTexto(key) == nil, "sin vueltas la página inventó un tiempo")
  vueltas({ v(2400), v(3000), v(2700) })
  local t = V.TiempoTexto(key) or ""
  REVISA(t:find("unos 45 min dentro", 1, true), "la página dice: " .. t)
  vueltas({}, 2100)
  t = V.TiempoTexto(key) or ""
  REVISA(t:find("tu mejor: 35 min dentro", 1, true), "con récord, la página dice: " .. t)
end)

PASO("T4: la página Mazmorras dice tu ritmo de «Su hora», sin inventar", function()
  local V = NS_OF("Alfa_Mazmorras").V
  REVISA(V and type(V.RitmoTexto) == "function", "falta V.RitmoTexto")
  if not (V and V.RitmoTexto) then return end
  AlfaNucleoCharDB.suhora = nil
  N.SuHora.Olvidar()
  REVISA(V.RitmoTexto() == nil, "sin nada medido inventó un ritmo")
  -- 20 min de misiones a 12 000 XP/h y 20 min de mazmorra a 48 000 XP/h (como prueba_182_su_hora_parati)
  AlfaNucleoCharDB.suhora = { v = 1, dias = { ["20261218"] = { misiones = { s = 1200, x = 4000, c = 3000 }, mazmorra = { s = 1200, x = 16000, c = 9000 } } }, zonas = {} }
  local t = V.RitmoTexto() or ""
  REVISA(t:find("48,000 XP por hora, 4 veces más que en misiones", 1, true), "con 4 veces más dice: " .. t)
  AlfaNucleoCharDB.suhora = { v = 1, dias = { ["20261218"] = { misiones = { s = 1200, x = 4000, c = 0 }, mazmorra = { s = 1200, x = 5000, c = 0 } } }, zonas = {} }
  t = V.RitmoTexto() or ""
  REVISA(t == "Tú: 15,000 XP por hora", "con poca diferencia dice: " .. t)
end)
PRUEBA_FIN()
