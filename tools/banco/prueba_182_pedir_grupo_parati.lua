-- banco: BANCO_FIEL=1
-- banco: BANCO_CHAT=1
-- Prueba de la 1.8.2: «Pedir grupo» en «Para ti» (mejora 10). El caso: su guerrero de la Alianza, nivel 37, en Arathi.
--   F1  KPI: cada sugerencia de élite o de grupo trae «Pedir grupo» (0 -> todas) y las demás no
--   F2  el botón de la mazmorra deja «Busco grupo para [mazmorra] en [zona]» en tu caja; nunca se manda
--   F3  el de una misión de élite deja su enlace
dofile("tools/banco/ruta170.lua")
R170.nivel = 37
PRUEBA_AREA("1.8.2 pedir grupo en para ti")
local N = R170.Entrar()
local Ru = R170.Ru
local Pt = Ru.ParaTi
local fmt = string.format
local function listo() return Pt and Pt.Estado() == "listo" end
local mandados = 0
local send = rawget(_G, "SendChatMessage")
SendChatMessage = function(...) mandados = mandados + 1 if send then return send(...) end end
local function caja() return tostring(rawget(_G, "CHAT_ABIERTO")) end
local function limpiar() CHAT_ABIERTO = nil if CHAT_ESCRIBIENDO then CHAT_ESCRIBIENDO(nil) end end

PASO("F1: KPI, cada sugerencia de élite o de grupo trae «Pedir grupo»", function()
  REVISA(Pt.PideGrupo and Pt.PedirGrupo, "«Para ti» no sabe pedir grupo")
  if not Pt.PideGrupo then return end
  Pt.Olvidar()
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr(listo)
  local con, total, sin = 0, 0, 0
  for _, filtro in ipairs({ "nivel", "objetos", "cadenas", "oro" }) do
    for _, f in ipairs(Pt.Lista(filtro) or {}) do
      local p = f.peligro or {}
      if f.tipo ~= "oro" and (p.grupo or p.elite) then
        total = total + 1
        if Pt.PideGrupo(f) then con = con + 1 end
      elseif Pt.PideGrupo(f) then sin = sin + 1 end
    end
  end
  print(fmt("MEDIDA PEDIR GRUPO %d de %d sugerencias de élite o de grupo", con, total))
  REVISA(total > 0 and con == total, fmt("solo %d de %d de élite o de grupo traen «Pedir grupo»", con, total))
  REVISA(sin == 0, sin .. " sugerencias que no son de grupo ofrecen pedir grupo")
end)

PASO("F2: el botón de la mazmorra escribe en tu caja, nunca manda", function()
  local ui = Ru.ParaTiUI
  REVISA(ui and ui.filtros, "no se ve «Para ti»")
  if not ui then return end
  -- (el filtro «Mazmorras y oro», como lo elige el jugador: su píldora)
  N.Emitir("SHOW_OPTIONS", "parati")
  R170.Correr()
  for _, b in ipairs(ui.filtros.botones or {}) do
    if b:IsShown() and b.alfaValor == "oro" or (b.Texto and tostring(b.Texto:GetText()):find("Mazmorras y oro", 1, true)) then b:Click("LeftButton") break end
  end
  R170.Correr()
  CUADROS_JUEGO(1, 30)
  local fila
  for _, f in ipairs(ui.lista.filas or {}) do
    if f:IsShown() and f.alfaDatos and f.alfaDatos.tipo == "mazmorra" then fila = f break end
  end
  REVISA(fila and fila.Pedir and fila.Pedir:IsShown(), "el renglón de la mazmorra no enseña «Pedir grupo»")
  if not (fila and fila.Pedir) then return end
  limpiar()
  fila.Pedir:Click("LeftButton")
  local d = fila.alfaDatos
  REVISA(caja():find("Busco grupo para " .. tostring(d.titulo), 1, true), "«Pedir grupo» no dejó la mazmorra en tu caja: " .. caja())
  REVISA(mandados == 0, "se mandó solo")
  -- con «Ir» al lado, sin taparse
  local r1, r2 = fila.Pedir:GetRight(), fila.Ir:GetLeft()
  REVISA(not (r1 and r2) or r1 <= r2 + 0.5, "«Pedir grupo» tapa «Ir»")
  limpiar()
end)

PASO("F3: el de una misión de élite deja su enlace", function()
  -- (1.9.4: con la experiencia completa cambia cuál va primero; se pide con la primera que el banco sabe cómo se llama)
  local f
  for _, x in ipairs(Pt.Lista("nivel") or {}) do
    local _, bien = N.TituloMision(x.qid)
    if not f and bien then f = x end
  end
  REVISA(f and f.qid, "no hay misión en «Subir de nivel»")
  if not f then return end
  local copia = {}
  for k, v in pairs(f) do copia[k] = v end
  copia.peligro = { elite = true }
  limpiar()
  REVISA(Pt.PedirGrupo(copia), "«Pedir grupo» de una misión de élite no escribió")
  REVISA(caja():find("Busco grupo para", 1, true), "no quedó «Busco grupo» en tu caja: " .. caja())
  REVISA(mandados == 0, "se mandó solo")
  limpiar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
