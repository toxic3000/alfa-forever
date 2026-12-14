-- Prueba de la 1.7.7 (talentos, 28): «Ponte esto» con «Esta no», sin atorarse.
--
-- Tras una mazmorra con tres piezas mejores, sale el aviso de la primera; si lo dejas pasar (se va a los 15 s),
-- las otras dos nunca salen: la cola se queda atorada en la primera. Ahora:
--   - el aviso trae «Esta no» además de «Ponérmelo»;
--   - si lo dejas pasar, esa va al final de la cola y sale la siguiente;
--   - «Esta no» la saca (y no vuelve) hasta que subas 5 niveles.
-- Los archivos que cambian son de otra área (Alfa_Bolsas/Mejora.lua y Alfa_Comodidades/Mejoras.lua): esta
-- prueba falla hasta integrar el cambio que va en el informe de talentos.
PRUEBA_AREA("1.7.7 talentos: Ponte esto sin atorarse")
JUGADOR({ clase = "WARRIOR", nivel = 30 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit

-- La cola de Comodidades (el vigía que Bolsas pregunta), con tres piezas.
local cola = { { id = 8001, link = "item:8001", slot = 5, pct = 12 }, { id = 8002, link = "item:8002", slot = 10, pct = 9 },
  { id = 8003, link = "item:8003", slot = 7, pct = 15 } }
local noEsta = {}
local vigia = {
  Manda = function(que) return que == "wearOffer" end,
  Oferta = function() return cola[1] end,
  Cerrar = function() local o = table.remove(cola, 1) if o then cola[#cola + 1] = o end N.Emitir("WEAR_OFFER") end,
  NoEsta = function() local o = table.remove(cola, 1) if o then noEsta[o.id] = true end N.Emitir("WEAR_OFFER") end,
  Ponerla = function() table.remove(cola, 1) N.Emitir("WEAR_OFFER") end,
  Marca = function() return nil end, LoProtege = function() return false end,
}
local avisos = {}
K.PorLya = function() return false end -- (el aviso con sus botones, no el globo de Lya)
local avisoReal = K.Aviso
K.Aviso = function(o)
  if o.titulo == "Ponte esto" then avisos[#avisos + 1] = o end
  return avisoReal(o)
end
local function cuantasDistintas()
  local ya, n = {}, 0
  for _, o in ipairs(avisos) do
    local id = (o.texto or ""):match("item:(%d+)")
    if id and not ya[id] then ya[id], n = true, n + 1 end
  end
  return n
end

PASO("dejas pasar la primera: salen las otras dos", function()
  CON(_G, { AlfaComodidades = setmetatable(vigia, { __index = AlfaComodidades }) }, function()
    N.Emitir("WEAR_OFFER")
    TIEMPO(1)
    REVISA(#avisos == 1, "no salió el aviso de la primera pieza")
    TIEMPO(17) -- se va el primero sin respuesta
    TIEMPO(17)
    TIEMPO(17)
    REVISA(cuantasDistintas() == 3, "tras dejar pasar el primero solo se ofrecieron " .. cuantasDistintas() .. " de 3 piezas")
  end)
end)

PASO("el aviso trae «Esta no» y la saca de la cola", function()
  CON(_G, { AlfaComodidades = setmetatable(vigia, { __index = AlfaComodidades }) }, function()
    table.insert(cola, 1, { id = 8004, link = "item:8004", slot = 1, pct = 20 })
    N.Emitir("WEAR_OFFER")
    TIEMPO(1)
    local o = avisos[#avisos]
    REVISA(o and (o.texto or ""):find("item:8004", 1, true), "no salió el aviso de la pieza nueva")
    local esta
    for _, b in ipairs(o and o.acciones or {}) do if b.texto == "Esta no" then esta = b end end
    REVISA(esta, "el aviso de «Ponte esto» no trae «Esta no»")
    if esta then
      local id = tonumber((o.texto or ""):match("item:(%d+)"))
      ;(esta.alClic or esta.fn)()
      local q = type(AlfaCharDB) == "table" and AlfaCharDB.qol
      local guardada = type(q) == "table" and type(q.wearDeclined) == "table" and q.wearDeclined[id]
      REVISA(noEsta[id] or guardada, "«Esta no» no la sacó")
      REVISA(not guardada or guardada == 30, "«Esta no» no guardó tu nivel (se olvida a los 5 niveles)")
    end
  end)
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

K.Aviso = avisoReal
PRUEBA_FIN()
