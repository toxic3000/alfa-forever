-- Serie 1.5.0, escenario 4: la pelea empieza a media acción.
--
-- Lo que el jugador pide justo cuando entra en combate: abrir cada página de Alfa, una
-- guía cuyo paquete aún no carga (y con ella los datos de Alfa), el Escritorio de dos
-- pantallas, «Aplicar» los talentos y «Ordenar» las bolsas. En plena pelea nada protegido
-- corre (ni «Alfa se ha bloqueado...», ni marcos seguros, ni la pantalla, ni talentos, ni
-- ordenar) y nada pesado carga; al terminar la pelea, cada cosa pedida se hace sola.
-- Falla con HEAD (tools/falla_antes.py): la guía pedida en pelea se abría sin cargar los datos (sin flecha) y «Ordenar» en pelea solo decía
-- que no se podía (U26: ahora espera y se hace).
local f = io.open("tools/banco/serie150_comun.lua", "rb") assert(loadstring(f:read("*a"), "@serie150_comun.lua"))() f:close()
local S = SERIE
S.Escenario(4, "la pelea a media acción")

-- Los talentos del juego (C_Traits): protegidos en pelea.
C_ClassTalents = { GetActiveConfigID = function() return 1 end, CanEditTalents = function() return true end }
C_ClassTalents.CommitConfig = S.ProtegidaEnPelea("C_ClassTalents.CommitConfig", function() return true end)
C_Traits = setmetatable({
  PurchaseRank = S.ProtegidaEnPelea("C_Traits.PurchaseRank", function() return true end),
  CommitConfig = S.ProtegidaEnPelea("C_Traits.CommitConfig", function() return true end),
}, { __index = function() return function() return nil end end })
PANTALLA_SIMULADA(3840, 1080) -- (una pantalla ancha: el Escritorio tiene dónde)

PRUEBA_ENTRAR()
local N = AlfaNucleo
local G = rawget(_G, "AlfaGuia")
local AD = rawget(_G, "AlfaDatos")
local O = N.Ventana
local Cl = N.Cliente
local yo = { c = 1, wx = -618.5, wy = -4251.7 }
Cl.PosicionJugador = function() return yo.c, yo.wx, yo.wy end
UnitLevel = function() return 1 end
UnitRace = function() return "Orc", "Orc", 2 end

local function sinBloqueos(cuando)
  REVISA(#S.bloqueos == 0, cuando .. ": «Alfa se ha bloqueado»: " .. table.concat(S.bloqueos, "; ", 1, math.min(#S.bloqueos, 6)))
  REVISA(#S.pesadoEnCombate == 0, cuando .. ": cargó en plena pelea: " .. table.concat(S.pesadoEnCombate, ", "))
end

PASO("1. cada página de Alfa, abierta en plena pelea", function()
  local paginas = {}
  for _, p in ipairs(O.Pages() or {}) do paginas[#paginas + 1] = type(p) == "table" and (p.key or p.id) or p end
  REVISA(#paginas >= 15, "solo " .. #paginas .. " páginas en la ventana")
  S.Combate(true)
  local abiertas = 0
  for _, k in ipairs(paginas) do
    local antes = #ERRORS
    local ok, e = pcall(O.Abrir, k)
    if #ERRORS > antes and os.getenv("BANCO_DEPURAR") then print("   DEP error al abrir", k) end
    REVISA(ok, "abrir «" .. tostring(k) .. "» en pelea tronó: " .. tostring(e))
    TIEMPO_CORTO(0.3)
    if O.Marco() and O.Marco():IsShown() then abiertas = abiertas + 1 end
  end
  sinBloqueos("abriendo las páginas en pelea")
  print(("   %d páginas, %d se vieron en pelea"):format(#paginas, abiertas))
  O.Cerrar()
  S.Combate(false)
  TIEMPO(2)
end)

local guia, paquete
PASO("2. una guía cuyo paquete no ha cargado (y los datos de Alfa), en plena pelea", function()
  for _, x in ipairs(G.Lista({ categoria = "nivel" })) do
    if x.paquete and x.faccion == "H" and not LOADED[x.paquete] and (x.desde or 0) >= 20 then guia, paquete = x.id, x.paquete break end
  end
  REVISA(guia, "no hay una guía de la Horda con su paquete sin cargar")
  if not guia then return end
  -- 1.5.0: la guía que Alfa elige al entrar (como el juego) ya cargó los datos de Alfa unos
  -- segundos después de entrar, FUERA de pelea (serie 9 revisa cuándo). Si aún no, que no carguen
  -- en la pelea; y en ningún caso un paquete de Alfa carga en plena pelea (S.pesadoEnCombate).
  local yaDatos = AD.Listo()
  REVISA(#S.pesadoEnCombate == 0, "algo cargó en plena pelea al entrar: " .. table.concat(S.pesadoEnCombate, ", "))
  S.Combate(true)
  local i, por = G.Abrir(guia)
  REVISA(not i and por == "combate", "abrir la guía en pelea no esperó: " .. tostring(i) .. " " .. tostring(por))
  if not yaDatos then REVISA(AD.Cargar() == false, "los datos de Alfa cargaron en plena pelea") end
  TIEMPO(3)
  REVISA(not LOADED[paquete], "el paquete " .. paquete .. " cargó en plena pelea")
  if not yaDatos then REVISA(not AD.Listo(), "los datos de Alfa cargaron en plena pelea") end
  REVISA(#S.pesadoEnCombate == 0, "cargó en plena pelea: " .. table.concat(S.pesadoEnCombate, ", "))
  sinBloqueos("la guía en pelea")
  S.Combate(false)
  TIEMPO(3)
  local a = G.Actual()
  -- (1.5.0: con la guía elegida al entrar, el rastreador está a la vista y, si el paso de la guía
  -- pedida aún no se puede tomar, arma solo «Desbloquear» y lo pone delante: la pedida queda abierta)
  local abierta = a and a.id == guia
  for _, t in ipairs(G.Pestanas()) do if t.id == guia then abierta = true end end
  REVISA(abierta, "al terminar la pelea no se abrió la guía pedida: " .. tostring(a and a.id))
  REVISA(LOADED[paquete], "al terminar la pelea no cargó el paquete " .. paquete)
  REVISA(AD.Listo(), "al terminar la pelea los datos de Alfa no cargaron (la flecha no sabría a dónde)")
  REVISA(N.Viaje.DestinoActual(), "la guía abierta tras la pelea no puso la flecha")
end)

PASO("3. el Escritorio de dos pantallas, en plena pelea", function()
  local E = rawget(_G, "AlfaEscritorio")
  REVISA(E and E.Probar, "no hay AlfaEscritorio")
  if not E then return end
  local Es = NS_OF("Alfa_Bienvenida").Escritorio
  -- «Probar» en plena pelea: no toca la pantalla y lo dice
  S.Combate(true)
  pcall(E.Probar)
  TIEMPO(3)
  sinBloqueos("«Probar» el Escritorio en pelea")
  REVISA(not E.Activo(), "el Escritorio movió la pantalla en plena pelea")
  REVISA(S.Dicho("fuera de combate") > 0, "«Probar» en pelea no dijo por qué no")
  S.Combate(false)
  TIEMPO(2)
  -- ya puesto (fuera de pelea, con su «Sí»)...
  REVISA(E.Probar() ~= false and Es and Es.Confirmar and Es.Confirmar() ~= false, "el Escritorio no se pudo probar fuera de pelea")
  TIEMPO(2)
  REVISA(E.Activo(), "el Escritorio no quedó puesto tras su «Sí»")
  -- ...«Volver» en plena pelea espera, y al terminar se hace
  S.Combate(true)
  pcall(E.Volver)
  TIEMPO(3)
  sinBloqueos("«Volver» del Escritorio en pelea")
  REVISA(E.Activo(), "el Escritorio movió la pantalla en plena pelea al volver")
  S.Combate(false)
  TIEMPO(3)
  REVISA(not E.Activo(), "al terminar la pelea, «Volver» del Escritorio no se hizo")
  local l, b, w, h = RECT_PANTALLA(WorldFrame)
  local pw, ph = PANTALLA_TAM()
  REVISA(math.abs(w - pw) < 2 and math.abs(h - ph) < 2, ("el mundo no volvió a toda la pantalla: %dx%d"):format(w, h))
  sinBloqueos("el Escritorio tras la pelea")
end)

PASO("4. «Aplicar» los talentos, en plena pelea", function()
  local B = NS_OF("Alfa_Builds")
  REVISA(B and B.PedirAplicar, "no hay Builds")
  if not (B and B.PedirAplicar) then return end
  local elegido = B.BuildElegido
  B.BuildElegido = function() return elegido and elegido() or { id = "serie", titulo = "Plan de prueba" } end
  local chat0, avisos0 = #S.chat, #S.avisos
  S.Combate(true)
  rawget(_G, "AlfaBuilds").Aplicar()
  TIEMPO(2)
  sinBloqueos("«Aplicar» en pelea")
  REVISA(S.Dicho("en cuanto termine la pelea") > 0, "«Aplicar» en pelea no dijo que espera a que termine")
  local dichosAntes = #S.chat + #S.avisos
  S.Combate(false)
  TIEMPO(3)
  -- al terminar, Alfa sigue con lo pedido: la ventanita para confirmar o lo que impide aplicar
  local vista = S.Textos()
  local respuesta = S.Hay(vista, "¿Aplicar estos talentos?") or S.Hay(vista, "Ahora no se puede") or S.Hay(vista, "Nada que aplicar")
  REVISA(respuesta, "al terminar la pelea «Aplicar» no siguió (ni la ventanita ni por qué no)")
  S.Clic("Entendido") S.Clic("Cancelar")
  TIEMPO(1)
  B.BuildElegido = elegido
  REVISA((S.hechoTrasPelea["C_Traits.PurchaseRank"] or 0) == 0, "aplicó talentos sin la ventanita de confirmar")
end)

PASO("5. «Ordenar» las bolsas, en plena pelea", function()
  local Bo = NS_OF("Alfa_Bolsas")
  local V = Bo and Bo.Ventana
  REVISA(V and V.Ordenar, "no hay las bolsas de Alfa")
  if not (V and V.Ordenar) then return end
  local Ord = Bo.Ordenar
  local empezo = 0
  local empezar0 = Ord and Ord.Empezar
  if Ord then Ord.Empezar = function(...) empezo = empezo + 1 if S.combate then NOTE("bolsas", "Alfa empezó a ordenar en plena pelea") end return true end end
  local antes = S.hechoTrasPelea["C_Container.SortBags"] or 0
  S.Combate(true)
  V.Ordenar({ tipo = "bolsas" })
  TIEMPO(2)
  sinBloqueos("«Ordenar» en pelea")
  REVISA(S.Dicho("en cuanto termine la pelea") > 0, "«Ordenar» en pelea no dijo que espera")
  S.Combate(false)
  TIEMPO(3)
  local hecho = empezo + ((S.hechoTrasPelea["C_Container.SortBags"] or 0) - antes)
  REVISA(hecho > 0, "al terminar la pelea las bolsas no se ordenaron")
  if Ord then Ord.Empezar = empezar0 end
end)

PASO("6. nada de lo pedido quedó colgado", function()
  REVISA((N.PendientesDeCombate and N.PendientesDeCombate() or 0) == 0, "quedaron " .. tostring(N.PendientesDeCombate and N.PendientesDeCombate()) .. " cosas esperando la pelea")
  sinBloqueos("al final")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
S.Fin()
