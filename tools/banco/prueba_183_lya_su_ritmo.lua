-- Prueba de la 1.8.3 (frente compañía, mejora 26): Lya con sus números.
--
-- Lya dijo 29 de los 50 avisos del 18/12 y su página nunca se abrió. Ahora, al entrar, el saludo de una vez al día
-- es un dato tuyo de «Su hora» («Ayer sacaste 36,000 de experiencia en 2 h, lobo: tu mejor ritmo.»). Reemplaza
-- al saludo de hoy, no se suma. Se revisa:
--   A  N.SuHora.UltimoDia lee el último día medido (y dice si fue el mejor ritmo)
--   B  al entrar, Lya dice esa frase en lugar del saludo de siempre
--   C  una sola vez por día (la segunda entrada del día no la repite) y mañana sí
--   D  sin un día medido (menos de 10 min) no hay frase: el saludo de siempre sale normal
-- Falla con el código de antes: no existe SuHora.UltimoDia ni el saludo con datos.
PRUEBA_AREA("1.8.3 Lya con sus números")
local N = AlfaNucleo
local Ly = NS_OF("Alfa_Lya")
local fmt = string.format

-- Antes de entrar: dos días medidos. Ayer, 36 000 de experiencia en 2 horas (18 000 por hora); antes, 6 000 en 2 h.
local function clave(atras)
  local hoy = tostring(date("%Y%m%d"))
  local y, m, d = tonumber(hoy:sub(1, 4)), tonumber(hoy:sub(5, 6)), tonumber(hoy:sub(7, 8))
  return fmt("%04d%02d%02d", y, m, d - atras) -- (el banco vive el 14/12: restar días no cruza el mes)
end
local sh = N.DatosPersonaje("suhora")
sh.v = 1
sh.dias = {
  [clave(1)] = { misiones = { s = 7200, x = 36000, c = 50000 } },
  [clave(3)] = { caza = { s = 7200, x = 6000, c = 1000 } },
}
sh.zonas = {}
N.DatosPersonaje("lya").presentada = true -- (ya la conoces: te saluda al entrar)

local dichas = {}
local Ce = Ly.Cerebro
local Bv = rawget(_G, "AlfaBienvenida")
if type(Bv) == "table" then Bv.Pendiente = function() return false end end -- (sin bienvenida pendiente)
Ly.UI.Visible = function() return true end -- (a la vista: el banco no dibuja su cuadro)
local decir = Ce.Decir
Ce.Decir = function(c, ...)
  local r, por = decir(c, ...)
  if type(c) == "table" then dichas[#dichas + 1] = { texto = c.texto, id = c.id, r = por or r } end
  return r, por
end

PRUEBA_ENTRAR()
TIEMPO(40)

PASO("A: Su hora dice cuál fue tu último día y si fue el mejor", function()
  local Sh = N.SuHora
  REVISA(type(Sh.UltimoDia) == "function", "falta N.SuHora.UltimoDia")
  local d = Sh.UltimoDia and Sh.UltimoDia()
  REVISA(d and d.xp == 36000 and d.seg == 7200, "el último día no salió: " .. tostring(d and d.xp))
  REVISA(d and d.mejor == true, "36 000 en 2 h contra 6 000 en 2 h tenía que ser el mejor ritmo")
  REVISA(d and d.dia == clave(1), "el día no es el de ayer")
end)

PASO("B: al entrar, el saludo del día es tu dato", function()
  local ritmo
  for _, x in ipairs(dichas) do if x.id == "suRitmo" then ritmo = x end end
  for _, x in ipairs(dichas) do print("  DICHO", x.id, x.r, x.texto) end
  print(fmt("LYA SU RITMO dijo: %s", ritmo and ritmo.texto or "(nada)"))
  REVISA(ritmo, "Lya no dijo tu ritmo de ayer al entrar")
  REVISA(ritmo and ritmo.texto:find("36", 1, true) and ritmo.texto:find("2 h", 1, true), "la frase no trae tus números: " .. tostring(ritmo and ritmo.texto))
  REVISA(ritmo and ritmo.texto:find("mejor ritmo", 1, true), "no dice que fue tu mejor ritmo")
  -- reemplaza, no suma: ningún saludo de siempre en la misma entrada
  local saludos = 0
  for _, x in ipairs(dichas) do
    if type(x.id) == "string" and (x.id:find("^saludo") or x.id:find("^bienvenida") or x.id:find("^volver") or x.id:find("^llegada")) then saludos = saludos + 1 end
  end
  REVISA(saludos == 0, "además de tu dato salió un saludo de siempre (" .. saludos .. "): la frase tiene que reemplazarlo")
end)

PASO("C: una sola vez por día", function()
  local Rt = Ly.SuRitmo
  REVISA(Rt and Rt.Dicha(), "no anotó que ya la dijo hoy")
  REVISA(Rt and Rt.Decir({}) == false, "la dijo otra vez el mismo día")
  N.DatosPersonaje("lya").suRitmoDia = clave(1) -- (es otro día)
  REVISA(Rt and not Rt.Dicha(), "al día siguiente tenía que poder decirla")
end)

PASO("D: sin un día medido no hay frase", function()
  local Rt = Ly.SuRitmo
  local d = N.DatosPersonaje("suhora")
  d.dias = { [clave(1)] = { misiones = { s = 300, x = 900, c = 0 } } } -- 5 min: un dato, no un ritmo
  REVISA(Rt and Rt.Frase() == nil, "con 5 min de juego dijo un ritmo")
  d.dias = {}
  REVISA(Rt and Rt.Frase() == nil, "sin días medidos dijo un ritmo")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
