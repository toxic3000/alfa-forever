-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (39 y 40): menos cosas a la vista donde nadie toca nada.
--
-- En 9 días Toxic no abrió 7 pestañas del menú y abrió «Cómo voy» una vez, sin tocar ninguno de sus 19 botones.
--   39: lo que nunca abriste se junta en «Más», al final de su sección; al abrirlo vuelve a su lugar. A quien acaba de
--       instalar Alfa no se le guarda nada, y una página nueva tiene sus días a la vista.
--   40: «Cómo voy» queda con 5 botones (y «Ver» trae todo lo demás); sus tres números útiles van en Inicio.
-- KPI: pestañas a la vista en Mi personaje, Misiones y Oficios; botones a la vista en «Cómo voy».
PRUEBA_AREA("1.9.1 paginas cortas")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
SNAPSHOTS = SNAPSHOTS or {}
local N, O = AlfaNucleo, Alfa.UI.Options
local K, Us = N.Kit, N.Uso
local function foto(clave)
  if not os.getenv("BANCO_CAPTURAS") then return end
  local e, x, y, w, h = DUMP(O.frame)
  SNAPSHOTS["p191-" .. clave] = { entries = e, l = x, b = y, w = w, h = h }
end
local function pastillas()
  local l = {}
  for _, b in ipairs(O.frame.pillButtons) do if b:IsShown() then l[#l + 1] = b.psKey end end
  return l
end
local function pastilla(k) for _, b in ipairs(O.frame.pillButtons) do if b:IsShown() and b.psKey == k then return b end end end
local function hay(l, k) for _, x in ipairs(l) do if x == k then return true end end return false end
local function abre(k) N.Abrir(k) TIEMPO(1) end
local function uso(dias, abiertas, aperturas)
  Us.Olvidar()
  local u = Us.Datos()
  u.desde, u.aperturas, u.alta, u.altaV = time() - dias * 86400, aperturas, nil, nil
  for _, p in ipairs(abiertas) do Us.Pagina(p).n = 3 end
end
local ABRIO = { "inicio", "rutas", "mazmorras", "enciclopedia", "planes", "oficios", "builds", "combate", "manada" }

PASO("recién instalado no se guarda nada", function()
  uso(0, {}, 1)
  abre("builds")
  local l = pastillas()
  REVISA(#l == 5 and not hay(l, "mas"), "guardó páginas a quien acaba de llegar: " .. table.concat(l, ", "))
end)

PASO("con 9 días, lo que nunca abriste va en «Más»", function()
  uso(9, ABRIO, 60)
  abre("combate")
  local l = pastillas()
  print("KPI Mi personaje: " .. table.concat(l, ", "))
  REVISA(hay(l, "mas") and not hay(l, "curacion") and not hay(l, "bolsas") and hay(l, "builds") and hay(l, "combate"), "Mi personaje: " .. table.concat(l, ", "))
  foto("mas")
  abre("rutas")
  l = pastillas()
  print("KPI Misiones: " .. table.concat(l, ", "))
  REVISA(hay(l, "mas") and not hay(l, "parati") and hay(l, "elegirGuia"), "Misiones: " .. table.concat(l, ", "))
  abre("oficios")
  l = pastillas()
  print("KPI Oficios: " .. table.concat(l, ", "))
  REVISA(#l == 2 and hay(l, "mas"), "Oficios y oro: " .. table.concat(l, ", "))
end)

PASO("«Más» abre su menú, la página se abre y vuelve a su lugar", function()
  abre("combate")
  pastilla("mas"):Click()
  local fila
  for _, f in ipairs(ALL_FRAMES()) do
    if f:IsVisible() and type(rawget(f, "Texto")) == "table" and f.Texto.GetText and f.Texto:GetText() == "Bolsas" and f:GetScript("OnClick") then fila = f end
  end
  REVISA(fila ~= nil, "«Bolsas» no sale en el menú de «Más»")
  if fila then fila:Click() end
  TIEMPO(1)
  local l = pastillas()
  REVISA(hay(l, "bolsas"), "no abrió Bolsas: " .. table.concat(l, ", "))
  abre("combate")
  l = pastillas()
  REVISA(hay(l, "bolsas") and not hay(l, "curacion"), "Bolsas no volvió a su lugar: " .. table.concat(l, ", "))
end)

PASO("la página que llega en otra versión tiene sus días a la vista", function()
  uso(9, ABRIO, 60)
  Us.Plegada("curacion")
  Us.Datos().altaV = "1.0.0"
  REVISA(Us.Plegada("curacion") == true, "la de antes dejó de guardarse")
  REVISA(Us.Plegada("paginaNueva") == false, "guardó una página que acaba de llegar")
end)

local function botones(vista)
  local l = {}
  local function mira(f, prof)
    if prof > 14 or not f:IsVisible() then return end
    if Us.EsBoton(f) or (f.GetScript and f:GetScript("OnClick") and f:IsMouseClickEnabled()) then l[#l + 1] = f return end
    for _, h in ipairs({ f:GetChildren() }) do mira(h, prof + 1) end
  end
  mira(vista, 0)
  return l
end
PASO("«Cómo voy» queda en 5 botones, y «Ver» trae todo", function()
  abre("dia")
  local n = #botones(O.view)
  print("KPI botones de «Cómo voy»: " .. n)
  foto("dia")
  REVISA(n <= 5 and n >= 4, "«Cómo voy» tiene " .. n .. " botones")
  local P = NS_OF("Alfa_Inicio").Pagina
  REVISA(not P.numeros:IsVisible() and not P.ajustes:IsVisible(), "sigue a la vista lo demás")
  P.resto.Boton:Click() TIEMPO(1)
  REVISA(P.numeros:IsVisible() and P.ajustes:IsVisible(), "«Ver» no trajo todo lo demás")
  print("KPI con todo: " .. #botones(O.view))
  P.resto.Boton:Click() TIEMPO(1)
  REVISA(not P.numeros:IsVisible() and P.camino:IsVisible(), "«Ver menos» no la devolvió")
  -- un tiempo, y sale su plan con «Empezar»
  local seg = P.hora.Elegir
  REVISA(#seg.botones >= 3 and not P.hora.Pasos:IsVisible(), "el plan sale sin pedirlo")
  seg.botones[2]:Click() TIEMPO(1)
  REVISA(P.hora.Pie:IsVisible() or not next(P.planHora and P.planHora.pasos or {}), "al tocar «1 h» no sale tu plan")
end)

PASO("los tres números, en Inicio, y sin bajar", function()
  abre("inicio")
  local Po = NS_OF("Alfa_Inicio").Portada
  local ui = Po.ui
  REVISA(ui.numeros and ui.numeros:IsVisible() and #ui.numeros.Rejilla.elementos == 3, "no salen los tres números en Inicio")
  foto("inicio")
  local alto, cabe = Po.tablero:GetHeight(), O.frame.Body and O.frame.Body:GetHeight() or 0
  print("KPI Inicio: alto " .. math.floor(alto) .. " de " .. math.floor(cabe))
  REVISA(alto <= cabe, "Inicio ya no cabe sin bajar")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
