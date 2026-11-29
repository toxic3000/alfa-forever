-- Prueba de la 1.4.9, paquete D: Bolsas y Enciclopedia.
--
--   Viaje  «Llévame al comerciante / al banco» por «Buscar cerca» de Alfa
--          (AlfaCerca), sin el Nav.nearby del motor.
--   O41    La línea «Tienes N» del cuadro se guarda por objeto hasta que algo cambie.
--   O42    «Contra lo que llevas» se guarda por enlace hasta cambiar lo puesto.
--   O43    El enlace se guarda solo si dice algo más que el id.
--   U64    La cabecera: nombres en los botones si sobra lugar, y la leyenda.
--   R47    Nunca vender lo que pide una misión que puedes tomar.
--   R59    «Cómo se consigue» de la Enciclopedia sin el Codex (AlfaDatos.Fuentes).
PRUEBA_AREA("1.4.9 bolsas y enciclopedia (paquete D)")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local B = NS_OF("Alfa_Bolsas")
local En = NS_OF("Alfa_Enciclopedia")
local V, D, S, Co, Pm = B.Ventana, B.Datos, B.Sugerencias, B.Comparar, B.ParaMisiones
local AD = rawget(_G, "AlfaDatos")

---------------------------------------------------------------------------
PASO("Viaje: llevarte al comerciante con «Buscar cerca» de Alfa", function()
  local nav = A.Nav
  A.Nav = nil -- (sin el motor: Nav.nearby no existe)
  local Ce = rawget(_G, "AlfaCerca")
  REVISA(type(Ce) == "table", "no hay AlfaCerca")
  local pedido
  local ir = Ce.Ir
  Ce.Ir = function(t) pedido = t return true end
  REVISA(S.LlevarComerciante() == true and pedido == "vendor", "no pidió el comerciante a «Buscar cerca»: " .. tostring(pedido))
  REVISA(S.LlevarBanco() == true and pedido == "bank", "no pidió el banco a «Buscar cerca»: " .. tostring(pedido))
  Ce.Ir = ir
  A.Nav = nav
end)

PASO("O41: «Tienes N» se arma una vez por objeto hasta que algo cambie", function()
  local r = D.Actual()
  REVISA(r, "no hay registro del personaje")
  r.bolsas = r.bolsas or {}
  r.bolsas[0] = { n = 2, [1] = { i = 2589, c = 7 } }
  r.v = (tonumber(r.v) or 0) + 1
  D.OlvidarLineas()
  local antes = D.lineasArmadas
  local t1 = D.LineaCuadro(2589)
  for _ = 1, 50 do D.LineaCuadro(2589) end
  REVISA(t1 and t1:find("7", 1, true), "la línea no cuenta los 7: " .. tostring(t1))
  REVISA(D.lineasArmadas - antes == 1, "pasar el ratón 51 veces armó la línea " .. (D.lineasArmadas - antes) .. " veces")
  r.bolsas[0][2] = { i = 2589, c = 5 }
  r.v = r.v + 1
  local t2 = D.LineaCuadro(2589)
  REVISA(t2 and t2:find("12", 1, true), "con una foto nueva la línea no cambió: " .. tostring(t2))
end)

PASO("O42: «Contra lo que llevas» se guarda hasta cambiar lo puesto", function()
  local E0 = N.Equipo
  local comparar = 0
  N.Equipo = {
    Activo = function() return true end,
    Comparar = function() comparar = comparar + 1 return { ranura = 5, usable = true, vacia = true } end,
    Info = function() return { inv = 5, stats = { str = 5 } } end,
    Pesos = function() return { str = 1 } end,
  }
  local link = "|cff1eff00|Hitem:70010::::::::|h[Pechera]|h|r"
  Co.Olvidar()
  for _ = 1, 20 do Co.Linea(link) end
  local n1 = comparar
  REVISA(n1 >= 1 and n1 <= 2, "20 veces el ratón sobre la misma pieza compararon " .. n1 .. " veces")
  FIRE_EVENT("PLAYER_EQUIPMENT_CHANGED", 5, false)
  Co.Linea(link)
  REVISA(comparar > n1, "al cambiar lo que llevas puesto no volvió a comparar")
  N.Equipo = E0
  Co.Olvidar()
end)

PASO("O43: el enlace solo se guarda si dice algo más que el id", function()
  local comun = "|cffffffff|Hitem:2589::::::::12:::::|h[Paño de lino]|h|r"
  local rico = "|cff1eff00|Hitem:15210:0:0:0:0:0:1017:12345:12:::::|h[Espada del oso]|h|r"
  local encantado = "|cff1eff00|Hitem:2488:241::::::12:::::|h[Hacha]|h|r"
  REVISA(D.EnlaceUtil(comun) == nil, "el enlace de un objeto común se guarda igual")
  REVISA(D.EnlaceUtil(rico) == rico, "el enlace con sufijo no se guardó")
  REVISA(D.EnlaceUtil(encantado) == encantado, "el enlace encantado no se guardó")
  local e = D.Enlace({ i = 2589 })
  REVISA(type(e) == "string" and e:find("2589", 1, true), "sin enlace guardado no se rehace del id: " .. tostring(e))
  -- Lo que guarda la foto de una bolsa.
  local CC = C_Container
  local real = { n = CC.GetContainerNumSlots, info = CC.GetContainerItemInfo }
  CC.GetContainerNumSlots = function() return 2 end
  CC.GetContainerItemInfo = function(_, s)
    if s == 1 then return { itemID = 2589, stackCount = 3, hyperlink = comun, quality = 1 } end
    return { itemID = 15210, stackCount = 1, hyperlink = rico, quality = 2 }
  end
  local t = D.Escanear(1)
  REVISA(t[1] and t[1].l == nil and t[1].i == 2589, "la foto guardó el enlace de un objeto común")
  REVISA(t[2] and t[2].l == rico, "la foto perdió el enlace con sufijo")
  CC.GetContainerNumSlots, CC.GetContainerItemInfo = real.n, real.info
end)

PASO("U64: la cabecera con nombres si cabe, y la leyenda", function()
  V.MostrarBolsas(true)
  TIEMPO(1)
  local f = V.Ventana("bolsas")
  REVISA(f and f.Leyenda and f.Leyenda:IsShown(), "no está el botón de la leyenda")
  REVISA(f.Leyenda.alfaInfo and tostring(f.Leyenda.alfaInfo[2]):find("Candado", 1, true), "la leyenda no dice qué es el candado")
  -- Ancha: con nombre. Angosta: solo íconos (nunca se agranda por eso).
  f.ancho = 900
  V.Cabecera(f)
  REVISA(f.Personajes.alfaConTexto, "con lugar de sobra «Personajes» no dice su nombre")
  local necesita = f.anchoCabecera
  f.ancho = necesita
  V.Cabecera(f)
  REVISA(not f.Personajes.alfaConTexto, "sin lugar sigue con nombre (y la cabecera no cabría)")
  REVISA(f.anchoCabecera == necesita, "los nombres cambiaron lo que necesita la cabecera")
  SNAP("149-d-bolsas-cabecera", f)
  V.MostrarBolsas(false)
end)

PASO("R47: no se vende lo que pide una misión que puedes tomar", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargan los datos de Alfa")
  if AD.PrepararIndices then AD.PrepararIndices() end
  RUN_TIMERS(30)
  -- Un objeto que pide una misión (de los datos): el primero de «juntar» de la 214.
  local m = AD.Mision(214)
  local item
  local o = m and m.objetivos or {}
  for i = 1, #o - 2, 3 do if o[i] == 2 then item = o[i + 1] break end end
  REVISA(item, "la misión 214 no pide juntar nada en los datos")
  local qs = item and AD.PideObjeto(item) or {}
  REVISA(#qs >= 1, "los datos no dicen qué misión pide el objeto")
  local elegible = AD.Elegible
  local Cl = N.Cliente
  local en = Cl.EnMision
  Cl.EnMision = function() return false end
  AD.Elegible = function() return true end
  Pm.OlvidarPide()
  REVISA(Pm.PideMision(item) ~= nil, "un objeto de una misión que puedes tomar no queda marcado")
  local C = rawget(_G, "AlfaComodidades")
  REVISA(C and C.Protegido and C.Protegido(item), "la venta de Alfa no lo protege (AlfaComodidades.Proteger)")
  AD.Elegible = function() return false, "nivel" end
  Pm.OlvidarPide()
  REVISA(Pm.PideMision(item) == nil, "con una misión que aún no puedes tomar lo protege igual")
  REVISA(not C.Protegido(item), "lo sigue protegiendo")
  -- En tu registro: también.
  Cl.EnMision = function(q) return q == qs[1] end
  Pm.OlvidarPide()
  REVISA(Pm.PideMision(item) == qs[1], "con la misión en tu registro no lo protege")
  -- Al cambiar tu registro se vuelve a mirar.
  AD.Elegible, Cl.EnMision = elegible, en
  REVISA(Pm.PideMision(item) == qs[1], "(guardado)")
  if N.Diario then FIRE_EVENT("QUEST_LOG_UPDATE") TIEMPO(2) end
  Pm.OlvidarPide()
end)

PASO("R59: «Cómo se consigue» sin el Codex", function()
  local O = En.Origen
  REVISA(O and O.DeDatos, "no existe O.DeDatos")
  local codex = En.CodexListo
  En.CodexListo = function() return nil end -- sin el Codex
  O.Olvidar()
  -- Un objeto que sueltan enemigos (de los datos): el primero que VanCleef suelta.
  local b = AD.Botin(639) or {}
  local id = b[1] and b[1].id
  REVISA(id, "VanCleef no suelta nada en los datos")
  local m, bando, p = O.Resumen(id)
  REVISA(O.Tiene(m, O.BIT.suelta), "sin el Codex no sabe que lo sueltan")
  REVISA(O.Tiene(m, O.BIT.jefe), "sin el Codex no sabe que lo suelta un jefe")
  REVISA(p and p > 0, "sin el Codex no da la probabilidad")
  local et = O.Etiquetas(id, 3)
  REVISA(et[1] and et[1][1] and et[1][1] ~= "", "sin el Codex la fila no lleva etiqueta")
  En.CodexListo = codex
  O.Olvidar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
