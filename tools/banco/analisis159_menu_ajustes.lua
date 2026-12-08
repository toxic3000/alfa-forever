-- Análisis (no es prueba), retrospectiva «menos es más»: cuántos ajustes ve el jugador, en qué página y cuáles salen
-- en dos lugares; y qué palabras («plan», «ruta», «guía»…) se usan para cuántas cosas.
PRUEBA_AREA("analisis 159 menu ajustes")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
N.PonerAjuste("bienvenida.modo", "completo")
N.Emitir("SHOW_OPTIONS", "inicio")
RUN_TIMERS(3)
local O = N.Ventana
local secs = {}
for _, s in ipairs(O.SECCIONES) do secs[#secs + 1] = s end
secs[#secs + 1] = O.AJUSTES
local donde, orden, porPagina, pest = {}, {}, {}, 0
local function anotar(clave, pag)
  if type(clave) ~= "string" or not clave:find("%.") then return end
  if not donde[clave] then donde[clave] = {} orden[#orden + 1] = clave end
  if not donde[clave][pag] then donde[clave][pag] = true porPagina[pag] = (porPagina[pag] or 0) + 1 end
end
for _, s in ipairs(secs) do
  for _, p in ipairs(O.PagesOf(s.key)) do
    O.Select(p.key)
    RUN_TIMERS(3)
    local nom = O.PageLabel(p)
    local n = 0
    for _, t in ipairs(p.tabs or {}) do
      local hay = false
      for _, sec in ipairs(t.sections or {}) do
        for _, c in ipairs(sec.controls or {}) do
          local vis = true
          if type(c.hidden) == "function" then local ok, h = pcall(c.hidden) if ok and h then vis = false end end
          if t.name ~= "" or not p.custom then anotar(c.key, nom .. (t.name ~= "" and (" > " .. t.name) or "")) hay = hay or vis end
        end
      end
      if hay then n = n + 1 end
    end
    pest = pest + math.max(1, n)
    local v = p.views and p.views[""]
    if v then
      local function bajar(f, h)
        if h > 24 then return end
        for _, c in ipairs(f._children or {}) do
          if c._kind ~= "Texture" and c._kind ~= "FontString" then
            local k = rawget(c, "alfaClave")
            if type(k) == "string" then anotar(k, nom) end
            bajar(c, h + 1)
          end
        end
      end
      bajar(v, 0)
    end
  end
end
local total, rep = 0, 0
for _, k in ipairs(orden) do
  total = total + 1
  local l = {}
  for p in pairs(donde[k]) do l[#l + 1] = p end
  if #l > 1 then rep = rep + 1 table.sort(l) print("DOS " .. k .. " :: " .. table.concat(l, " + ")) end
end
print("TOTAL claves a la vista", total, "en dos o más lugares", rep, "páginas y pestañas", pest)
local l = {}
for p, n in pairs(porPagina) do l[#l + 1] = { p, n } end
table.sort(l, function(a, b) return a[2] > b[2] end)
for _, x in ipairs(l) do print("POR", x[2], x[1]) end
print("COMANDOS", #N.Comandos.Lista())
for _, c in ipairs(N.Comandos.Lista()) do print("CMD /alfa " .. c.nombre .. " :: " .. tostring(c.ayuda):sub(1, 90)) end
PRUEBA_FIN()
