-- Análisis 1.5.6 (experiencia): la ventana de Alfa como la ve quien acaba de
-- actualizar. Solo mide (no es prueba de tools/prueba.py).
--   * Hoy: dónde cae cada parte (px desde arriba) contra lo que se ve sin bajar;
--     en especial «Para ti ahora» (Lo nuevo para ti).
--   * La ventana: su tamaño contra la pantalla (BANCO_FIEL: 1365x768 unidades).
--   * Cuántas páginas y secciones hay a la vista en Sencillo y en Completo.
-- Uso: ALFA_DIST=dist156-experiencia BANCO_FIEL=1 python -I tools/escena.py analisis156_experiencia_ventana.lua
PRUEBA_AREA("análisis 1.5.6 ventana")
do
  local d = AlfaNucleo.Datos and AlfaNucleo.Datos("bienvenida")
  if type(d) == "table" then d.respondio = 2 d.visto = 2 d.versionVista = "1.5.4" end
end
UnitLevel = function(u) if u == "player" then return 22 end return 20 end
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local In = NS_OF("Alfa_Inicio")
local O = N.Ventana

local function medirHoy(etiqueta)
  N.Abrir("inicio")
  TIEMPO(3)
  local P = In and In.Pagina
  local win = O and O.frame
  if not (P and P.view and win) then print("HOY: sin página") return end
  local sc = win.Scroll
  local visible = sc and sc.GetHeight and sc:GetHeight() or 0
  local top = P.view:GetTop() or 0
  print(("%s · ventana %dx%d · pantalla %dx%d · área visible de la página %d px · alto total %d px"):format(etiqueta,
    win:GetWidth() or 0, win:GetHeight() or 0, UIParent:GetWidth() or 0, UIParent:GetHeight() or 0, visible, P.view:GetHeight() or 0))
  local partes = {}
  local function anota(nombre, f)
    if f and f.IsShown and f:IsShown() and f.GetTop and f:GetTop() then
      partes[#partes + 1] = { nombre, top - f:GetTop(), f:GetHeight() or 0 }
    end
  end
  anota("saludo/portada", P.saludo) anota("tu plan", P.plan) anota("¿cuánto tiempo?", P.hora) anota("otra", P.otra)
  for _, id in ipairs({ "alEntrar", "alertas", "paraTi", "cerca", "clase", "numeros", "camino", "revision", "diario", "ajustes" }) do
    anota(id, P[id])
  end
  local t = P.tablero
  if t then anota("tarjeta del paso (Accion)", t.Accion) anota("opciones", t.Opciones) anota("rejilla", t.Rejilla) end
  table.sort(partes, function(a, b) return a[2] < b[2] end)
  for _, p in ipairs(partes) do
    print(("   %-28s empieza a %5d px  alto %4d  %s"):format(p[1], p[2], p[3], p[2] >= visible and "(hay que bajar)" or "(a la vista)"))
  end
  win:Hide()
end

PASO("Hoy en Completo", function() medirHoy("HOY (completo)") end)

PASO("secciones y páginas", function()
  for _, modo in ipairs({ "completo", "sencillo" }) do
    N.PonerAjuste("bienvenida.modo", modo)
    TIEMPO(1)
    local secs, pags = {}, 0
    for _, s in ipairs(O.SECCIONES or {}) do
      local n = 0
      for _, k in ipairs(s.pages) do if N.PaginaVisible(k) and N.ModuloPorId and N.ModuloPorId(k) ~= nil then n = n + 1 end end
      if n > 0 then secs[#secs + 1] = s.label .. "(" .. n .. ")" pags = pags + n end
    end
    print(("MODO %s: %d secciones, %d páginas: %s"):format(modo, #secs, pags, table.concat(secs, ", ")))
  end
  N.PonerAjuste("bienvenida.modo", nil)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
