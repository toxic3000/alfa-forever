-- Prueba de la 1.7.0 (E12): en el rastreador, una misión que pide juntar dice quién suelta el objeto
-- y con cuánta probabilidad («Lo suelta X · aprox. 80 %», de los datos de Alfa; «82 % en lo que
-- viste» con 10 o más cuerpos tuyos). Antes solo el clic derecho, y solo en metas de juntar.
PRUEBA_AREA("1.7.0 rastreador con %")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N = AlfaNucleo
local T = M170
local Ru = NS_OF("Alfa_Rutas")
local Rs, Dd = Ru.Rastreador, Ru.DeDonde
T.Guia()
local AD = AlfaDatos
local function fila(q)
  for _, f in ipairs(Rs.FilasMeta()) do if f:IsShown() and f.alfaMeta and f.alfaMeta.quest == q then return f end end
  return nil
end

PASO("la 33 pide juntar carne de lobo: dice quién la suelta y con cuánto", function()
  local f = fila(33)
  local t = f and T.TextoFila(f) or "" -- (va bajo su objetivo: f.Pide)
  REVISA(t:find("Lo suelta", 1, true) and t:find("%d %%"), "no dice quién lo suelta ni el %: " .. t)
  REVISA(t:find("aprox.", 1, true), "el % de las bases se dice sin «aprox.»: " .. t)
  REVISA(not t:find("%d%%"), "el % va pegado al número: " .. t)
end)

PASO("el objeto que pide una meta: juntar, hacer (con o sin partes), y matar no tiene", function()
  REVISA(Dd.ObjetoDeMeta and Dd.ObjetoDeMeta({ t = "complete", quest = 33 }) == 750, "la 33 no pide la carne dura (750)")
  REVISA(Dd.ObjetoDeMeta and Dd.ObjetoDeMeta({ t = "collect", quest = 33, item = 769 }) == 769, "una meta de juntar no usa su objeto")
  REVISA(Dd.ObjetoDeMeta and Dd.ObjetoDeMeta({ t = "complete", quest = 7 }) == nil, "matar kobolds pide un objeto")
  REVISA(Dd.LineaMeta and Dd.LineaMeta({ t = "turnin", quest = 33 }) == nil, "una entrega dice de dónde sale")
end)

PASO("el mejor: primero el de tu continente y luego el de más %; de los que viste, tu cuenta", function()
  if not REVISA(Dd.Linea, "falta DeDonde.Linea") then return end
  local lugares = { [1001] = { { c = 1, wx = 0, wy = 0 } }, [1002] = { { c = 0, wx = -8900, wy = -100 } } }
  local visto = { n = 9, k = 11 }
  CON(AD, {
    Fuentes = function(i) return i == 999 and { pnj = { { id = 1001, pct = 90 }, { id = 1002, pct = 40 } } } or nil end,
    Mundo = function(ref) return lugares[ref] end,
    Nombre = function(_, id) return id == 1002 and "Raptor del Risco" or "Otro" end,
    BotinListo = function() return true end,
    SueltaConLoVisto = function(id) return id == 1002 and { objetos = { { id = 999, pct = 40, visto = visto } } } or nil end,
    PctBotin = function(o) return 100 * o.visto.n / o.visto.k end,
  }, function()
    Dd.Olvidar()
    local t = Dd.Linea(999)
    REVISA(t and t:find("Lo suelta Raptor del Risco", 1, true), "no puso primero al de tu continente: " .. tostring(t))
    REVISA(t and t:find("82 %% en lo que viste"), "con 11 cuerpos tuyos no dijo lo que viste: " .. tostring(t))
    visto.k, visto.n = 4, 3 -- (menos de BOTIN_SEGURO: el aprox. de las bases)
    Dd.Olvidar()
    t = Dd.Linea(999)
    REVISA(t and t:find("aprox. 40 %%"), "con 4 cuerpos dio por seguro lo tuyo: " .. tostring(t))
  end)
  Dd.Olvidar()
end)

PASO("en combate no se calcula nada nuevo (sale lo de antes) y se guarda 30 s", function()
  if not REVISA(Dd.Linea, "falta DeDonde.Linea") then return end
  Dd.Olvidar()
  local pedidos, f0 = 0, AD.Fuentes
  local ic = InCombatLockdown
  CON(AD, { Fuentes = function(i) pedidos = pedidos + 1 return f0(i) end }, function()
    InCombatLockdown = function() return true end
    REVISA(Dd.Linea(750) == nil and pedidos == 0, "calculó en combate")
    InCombatLockdown = ic
    local a = Dd.Linea(750)
    REVISA(a and pedidos == 1 and Dd.Linea(750) == a and pedidos == 1, "no guardó la línea: " .. pedidos .. " cuentas")
    NOW = NOW + Dd.CADA_LINEA + 1
    InCombatLockdown = function() return true end
    REVISA(Dd.Linea(750) == a and pedidos == 1, "en combate no usó la línea de antes")
    InCombatLockdown = ic
    Dd.Linea(750)
    REVISA(pedidos == 2, "pasados 30 s no la rehízo")
  end)
  InCombatLockdown = ic
end)

PASO("el clic derecho: «¿De dónde sale?» también en «hacer la misión»", function()
  local f = fila(33)
  local ops
  local km = N.Kit.Menu
  N.Kit.Menu = function(_, l) ops = l end
  Rs.MenuMeta(f)
  N.Kit.Menu = km
  local hay = false
  for _, o in ipairs(ops or {}) do if o.texto == "¿De dónde sale?" then hay = true end end
  REVISA(hay, "una meta que pide juntar no ofrece «¿De dónde sale?»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
-- Un carácter de control en un renglón sale como un cuadrito en la pantalla.
PASO("los renglones salen limpios, sin caracteres rotos", function()
  local vistos = 0
  for _, f in ipairs(Rs.FilasMeta()) do
    if f:IsShown() then
      local s = tostring(T.TextoFila(f) or "")
      if s ~= "" then vistos = vistos + 1 end
      REVISA(not s:find("[%z\1-\8\11-\31]"), "un renglón trae un carácter roto: " .. s:gsub("%c", "?"))
    end
  end
  REVISA(vistos > 0, "no hay ningún renglón que revisar")
end)
PRUEBA_FIN()
