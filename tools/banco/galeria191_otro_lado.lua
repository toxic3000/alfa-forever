-- banco: BANCO_FIEL=1
-- Foto de la 1.9.1 para el cartel: el aviso de zona peligrosa con su botón «Llévame por otro lado».
-- La misma escena que prueba_191_otro_lado.lua (Páramos de Poniente a Crestagrana, nivel 14). Solo toma la foto.
--   BANCO_FOTO_ESCALA=2 python -I tools/escena.py galeria191_otro_lado.lua  ->  tools/banco/shot-191-otro-lado.png
PRUEBA_AREA("foto de por otro lado 1.9.1")
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 14, vuelos = {} })
FIEL_POSICION(0, -10900, 1000)
ENTRAR_FIEL({ asentado = true })
FIEL_POSICION(0, -10900, 1000)
local N, K = AlfaNucleo, AlfaNucleo.Kit
local Pg = NS_OF("Alfa_Rutas").Peligro
SNAPSHOTS = SNAPSHOTS or {}
local ultimo
local av = K.Aviso
K.Aviso = function(o) if o.id == "rutas.peligroAdelante" or o.id == "rutas.peligro" then ultimo = o end return av(o) end
PASO("la foto", function()
  N.Viaje.Destino(1433, 27, 47, "Villa del Lago")
  CUADROS_JUEGO(12, 10)
  if not ultimo then Pg.Reiniciar() Pg.MirarAdelante() CUADROS_JUEGO(2, 10) end
  if not REVISA(ultimo, "no salió el aviso") then return end
  local f
  for _, a in ipairs(K.Avisos()) do
    for _, b in ipairs({ a:GetChildren() }) do
      local function mira(x)
        for _, r in ipairs({ x:GetRegions() }) do if r.GetText and r:GetText() == "Llévame por otro lado" then f = a end end
        for _, h in ipairs({ x:GetChildren() }) do mira(h) end
      end
      mira(b)
    end
  end
  if not REVISA(f, "el aviso no está en pantalla") then return end
  f:SetAlpha(1)
  local entries, x, y, w, h = DUMP(f)
  SNAPSHOTS["191-otro-lado"] = { entries = entries, l = x, b = y, w = w, h = h }
end)
PRUEBA_FIN()
