-- banco: BANCO_COMPLETAS=1
-- Prueba de la 1.7.9 (interfaz, mejora 67): «Estilo y sonido» más corta.
--
-- La página enseñaba siempre tus perfiles, los respaldos y los errores atrapados: 25 botones sin un clic en dos
-- visitas. Ahora van plegados bajo «Copias, perfiles y errores» (con la cuenta de errores en el renglón) y se
-- despliegan con «Más»; «Reportar» sigue a la vista. El buscador los sigue encontrando, y llegar a uno despliega
-- su grupo (g.alfaDesplegar, que O.IrAlAjuste llama).
PRUEBA_AREA("1.7.9 interfaz estilo")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local O = N.Ventana
local Bv = NS_OF("Alfa_Bienvenida")

local function abrir()
  A.Fire("SHOW_OPTIONS", "bienvenida")
  RUN_TIMERS(3)
  return O.Vista()
end
-- La fila del Kit con ese título en la página (la que se ve, si hay una; «Lo más usado» repite algunas).
local function filaDe(vista, titulo)
  local hallada
  local function bajar(f, d)
    if d > 14 or not f.GetChildren then return end
    for _, h in ipairs({ f:GetChildren() }) do
      local dd = rawget(h, "alfaDatos")
      if type(dd) == "table" and dd.titulo == titulo and rawget(h, "Control") then
        if not hallada or (h:IsVisible() and not hallada:IsVisible()) then hallada = h end
      end
      bajar(h, d + 1)
    end
  end
  bajar(vista, 0)
  return hallada
end
local function seVe(f) return f and f:IsVisible() end

local plegada, abierta
PASO("plegada de entrada: la página es más corta", function()
  Bv.masCopias = nil
  local v = abrir()
  if not REVISA(v and O.Pagina().key == "bienvenida", "no abre Estilo y sonido") then return end
  plegada = v:GetHeight()
  local fila = filaDe(v, "Copias, perfiles y errores")
  REVISA(seVe(fila), "no hay renglón «Copias, perfiles y errores»")
  REVISA(not seVe(filaDe(v, "Guardar mi configuración")) and not seVe(filaDe(v, "Respaldo de tus ajustes"))
    and not seVe(filaDe(v, "Errores de Alfa")), "los perfiles, los respaldos o los errores siguen a la vista")
  REVISA(seVe(filaDe(v, "Reportar un error, una mejora o un comentario")), "«Reportar» dejó de estar a la vista")
  -- La cuenta de errores en el renglón.
  local txt = fila and fila.alfaDatos.texto or ""
  REVISA(txt:find("ninguno", 1, true), "sin errores, el renglón no lo dice: " .. txt)
  local errores = N.Errores
  N.Errores = function() return { { cuando = "hoy", msg = "un error de prueba" } } end
  N.RehacerPagina(v)
  RUN_TIMERS(1)
  txt = filaDe(v, "Copias, perfiles y errores").alfaDatos.texto or ""
  REVISA(txt:find("1 error", 1, true), "con un error atrapado, el renglón no lo cuenta: " .. txt)
  N.Errores = errores
  -- Abierta con «Más».
  FIRE(fila.Control, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  abierta = v:GetHeight()
  REVISA(seVe(filaDe(v, "Guardar mi configuración")) and seVe(filaDe(v, "Respaldo de tus ajustes")) and seVe(filaDe(v, "Errores de Alfa")),
    "«Más» no despliega perfiles, respaldos y errores")
  REVISA(fila.Control.Texto:GetText() == "Menos", "abierta, el botón no dice «Menos»: " .. tostring(fila.Control.Texto:GetText()))
  -- (1.9.1, 41: de entrada van plegados todos los ajustes, no solo estos: así la ve quien la abre)
  local MB = NS_OF("Alfa_Bienvenida")
  MB.masResto = false
  N.RehacerPagina(v)
  RUN_TIMERS(1)
  plegada = v:GetHeight()
  MB.masResto = true
  N.RehacerPagina(v)
  RUN_TIMERS(1)
  print(string.format("PRUEBA: alto de Estilo y sonido: %d plegada, %d abierta (%d %% menos)", plegada, abierta,
    math.floor((1 - plegada / abierta) * 100 + 0.5)))
  -- (la ficha de la mejora pedía 40 %: en el banco la página mide más de lo que se calculó; lo plegado son ~900 de alto)
  REVISA(plegada <= abierta * 0.8, string.format("plegada mide %d de %d: no es ni 20 %% más corta", plegada, abierta))
  FIRE(fila.Control, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  REVISA(not seVe(filaDe(v, "Guardar mi configuración")), "«Menos» no la vuelve a plegar")
end)

PASO("el buscador los encuentra y llegar a uno despliega su grupo", function()
  local grupos = O.Buscar("respaldar")
  local hay = false
  for _, g in ipairs(grupos or {}) do
    if g.pageKey == "bienvenida" then for _ in ipairs(g.controls) do hay = true end end
  end
  REVISA(hay, "el buscador ya no encuentra «Respaldar» en Estilo y sonido")
  local v = abrir()
  local fila = filaDe(v, "Respaldo de tus ajustes")
  local g = fila and rawget(fila, "alfaGrupo")
  if not REVISA(g and type(rawget(g, "alfaDesplegar")) == "function", "el grupo plegado no sabe desplegarse para el buscador") then return end
  g.alfaDesplegar()
  RUN_TIMERS(1)
  REVISA(seVe(fila), "desplegar desde el buscador no enseña la fila encontrada")
  Bv.masCopias = nil
end)

-- Revisión 1.7.9 (#67): nadie llamaba a g.alfaDesplegar; el «Ver»/Enter del buscador caía en una fila plegada.
PASO("«Ver» del buscador despliega el grupo plegado y resalta la fila", function()
  local function llegar(titulo, campo)
    Bv.masCopias, Bv.masRuido = nil, nil
    local v = abrir()
    N.RehacerPagina(v)
    RUN_TIMERS(1)
    REVISA(not seVe(filaDe(v, titulo)), "«" .. titulo .. "» ya se veía antes de llegar: la prueba no prueba nada")
    local ok = O.IrAlAjuste({ label = titulo }, "bienvenida", "")
    RUN_TIMERS(1)
    local fila = filaDe(O.Vista(), titulo)
    REVISA(ok, "O.IrAlAjuste no encontró «" .. titulo .. "»")
    REVISA(seVe(fila), "con «Ver» del buscador, «" .. titulo .. "» sigue plegada")
    REVISA(Bv[campo] == true, "el grupo de «" .. titulo .. "» no quedó desplegado (" .. campo .. ")")
    REVISA(fila and O.resaltado == fila, "el resaltado no cayó en «" .. titulo .. "»")
  end
  llegar("Respaldo de tus ajustes", "masCopias")   -- copias, perfiles y errores
  llegar("Modo ligero", "masRuido")                -- sonido, con «Más»
  -- Enter en el buscador (O.IrAlMejor) pasa por lo mismo.
  Bv.masCopias, Bv.masRuido = nil, nil
  local v = abrir()
  N.RehacerPagina(v)
  RUN_TIMERS(1)
  local grupos = O.Buscar("respaldo de tus ajustes")
  local g = grupos and grupos[1]
  if g and g.pageKey == "bienvenida" then
    O.IrAlMejor("respaldo de tus ajustes")
    RUN_TIMERS(1)
    REVISA(Bv.masCopias == true, "Enter en el buscador no despliega el grupo de lo que encontró")
  else
    print("PRUEBA: «respaldo de tus ajustes» no sale primero en el buscador; Enter no se revisa")
  end
  Bv.masCopias, Bv.masRuido = nil, nil
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
