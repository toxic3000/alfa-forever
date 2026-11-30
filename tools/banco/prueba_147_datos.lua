-- Prueba de la 1.4.7 (paquete B): el paquete de datos propios sin ids imposibles (R15)
-- y con las probabilidades de botín bien contadas (C15, C16).
--
-- tools/datos.py escribía un objeto del mundo con id 0: en CMaNGOS un punto con
-- id 0 lo llena el servidor con uno de varios (gameobject_spawn_entry). Ahora el
-- punto va a cada uno de ellos, nunca a 0, y `revisar(d)` no deja escribir el
-- paquete con ids <= 0, lugares vacíos o % fuera de 0-100.
PRUEBA_AREA("1.4.7 datos")
-- (Entra sin guía: esta escena lee lo que trae Alfa_Datos AL CARGARSE la primera vez, y una
-- guía elegida al entrar ya lo habría cargado. El juego sí elige una: ver prueba_150_paridad146.)
BANCO_ELEGIR_GUIA = false
PRUEBA_ENTRAR()
local AD = AlfaDatos

PASO("ningún registro con id 0 ni % imposibles", function()
  REVISA(AD and AD.Cargar and not AD.Listo(), "el paquete ya estaba cargado (la prueba lee lo que trae al cargarse)")
  if not (AD and AD.Agregar) then return end
  -- Lo que trae el paquete, tal cual llega a AlfaDatos.Agregar.
  local crudo, agregar = {}, AD.Agregar
  AD.Agregar = function(tipo, texto) crudo[tipo] = (crudo[tipo] or "") .. "\n" .. tostring(texto) return agregar(tipo, texto) end
  local ok = AD.Cargar()
  AD.Agregar = agregar
  REVISA(ok, "no se cargó el paquete Alfa_Datos")
  local ceros, vistos = {}, 0
  for _, tipo in ipairs({ "pnj", "objetos_mundo", "misiones", "objetos" }) do
    for id in string.gmatch(crudo[tipo] or "", "\n(%-?%d+)\t") do
      vistos = vistos + 1
      if (tonumber(id) or 0) <= 0 then ceros[#ceros + 1] = tipo .. " " .. id end
    end
  end
  REVISA(vistos > 1000, "el paquete trae muy pocos registros: " .. vistos)
  REVISA(#ceros == 0, #ceros .. " registros con id <= 0: " .. table.concat(ceros, ", "))
  local fuera = 0
  if not AD.Cada then return end
  AD.Cada("objetos", function(id)
    local f = AD.Fuentes(id)
    for _, lista in ipairs({ f and f.pnj or {}, f and f.obj or {} }) do
      for _, p in ipairs(lista) do if not (p.pct >= 0 and p.pct <= 100) then fuera = fuera + 1 end end
    end
  end)
  REVISA(fuera == 0, fuera .. " fuentes con % fuera de 0-100")
end)

PRUEBA_FIN()
