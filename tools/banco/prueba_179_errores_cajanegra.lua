-- banco: BANCO_RECARGA=2
-- Prueba de la 1.7.9 (errores, mejora 12): la caja negra no cuenta como falla lo que no es falla.
--
-- La lectura del 14/12 decía «1 falla que Alfa atrapó»: era el testigo de guardado, que escribía en la misma lista
-- que los errores de código (N.AnotarSilencio); igual «Alfa se destrabó solo». Ahora van en su propia lista
-- («avisos del sistema»), con su línea en /alfa errores; lo que quedó de antes se pasa ahí al cargar.
--   vuelta 1  lo de antes: en la lista de fallas, una de verdad y una del testigo (como las dejó la 1.7.8)
--   vuelta 2  al cargar, la del testigo pasa a los avisos del sistema; la falla de verdad se queda
PRUEBA_AREA("1.7.9 errores: la caja negra")
local VUELTA = tonumber(rawget(_G, "BANCO_FASE_RECARGA")) or 1
PRUEBA_ENTRAR()
local N = AlfaNucleo

if VUELTA == 1 then
  PASO("vuelta 1: lo que dejó la versión de antes", function()
    local d = N.Datos("errores")
    d.silencio = type(d.silencio) == "table" and d.silencio or {}
    local v = tostring(N.version or "dev")
    d.silencio[#d.silencio + 1] = { clave = "rutas.prueba179", msg = "falla de verdad", n = 1, v = v, t = time(), cuando = "14/12 10:00" }
    d.silencio[#d.silencio + 1] = { clave = "guardado", msg = "otro (-26228 s)", n = 1, v = v, t = time(), cuando = "14/12 10:02" }
    d.silencio[#d.silencio + 1] = { clave = "destrabado: nucleo.fueraDeCombate", msg = "Alfa lo destrabó solo", n = 1, v = v, t = time(), cuando = "14/12 10:03" }
  end)
  PRUEBA_FIN("1.7.9 la caja negra (vuelta 1)")
  return
end

local function claves(l) local t = {} for _, e in ipairs(l or {}) do t[#t + 1] = tostring(e.clave) end return table.concat(t, ", ") end

PASO("vuelta 2: entre las fallas solo quedan fallas", function()
  local f = N.FallasEnSilencio()
  print("PRUEBA: fallas: " .. claves(f))
  REVISA(#f == 1 and f[1].clave == "rutas.prueba179", "entre las fallas sigue lo que no es falla: " .. claves(f))
  local s = N.AvisosDelSistema and N.AvisosDelSistema() or {}
  print("PRUEBA: avisos del sistema: " .. claves(s))
  REVISA(#s == 2, "el testigo y el destrabe no pasaron a los avisos del sistema: " .. claves(s))
end)

PASO("lo nuevo del sistema va a su lista, y se ve en /alfa errores", function()
  if not N.AnotarSistema then REVISA(false, "falta N.AnotarSistema") return end
  local antes = #N.FallasEnSilencio()
  N.AnotarSistema("guardado", "perdido (300 s)")
  REVISA(#N.FallasEnSilencio() == antes, "un aviso del sistema entró a las fallas")
  local txt = N.CajaNegraTexto()
  REVISA(txt:find("Avisos del sistema - 3", 1, true), "lo que se copia no trae los avisos del sistema aparte")
  REVISA(txt:find("Fallas en silencio - 1", 1, true), "lo que se copia cuenta mal las fallas")
  local v = N.VerErrores()
  TIEMPO(1)
  local visto = false
  local function buscar(f)
    for _, r in ipairs({ f:GetRegions() }) do
      local t = r.GetText and r:IsVisible() and r:GetText()
      if type(t) == "string" and t:find("avisos del sistema", 1, true) then visto = true end
    end
    for _, h in ipairs({ f:GetChildren() }) do buscar(h) end
  end
  if v then buscar(v) end
  REVISA(visto, "/alfa errores no dice cuántos avisos del sistema hay en su propia línea")
  if v and v.Cerrar then v:Cerrar() end
end)

PRUEBA_FIN("1.7.9 la caja negra")
