-- Prueba de la 1.7.0 (frente G: G1): el botón de la manada en cada objetivo del rastreador (cuántos
-- lobos llevan esa misión, por 1M) y «Buscar quién la hace» siempre en el clic derecho. Reemplaza el
-- aviso «X también hace Y». Con el código de antes no hay botón ni línea en el menú, y sí sale el aviso.
--   * cuenta solo lobos frescos, sin los de tu grupo ni los silenciados;
--   * el clic abre «Cazan contigo» de ESA misión;
--   * el botón no tapa el conteo ni se sale de la fila, y en combate no toma el ratón;
--   * sin nadie de la manada, la línea del menú sigue ahí (KPI: 2 clics para buscar quién la hace).
PRUEBA_AREA("1.7.0 rastreador en manada")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N, K = AlfaNucleo, AlfaNucleo.Kit
local T = M170
local MN = T.MN
local Rs = NS_OF("Alfa_Rutas").Rastreador

T.Compartir(true)
local G = T.Guia()
local function fila(q)
  for _, f in ipairs(Rs.FilasMeta()) do if f:IsShown() and f.alfaMeta and f.alfaMeta.quest == q then return f end end
  return nil
end
local function repintar() RUN_TIMERS(3) Rs.Pintar() RUN_TIMERS(2) end
local function menu(q)
  -- (solo sale la fila del paso vivo: la de otra misión, la misma fila con su meta)
  local f = fila(q) or { alfaPaso = fila(33).alfaPaso, alfaMeta = { t = "complete", quest = q, status = "active", title = T.log[q].titulo } }
  local ops
  local km = K.Menu
  K.Menu = function(_, l, _, fn) ops = l ops.fn = fn end
  Rs.MenuMeta(f)
  K.Menu = km
  return ops or {}
end
local function linea(ops, texto)
  for _, o in ipairs(ops) do if o.texto == texto then return o end end
  return nil
end

PASO("sin nadie: ni botón ni aviso, y el menú ya trae «Buscar quién la hace»", function()
  local f = fila(33)
  if not REVISA(f, "no está la fila de la misión 33") then return end
  REVISA(not (f.Manada and f.Manada:IsShown()), "el botón de la manada sale con cero lobos")
  local o = linea(menu(33), "Buscar quién la hace")
  REVISA(o, "el clic derecho no trae «Buscar quién la hace»")
end)

PASO("un lobo de tu zona lleva la 33: el botón dice 1, sin avisos", function()
  T.avisos = {}
  T.lobo("Ana Smith", 0.43, 0.66, 13, "ROGUE")
  T.llega("1M|33,555", "Ana Smith")
  repintar()
  local f = fila(33)
  REVISA(f and f.Manada and f.Manada:IsShown() and f.Manada.Num:GetText() == "1", "el botón no dice 1")
  local avisos = {}
  for _, a in ipairs(T.avisos) do avisos[#avisos + 1] = tostring(a.titulo) .. ": " .. tostring(a.texto) end
  REVISA(#T.avisos == 0, "sigue saliendo el aviso «también hace»: " .. table.concat(avisos, " / "))
  REVISA(f and f.Cuenta:IsShown() and f.Cuenta:GetText() == "3/8", "el botón se comió el conteo")
  -- a la izquierda del conteo, dentro de la fila y sin encimarse con él ni con el texto
  local ml, mr = f.Manada:GetLeft(), f.Manada:GetRight()
  local cl, fl, fr = f.Cuenta:GetLeft(), f:GetLeft(), f:GetRight()
  REVISA(ml and cl and mr <= cl + 0.5 and ml >= fl, ("el botón se encima: %s-%s con el conteo en %s (fila %s-%s)"):format(tostring(ml), tostring(mr), tostring(cl), tostring(fl), tostring(fr)))
  REVISA(f.Texto:GetRight() and f.Texto:GetRight() <= ml + 0.5, "el texto se mete bajo el botón")
end)

PASO("el clic abre «Cazan contigo» de esa misión", function()
  CLIC(fila(33).Manada)
  local v = MN.CazanContigo and MN.CazanContigo.Ventana()
  REVISA(v and v:IsShown() and MN.CazanContigo.Mision() == 33, "el clic no abrió la ventana de la 33")
  if v then MN.CazanContigo.Cerrar() end
  local o = linea(menu(7), "Buscar quién la hace")
  if REVISA(o, "la 7 no trae la línea") then
    local ops = menu(7)
    if type(o.valor) == "function" then o.valor() elseif ops.fn then ops.fn(o.valor) end
    REVISA(MN.CazanContigo.Mision() == 7, "la línea del menú no abrió la ventana de la 7: " .. tostring(MN.CazanContigo.Mision()))
    MN.CazanContigo.Cerrar()
  end
end)

PASO("cuenta bien: otro lobo, uno silenciado, uno de tu grupo y uno viejo", function()
  T.llega("1M|33", "Beto Ruiz")
  T.llega("1M|33", "Dana Ruiz")
  MN.Callados.Poner("Dana Ruiz", true)
  repintar()
  local f = fila(33)
  REVISA(f.Manada.Num:GetText() == "2", "contó al silenciado: " .. tostring(f.Manada.Num:GetText()))
  local eg = MN.U.EnMiGrupo
  MN.U.EnMiGrupo = function(n) return MN.U.Clave(n) == MN.U.Clave("Beto Ruiz") end
  N.Emitir("ALFA_MANADA_MISIONES")
  repintar()
  REVISA(fila(33).Manada.Num:GetText() == "1", "contó a quien ya va en tu grupo")
  MN.U.EnMiGrupo = eg
  NOW = NOW + 901 -- (CADUCA: 15 min)
  MN.Juntos.OfrecerATodos()
  repintar()
  REVISA(not fila(33).Manada:IsShown(), "siguió contando a quien ya no dice nada")
end)

PASO("la Red no habla de más: un lobo nuevo con la 33 repinta, uno con otra cosa no", function()
  local oidos = 0
  N.Escuchar("ALFA_MANADA_MISIONES", function() oidos = oidos + 1 end)
  T.llega("1M|33", "Joel Mar")
  local con = oidos
  T.llega("1M|999", "Karla Sol")
  REVISA(con == 1 and oidos == 1, "el rastreador se repinta por misiones que no llevas: " .. oidos)
end)

PASO("en la vista amplia el botón sigue ahí y no se encima", function()
  N.PonerAjuste("rutas.seguimientoCompleto", true)
  repintar()
  local f = fila(33)
  REVISA(f and f.Manada and f.Manada:IsShown(), "en la vista amplia no sale el botón")
  REVISA(f and f.Manada:GetRight() <= f.Cuenta:GetLeft() + 0.5 and f.Texto:GetRight() <= f.Manada:GetLeft() + 0.5, "en la vista amplia el botón se encima")
  N.PonerAjuste("rutas.seguimientoCompleto", false)
  repintar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
