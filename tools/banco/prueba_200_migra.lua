-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_193
-- banco: BANCO_REVISA_GUARDADO=1
-- Prueba de la 2.0.0: quien salta de la 1.9.3 a la 2.0.0 no pierde nada, no ve errores ni avisos repetidos.
--
-- La cuenta la escribió la 1.9.3 (tools/banco/cuentas/cuenta_193.lua: sus planes, sus ajustes cambiados, su registro, sus
-- compras). Se compara hoja por hoja lo
-- que traía con lo que hay al entrar: lo que falte se dice con su ruta.
PRUEBA_AREA("2.0.0 de la 1.9.3 a la 2.0.0")
AVISOS_REPETIDOS_VIGILAR = true
local ANTES = {}
do
  local f = assert(loadfile("tools/banco/cuentas/cuenta_193.lua"))
  setfenv(f, ANTES) f()
end
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
local N = R170.Entrar({ ajustes = false })
local Ru = R170.Ru

-- Lo que se vence o se rehace solo (con su razón); lo demás no puede faltar.
local SE_REHACE = {
  { "^AlfaNucleoDB%.medidas", "mediciones de rendimiento, solo las últimas" },
  { "^AlfaNucleoCharDB%.bienvenida%.aulloSesion$", "vale para una sola sesión" },
  { "^AlfaNucleoCharDB%.inicio%.sesiones%.%d+%.%a+$", "la lista de sesiones corre un lugar al empezar otra" },
  { "^AlfaNucleoCharDB%.rutas%.ciudad$", "la cuenta de paradas de antes de la 1.9.8" },
  { "^AlfaNucleoDB%.comercio%.reinos%.[^%.]+%.%a+2?$", "los precios guardados en corto, que se abren al usarse (abajo se revisan)" },
  { "^AlfaNucleoDB%.mazmorras%.entradas%.dire%-maul$", "la 1.9.6 la parte en sus alas (abajo se revisan)" },
  { "^AlfaNucleoDB%.mazmorras%.entradas%.scarlet%-monastery$", "la 1.9.6 la parte en sus alas (abajo se revisan)" },
}
local function aceptada(ruta)
  for _, x in ipairs(SE_REHACE) do if ruta:find(x[1]) then return x[2] end end
end
local hojas, faltan, cambian = 0, {}, {}
local function compara(a, b, ruta, hondo)
  for k, v in pairs(a) do
    local r = ruta .. "." .. tostring(k)
    local w = type(b) == "table" and b[k] or nil
    if type(b) == "table" and w == nil and b[k] == false then w = false end
    if type(v) == "table" then
      if type(w) ~= "table" then
        if next(v) ~= nil and not aceptada(r) then faltan[#faltan + 1] = r .. " (tabla)" end
      elseif hondo < 12 then compara(v, w, r, hondo + 1) end
    else
      hojas = hojas + 1
      if w == nil then if not aceptada(r) then faltan[#faltan + 1] = r end
      elseif w ~= v and type(v) ~= "number" then cambian[#cambian + 1] = r .. ": " .. tostring(v):sub(1, 40) .. " -> " .. tostring(w):sub(1, 40) end
    end
  end
end

do
  PASO("lo guardado llega entero", function()
    REVISA(type(ANTES.AlfaDB) == "table" and type(ANTES.AlfaCharDB) == "table" and type(ANTES.AlfaNucleoDB) == "table", "la cuenta de la 1.9.3 no se leyó")
    for nombre, t in pairs(ANTES) do if type(t) == "table" then compara(t, rawget(_G, nombre), nombre, 1) end end
    table.sort(faltan) table.sort(cambian)
    print(("KPI %d datos de la 1.9.3: faltan %d, cambian %d textos o interruptores"):format(hojas, #faltan, #cambian))
    for i = 1, math.min(60, #faltan) do print("   falta " .. faltan[i]) end
    for i = 1, math.min(40, #cambian) do print("   cambia " .. cambian[i]) end
    REVISA(hojas > 5000, "solo " .. hojas .. " datos: la cuenta no se leyó")
    REVISA(#faltan == 0, #faltan .. " datos se perdieron: " .. table.concat(faltan, ", ", 1, math.min(8, #faltan)))
  end)
end

PASO("sus ajustes, sus planes y sus cuentas siguen", function()
  local n = 0
  local function ajustes(a, b, ruta)
    for k, v in pairs(a) do
      local w = type(b) == "table" and b[k]
      if type(v) == "table" then ajustes(v, w, ruta .. k .. ".")
      else
        n = n + 1
        REVISA(w == v, "el ajuste " .. ruta .. k .. " era " .. tostring(v) .. " y quedó " .. tostring(w))
      end
    end
  end
  ajustes(ANTES.AlfaDB.settings, N.BaseAjustes().settings, "")
  print("   " .. n .. " ajustes iguales")
  local plan, montura
  for _, p in ipairs(Ru.Planes.Lista()) do
    if p.nombre == "Mi plan de cobre" then plan = p end
    if p.plantilla == "montura" then montura = p end
  end
  REVISA(plan and #plan.metas == 2, "el plan que armó no está")
  REVISA(montura, "el plan de la montura no está")
  local s = NS_OF("Alfa_Comercio").Movimientos()
  local alas = 0
  for k in pairs(AlfaNucleoDB.mazmorras.entradas) do if k:find("^dire%-maul%-") or k:find("^scarlet%-monastery%-") then alas = alas + 1 end end
  REVISA(alas == 7, "las entradas de La Masacre y del Monasterio quedaron en " .. alas .. " partes y son 7")
  -- los precios que ya sabía: los mismos objetos en el mismo reino (podar los de hace más de un mes es normal)
  local Co = NS_OF("Alfa_Comercio")
  Co.AbrirDatos(ANTES.AlfaNucleoDB.comercio) Co.AbrirDatos()
  local sabia, sabe = 0, 0
  for clave, r in pairs(ANTES.AlfaNucleoDB.comercio.reinos) do
    for id in pairs(type(r) == "table" and r.p or {}) do
      sabia = sabia + 1
      local hoy = Co.Datos().reinos[clave]
      if hoy and hoy.p and hoy.p[id] then sabe = sabe + 1 end
    end
  end
  print(("   precios: sabía %d, sabe %d"):format(sabia, sabe))
  REVISA(sabia >= 40 and sabe == sabia, "de " .. sabia .. " precios quedan " .. sabe)
  local s = Co.Movimientos()
  local tenia = 0
  for _ in ipairs(ANTES.AlfaNucleoCharDB.comercio.semana) do tenia = tenia + 1 end
  REVISA(#s >= tenia, "de sus " .. tenia .. " compras y ventas quedan " .. #s)
  REVISA(#N.MigracionesSaltadas() == 0, "una migración falló")
  REVISA(N.DatosDanados() == nil, "dice que los datos llegaron dañados")
end)

PASO("juega una hora sin errores ni avisos repetidos", function()
  local antes = #ERRORS
  for _, p in ipairs({ "inicio", "rutas", "planes", "mundo", "combate", "comodidades", "comercio", "bolsas", "manada", "mazmorras" }) do
    N.Emitir("SHOW_OPTIONS", p) RUN_TIMERS(2)
  end
  for i = 1, 6 do R170.Ir(1417, 0.3 + i * 0.05, 0.4) TIEMPO(600) RUN_TIMERS(1) end
  REVISA(#ERRORS == antes, (#ERRORS - antes) .. " errores")
end)

PASO("lo nuevo: un solo resumen corto, con algo de cada versión, y no vuelve", function()
  -- (se mira lo que ve quien viene de la 1.9.3 con todo lo demás ya visto)
  local Bv = NS_OF("Alfa_Bienvenida")
  local nota = Bv.ResumenDeSalto(Bv.NotasDelSalto("1.9.3", Bv.VersionAlfa()), "1.9.3", Bv.VersionAlfa())
  local de, letras = {}, 0
  for _, x in ipairs(nota.puntos) do
    de[x.de] = true
    letras = letras + #x[2]
    print("   " .. x.de .. "  " .. x[2])
  end
  print(("KPI lo nuevo: %d versiones, %d renglones, %d letras"):format(nota.nVersiones, #nota.puntos, letras))
  REVISA(nota.nVersiones >= 6, "solo junta " .. nota.nVersiones .. " versiones")
  REVISA(#nota.puntos >= 5 and #nota.puntos <= 7, "trae " .. #nota.puntos .. " renglones")
  REVISA(letras <= 1200, "es una pared de texto: " .. letras .. " letras")
  for _, v in ipairs({ "1.9.4", "1.9.5", "1.9.6", "1.9.7", "1.9.8", "1.9.9" }) do REVISA(de[v], "no dice nada de la " .. v) end
  REVISA(Bv.AbrirNotas(nota) and Bv.NotasVisibles(), "la ventana no abre")
  RUN_TIMERS(1)
  Bv.CerrarNotas()
  REVISA(Bv.NotasPorVer() == nil, "volvería a salir")
end)
PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN()
