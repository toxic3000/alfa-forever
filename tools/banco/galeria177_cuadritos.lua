-- Foto de la 1.7.7 (Cada cosa en su lugar) para el cartel: los cuadritos del grupo con un tono por persona.
-- El modo prueba de Curación con 20 (dos guerreros, tres magos, tres druidas, dos pícaros...): cada quien con
-- su tono dentro del color de su clase (prueba_177_cuadritos). Sobre un fondo oscuro, con nombres
-- inventados. Solo toma la foto «177-cuadritos».
PRUEBA_AREA("foto de los cuadritos 1.7.7")
BANDA_COLORES()
BANDA_LEER_BARRAS()
PRUEBA_ENTRAR()
local Cu = NS_OF("Alfa_Curacion")
SNAPSHOTS = SNAPSHOTS or {}
-- (el primer ejemplo lleva tu nombre: uno inventado)
local NOMBRES = { "Lobato", "Colmillo", "Luna", "Aullido", "Sombra", "Garra", "Brasa", "Trueno", "Escudo", "Niebla",
  "Hoja", "Ceniza", "Rocío", "Acero", "Ámbar", "Rayo", "Eco", "Lince", "Nube", "Vela" }
-- (solo el color: sin bordes de perjuicio, amenaza, lejos ni caídos, para que se vea el tono de cada uno)
for i, e in ipairs(Cu.EJEMPLOS) do
  e[1] = NOMBRES[i] or e[1]
  e.lejos, e.disipar, e.tipo, e.amenaza, e.sinBuff, e.tanqueBajo, e.entrantes, e.muerto, e.desconectado = nil
  if e[3] < 0.45 then e[3] = 0.45 end -- (sin el borde de «En peligro»)
end
local N_EJ = 20
Cu.Prueba(N_EJ)
TIEMPO(1)
local ancla = rawget(_G, "AlfaCuracionAncla")
REVISA(ancla, "no existe el ancla de Curación")
-- los cuadritos de prueba (hijos del ancla) y su caja
local marcos, l0, b0, r0, t0 = {}, nil, nil, nil, nil
local function juntar(f)
  for _, h in ipairs({ f:GetChildren() }) do
    if h:IsShown() then
      local l, b, w, hh = RECT_PANTALLA(h)
      if l and w and w > 20 and hh and hh > 10 and h.cuerpo then
        marcos[#marcos + 1] = h
        l0, b0 = math.min(l0 or l, l), math.min(b0 or b, b)
        r0, t0 = math.max(r0 or l + w, l + w), math.max(t0 or b + hh, b + hh)
      end
      juntar(h)
    end
  end
end
if ancla then juntar(ancla) end
REVISA(#marcos >= N_EJ, "salieron " .. #marcos .. " cuadritos de " .. N_EJ)
if l0 then
  local m = 14
  local fondo = CreateFrame("Frame", "AlfaFoto177Cuadritos", UIParent)
  fondo:SetFrameStrata("BACKGROUND")
  fondo:ClearAllPoints()
  fondo:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l0 - m, b0 - m)
  fondo:SetSize(r0 - l0 + 2 * m, t0 - b0 + 2 * m)
  local t = fondo:CreateTexture(nil, "BACKGROUND")
  t:SetAllPoints(fondo)
  t:SetColorTexture(0.04, 0.05, 0.06, 0.92)
  fondo:Show()
  -- (el banco no dibuja el relleno de una StatusBar: se pinta con el color y el valor que Alfa le puso)
  for _, f in ipairs(marcos) do
    local barra = f.cuerpo.barra
    local col = BANDA_COLOR(barra)
    local lo, hi = barra:GetMinMaxValues()
    local v = barra:GetValue() or 0
    local frac = (hi and lo and hi > lo) and (v - lo) / (hi - lo) or 0
    if col and frac > 0 then
      local relleno = barra:CreateTexture(nil, "ARTWORK")
      relleno:SetPoint("TOPLEFT", barra, "TOPLEFT", 0, 0)
      relleno:SetPoint("BOTTOMLEFT", barra, "BOTTOMLEFT", 0, 0)
      relleno:SetWidth(barra:GetWidth() * math.min(1, frac))
      relleno:SetColorTexture(col[1], col[2], col[3], 1)
    end
  end
  local entries, l, b, w, h = DUMP(fondo, { marcos[1]:GetParent() })
  -- (en el juego WHITE8x8 es un blanco liso que Alfa tiñe; el banco no tiene el arte del juego y lo dibujaría como
  -- ficha. Los íconos de rol y de perjuicio del juego tampoco los tiene: fuera de la foto.)
  -- (la misma tabla: el banco le cuelga dónde quedó cada botón)
  for i = #entries, 1, -1 do
    local e = entries[i]
    local tex = e.kind == "Texture" and tostring(e.tex) or ""
    if tex == "Interface\\Buttons\\WHITE8x8" then e.tex = "color" end
    if tex:find("LFGFrame", 1, true) or tex:find("RaidFrame", 1, true) then table.remove(entries, i) end
  end
  SNAPSHOTS["177-cuadritos"] = { entries = entries, l = l, b = b, w = w, h = h }
end
PRUEBA_FIN("foto de los cuadritos 1.7.7")
