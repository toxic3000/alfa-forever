-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.9: lo que cae en tu banda entra solo en la lista abierta, aunque sea un objeto de Forever que
-- los datos de Alfa no conocen, sin cerrar la ventana ni perder la fila elegida.
PRUEBA_AREA("1.7.9 botín en vivo")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local J = dofile("tools/banco/jefes179.lua")
local N, E, V = J.N, J.E, J.E.V
if not REVISA(AlfaEnciclopedia.BotinJefe and AlfaMazmorras.QuienLoSolto, "no hay botín por jefe") then PRUEBA_FIN() return end
local NUEVO, OTRO = 241001, 241002

PASO("cae con la lista de Ragnaros abierta", function()
  J.Entrar(409)
  AlfaEnciclopedia.BotinJefe(nil, 672)
  REVISA(J.Quieta() and V.est.filtros.objeto.zona == "m409", "dentro de la banda no abrió la suya")
  local antes = #J.Filas()
  V.ui.lf:Elegir(5)
  TIEMPO(1)
  local id = select(2, J.Ids())[5]
  REVISA(not J.Ids()[NUEVO], "el objeto nuevo ya estaba")
  J.Vencer(672, { { NUEVO, 4 } })
  TIEMPO(5) J.Quieta()
  local ids, lista = J.Ids()
  REVISA(ids[NUEVO], "lo que acaba de caer no entró en la lista")
  REVISA(#lista == antes + 1, "la lista cambió de más: " .. antes .. " -> " .. #lista)
  REVISA(V.Visible(), "la ventana se cerró")
  local k = V.ui.lf.Lista:Elegida()
  REVISA(k and lista[k] == id, "se perdió la fila elegida: " .. tostring(k and lista[k]) .. " en vez de " .. tostring(id))
  local _, fila = V.ui.lf.Lista:Elegida()
  REVISA(E.Cat.Inv(ids[NUEVO] and J.Filas()[ids[NUEVO]]) > 0 and fila, "el objeto nuevo no dice su ranura")
end)

PASO("su fila y su ficha dicen quién lo soltó", function()
  V.ui.buscador:SetTexto("Pieza " .. NUEVO)
  TIEMPO(2) J.Quieta()
  local f = J.Fila(NUEVO)
  if REVISA(f, "no se encuentra por su nombre") then
    local _, l = J.Textos(f)
    REVISA(l:find("visto en 1 de 1 veces", 1, true), "la fila no dice cuántas veces: " .. l)
  end
  local rec = E.Base.Item(NUEVO)
  REVISA(rec and rec.sources[1] and rec.sources[1].type == "jefe" and rec.quality == nil or rec.quality, "sin ficha: " .. tostring(rec))
  local fila = E.Lk.Sources("item", NUEVO)[1]
  REVISA(fila and fila.instance == 409, "su fuente no es Núcleo de Magma")
  V.ui.buscador:SetTexto("")
  TIEMPO(1) J.Quieta()
end)

PASO("y en la banda entera", function()
  J.Elegir("jefe", false)
  J.Vencer(663, { { OTRO, 4 } })
  TIEMPO(5) J.Quieta()
  REVISA(J.Ids()[OTRO] and J.Ids()[NUEVO], "en «Todos los jefes» no salió")
end)

PASO("por el chat, sin saber de qué jefe, hasta que se sabe", function()
  FIRE_EVENT("CHAT_MSG_LOOT", "Fulanito recibe botín: " .. J.Enlace(241003, 4) .. ".")
  TIEMPO(10) J.Quieta()
  local w = AlfaMazmorras.QuienLoSolto(241003)
  REVISA(w and w.enc == -409, "lo del chat no quedó apuntado")
  local sin
  for _, o in ipairs(J.Control("jefe").opciones) do if o.valor == -409 then sin = o end end
  REVISA(sin and sin.texto == "Sin saber de qué jefe", "el filtro no trae «Sin saber de qué jefe»")
  FIRE_EVENT("CHAT_MSG_LOOT", "Fulanito recibe botín: " .. J.Enlace(241004, 2) .. ".")
  TIEMPO(10)
  REVISA(not AlfaMazmorras.QuienLoSolto(241004), "apuntó algo verde del chat")
  J.Vencer(664, { { 241003, 4 } })
  TIEMPO(5) J.Quieta()
  REVISA(AlfaMazmorras.QuienLoSolto(241003).enc == 664, "ya se sabe de quién es y sigue suelto")
  REVISA(AlfaMazmorras.BotinJefeVisto(409, -409) == nil, "el grupo vacío no se fue")
  V.Cerrar()
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
