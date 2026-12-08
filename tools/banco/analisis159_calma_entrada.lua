-- Retrospectiva 1.5.9 (calma): qué sale al entrar al juego. Solo mide.
-- CALMA_CASO = login1 (primera entrada del día) | login2 (otra entrada el mismo día) | reload | version
-- Corre igual con la 1.4.6 (paquetes/Alfa-1.4.6.zip) y la 1.5.8. Con el reloj fiel, 100 s de juego.
BANCO_ENTRADA = true
BANCO_MOMENTOS = true
PRUEBA_AREA("calma entrada")
local CASO = os.getenv("CALMA_CASO") or "login1"
local N = AlfaNucleo
local K = N.Kit
local Ly, Bv = NS_OF("Alfa_Lya"), NS_OF("Alfa_Bienvenida")
JUGADOR_TOXIC()
-- (con lo guardado de verdad, AlfaNucleoDB ya está; sin él, la configuración hecha)
local d = N.Datos("bienvenida")
d.respondio, d.visto = 2, 2
local V = (Bv.VersionAlfa and Bv.VersionAlfa()) or Bv.VERSION_ALFA or N.version
d.versionVista, d.introVersion = V, V
d.introDia = CASO == "login2" and date("%Y-%m-%d") or nil
if CASO == "version" then d.versionVista, d.introVersion = "1.4.5", "1.4.5" end

local t0 = GetTime()
local lineas = {}
local function anota(que, txt) lineas[#lineas + 1] = ("%6.2f  %-9s %s"):format(GetTime() - t0, que, tostring(txt or ""):gsub("\n", " / "):sub(1, 150)) end
local function envolver(t, k, que, txt, solo)
  local f = t and t[k]
  if type(f) ~= "function" then return end
  t[k] = function(...)
    local r = f(...)
    if not solo or solo(r, ...) then anota(que, txt and txt(...) or k) end
    return r
  end
end
envolver(Bv, "Intro", "INTRO", function(_, o) return o and (o.version and ("version " .. o.version) or o.texto) or "" end)
envolver(Bv, "Aullar", "AULLIDO", function(f, c) return tostring(c) end)
if Ly then
  envolver(Ly.UI, "EsperarLlegada", "LYA", function() return "espera su llegada" end, function(r) return r end)
  envolver(Ly.UI, "Llegar", "LYA", function() return "llega corriendo" end, function(r) return r end)
  envolver(Ly.UI, "Hablar", "LYA DICE", function(c) return type(c) == "table" and c.texto end)
end
envolver(K, "Aviso", "AVISO", function(o) return (o.titulo or "") .. " | " .. (o.texto or "") end, function(r) return type(r) == "table" end)
envolver(K, "Anuncio", "ANUNCIO", function(o) return tostring(o.sobre) .. " | " .. tostring(o.titulo) .. " | " .. tostring(o.texto) end, function(r) return r end)
envolver(N, "GuardarAlEntrar", "GUARDADO", function(o) return (o.titulo or "") .. " | " .. (o.texto or "") end)
local add = DEFAULT_CHAT_FRAME.AddMessage
DEFAULT_CHAT_FRAME.AddMessage = function(self, m, ...) anota("CHAT", m) return add(self, m, ...) end
local In = NS_OF("Alfa_Inicio")
envolver(In and In.Aviso, "Mostrar", "HOY", function(o) return o and o.titulo end, function() local f = rawget(_G, "AlfaInicioAviso") return f and f:IsShown() end)
local psf, ps = PlaySoundFile, PlaySound
PlaySoundFile = function(s, c, ...) anota("SONIDO", tostring(s) .. " " .. tostring(c)) if psf then psf(s, c, ...) end return true, 1 end
-- (PlaySoundFile suena un archivo por su número; PlaySound espera el número de un «sonido de interfaz»: con el de un
-- archivo el juego no toca nada)
PlaySound = function(s, c, ...) if type(s) == "number" and s > 400000 then anota("MUDO", "PlaySound(" .. s .. ", " .. tostring(c) .. "): ese número es de un archivo, no suena nada") else anota("SONIDO", "PlaySound " .. tostring(s)) end if ps then return ps(s, c, ...) end end
local avisosEm = N.Emitir
if type(avisosEm) == "function" then
  N.Emitir = function(q, ...) if type(q) == "string" and q:find("^ALFA_INTRO") then anota("MENSAJE", q .. " " .. tostring((...))) end return avisosEm(q, ...) end
end
if type(rawget(_G, "Alfa")) == "table" then Alfa.Hidden = function() return false end end
RELOJ_FIEL()
FIRE_EVENT("PLAYER_LOGIN")
t0 = GetTime()
local recarga = CASO == "reload"
FIRE_EVENT("PLAYER_ENTERING_WORLD", not recarga, recarga)
-- la pantalla de carga se quita 2 s después de PLAYER_ENTERING_WORLD (como en el juego: después)
local vista, pant = {}, false
local function mirar(nombre, clave, es)
  local v = es and true or false
  if vista[clave] ~= v then if vista[clave] ~= nil or v then anota(v and "SE VE" or "SE QUITA", nombre) end vista[clave] = v end
end
for i = 1, 100 * 10 do
  CUADRO_JUEGO(0.1)
  if not pant and GetTime() - t0 >= 2 then pant = true FIRE_EVENT("LOADING_SCREEN_DISABLED") anota("JUEGO", "se quita la pantalla de carga (supuesto: 2 s)") end
  local f = rawget(_G, "AlfaIntro") mirar("la intro del lobo", "intro", f and f:IsShown())
  mirar("ventana de bienvenida", "bv", Bv.Visible and Bv.Visible())
  mirar("notas de la versión", "notas", Bv.NotasVisibles and Bv.NotasVisibles())
  if Ly then mirar("Lya en pantalla", "lya", Ly.UI.Visible() and not (Ly.UI.Esperando and Ly.UI.Esperando())) end
end
print("== CASO " .. CASO .. " · Alfa " .. tostring(V) .. " · lya.frecuencia=" .. tostring(N.Get("lya", "frecuencia")) .. " · menosMovimiento=" .. tostring(N.Ajuste and N.Ajuste("ui.reduceMotion")))
for _, l in ipairs(lineas) do print("   " .. l) end
print("   guardado «Mientras entrabas»: " .. tostring(N.AlEntrar and #N.AlEntrar() or "?"))
for i = 1, #ERRORS do print("   ERR " .. tostring(ERRORS[i]):sub(1, 200)) end
PRUEBA_FIN()
