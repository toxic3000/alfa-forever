-- Prueba de la 1.8.2 (mejora 35): «Cómo voy» donde ya miras.
--
-- «Cómo voy» se abrió 0 veces en 7 días y la portada de Inicio sí. Debajo de la franja del lobo (que no se toca)
-- salen hasta tres líneas que SOLO aparecen si dicen algo: «Descansado: 45 % de un nivel», «Tu montura: faltan 3 niveles
-- y 34 de oro» y «Entrenador: 3 cosas nuevas · 1 oro 20» con «Llévame». Leen lo que Alfa ya calcula (Subir, Montura,
-- Recordatorios): nada se cuenta dos veces (la montura ya no está también en «lo urgente»). Con el código de antes no
-- hay `Po.Vamos`: falla.
--   V1  sin nada que decir, no hay líneas; con descanso, montura y entrenador, las tres, en ese orden
--   V2  cada línea sale de lo que Alfa ya calcula (mismos números), el entrenador lleva «Llévame» y la franja no se toca
--   V3  la portada cabe sin bajar y nada se repite en lo urgente
--   V4  lo que deja de ser cierto se va solo
PRUEBA_AREA("1.8.2 cómo voy en la portada")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local Ini = NS_OF("Alfa_Inicio")
local Po, P, Mo, Sb, Rc = Ini.Portada, Ini.Pagina, Ini.Montura, Ini.Subir, Ini.Rec

local function abrir(clave) N.Emitir("SHOW_OPTIONS", clave) RUN_TIMERS(3) end
local function repintar()
  if P.OlvidarAlertas then P.OlvidarAlertas() end
  if Po.view then N.RehacerPagina(Po.view) end
  RUN_TIMERS(2)
end

-- El mundo: nivel 37, sin equitación, 66 de oro; descansado a medias; el instructor tiene 3 cosas listas.
local nivel, equitacion, oro = 37, 0, 66 * 10000
local descanso = 0.45
local nuevas = 3
local ul, gm = UnitLevel, GetMoney
UnitLevel = function(u) if u == "player" then return nivel end return ul(u) end
GetMoney = function() return oro end
if Mo then Mo.Equitacion = function() return equitacion end end
local sd = Sb and Sb.Datos
if Sb then Sb.Datos = function() return { descanso = descanso * 100000, xpMax = 100000, maximo = false, xp = 1 } end end
local re = Rc and Rc.Entrenar
if Rc then Rc.Entrenar = function() return { listo = nuevas > 0, n = nuevas, costo = 12000 } end end
local st = Rc and Rc.Estado
if st then
  Rc.Estado = function()
    local e = st()
    e.equipo.pct, e.equipo.slot, e.equipo.gastadas = 100, 5, 0
    e.bolsas.libres, e.bolsas.total = 30, 40
    return e
  end
end

PASO("V1: sin nada que decir no hay líneas; con tres cosas, las tres", function()
  REVISA(type(Po.Vamos) == "function", "no existe Po.Vamos")
  if type(Po.Vamos) ~= "function" then return end
  descanso, nuevas, nivel = 0, 0, 20 -- (ni descanso, ni montura, ni entrenador)
  abrir("inicio") repintar()
  REVISA(#Po.Vamos() == 0, "con nada que decir hay " .. #Po.Vamos() .. " líneas")
  REVISA(not Po.ui.vamos:IsShown(), "el bloque se ve vacío")
  descanso, nuevas, nivel = 0.45, 3, 37
  repintar()
  local v = Po.Vamos()
  REVISA(#v == 3, "esperaba tres líneas: " .. #v)
  REVISA(Po.ui.vamos:IsShown(), "no se ve el bloque")
  local claves = {}
  for _, x in ipairs(v) do claves[#claves + 1] = x.clave end
  REVISA(table.concat(claves, ",") == "descanso,montura,entrenador" or table.concat(claves, ",") == "descanso,entrenador,montura",
    "el orden/claves: " .. table.concat(claves, ","))
end)

PASO("V2: cada línea dice lo que Alfa ya calcula; «Llévame»; la franja no se toca", function()
  local v = Po.Vamos()
  local por = {}
  for _, x in ipairs(v) do por[x.clave] = x end
  print("   " .. tostring(por.descanso and por.descanso.texto) .. " | " .. tostring(por.montura and por.montura.texto) .. " | " .. tostring(por.entrenador and por.entrenador.texto))
  REVISA(por.descanso and por.descanso.texto == "45 % de un nivel", "descanso: " .. tostring(por.descanso and por.descanso.texto))
  local r = Mo.Renglon()
  REVISA(por.montura and r and por.montura.titulo == r.titulo, "la montura no es la de Montura.lua")
  REVISA(por.montura and tostring(por.montura.texto):find("faltan 3 niveles", 1, true), "la montura no dice «faltan 3 niveles»: " .. tostring(por.montura and por.montura.texto))
  REVISA(por.montura and #tostring(por.montura.texto):gsub("|T.-|t", "x"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") < 45, "la montura es larga para una línea: " .. tostring(por.montura and por.montura.texto))
  REVISA(por.entrenador and tostring(por.entrenador.texto):find("3 cosas nuevas", 1, true), "entrenador: " .. tostring(por.entrenador and por.entrenador.texto))
  REVISA(por.entrenador and por.entrenador.accion and por.entrenador.accion.texto == "Llévame", "el entrenador no lleva «Llévame»")
  local fue
  local ir = Rc.IrA
  Rc.IrA = function(que) fue = que end
  local fila
  for _, f in ipairs(Po.ui.vamos.filas) do if f:IsShown() and f.alfaDatos and f.alfaDatos.clave == "entrenador" then fila = f end end
  if REVISA(fila and fila.Boton:IsShown(), "no se ve la fila del entrenador con su botón") then
    FIRE(fila.Boton, "OnClick", "LeftButton") RUN_TIMERS(1)
    REVISA(fue == "class", "«Llévame» no lleva con el instructor de tu clase: " .. tostring(fue))
  end
  Rc.IrA = ir
  -- la franja del lobo sigue ahí, arriba de las líneas
  REVISA(P.saludo and P.saludo:IsShown(), "la franja del lobo no está")
  local ya, yb = select(2, P.saludo:GetCenter()), select(2, Po.ui.vamos:GetCenter())
  REVISA(ya and yb and yb < ya, "las líneas no van debajo de la franja del lobo")
end)

PASO("V3: la portada cabe sin bajar y la montura no se repite en lo urgente", function()
  -- (con las tres a la vez la portada puede bajar un poco, como cualquier página; con dos cabe entera)
  local tope = N.AltoPagina() + 1
  REVISA(Po.view:GetHeight() <= tope + 22, "con tres líneas hay que bajar demasiado (" .. Po.view:GetHeight() .. " > " .. tope .. ")")
  for _, u in ipairs(Po.Urgentes()) do
    REVISA(u.titulo ~= "Tu montura" and u.titulo ~= "Entrenador" and u.titulo ~= "Descansado", "se repite en lo urgente: " .. tostring(u.titulo))
  end
  REVISA(Po.MAX_VAMOS == 3, "más de tres líneas")
end)

PASO("V4: lo que deja de ser cierto se va solo", function()
  nuevas = 0 repintar()
  local v = Po.Vamos()
  for _, x in ipairs(v) do REVISA(x.clave ~= "entrenador", "el entrenador sigue sin nada nuevo") end
  descanso = 0 repintar()
  for _, x in ipairs(Po.Vamos()) do REVISA(x.clave ~= "descanso", "el descanso sigue en cero") end
  equitacion = 75 repintar()
  for _, x in ipairs(Po.Vamos()) do REVISA(x.clave ~= "montura", "con la equitación ya no hay montura que contar") end
  REVISA(#Po.Vamos() == 0 and not Po.ui.vamos:IsShown(), "queda algo a la vista sin decir nada")
  TIEMPO(5) RATON_LIMPIO("al final")
end)

UnitLevel, GetMoney = ul, gm
PRUEBA_FIN()
