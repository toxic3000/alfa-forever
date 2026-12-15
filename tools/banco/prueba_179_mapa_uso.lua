-- Prueba de la 1.7.9 (mejora 39): saber qué usas, también fuera de las páginas.
--   Antes N.Uso solo contaba las páginas de la ventana de Alfa y sus botones: el mapa (lo abre la M), por dónde
--   abres Alfa, las búsquedas y lo que pasa con los avisos no se contaban, y «menos es más» se decidía a ciegas.
--   Ahora, solo en tu PC y con una suma: el mapa como una página («mapa»: aperturas, botones, capas y el mapa del
--   juego), las puertas («entradas»), las búsquedas terminadas («buscadores», nunca el texto) y cada aviso
--   («avisos»: salió, y si lo tocaste, lo cerraste, se fue solo o lo dijo Lya).
PRUEBA_AREA("1.7.9 mapa uso")
PRUEBA_ENTRAR()
local N, K = AlfaNucleo, AlfaNucleo.Kit
local B = AlfaBase
local Us = N.Uso
local Mu = NS_OF("Alfa_Mundo")
local V, Capas = Mu.Ventana, Mu.Capas
local format = string.format

local function b(p, clave) local x = Us.Pagina(p).b[clave] return type(x) == "table" and x or {} end
local function n(p, clave) return tonumber(b(p, clave).n) or 0 end
local function cerrarAlfa() local W = N.Ventana if W and W.Cerrar then W.Cerrar() end RUN_TIMERS(1) end

PASO("el mapa de Alfa cuenta sus aperturas, sus botones y tus capas", function()
  Us.Olvidar()
  V.Abrir()
  RUN_TIMERS(1)
  V.Abrir() -- (ya abierto: no es otra vez)
  REVISA(tonumber(Us.Pagina("mapa").n) == 1, "abrir el mapa no contó una vez: " .. tostring(Us.Pagina("mapa").n))
  V.Cerrar()
  V.Abrir()
  REVISA(tonumber(Us.Pagina("mapa").n) == 2, "cerrarlo y abrirlo otra vez no contó: " .. tostring(Us.Pagina("mapa").n))
  local F = _G.AlfaMundoMapa
  if not REVISA(F and F.BCapas and F.Mas, "no encontré los botones del mapa") then return end
  FIRE(F.Mas, "OnClick", "LeftButton")
  FIRE(F.Mas, "OnClick", "LeftButton")
  FIRE(F.BCapas, "OnClick", "LeftButton")
  REVISA(n("mapa", "mas") == 2 and n("mapa", "capas") == 1,
    format("los botones del mapa no se contaron: acercar %d, capas %d", n("mapa", "mas"), n("mapa", "capas")))
  -- las capas que tocas tú: prendida y apagada
  local e = Capas.PorId("raros.zona")
  if not REVISA(e, "falta la capa «Raros de tu zona»") then return end
  Capas.Alternar(e)
  Capas.Alternar(e)
  local c = b("mapa", "capa · raros.zona")
  REVISA(c.n == 2 and c.si == 1 and c.no == 1, format("la capa no se contó: n %s, si %s, no %s", tostring(c.n), tostring(c.si), tostring(c.no)))
  -- lo que pide otro módulo no es tuyo
  local API = _G.AlfaMundo
  API.ActivarCapa("raros.zona", not Capas.Activa(e))
  REVISA(b("mapa", "capa · raros.zona").n == 2, "una capa que prendió otro módulo se contó como tuya")
  Capas.AlternarLimpio()
  Capas.AlternarLimpio()
  REVISA(b("mapa", "capa · limpio").n == 2, "el modo limpio no se contó")
  -- y se lee con nombres
  local txt = table.concat(Us.Detalle(), "\n")
  REVISA(txt:find(e.nombre, 1, true) ~= nil, "«/alfa uso» no dice el nombre de la capa:\n" .. txt)
  REVISA(txt:find(N.Kit.L["El mapa de Alfa"], 1, true) ~= nil, "«/alfa uso» no nombra el mapa")
  V.Cerrar()
end)

PASO("por dónde abres Alfa", function()
  Us.Olvidar()
  cerrarAlfa()
  Alfa.Bindings.Options() RUN_TIMERS(1)
  cerrarAlfa()
  B.Minimapa.AbrirAlfa() RUN_TIMERS(1)
  cerrarAlfa()
  Alfa_OnAddonCompartmentClick(nil, "LeftButton") RUN_TIMERS(1)
  cerrarAlfa()
  B.BotonEsc.Abrir() RUN_TIMERS(1)
  cerrarAlfa()
  local fn = SlashCmdList and (SlashCmdList.ALFA or SlashCmdList["ALFA"])
  if fn then fn("") RUN_TIMERS(1) cerrarAlfa() end
  N.Abrir("inicio") RUN_TIMERS(1) -- (sin puerta: un aviso, Lya, otra ventana)
  cerrarAlfa()
  -- una puerta vieja no es de esta vez
  Us.Puerta("tecla")
  TIEMPO(Us.PUERTA_VALE + 2)
  N.Abrir("inicio") RUN_TIMERS(1)
  cerrarAlfa()
  local de = {}
  for k, e in pairs(Us.Pagina("entradas").b) do de[#de + 1] = k .. "=" .. tostring(e.n) end
  table.sort(de)
  print("   entradas: " .. table.concat(de, ", "))
  REVISA(n("entradas", "tecla") == 1 and n("entradas", "minimapa") == 1 and n("entradas", "addons") == 1
    and n("entradas", "esc") == 1 and n("entradas", "otra") == 2, "las puertas no se contaron bien: " .. table.concat(de, ", "))
  REVISA(not fn or n("entradas", "comando") == 1, "/alfa no se contó como puerta")
  REVISA(tonumber(Us.Datos().aperturas) == (fn and 7 or 6), "las aperturas no coinciden con las puertas: " .. tostring(Us.Datos().aperturas))
  -- cerrar con la tecla no deja su puerta para la siguiente vez
  Alfa.Bindings.Options() RUN_TIMERS(1)
  Alfa.Bindings.Options() RUN_TIMERS(1) -- (la cierra)
  N.Abrir("inicio") RUN_TIMERS(1)
  REVISA(n("entradas", "tecla") == 2 and n("entradas", "otra") == 3, "cerrar con la tecla contó la siguiente apertura como «tecla»")
  cerrarAlfa()
  -- las entradas no son una página: no salen entre «lo que más ves» ni con «visitas»
  local det = table.concat(Us.Detalle(), "\n")
  REVISA(not det:find("entradas, ", 1, true), "las entradas salen como si fueran una página:\n" .. det)
  REVISA(det:find(N.Kit.L["la tecla"] .. " 2", 1, true) ~= nil, "«/alfa uso» no dice por dónde la abres:\n" .. det)
end)

PASO("las búsquedas terminadas, sin guardar lo que escribiste", function()
  Us.Olvidar()
  local f = CreateFrame("Frame", "AlfaPruebaUsoBusca", UIParent)
  local caja = K.Buscador(f, { uso = "prueba", ayuda = "x", retraso = 0 })
  local e = caja.Campo
  local function escribir(t) e:SetText(t) FIRE(e, "OnTextChanged", true) end
  escribir("cobre")
  FIRE(e, "OnEnterPressed")
  FIRE(e, "OnEditFocusLost") -- (la misma búsqueda: una vez)
  REVISA(n("buscadores", "prueba") == 1, "Enter y salir del campo con lo mismo no contó una vez: " .. n("buscadores", "prueba"))
  escribir("c")
  FIRE(e, "OnEditFocusLost")
  REVISA(n("buscadores", "prueba") == 1, "una sola letra contó como búsqueda")
  -- (en el juego, esconder la ventana corre el OnHide de cada hijo a la vista; el banco solo el del marco
  -- que escondes: aquí se corre el del campo, como lo haría el juego)
  escribir("hierro")
  FIRE(e, "OnHide")
  REVISA(n("buscadores", "prueba") == 2, "cerrar con una búsqueda escrita no la contó")
  -- lo que pone Alfa no es tuyo
  caja:SetTexto("estaño")
  FIRE(e, "OnHide")
  REVISA(n("buscadores", "prueba") == 2, "un texto que puso Alfa contó como búsqueda tuya")
  -- sin uso: su lugar (el marco con nombre)
  local otra = K.Buscador(f, { ayuda = "y", retraso = 0 })
  otra.Campo:SetText("lana") FIRE(otra.Campo, "OnTextChanged", true) FIRE(otra.Campo, "OnEnterPressed")
  REVISA(n("buscadores", "PruebaUsoBusca") == 1, "un buscador sin nombre no tomó el de su lugar")
  -- nada del texto se guarda
  local partes = {}
  local function volcar(t, nivel)
    if nivel > 6 then return end
    for k, v in pairs(t) do
      partes[#partes + 1] = tostring(k)
      if type(v) == "table" then volcar(v, nivel + 1) else partes[#partes + 1] = tostring(v) end
    end
  end
  volcar(Us.Datos(), 1)
  local guardado = table.concat(partes, " ")
  for _, t in ipairs({ "cobre", "hierro", "lana" }) do REVISA(not tostring(guardado):find(t, 1, true), "se guardó lo que escribiste: " .. t) end
  for k in pairs(Us.Pagina("buscadores").b) do REVISA(k ~= "cobre" and k ~= "hierro", "una búsqueda es una clave: " .. k) end
  -- el buscador de la ventana de Alfa
  N.Abrir("inicio") RUN_TIMERS(2)
  local W = N.Ventana.Marco()
  local s = W and W.Search
  if REVISA(s, "la ventana no tiene buscador") then
    s:SetText("pesca") FIRE(s, "OnTextChanged", true) FIRE(s, "OnEnterPressed") RUN_TIMERS(1)
    REVISA(n("buscadores", "ventana") == 1, "el buscador de la ventana no contó")
  end
  cerrarAlfa()
  -- la lupa del mapa
  V.Abrir() RUN_TIMERS(1)
  local Bu = Mu.Buscar
  if Bu and Bu.Alternar then
    Bu.Alternar(_G.AlfaMundoMapa.BBuscar) RUN_TIMERS(1)
    local lupa = rawget(_G, "AlfaMundoBuscar")
    local campo = lupa and lupa.Buscador and lupa.Buscador.Campo
    if campo then
      campo:SetText("Orgrimmar") FIRE(campo, "OnTextChanged", true) FIRE(campo, "OnEnterPressed") RUN_TIMERS(1)
      REVISA(n("buscadores", "mapa") == 1, "la lupa del mapa no contó")
    else
      print("   (la lupa del mapa no da su marco: se mira por su nombre)")
    end
  end
  V.Cerrar()
  local l = table.concat(Us.Lineas(), "\n")
  REVISA(l:find(N.Kit.L["la ventana de Alfa"], 1, true) ~= nil, "«/alfa rendimiento» no dice qué buscas:\n" .. l)
end)

PASO("los avisos: salió, lo tocaste, lo cerraste, se fue solo o lo dijo Lya", function()
  Us.Olvidar()
  local tocado = false
  local a = K.Aviso({ titulo = "Uno", texto = "x", id = "prueba.uno", pedido = true, lya = false, accion = { texto = "Ver", alClic = function() tocado = true end } })
  if not REVISA(type(a) == "table" and a.Boton, "el aviso no salió") then return end
  FIRE(a.Boton, "OnClick", "LeftButton")
  RUN_TIMERS(1)
  local clave = Us.ClaveAviso({ id = "prueba.uno", alfaFirma = a.alfaFirma })
  local e = b("avisos", clave)
  REVISA(tocado and e.n == 1 and e.toco == 1, format("tocar su botón no se contó (%s): n %s, toco %s", clave, tostring(e.n), tostring(e.toco)))
  a = K.Aviso({ titulo = "Dos", texto = "x", id = "prueba.dos", pedido = true, lya = false })
  FIRE(a.BotonCerrar, "OnClick", "LeftButton")
  RUN_TIMERS(1)
  e = b("avisos", Us.ClaveAviso({ id = "prueba.dos", alfaFirma = a.alfaFirma }))
  REVISA(e.n == 1 and e.x == 1, "cerrarlo con la X no se contó")
  a = K.Aviso({ titulo = "Tres", texto = "x", id = "prueba.tres", pedido = true, lya = false, duracion = 2 })
  local firma = a.alfaFirma
  TIEMPO(5)
  RUN_TIMERS(5)
  e = b("avisos", Us.ClaveAviso({ id = "prueba.tres", alfaFirma = firma }))
  REVISA(e.n == 1 and e.solo == 1, format("uno que se fue solo no se contó: n %s, solo %s", tostring(e.n), tostring(e.solo)))
  -- sin id: su título, sin números (el mismo aviso con otra cifra es el mismo)
  K.Aviso({ titulo = "Te faltan 3 de cobre", pedido = true, lya = false })
  K.Aviso({ titulo = "Te faltan 7 de cobre", pedido = true, lya = false })
  local con = 0
  for k, x in pairs(Us.Pagina("avisos").b) do if k:find("Te faltan # de cobre", 1, true) then con = con + x.n end end
  REVISA(con == 2, "el mismo aviso con otra cifra no quedó junto: " .. con)
  local l = table.concat(Us.Lineas(), "\n")
  print("   " .. l:gsub("\n", "\n   "))
  REVISA(l:find(format(N.Kit.L["Avisos: salieron %d; tocaste %d, cerraste %d, se fueron solos %d y Lya dijo %d"], 5, 1, 1, 1, 0), 1, true) ~= nil,
    "«/alfa rendimiento» no resume los avisos:\n" .. l)
end)

PRUEBA_FIN()
