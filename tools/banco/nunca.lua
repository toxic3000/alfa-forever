-- 1.8.3 (mejora 48): lo que nunca debe pasar, en todas las escenas.
--
-- Cada escena revisa lo suyo; nadie revisaba, en todas a la vez, cosas como «un aviso sin manera de salir» o
-- «un marco que toma el clic y no se ve». PRUEBA_FIN (comun.lua) llama NUNCA_FIN() al terminar CADA escena y corre
-- estas 11 reglas sobre lo que quedó en pie. Una regla que no aplica en la escena (no existe el módulo) no cuenta.
--   N1 raton        ningún marco de Alfa toma el clic o la rueda sin verse (RATON_BARRIDO)
--   N2 guardado     nada de lo guardado es algo que el juego no puede guardar (N.RevisarGuardado)
--   N3 aviso        todo aviso importante trae botón o «dónde» (K.AvisosSinQueHacer)
--   N4 avisos       nunca más avisos vivos que el tope de la pantalla
--   N5 texto        ningún texto visible de Alfa con «%s», «%d», «nil», «table: 0x» o «function: 0x» sin armar
--   N6 flecha       un destino siempre sabe a dónde va (la flecha visible, en prueba_182_azar_flecha)
--   N7 ventana      ninguna ventana visible de Alfa de tamaño cero o escala rota
--   N8 errores      ninguna falla de Lua guardada por Alfa (N.Errores: «attempt to…», «bad argument»…)
--   N9 bloqueos     ninguna acción bloqueada por el juego
--   N10 oro         el oro de la sesión (N.Oro) nunca es un número roto
--   N11 colores     ningún texto visible de Alfa abre un color («|cff…» o «|cn…:») y no lo cierra con «|r» (1.9.0): en el juego
--                   el color se le pega a lo que se escriba después (el siguiente renglón, la siguiente línea del chat)
-- Se apaga una regla (o todas) en una escena que lo hace a propósito, en su cabecera:
--   -- banco: BANCO_NUNCA=raton,texto      (o  BANCO_NUNCA=todas  para apagarlas todas)
-- Nunca para tapar un error de Alfa: la razón va en la misma cabecera.
local NOMBRES = { "raton", "guardado", "aviso", "avisos", "texto", "flecha", "ventana", "errores", "bloqueos", "oro", "colores" }

local function apagadas()
  local e = os and os.getenv and os.getenv("BANCO_NUNCA") or ""
  local t = {}
  for p in tostring(e):gmatch("[^,%s]+") do t[p] = true end
  return t
end

local function sana(n) return type(n) == "number" and n == n and n > -1e12 and n < 1e12 end

local ROTO = { "%%[sd]", "table: 0x", "function: 0x", "userdata: 0x" }
local function textoRoto(s)
  if type(s) ~= "string" or (issecretvalue and issecretvalue(s)) then return nil end
  for _, p in ipairs(ROTO) do if s:find(p) then return p end end
  local limpio = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
  if limpio == "nil" or limpio:find("%f[%w]nil%f[%W]") and #limpio < 40 then return "nil" end
  return nil
end

local REGLAS = {}

-- (la intro de Alfa cubre la pantalla a propósito mientras suena; en el banco nadie la cierra)
-- (y el botón de clic de un anuncio que se ve: su texto vive en otra rama de marcos y el barrido no lo liga)
local function permitidoRaton(f, nombre)
  if type(nombre) ~= "string" then return false end
  if nombre:find("^AlfaIntro") then return true end
  local a = rawget(_G, "AlfaAnuncio")
  return nombre:find("AlfaAnuncio", 1, true) ~= nil and type(a) == "table" and a.alfaVisible == true
end
REGLAS.raton = function(p)
  if type(RATON_BARRIDO) ~= "function" then return end
  -- (una ventana que se cierra con fundido queda a media animación si nadie corre el reloj: se le da un momento)
  if type(TIEMPO) == "function" then pcall(TIEMPO, 1.5) end
  for _, x in ipairs(RATON_BARRIDO("fin", permitidoRaton)) do p[#p + 1] = x end
end

REGLAS.guardado = function(p)
  local N = rawget(_G, "AlfaNucleo")
  if type(N) ~= "table" or type(N.RevisarGuardado) ~= "function" then return end
  local ok, g = pcall(N.RevisarGuardado)
  if not ok then p[#p + 1] = "el guardián de lo guardado truena: " .. tostring(g) return end
  for i = 1, math.min(#(g.problemas or {}), 5) do p[#p + 1] = (g.problemas[i].tipo or "?") .. " " .. tostring(g.problemas[i].ruta) end
end

-- Avisos importantes de antes de la 1.8.3 que salen sin botón ni «dónde»: se arreglan con calma (cada uno, en su módulo);
-- la regla falla con uno NUEVO. «Prueba ...» son los que las escenas arman a propósito.
local AVISOS_VIEJOS = { "Te atacan", "Tienes algo por abrir", "Compra una casilla del banco", "Misión de escolta",
  "Misión con tiempo", "Eso ya lo tienes guardado", "Saca del banco", "Qué recompensa te conviene", "Llévame a…",
  "Prueba", "Urgente" } -- («Prueba…» y «Urgente…» los arman las escenas a propósito)
local function avisoViejo(t)
  for _, v in ipairs(AVISOS_VIEJOS) do if t:sub(1, #v) == v then return true end end
  return false
end
REGLAS.aviso = function(p)
  local N = rawget(_G, "AlfaNucleo")
  local K = type(N) == "table" and N.Kit
  for _, t in ipairs(K and K.AvisosSinQueHacer or {}) do
    if type(t) == "table" then t = t.titulo or t.id or t.texto or "?" end
    if not avisoViejo(tostring(t)) then p[#p + 1] = "aviso importante sin botón ni «dónde»: " .. tostring(t):sub(1, 80) end
  end
end

REGLAS.avisos = function(p)
  local N = rawget(_G, "AlfaNucleo")
  local K = type(N) == "table" and N.Kit
  if K and K.AvisosVivos and K.AvisosVivos() > 3 then p[#p + 1] = K.AvisosVivos() .. " avisos vivos a la vez (el tope es 3)" end
end

REGLAS.texto = function(p)
  local visto = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_shown") and RATON_DE_ALFA and RATON_DE_ALFA(f) and f:IsVisible() then
      for _, c in ipairs(rawget(f, "_children") or {}) do
        if rawget(c, "_kind") == "FontString" and rawget(c, "_shown") then
          local que = textoRoto(rawget(c, "_text"))
          if que then
            visto = visto + 1
            if visto <= 5 then
              p[#p + 1] = ("texto sin armar (%s) «%s» en %s"):format(que, tostring(rawget(c, "_text")):sub(1, 50), RATON_NOMBRE and RATON_NOMBRE(f) or "?")
            end
          end
        end
      end
    end
  end
end

-- 1.9.0 (N11): los colores que se abren y no se cierran. Cuenta «|cXXXXXXXX» y «|cn<nombre>:» contra «|r».
local function coloresSinCerrar(s)
  if type(s) ~= "string" or (issecretvalue and issecretvalue(s)) then return nil end
  local limpio = s:gsub("||", "")
  local abre = 0
  for _ in limpio:gmatch("|c%x%x%x%x%x%x%x%x") do abre = abre + 1 end
  for _ in limpio:gmatch("|cn[%w_]+:") do abre = abre + 1 end
  local cierra = 0
  for _ in limpio:gmatch("|r") do cierra = cierra + 1 end
  if abre > cierra then return abre - cierra end
  return nil
end
NUNCA_COLORES_SIN_CERRAR = coloresSinCerrar -- (para prueba_190_nunca)
REGLAS.colores = function(p)
  local visto = 0
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_shown") and RATON_DE_ALFA and RATON_DE_ALFA(f) and f:IsVisible() then
      for _, c in ipairs(rawget(f, "_children") or {}) do
        if rawget(c, "_kind") == "FontString" and rawget(c, "_shown") then
          local n = coloresSinCerrar(rawget(c, "_text"))
          if n then
            visto = visto + 1
            if visto <= 5 then
              p[#p + 1] = ("color sin cerrar (%d) en «%s» de %s"):format(n, tostring(rawget(c, "_text")):gsub("|", "¦"):sub(1, 60), RATON_NOMBRE and RATON_NOMBRE(f) or "?")
            end
          end
        end
      end
    end
  end
end

REGLAS.flecha = function(p)
  local V = rawget(_G, "AlfaViaje")
  if type(V) ~= "table" or type(V.DestinoActual) ~= "function" then return end
  local t = V.DestinoActual()
  if type(t) ~= "table" then return end
  -- (que la flecha se vea o diga por qué lo juega prueba_182_azar_flecha; aquí, que el destino sepa a dónde va)
  if not (sana(tonumber(t.x)) and sana(tonumber(t.y)) and (t.mapa or t.map or t.c or t.continente)) and not t.wx then
    p[#p + 1] = "hay destino («" .. tostring(t.label) .. "») que no sabe a dónde va"
  end
end

REGLAS.ventana = function(p)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_shown") and RATON_DE_ALFA and RATON_DE_ALFA(f) and rawget(f, "_parent") == UIParent and f:IsVisible() then
      local s = f.GetScale and f:GetScale()
      if s ~= nil and (not sana(s) or s <= 0) then p[#p + 1] = "escala rota " .. tostring(s) .. " en " .. (RATON_NOMBRE and RATON_NOMBRE(f) or "?") end
    end
  end
end

REGLAS.errores = function(p)
  local N = rawget(_G, "AlfaNucleo")
  if type(N) ~= "table" or type(N.Errores) ~= "function" then return end
  local ok, l = pcall(N.Errores)
  if not (ok and type(l) == "table") then return end
  -- solo las fallas de Lua de verdad: lo que Alfa anota a propósito (un aviso de que algo cambió, lo que una escena planta) no
  for i = 1, #l do
    local m = type(l[i]) == "table" and (l[i].msg or l[i].err) or l[i]
    if type(m) == "string" and (m:find("attempt to ", 1, true) or m:find("bad argument", 1, true) or m:find("stack overflow", 1, true)
        or m:find("invalid value", 1, true)) and #p < 3 then
      p[#p + 1] = "falla de Lua guardada: " .. m:sub(1, 160)
    end
  end
end

REGLAS.bloqueos = function(p)
  local b = rawget(_G, "BLOQUEOS_BANCO") or {}
  for i = 1, math.min(#b, 3) do p[#p + 1] = "el juego bloqueó: " .. tostring(type(b[i]) == "table" and (b[i].fn or b[i][1]) or b[i]):sub(1, 120) end
end

REGLAS.oro = function(p)
  local N = rawget(_G, "AlfaNucleo")
  if type(N) ~= "table" or type(N.Oro) ~= "table" then return end
  for _, k in ipairs({ "ganado", "gastado", "sesion" }) do
    local v = N.Oro[k]
    if type(v) == "number" and not sana(v) then p[#p + 1] = "N.Oro." .. k .. " = " .. tostring(v) end
  end
end

-- -> cuántas reglas corrió, lista de «regla: problemas» (la escena prueba_183_nunca la usa con cosas puestas a propósito)
function NUNCA_REVISAR(apagar)
  local off = apagar or apagadas()
  local corridas, malas = 0, {}
  if off.todas then return 0, malas end
  for _, n in ipairs(NOMBRES) do
    if not off[n] then
      local p = {}
      local ok, e = pcall(REGLAS[n], p)
      if not ok then p[#p + 1] = "la regla truena: " .. tostring(e):sub(1, 160) end
      corridas = corridas + 1
      if #p > 0 then malas[#malas + 1] = n .. ": " .. table.concat(p, " | ", 1, math.min(#p, 4)) end
    end
  end
  return corridas, malas
end

function NUNCA_FIN(nombre)
  if os and os.getenv and os.getenv("BANCO_NUNCA") == "nada" then return end
  local corridas, malas = NUNCA_REVISAR()
  print(("NUNCA: %d reglas, %d con problemas"):format(corridas, #malas))
  for _, m in ipairs(malas) do
    REVISA(false, "lo que nunca debe pasar, en «" .. tostring(nombre or area) .. "» (NUNCA; si es a propósito, «-- banco: BANCO_NUNCA=<regla>» en la cabecera, con su razón) — " .. m)
  end
end
