-- banco: BANCO_FIEL=1
-- Foto de la 2.0.0 para el cartel: Mis misiones por lo que rinden, con el rato abierto y la tanda de una hora.
-- La XP, los minutos, la marca y la tanda los calcula el addon; los títulos y lo que piden vienen del juego (aquí, puestos).
SNAPSHOTS = SNAPSHOTS or {}
dofile("tools/banco/ruta170.lua")
local T = R170
T.nivel = 37
PRUEBA_AREA("foto de Mis misiones 2.0.0")
-- (títulos y criaturas como los dice el juego en español)
T.TITULOS[691], T.TITULOS[642] = "Valer su peso en oro", "La princesa encerrada"
T.TITULOS[664], T.TITULOS[666] = "Ahogar las penas", "El tesoro sumergido"
T.metas[691] = { { "Colmillo Secacorteza", 4, 10, "item" }, { "Bolsa de medicina Secacorteza", 1, 4, "item" }, { "Cuchillo de cazador de las Sombras", 0, 1, "item" } }
T.metas[642] = { { "Mota de Myzrael", 5, 12, "item" } }
T.metas[664] = { { "Asaltante Espinadaga", 3, 10, "monster" }, { "Hechicera Espinadaga", 1, 3, "monster" } }
T.metas[666] = { { "Gema de elfo", 2, 10, "item" } }
T.Poner({ 691, 642, 664, 666 })
local N = T.Entrar({ ajustes = false })
local Ru, K = T.Ru, N.Kit
C_QuestLog.GetQuestDifficultyLevel = function(q) local r = Ru.BD.Mision(q) return r and tonumber(r.level) or 35 end
local info = C_QuestLog.GetInfo
C_QuestLog.GetInfo = function(i) local r = info(i) if r then r.level = C_QuestLog.GetQuestDifficultyLevel(r.questID) end return r end
N.PonerAjuste("rutas.agrupar", "rinde")
Ru.ParaTi.Pedir()
T.Cuadros(function() return Ru.ParaTi.Estado() == "listo" end, 120, 30)
Ru.Tanda.PonerRato(60)
N.Emitir("SHOW_OPTIONS", "rutas")
local ui
T.Cuadros(function() ui = Ru.PaginaUI return ui and Ru.Tanda.Hecha() and Ru.Hacer.MiradaAlDia() end, 120, 30)
T.Cuadros(nil, 3, 30)

-- Las piezas de la página, juntas (con aire para que el menú abierto no tape los minutos): la tanda y su rato, «Por terminar», las formas de verlas y la lista
local sec = T.Dice(N.Ventana.Marco(), "Por terminar").fs:GetParent()
local caja = CreateFrame("Frame", nil, UIParent)
caja:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 60, -60)
local ANCHO, y = 720, 16
for _, p in ipairs({ { ui.linea, 24 }, { sec, 20 }, { ui.modo, 26 }, { ui.grupos[1].rej, 0 } }) do
  local f = p[1]
  f:SetParent(caja)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", caja, "TOPLEFT", 16, -y)
  local alto = f.Acomodar and f:Acomodar(ANCHO) or f:GetHeight()
  f:SetWidth(ANCHO)
  y = y + alto + p[2]
end
caja:SetSize(ANCHO + 32, y + 16)
K.Caja(caja, { corte = K.CORTE.tarjeta, rol = "panel" }):Estilo({ fondo = "panel", borde = "linea" })
ui.linea.Texto:SetWidth(ui.linea.Rato:GetLeft() - ui.linea:GetLeft()) -- (el banco mide de menos esta letra; hay lugar de sobra)
ui.linea.Rato:Click("LeftButton")
RUN_TIMERS(1)
local menu = rawget(_G, "AlfaKitMenu")
if not (menu and menu:IsShown()) then NOTE("foto", "no se abrió el menú del rato") end
local e, l, b, w, h = DUMP(caja, { menu })
SNAPSHOTS["200-misiones"] = { entries = e, l = l, b = b, w = w, h = h }
K.CerrarMenu()
PRUEBA_FIN()
