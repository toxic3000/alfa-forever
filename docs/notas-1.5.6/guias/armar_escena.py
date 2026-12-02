"""Arma tools/banco/analisis156_guias_flecha.lua a partir de prueba_150_jugador.lua (solo mide)."""
import pathlib

RAIZ = pathlib.Path(r"C:\Users\FER15\Downloads\Alfa Forever")
src = (RAIZ / "tools/banco/prueba_150_jugador.lua").read_bytes().decode("utf-8")

cab = """-- Análisis 1.5.6 (guías): la flecha y el rastreador durante las guías de nivel 1-60.
-- Solo mide (no es prueba de tools/prueba.py). Es el jugador sintético de
-- prueba_150_jugador.lua (cada raza del 1 al 60 con AlfaGuia de verdad) y, en cada paso
-- vivo, mira lo que vería el jugador: ¿la flecha tiene a dónde ir (G.Destino)? ¿qué tipo
-- de meta es la de ahora? ¿cuántas metas trae el paso? ¿a cuántas yardas está lo de ahora?
-- Imprime líneas «AG …» por guía y un resumen por raza.
-- Uso: ALFA_DIST=dist156-guias python -I tools/escena.py analisis156_guias_flecha.lua
--      (BANCO_RAZAS=Human,Orc para solo unas)
"""
src = src.replace('PRUEBA_AREA("1.5.0 guias: jugador 1-60")', cab + 'PRUEBA_AREA("análisis 1.5.6 guias: flecha")', 1)

medir = '''
-- (análisis 1.5.6) lo que ve el jugador en cada paso vivo
local AGS = {}
local function agDe(id)
  local a = AGS[id]
  if not a then
    a = { id = id, vivos = 0, sinFlecha = {}, metas5 = 0, metasMax = 0, lejos = 0, yd = 0, nyd = 0, subir = 0, opcSinLugar = 0, ejemplos = {} }
    AGS[id] = a
    AGS[#AGS + 1] = a
  end
  return a
end
local vistoPaso = {}
local function medir(i, paso)
  local act = G.Actual()
  local id = act and act.id or "?"
  local k = id .. "#" .. i
  if vistoPaso[k] then return end
  vistoPaso[k] = true
  local a = agDe(id)
  a.vivos = a.vivos + 1
  local n = #(paso.objetivos or {})
  if n >= 5 then a.metas5 = a.metas5 + 1 end
  if n > a.metasMax then a.metasMax = n end
  local mapa, x, y, et, m = G.Destino()
  local j = paso.flecha or paso.actual
  local o = j and paso.objetivos[j]
  local tipo = o and o.tipo or "?"
  if tipo == "subir" then a.subir = a.subir + 1 end
  if not mapa then
    a.sinFlecha[tipo] = (a.sinFlecha[tipo] or 0) + 1
    if #a.ejemplos < 3 then a.ejemplos[#a.ejemplos + 1] = tipo .. tostring(o and (o.mision or o.nivel) or "") .. (o and o.opcional and "?" or "") end
  end
  -- lo de ahora: ¿a cuántas yardas? (en el mismo continente)
  local p = o and (o.mundo or P.Lugar(o, yo.c, yo.wx, yo.wy))
  if p and p.c == yo.c and p.wx then
    local d = math.sqrt((p.wx - yo.wx) ^ 2 + (p.wy - yo.wy) ^ 2)
    a.yd, a.nyd = a.yd + d, a.nyd + 1
    if d > 1500 then a.lejos = a.lejos + 1 end
  end
end
'''
marca = "local CON_LUGAR = {"
assert marca in src
src = src.replace(marca, medir + marca, 1)
marca2 = "local function trabajar(i, paso)\n"
assert marca2 in src
src = src.replace(marca2, marca2 + "  medir(i, paso)\n", 1)

# al final de cada raza: el informe por guía
marca3 = "      REVISA(x.nivel >= 60,"
assert marca3 in src
informe = '''      local tv, tsin, tsub, t5, tl = 0, 0, 0, 0, 0
      for _, a in ipairs(AGS) do
        local s, partes = 0, {}
        for t, c in pairs(a.sinFlecha) do s = s + c partes[#partes + 1] = t .. "=" .. c end
        table.sort(partes)
        print(format("AG %s: %d pasos vivos, %d sin flecha (%s), %d «llega a nivel», %d con 5+ metas (máx %d), %d con lo de ahora a más de 1500 yd, media %.0f yd; ej. %s",
          a.id, a.vivos, s, table.concat(partes, " "), a.subir, a.metas5, a.metasMax, a.lejos, a.nyd > 0 and a.yd / a.nyd or 0, table.concat(a.ejemplos, ", ")))
        tv, tsin, tsub, t5, tl = tv + a.vivos, tsin + s, tsub + a.subir, t5 + a.metas5, tl + a.lejos
      end
      print(format("AGRAZA %s: %d pasos vivos, %d sin flecha (%.1f %%), %d «llega a nivel», %d con 5+ metas, %d con lo de ahora a más de 1500 yd",
        x.raza, tv, tsin, 100 * tsin / math.max(1, tv), tsub, t5, tl))
      for k in pairs(AGS) do AGS[k] = nil end
      for k in pairs(vistoPaso) do vistoPaso[k] = nil end
'''
src = src.replace(marca3, informe + marca3, 1)
# que no falle por los topes de la prueba: solo mide
src = src.replace("REVISA(", "MIDE(")
src = src.replace('PRUEBA_ENTRAR()', 'PRUEBA_ENTRAR()\nlocal function MIDE(ok, msg) if not ok then print("AVISO " .. tostring(msg)) end end', 1)
dst = RAIZ / "tools/banco/analisis156_guias_flecha.lua"
dst.write_bytes(src.encode("utf-8"))
print("escrito", dst)
