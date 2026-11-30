-- Prueba del juego fiel (1.5.0, barrido tras el juego real): fiel.lua se porta como el
-- cliente (docs/notas-1.5.0/banco-vs-juego.md). Corre con BANCO_FIEL=1.
-- banco: BANCO_FIEL=1
--   1. CreateVector2D de verdad (antes un comodín).
--   2. La muerte en el orden del juego (PLAYER_ALIVE al liberar, siendo fantasma).
--   3. Los mapas medidos: zonas que se enciman, ida y vuelta mundo <-> mapa.
--   4. Los objetos llegan tarde (nil y luego GET_ITEM_INFO_RECEIVED).
--   5. Los textos miden con las letras de verdad e IsTruncated dice la verdad.
--   6. La pantalla de 768 de alto.
--   7. Lo protegido se hereda al padre.
PRUEBA_AREA("1.5.0 juego fiel")

PASO("vector de verdad", function()
  local v = CreateVector2D(0.25, 0.75)
  local x, y = v:GetXY()
  REVISA(x == 0.25 and y == 0.75, "CreateVector2D no guarda x, y")
end)

PASO("la muerte en el orden del juego", function()
  local eventos = {}
  local f = CreateFrame("Frame")
  for _, e in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do f:RegisterEvent(e) end
  f:SetScript("OnEvent", function(_, e) eventos[#eventos + 1] = e .. (UnitIsGhost("player") and "+fantasma" or "") end)
  FIEL_MORIR()
  REVISA(UnitIsDead("player") and UnitIsDeadOrGhost("player"), "muerto: UnitIsDead")
  FIEL_LIBERAR()
  REVISA(UnitIsGhost("player") and UnitIsDeadOrGhost("player"), "liberado: fantasma")
  FIEL_VOLVER_AL_CUERPO()
  REVISA(not UnitIsDeadOrGhost("player"), "de vuelta: vivo")
  REVISA(table.concat(eventos, ",") == "PLAYER_DEAD,PLAYER_ALIVE+fantasma,PLAYER_UNGHOST", "orden: " .. table.concat(eventos, ","))
end)

PASO("los mapas medidos", function()
  REVISA(FIEL_MAPAS, "sin tools/mapas.json")
  if not FIEL_MAPAS then return end
  -- Durotar y Orgrimmar se enciman en Kalimdor (en la cuadrícula del banco no).
  local a0, a1, b0, b1 = C_Map.GetMapRectOnMap(1411, 1414)
  local c0, c1, d0, d1 = C_Map.GetMapRectOnMap(1454, 1414)
  REVISA(a0 and c0 and a0 < c1 and c0 < a1 and b0 < d1 and d0 < b1, "Durotar y Orgrimmar no se enciman")
  -- ida y vuelta
  local c, p = C_Map.GetWorldPosFromMapPos(1429, CreateVector2D(0.4, 0.6))
  local m, q = C_Map.GetMapPosFromWorldPos(c, p, 1429)
  local x, y = q:GetXY()
  REVISA(m == 1429 and math.abs(x - 0.4) < 1e-6 and math.abs(y - 0.6) < 1e-6, "ida y vuelta en Elwynn")
  -- sin mapa pedido: la zona de la rejilla
  local z = C_Map.GetMapPosFromWorldPos(c, p)
  REVISA(z == 1429, "sin mapa pedido no dio Elwynn: " .. tostring(z))
  REVISA(C_Map.GetBestMapForUnit("player") == 1411, "el jugador no empieza en Durotar")
end)

PASO("los objetos llegan tarde", function()
  local n0 = FIEL_OBJETOS_EVENTOS
  REVISA(C_Item.GetItemInfo(2589) == nil, "el primer GetItemInfo no dio nil")
  REVISA(not C_Item.IsItemDataCachedByID(2589), "IsItemDataCachedByID dijo que sí antes de llegar")
  RUN_TIMERS(2)
  REVISA(FIEL_OBJETOS_EVENTOS > n0 and FIEL_OBJETO_LISTO(2589), "no llegó GET_ITEM_INFO_RECEIVED")
  REVISA(C_Item.GetItemInfo(2589) ~= nil, "después del evento sigue sin nombre")
end)

PASO("los textos miden con las letras de verdad", function()
  REVISA(FIEL_LETRAS, "sin anchos de letra (BANCO_ANCHOS)")
  local fs = UIParent:CreateFontString(nil, "OVERLAY")
  fs:SetFont("Interface\\AddOns\\Alfa\\Media\\Fonts\\Inter-Medium.ttf", 12)
  fs:SetText("WWWWWWWWWW")
  local w = fs:GetStringWidth()
  fs:SetText("iiiiiiiiii")
  local i = fs:GetStringWidth()
  REVISA(w > i * 2.5, ("la W mide como la i (%.0f contra %.0f)"):format(w, i))
  fs:SetWidth(40)
  fs:SetWordWrap(false)
  fs:SetText("Un texto que no cabe en cuarenta")
  REVISA(fs:IsTruncated(), "IsTruncated no lo ve cortado")
end)

PASO("la pantalla de 768 de alto", function()
  local w, h = GetScreenWidth(), GetScreenHeight()
  REVISA(math.abs(h - 768) < 0.5 and math.abs(w - 1365.33) < 1, ("la pantalla mide %.0fx%.0f"):format(w, h))
  local pw, ph = GetPhysicalScreenSize()
  REVISA(pw == 1920 and ph == 1080, "los pixeles no son 1920x1080")
end)

PASO("lo protegido se hereda al padre", function()
  if not FIEL_PROTEGIDO_HEREDADO then return end
  local ventana = CreateFrame("Frame", nil, UIParent)
  CreateFrame("Button", nil, ventana, "SecureActionButtonTemplate")
  REVISA(rawget(ventana, "_protegido"), "el padre de un botón seguro no quedó protegido")
end)

PRUEBA_FIN()
