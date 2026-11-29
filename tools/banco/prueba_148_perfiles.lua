-- Prueba de la 1.4.8: perfiles con su línea final (R64).
--
-- Al pasar un perfil por Discord o el chat a veces se corta el final, o se
-- pega dos veces un pedazo. Antes se importaba lo que llegara (y lo que
-- faltaba quedaba de fábrica, sin aviso). Ahora el texto de «Exportar» cierra
-- con «_alfa.fin=s:n=… s=…» y un texto cortado o cambiado no toca nada.
PRUEBA_AREA("1.4.8 perfiles")
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
local B = NS_OF("Alfa_Bienvenida")
local Pf = B.Perfiles

local function lineas(t)
  local out = {}
  for l in (t .. "\n"):gmatch("([^\n]*)\n") do out[#out + 1] = l end
  return out
end

PASO("el texto de «Exportar» cierra con su línea final", function()
  A.Set("lya.minutos", 7)
  local t = Pf.Exportar()
  local ls = lineas(t)
  REVISA(ls[1] == "Alfa:perfil:1", "el texto ya no empieza con su cabecera")
  REVISA(ls[2] == "_alfa.conFin=b:1", "el texto no dice arriba que trae su línea final")
  REVISA(ls[#ls]:match("^_alfa%.fin=s:n=%d+ s=%x%x%x%x%x%x%x%x$") ~= nil, "la última línea no es «_alfa.fin=s:n=… s=…»: " .. tostring(ls[#ls]))
  local n = tonumber(ls[#ls]:match("n=(%d+)"))
  REVISA(n == #ls - 2, "la cuenta de la línea final no cuadra con las líneas del texto")
  local ok, cuantos = Pf.Leer(t)
  REVISA(ok and cuantos and cuantos > 0, "el texto completo ya no se lee")
end)

PASO("un texto cortado al final no toca nada", function()
  A.Set("lya.minutos", 7)
  local t = Pf.Exportar()
  local ls = lineas(t)
  -- Se pierden las últimas tres líneas (la final incluida).
  local cortado = table.concat(ls, "\n", 1, #ls - 3)
  A.Set("lya.minutos", 4)
  local ok, por = Pf.Importar(cortado)
  REVISA(ok == false and por == "cortado", "un texto cortado se importó igual (" .. tostring(ok) .. ", " .. tostring(por) .. ")")
  REVISA(A.Get("lya.minutos") == 4, "un texto cortado cambió los ajustes")
  -- Cortado a la mitad de una línea, con la final todavía.
  ls = lineas(t)
  ls[5] = ls[5]:sub(1, #ls[5] - 1)
  ok, por = Pf.Leer(table.concat(ls, "\n"))
  REVISA(ok == false and por == "cortado", "una línea que cambió no se notó")
end)

PASO("una línea de menos o de más en medio se nota", function()
  local ls = lineas(Pf.Exportar())
  local sin = {}
  for i, l in ipairs(ls) do if i ~= 4 then sin[#sin + 1] = l end end
  local ok, por = Pf.Leer(table.concat(sin, "\n"))
  REVISA(ok == false and por == "cortado", "se perdió una línea de en medio y no se notó")
  ls = lineas(Pf.Exportar())
  table.insert(ls, 4, ls[4])
  ok, por = Pf.Leer(table.concat(ls, "\n"))
  REVISA(ok == false and por == "cortado", "una línea pegada dos veces no se notó")
  ls = lineas(Pf.Exportar())
  ls[#ls + 1] = "lya.minutos=n:3"
  ok, por = Pf.Leer(table.concat(ls, "\n"))
  REVISA(ok == false and por == "cortado", "algo pegado después de la línea final se aceptó")
end)

PASO("con espacios, retornos de Windows y líneas vacías se sigue leyendo", function()
  local ls = lineas(Pf.Exportar())
  local t = "  " .. table.concat(ls, "  \r\n\r\n") .. "\r\n"
  local ok, n = Pf.Leer(t)
  REVISA(ok == true and n and n > 0, "un texto bueno con espacios y retornos se dio por cortado")
end)

PASO("los textos de antes (sin línea final) se leen como siempre", function()
  A.Set("lya.minutos", 4)
  local ok, n = Pf.Importar("Alfa:perfil:1\n_alfa.esquema=n:2\n_alfa.version=s:1.4.7\nlya.minutos=n:6")
  REVISA(ok == true and n == 1, "un perfil de antes ya no se importa")
  REVISA(A.Get("lya.minutos") == 6, "un perfil de antes no puso su ajuste")
  -- Y la marca no se queda como ajuste.
  local _, _, plano = Pf.Leer(Pf.Exportar())
  REVISA(plano and plano["_alfa.conFin"] == nil, "la marca «_alfa.conFin» quedó como ajuste")
end)

PASO("el aviso dice qué pasó, con palabras del jugador", function()
  local L = B.L
  local t = L["Al texto le falta un pedazo o le cambió algo. No toqué nada: copia otra vez todo lo que da «Exportar»."]
  REVISA(type(t) == "string" and t ~= "", "falta el texto del aviso")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
