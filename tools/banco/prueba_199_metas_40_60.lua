-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.9 (10): las metas del 40 al 60.
--
-- Al aprender a montar, Planes decía «elige otro plan» y hasta el 55 no había nada que seguir.
--   M1  al terminar el plan de la montura, su aviso ofrece el escalón; nada empieza sin su clic
--   M2  el escalón: dos niveles, el entrenador; sin haberlo visto no da cifra y manda con él
--   M3  visto el entrenador, el oro es lo que de verdad cuesta (con la bolsa), y se vuelve a ofrecer con sus precios
--   M4  con uno en marcha no se ofrece otro igual solo porque cambió un precio
--   M5  la épica sale desde el 50, no antes; la portada, igual
--   M6  sin saber montar no sale ninguna de las dos; en el 60, el escalón ya no
--   M7  el escalón promete solo lo que lleva; si no lleva nada más que subir, no se ofrece
--   M8  a un nivel de la épica no dice «Te faltan 1 nivel»
-- Con el código de antes no existen esas plantillas: falla.
PRUEBA_AREA("1.9.9 metas del 40 al 60")
JUGADOR({ bando = "Horda", raza = "Orco", clase = "WARRIOR", nivel = 40 })
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Ru, In = NS_OF("Alfa_Rutas"), NS_OF("Alfa_Inicio")
local Pl = Ru.Planes
local nivel, oro, equitacion = 40, 1500000, 0
UnitLevel = function(u) return (u == nil or u == "player") and nivel or 1 end
GetMoney = function() return oro end
local rango = N.Cliente.RangoOficio
N.Cliente.RangoOficio = function(l) if l == 762 then return equitacion, equitacion end return rango(l) end
AlfaBolsas = AlfaBolsas or {}
AlfaBolsas.SiguienteBolsa = function() return { item = 4497, casillas = 10, como = "comprar", costo = 20000 } end
local mejora
AlfaBuilds.MejorarEquipo = function() return mejora or false end
local avisos = {}
local av = K.Aviso
K.Aviso = function(o) avisos[#avisos + 1] = o return true end
for _, pl in ipairs(Pl.Lista()) do Pl.Borrar(pl.id) end
local function idea(clave) for _, p in ipairs(Pl.Plantillas()) do if p.clave == clave then return p end end return nil end
local function meta(p, tipo) for _, m in ipairs(p and p.metas or {}) do if m.tipo == tipo then return m end end return nil end

PASO("M1: el aviso de la montura ofrece lo que sigue", function()
  Pl.SeguirPlantilla("montura")
  local pl = Pl.Activo()
  if not REVISA(pl, "no sigue el plan de la montura") then return end
  for _, m in ipairs(pl.metas) do if m.tipo ~= "prof" then Pl.MarcarHecha(pl, m, true) end end
  avisos = {}
  equitacion, oro = 75, 50000
  FIRE_EVENT("SKILL_LINES_CHANGED") RUN_TIMERS(2)
  local fin
  for _, a in ipairs(avisos) do if tostring(a.titulo):find("Terminaste", 1, true) then fin = a end end
  if not REVISA(fin, "no dice que terminó") then return end
  print("AVISO M1: " .. tostring(fin.texto) .. " [" .. tostring(fin.accion and fin.accion.texto) .. "]")
  REVISA(tostring(fin.texto):find("Tu siguiente escalón", 1, true), "no ofrece lo que sigue: " .. tostring(fin.texto))
  REVISA(Pl.Activo() == pl, "cambió de plan sin su clic")
  fin.accion.alClic() RUN_TIMERS(2)
  local a = Pl.Activo()
  REVISA(a and a.plantilla == "escalon", "su botón no empieza el escalón")
  if a then Pl.Borrar(a.id) end
end)

PASO("M2: sin haber visto a su entrenador", function()
  local p = idea("escalon")
  if not REVISA(p, "Planes no ofrece nada en el 40") then return end
  print("IDEA M2: " .. p.nombre .. " | " .. p.texto)
  REVISA(meta(p, "nivel") and meta(p, "nivel").nivel == 42, "el escalón no es de dos niveles")
  REVISA(p.metas[1].tipo == "lugar" and p.metas[1].servicio == "class", "no manda primero con su entrenador")
  REVISA(p.texto:find("así Alfa ve cuánto cuestan", 1, true), "no dice por qué ir: " .. p.texto)
  REVISA(meta(p, "objeto") and meta(p, "objeto").item == 4497, "no trae la bolsa que sigue")
end)

local viejo = Pl.DesdePlantilla("escalon")
PASO("M3: visto el entrenador, sus precios", function()
  local SERV = { { "Golpe mortal", "Rango 2", "unavailable", 42, 60000 }, { "Rajar", "Rango 3", "available", 40, 30000 }, { "Ejecutar", "Rango 9", "unavailable", 56, 900000 } }
  GetNumTrainerServices = function() return #SERV end
  GetTrainerServiceInfo = function(i) local s = SERV[i] return s[1], s[2], s[3] end
  GetTrainerServiceLevelReq = function(i) return SERV[i][4] end
  GetTrainerServiceCost = function(i) return SERV[i][5] end
  IsTradeskillTrainer = function() return false end
  FIRE_EVENT("TRAINER_SHOW") RUN_TIMERS(2) FIRE_EVENT("TRAINER_CLOSED") RUN_TIMERS(2)
  local p = idea("escalon")
  if not REVISA(p, "ya no lo ofrece") then return end
  print("IDEA M3: " .. p.texto)
  -- 9 de oro de habilidades hasta el 42 (la del 56 no) y 2 de la bolsa
  REVISA(meta(p, "oro") and meta(p, "oro").cobre == 110000, "el oro no es lo que cuesta: " .. tostring(meta(p, "oro") and meta(p, "oro").cobre))
  REVISA(not p.texto:find("así Alfa ve", 1, true), "sigue mandando a verlo")
  REVISA(viejo and not Pl.YaLaTienes(p), "con los precios nuevos no lo ofrece otra vez")
end)

PASO("M3b: su mejor arma a su alcance, con su precio", function()
  mejora = { piezas = {}, arma = { tipo = "vende", id = 922, npc = 3361, precio = 40000, mejora = 18 } }
  local p = idea("escalon")
  local arma
  for _, m in ipairs(p and p.metas or {}) do if m.item == 922 then arma = m end end
  print("IDEA M3b: " .. tostring(p and p.texto))
  REVISA(arma and arma.fuente, "no trae el arma ni de dónde sale")
  REVISA(meta(p, "oro") and meta(p, "oro").cobre == 150000, "el oro no suma el arma: " .. tostring(meta(p, "oro") and meta(p, "oro").cobre))
  mejora = nil
end)

PASO("M4: en marcha, no se repite", function()
  local pl = Pl.DesdePlantilla("escalon")
  REVISA(pl and pl == viejo, "no renovó el que tenía")
  AlfaBolsas.SiguienteBolsa = function() return nil end
  local p = idea("escalon")
  REVISA(p and Pl.YaLaTienes(p), "lo ofrece otra vez porque ya tiene la bolsa")
end)

PASO("M5: la épica, desde el 50", function()
  nivel = 49
  REVISA(idea("epica") == nil, "la ofrece antes del 50")
  REVISA(In.Montura.Estado().meta == nil, "la portada la pide antes del 50")
  nivel, oro = 50, 2000000
  local p = idea("epica")
  if not REVISA(p, "no la ofrece en el 50") then return end
  print("IDEA M5: " .. p.nombre .. " | " .. p.texto)
  REVISA(meta(p, "oro") and meta(p, "oro").cobre == 10000000 and p.texto:find("unos", 1, true), "su oro: " .. p.texto)
  REVISA(meta(p, "nivel") and meta(p, "nivel").nivel == 60 and meta(p, "prof") and meta(p, "prof").nivel == 150, "sus metas no son nivel 60 y aprender")
  local e = In.Montura.Estado()
  REVISA(e.meta and e.meta.epica and e.meta.oro == meta(p, "oro").cobre, "la portada dice otra cosa")
  REVISA(idea("escalon"), "en el 50 ya no hay escalón corto")
end)

PASO("M7: promete solo lo que lleva", function()
  local bolsas, por, n0 = AlfaBolsas.SiguienteBolsa, N.PorAprender, nivel
  nivel, mejora = 41, nil
  AlfaBolsas.SiguienteBolsa = function() return nil end
  N.PorAprender = function() return 0, 0, true end
  local p = idea("escalon")
  REVISA(p == nil, "ofrece un plan que solo dice «sube de nivel»: " .. tostring(p and p.texto))
  AlfaBolsas.SiguienteBolsa = function() return { item = 4497, casillas = 10, como = "comprar", costo = 20000 } end
  p = idea("escalon")
  if REVISA(p, "con una bolsa ya no lo ofrece") then
    print("IDEA M7: " .. p.texto)
    REVISA(p.texto:find("Hasta el nivel 42", 1, true) == 1 and not p.texto:find("habilidades", 1, true) and not p.texto:find("arma", 1, true), "promete lo que no trae: " .. p.texto)
  end
  AlfaBolsas.SiguienteBolsa, N.PorAprender, nivel = bolsas, por, n0
end)

PASO("M8: un nivel, en singular", function()
  local o0, uc = oro, UnitClass
  nivel, equitacion, oro = 59, 75, 60000
  local p = idea("epica")
  print("IDEA M8: " .. tostring(p and p.texto))
  REVISA(p and p.texto:find("1 nivel", 1, true) and not p.texto:find("faltan 1 nivel", 1, true), "dice: " .. tostring(p and p.texto))
  UnitClass = function() return "Brujo", "WARLOCK", 9 end
  p = idea("epica")
  print("IDEA M8: " .. tostring(p and p.texto))
  REVISA(p and p.texto:find("1 nivel", 1, true) and not p.texto:find("faltan 1 nivel", 1, true), "brujo: " .. tostring(p and p.texto))
  UnitClass, oro = uc, o0
end)

PASO("M6: a quien no le toca", function()
  nivel, equitacion = 45, 0
  REVISA(idea("escalon") == nil and idea("epica") == nil, "las ofrece sin saber montar")
  nivel, equitacion = 60, 150
  REVISA(idea("escalon") == nil and idea("epica") == nil, "las ofrece con todo hecho")
end)

PASO("el ratón sigue siendo del jugador", function() K.Aviso = av TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
