-- banco: BANCO_FIEL=1
-- 1.7.2 (punto 7): ¿qué hace crecer la memoria del Núcleo? Entra como Toxic y usa cada parte de Alfa, una por una;
-- después de cada una, lo vivo del Núcleo y lo que más creció (tools/banco/huella_memoria.lua).
PRUEBA_AREA("1.7.2 memoria")
local f = io.open("tools/banco/huella_memoria.lua", "rb") assert(loadstring(f:read("*a"), "@huella_memoria.lua"))() f:close()
local HM = HUELLA_MEMORIA
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(30, 20)
local prev
local function huella(nombre)
  collectgarbage("collect") collectgarbage("collect")
  local h = HM.Tomar()
  local nu = (h.addon.Alfa_Nucleo or 0) / 1024
  print(string.format("MEMO %-28s Núcleo %6.0f KB (%+5.0f)  todo Alfa %6.0f KB", nombre, nu, prev and nu - (prev.addon.Alfa_Nucleo or 0) / 1024 or 0, (h.total or 0) / 1024))
  if prev then
    for _, x in ipairs(HM.Crecio(prev, h, 6)) do
      if x[4] > 60 * 1024 then print(string.format("MEMO       %+6.0f KB (%6.0f)  %s", x[4] / 1024, x[3] / 1024, x[1])) end
    end
  else
    HM.Imprimir(h, "MEMO entrar", 30)
  end
  prev = h
end
huella("entrar")
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
Alfa.Fire("SHOW_OPTIONS", "inicio") CUADROS_JUEGO(5, 20) huella("ventana")
for _, k in ipairs({ "rutas", "planes", "enciclopedia", "mazmorras", "comercio", "oficios", "builds", "bolsas", "pesca", "recoleccion", "mundo", "dia", "lya", "manada" }) do
  Alfa.Fire("SHOW_OPTIONS", k) CUADROS_JUEGO(8, 20) huella("página " .. k)
end
Alfa.Fire("TOGGLE_OPTIONS") CUADROS_JUEGO(60, 10) huella("cerrada 1 min")
local H = AlfaRuta and AlfaRuta.Hacer
for _, r in ipairs({ "nivel", "oro", "misiones" }) do if H and H.Opciones then pcall(H.Opciones, r) end end
CUADROS_JUEGO(30, 20) huella("¿qué quieres hacer?")
if AlfaMundo and AlfaMundo.Abrir then pcall(AlfaMundo.Abrir) CUADROS_JUEGO(20, 20) huella("mapa") end
CUADROS_JUEGO(600, 5) huella("10 min quieto")
PRUEBA_FIN()
