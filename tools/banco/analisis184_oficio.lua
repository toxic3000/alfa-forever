-- banco: BANCO_FIEL=1
-- Análisis (1.8.4, datos): el cuadro más largo de abrir la guía de un oficio (Encantamiento: ~20-30 ms en el banco,
-- 85-119 ms en el juego). ALFA_OFICIO = la línea; muestrea lo que corre en los cuadros de más de 12 ms.
debugprofilestop = function() return PERFIL_RELOJ() * 1000 end
PRUEBA_AREA("1.8.4 oficio")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 60)
local ms = debugprofilestop
local Ru = NS_OF("Alfa_Rutas")
local Of = Ru.OficiosGuia
AlfaDatos.Cargar() AlfaDatos.CargarObjetos()
CUADROS_JUEGO(2, 60)
local linea = tonumber(os.getenv("ALFA_OFICIO") or "333")
AlfaRuta.GuiaOficio(185) for _ = 1, 120 do CUADROS_JUEGO(1 / 60, 60) end -- (calienta: la primera guía carga cosas de todas)
local Me = AlfaNucleo.Medidas
local causas = {}
local causa = Me.Causa
Me.Causa = function(que, t) causas[#causas + 1] = string.format("%s %.1f", tostring(que), t) return causa(que, t) end
for _, nombre in ipairs({ "FuentesDe", "Info", "MejorFuente", "DondePescar", "VendedoresDe", "Receta" }) do
  local f = AlfaDatos[nombre]
  if type(f) == "function" then
    AlfaDatos[nombre] = function(...)
      local a = ms()
      local r1, r2, r3 = f(...)
      local d = ms() - a
      if d > 1.5 then print(string.format("  AlfaDatos.%s %.1f ms (%s)", nombre, d, tostring((...)))) end
      return r1, r2, r3
    end
  end
end
local Cr = Ru.OficiosCrear or Ru.Crear
for _, par in ipairs({ { Of, "Aqui" }, { Of, "Otros" }, { Of, "Precio" }, { Cr or {}, "SegUnidad" }, { Cr or {}, "Veces" }, { Cr or {}, "DemandaPieza" }, { Ru.Conseguir or {}, "SegPorObjeto" }, { Of, "Poner" }, { Ru.Guias, "Abrir" }, { Ru.Guias, "Registrar" } }) do
  local t, nombre = par[1], par[2]
  local f = t[nombre]
  if type(f) == "function" then
    t[nombre] = function(...)
      local a = ms()
      local r1, r2, r3 = f(...)
      local d = ms() - a
      if d > 1.5 then print(string.format("  %s %.1f ms (%s)", nombre, d, tostring((...)))) end
      return r1, r2, r3
    end
  end
end
local Ta = Ru.Tareas
local lanzar = Ta.Lanzar
local ultimo
Ta.Lanzar = function(nombre, fn, ...)
  return lanzar(nombre, function(ceder)
    ultimo = ms()
    return fn(function(...)
      local d = ms() - ultimo
      if d > 3 then print(string.format("  trozo %.1f ms antes de ceder en %s", d, (function() local o = {} for n = 2, 8 do local i = debug.getinfo(n, "Sl") if i and i.short_src:find("Alfa_Rutas") then o[#o + 1] = i.short_src:match("[%w_]+%.lua$") .. ":" .. i.currentline end end return table.concat(o, " < ") end)())) end
      local r = ceder(...)
      ultimo = ms()
      return r
    end)
  end, ...)
end
AlfaRuta.GuiaOficio(linea)
for i = 1, 120 do
  causas = {}
  local b = ms()
  CUADROS_JUEGO(1 / 60, 60)
  local d = ms() - b
  if d > 9 then print(string.format("cuadro %d: %.1f ms  causas: %s", i, d, table.concat(causas, " | "))) end
end
PRUEBA_FIN()
