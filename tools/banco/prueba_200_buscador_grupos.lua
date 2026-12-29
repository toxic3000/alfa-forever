-- Prueba de la 2.0.0: el buscador de ajustes abre el grupo plegado y te deja sobre la fila.
--
-- En Ayudas automáticas, Mapa de Alfa y Combate solo bajaba hasta el grupo cerrado: había que adivinar cuál abrir.
-- Ahora se recorre TODO lo que el buscador ofrece de esas tres páginas, con todo plegado antes de cada uno: la fila
-- queda a la vista y resaltada. Con el código de antes, las plegadas no se ven: falla.
PRUEBA_AREA("2.0.0 buscador de ajustes")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
local Cm, Cb = NS_OF("Alfa_Comodidades"), NS_OF("Alfa_Combate")

local function plegar(id)
  local v = O.view
  if id == "comodidades" then N.Datos("comodidades").abiertos = {}
  elseif id == "combate" then N.PonerAjuste("combate.paginaCompleta", false) Cb.masIcono = nil end
  if v then N.RehacerPagina(v) end
end
local function hayFila(titulo)
  local si = false
  local function mirar(f, h)
    if si or h > 14 then return end
    for _, y in ipairs({ f:GetChildren() }) do
      local d = rawget(y, "alfaDatos")
      if rawget(y, "Control") and type(d) == "table" and d.titulo == titulo then si = true return end
      mirar(y, h + 1)
    end
  end
  mirar(O.view, 0)
  return si
end
local function recorre(id, minimo)
  N.Emitir("SHOW_OPTIONS", id) RUN_TIMERS(1)
  local lista = {}
  for _, c in ipairs(O.FilasKit(id) or {}) do lista[#lista + 1] = { c = { key = c.psClave, label = c.label }, n = c.label } end
  local ya = {}
  for _, x in ipairs(lista) do ya[x.n] = true end
  for _, m in ipairs(N.modulos) do
    if m.id == id then
      for _, c in ipairs(m.controles or {}) do
        if c.label and not ya[c.label] and c.kind ~= "button" and (not c.needs or c.needs()) then ya[c.label] = true lista[#lista + 1] = { c = c, n = c.label } end
      end
    end
  end
  local plegadas, sueltas, malas = 0, 0, {}
  for _, x in ipairs(lista) do
    plegar(id) RUN_TIMERS(1)
    local visible = false
    local function mirar(f, h)
      if visible or h > 14 then return end
      for _, y in ipairs({ f:GetChildren() }) do
        local d, ctl = rawget(y, "alfaDatos"), rawget(y, "Control")
        if type(ctl) == "table" and type(d) == "table" and d.titulo == x.n and y:IsVisible() then visible = true return end
        mirar(y, h + 1)
      end
    end
    mirar(O.view, 0)
    if not visible then plegadas = plegadas + 1 end
    O.resaltado = nil
    local ok = O.IrAlAjuste(x.c, id, "")
    RUN_TIMERS(1)
    local r = O.resaltado
    -- (tres del mapa solo existen en el propio buscador, con su interruptor ahí mismo: no tienen fila)
    if not hayFila(x.n) then sueltas = sueltas + 1
    elseif not (ok and r and r:IsVisible()) then malas[#malas + 1] = x.n end
  end
  print(("KPI %s: %d ajustes, %d plegados, %d sin abrir"):format(id, #lista, plegadas, #malas))
  REVISA(sueltas <= 3, id .. ": " .. sueltas .. " ajustes del buscador sin fila en su página")
  REVISA(plegadas >= minimo, id .. ": solo " .. plegadas .. " estaban plegados: la prueba no prueba nada")
  REVISA(#malas == 0, id .. ": el buscador no enseña " .. #malas .. ": " .. table.concat(malas, " | ", 1, math.min(#malas, 12)))
end

PASO("Ayudas automáticas", function() recorre("comodidades", 40) end)
PASO("Mapa de Alfa", function() recorre("mundo", 5) end)
PASO("Combate", function() recorre("combate", 25) end)

PASO("escribirlo y dar Enter también", function()
  plegar("comodidades")
  N.Emitir("SHOW_OPTIONS", "inicio") RUN_TIMERS(1)
  local ok = O.IrAlMejor("control de animación") RUN_TIMERS(1)
  print("Enter en «control de animación»: " .. tostring(ok) .. " " .. tostring(O.resaltado and O.resaltado.alfaDatos.titulo))
  REVISA(ok and O.resaltado and O.resaltado:IsVisible() and O.resaltado.alfaDatos.titulo == "Control de animación", "Enter en «control de animación» no abre su grupo")
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
