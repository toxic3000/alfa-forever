-- Prueba de la 1.7.9 (interfaz, mejora 69): botones con nombre propio en el informe de uso.
--
-- N.Uso contaba cada botón por su texto: varios «Ver», «Seguir» o «Elegir» de una misma página sumaban juntos y no
-- se sabía cuál sobraba. Ahora un texto que se repite en su página lleva delante su bloque («Tu montura · Ver»).
-- Se revisa página por página (las mismas de prueba_botones.lua): dos botones distintos que se ven a la vez no
-- comparten clave. Y un clic suma al botón que se tocó, no a su gemelo.
PRUEBA_AREA("1.7.9 interfaz uso")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local K = N.Kit
local O = N.Ventana
local Us = N.Uso

local PAGINAS = { "inicio", "planes", "rutas", "enciclopedia", "builds", "bolsas", "manada", "mazmorras", "mundo",
  "pesca", "lya", "vista", "comodidades", "comercio", "recoleccion", "combate", "curacion", "bienvenida", "questing" }

-- Los botones del Kit que se ven en la vista.
local function botones(raiz)
  local out = {}
  local function bajar(f, d)
    if d > 12 then return end
    for _, h in ipairs({ f:GetChildren() }) do
      if h:IsShown() then
        if Us.EsBoton(h) then out[#out + 1] = h end
        bajar(h, d + 1)
      end
    end
  end
  bajar(raiz, 1)
  return out
end

PASO("ningún nombre repetido en una página", function()
  local repetidos, total, soloTexto, vistas = {}, 0, 0, 0
  for _, id in ipairs(PAGINAS) do
    A.Fire("SHOW_OPTIONS", id)
    RUN_TIMERS(3)
    local v = O.Vista()
    if v and O.Pagina() and O.Pagina().key == id then
      vistas = vistas + 1
      local por, porTexto = {}, {}
      for _, b in ipairs(botones(v)) do
        local c = Us.Clave(b)
        if c then
          por[c] = por[c] or {}
          por[c][#por[c] + 1] = b
        end
        local t = Us.Texto and Us.Texto(b)
        if t and not rawget(b, "alfaUso") then porTexto[t] = (porTexto[t] or 0) + 1 end
      end
      for _, n in pairs(porTexto) do if n > 1 then soloTexto = soloTexto + 1 end end
      for c, l in pairs(por) do
        if #l > 1 then
          total = total + 1
          repetidos[#repetidos + 1] = id .. " | " .. c .. " (" .. #l .. ")"
        end
      end
    end
  end
  table.sort(repetidos)
  for _, s in ipairs(repetidos) do print("  REPETIDO " .. s) end
  print(string.format("PRUEBA: %d páginas; nombres repetidos por página: %d (solo por su texto, como antes: %d)", vistas, total, soloTexto))
  REVISA(total == 0, total .. " nombres de botón repetidos en una misma página: " .. table.concat(repetidos, "; ", 1, math.min(#repetidos, 6)))
end)

PASO("un clic suma a su botón, no a su gemelo", function()
  -- Una página de prueba con dos «Ver» en dos tarjetas.
  local v = CreateFrame("Frame", nil, UIParent)
  N.Uso.Vigilar(v, "banco179")
  local t1 = K.Barra(v) t1:Set({ titulo = "Tu montura", accion = { texto = "Ver", alClic = function() end } })
  local t2 = K.Barra(v) t2:Set({ titulo = "Mientras entrabas", accion = { texto = "Ver", alClic = function() end } })
  local solo = K.Boton(v, "Seguir", function() end)
  local c1, c2 = Us.Clave(t1.Boton), Us.Clave(t2.Boton)
  REVISA(c1 == "Tu montura · Ver" and c2 == "Mientras entrabas · Ver", "los dos «Ver» no llevan su bloque: " .. tostring(c1) .. " / " .. tostring(c2))
  REVISA(Us.Clave(solo) == "Seguir", "un texto que no se repite cambió de clave: " .. tostring(Us.Clave(solo)))
  FIRE(t2.Boton, "OnClick", "LeftButton")
  local b = Us.Pagina("banco179").b
  REVISA(b["Mientras entrabas · Ver"] and b["Mientras entrabas · Ver"].n == 1 and not (b["Tu montura · Ver"] and b["Tu montura · Ver"].n > 0),
    "el clic no sumó a su botón")
  REVISA(Us.Datos().claves == Us.CLAVES, "no se anotó la forma nueva de las claves")
  v:Hide()
end)

PASO("el ratón sigue siendo del jugador", function()
  if O.Cerrar then O.Cerrar() end
  TIEMPO(5) RATON_LIMPIO("al final")
end)

PRUEBA_FIN()
