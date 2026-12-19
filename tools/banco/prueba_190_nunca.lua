-- banco: BANCO_NUNCA=todas
-- Prueba de la 1.9.0 (batería): la regla nueva de lo que nunca debe pasar, N11 «colores» (tools/banco/nunca.lua).
-- Un texto que abre un color («|cff00ff00…» o «|cnIQ4:…») y no lo cierra con «|r» se le pega, en el juego, a lo que se escriba
-- después (la siguiente línea, el chat). La regla corre al final de CADA escena; aquí se le pone delante, a propósito:
--   C1 un color sin cerrar: lo ve (y dice cuántos);   C2 el mismo texto cerrado: limpio;
--   C3 un color de los nuevos de Forever («|cnIQ4:») sin cerrar: lo ve;   C4 «||c» (una barra que se escribe, no un color): no;
--   C5 un texto secreto no truena ni se cuenta;   C6 una cadena larga con 40 colores bien cerrados: limpia.
PRUEBA_AREA("1.9.0 la regla de los colores sin cerrar")
PRUEBA_ENTRAR()
if not REVISA(type(NUNCA_REVISAR) == "function" and type(NUNCA_COLORES_SIN_CERRAR) == "function", "no existe la regla (tools/banco/nunca.lua)") then return PRUEBA_FIN() end
local sin = NUNCA_COLORES_SIN_CERRAR

PASO("C1 a C6: la cuenta de colores", function()
  REVISA(sin("|cff00ff00Verde sin cerrar") == 1, "no vio el color sin cerrar")
  REVISA(sin("|cff00ff00Verde|r y normal") == nil, "dio problema con el color cerrado")
  REVISA(sin("|cnIQ4:Épico sin cerrar") == 1, "no vio el color «|cnIQ4:» sin cerrar")
  REVISA(sin("|cnIQ4:Épico|r") == nil, "dio problema con «|cnIQ4:» cerrado")
  REVISA(sin("Una barra || y otra ||cff0000ff") == nil, "contó «||c» (una barra que se escribe) como un color")
  REVISA(sin("|cff111111a|cff222222b|r") == 1, "dos abiertos y uno cerrado debía ser 1")
  REVISA(sin(SECRETO("|cff00ff00secreto")) == nil, "con un texto secreto debía ser nada")
  REVISA(sin(nil) == nil and sin(12) == nil, "con algo que no es texto debía ser nada")
  local largo = {}
  for i = 1, 40 do largo[i] = "|cff00ff00" .. i .. "|r" end
  REVISA(sin(table.concat(largo, " ")) == nil, "40 colores bien cerrados dieron problema")
end)

PASO("la regla en una ventana de Alfa", function()
  local puestos = {}
  local deAlfa = RATON_DE_ALFA
  RATON_DE_ALFA = function(f) return puestos[f] or deAlfa(f) end
  local f = CreateFrame("Frame", nil, UIParent)
  f:SetSize(100, 40) f:SetPoint("CENTER") f:Show()
  local t = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  t:SetText("|cffff0000Peligro sin cerrar") t:Show()
  puestos[f] = true
  local _, malas = NUNCA_REVISAR({ raton = true, guardado = true, aviso = true, avisos = true, texto = true, flecha = true, ventana = true, errores = true, bloqueos = true, oro = true })
  local visto
  for _, m in ipairs(malas) do if m:match("^colores:") then visto = m end end
  REVISA(visto and visto:find("color sin cerrar", 1, true), "no vio el color sin cerrar en una ventana de Alfa")
  t:SetText("|cffff0000Peligro|r cerrado")
  local _, malas2 = NUNCA_REVISAR({ raton = true, guardado = true, aviso = true, avisos = true, texto = true, flecha = true, ventana = true, errores = true, bloqueos = true, oro = true })
  REVISA(#malas2 == 0, "con el color cerrado sigue dando problema: " .. tostring(malas2[1]))
  f:Hide()
  RATON_DE_ALFA = deAlfa
end)
PRUEBA_FIN()
