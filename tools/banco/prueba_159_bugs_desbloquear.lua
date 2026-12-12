-- banco: BANCO_FIEL=1
-- 1.5.9 (bugs, de las notas del banco): si la misión del paso todavía no se puede tomar (te falta un
-- nivel), Alfa te cambiaba la guía sin preguntar y la flecha se iba a otra zona. Ahora pregunta.
PRUEBA_AREA("desbloquear sin preguntar")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 2 })
local nivel = 2
UnitLevel = function() return nivel end
UnitEffectiveLevel = UnitLevel
FIEL_POSICION(0, -8900, -160) -- Villanorte
ENTRAR_FIEL({ asentado = true })
local N, G, AD = AlfaNucleo, AlfaGuia, AlfaDatos
local P = G._p
local Rs = NS_OF("Alfa_Rutas").Rastreador
AD.Cargar()
for _ = 1, #G.Pestanas() do G.CerrarPestana(1) end
G.Abrir("a/humano/1")
-- (1.5.9b: una guía de nivel sigue al jugador y nunca se detiene en una que no puedes tomar; en su orden, sí)
NS_OF("Alfa_Rutas").AlDia.Deshacer()
CUADROS_JUEGO(3, 10)

-- Un paso que toma una misión que pide más nivel que el tuyo y nada más.
local function paso()
  local a = G.Actual()
  for i, p in ipairs(a.pasos) do
    local o = p.objetivos[1]
    local m = o.tipo == "aceptar" and AD.Mision(o.mision)
    if m and P.Estado_(i) == "pendiente" and #p.objetivos == 1 and (m.min or 0) > nivel and #m.antes == 0 and #(m.antesUna or {}) == 0 then return i, o.mision end
  end
end
local i, q = paso()
local function esperar(seg) CUADROS_JUEGO(seg or 4, 10) RUN_TIMERS(3) CUADROS_JUEGO(2, 10) Rs.Pintar() end
local function boton(texto)
  local b = Rs.Piezas().aviso
  if not b:IsVisible() then return nil end
  for _, x in ipairs({ b:GetChildren() }) do
    local t = x:IsVisible() and (x.alfaTexto or (x.Texto and x.Texto:GetText()) or (x.GetText and x:GetText()))
    if type(t) == "string" and t:find(texto, 1, true) then return x end
  end
end

PASO("la guía no cambia sola: pregunta", function()
  if not REVISA(i, "la guía no trae una misión de más nivel: no prueba nada") then return end
  G.SaltarHasta(i)
  G.Ir(G.PasoVivo())
  esperar(30)
  REVISA(G.PasoVivo() == i, "el paso de ahora no es el bloqueado")
  REVISA(G.Actual().id == "a/humano/1", "Alfa te cambió la guía a " .. tostring(G.Actual().id))
  REVISA(boton("Llévame a lo que falta"), "no pregunta: falta «Llévame a lo que falta»")
  REVISA(boton("Saltarla"), "no pregunta: falta «Saltarla»")
end)

PASO("«Llévame a lo que falta» sí la arma", function()
  local b = boton("Llévame a lo que falta")
  if not b then return end
  FIRE(b, "OnClick", "LeftButton")
  -- (se arma en el fondo, a pedacitos por cuadro: con la PC cargada tarda más, y aquí no se mide eso)
  for _ = 1, 6 do esperar(20) if G.Actual().id ~= "a/humano/1" then break end end
  REVISA(G.Actual().id ~= "a/humano/1", "lo pediste y no armó nada")
  for k, t in ipairs(G.Pestanas()) do if t.id == "a/humano/1" then G.ElegirPestana(k) end end
  esperar(8)
end)

PASO("«Saltarla» la deja fuera y la guía sigue", function()
  REVISA(G.Actual().id == "a/humano/1", "no regresó a la guía")
  local b = boton("Saltarla")
  if not REVISA(b, "no está «Saltarla»") then return end
  FIRE(b, "OnClick", "LeftButton")
  esperar()
  REVISA(G.MisionOmitida(q), "la misión " .. q .. " sigue en la guía")
  REVISA(G.PasoVivo() ~= i, "la guía se quedó en el paso bloqueado")
end)

PRUEBA_FIN()
