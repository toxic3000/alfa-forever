-- banco: BANCO_FIEL=1
-- 1.7.2 (7): escribir en el buscador de Alfa ya no arma todas las páginas a escondidas. La primera búsqueda dejaba ~27 000
-- piezas (marcos, texturas y textos) que el juego no deja soltar: el Núcleo pasaba de 9 a 17-19 MB en la sesión.
PRUEBA_AREA("1.7.2 buscador")
local fmt = string.format
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(3, 30)
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
local N = AlfaNucleo
N.Ventana.Abrir("inicio")
CUADROS_JUEGO(1, 30)
local paginas = O._paginas or O.Pages
local function piezas() return #ALL_FRAMES() end
local function armadas()
  local n = 0
  for _, p in ipairs(paginas()) do for _ in pairs(p.views or {}) do n = n + 1 end end
  return n
end
local function buscar(q)
  O.SetQuery(q)
  CUADROS_JUEGO(3, 30)
  local l = {}
  for _, g in ipairs(O.results and O.results.groups or {}) do for _, c in ipairs(g.controls) do l[#l + 1] = c end end
  return l
end
local function esta(l, titulo)
  for _, c in ipairs(l) do if c.label == titulo then return c end end
end

PASO("buscar no arma ninguna página", function()
  local a, v = piezas(), armadas()
  buscar("sonido")
  local b = piezas()
  print(fmt("BUSCADOR: %d piezas nuevas al buscar por primera vez, %d páginas armadas", b - a, armadas() - v))
  REVISA(armadas() == v, fmt("buscar armó %d páginas a escondidas", armadas() - v))
  REVISA(b - a < 2500, fmt("buscar dejó %d piezas en memoria", b - a))
end)

PASO("y encuentra los ajustes de páginas que no has abierto", function()
  for _, x in ipairs({ { "candado", "bolsas" }, { "insignia retratos", "manada" }, { "clic izquierdo", "curacion" }, { "respaldos", "bienvenida" } }) do
    local l = buscar(x[1])
    local hay
    for _, c in ipairs(l) do if c.page and c.page.key == x[2] or c.pageKey == x[2] then hay = c end end
    REVISA(#l > 0, "«" .. x[1] .. "» no encontró nada")
    if x[2] ~= "bienvenida" then REVISA(hay, "«" .. x[1] .. "» no encontró nada de " .. x[2]) end
  end
  local l = buscar("insignia retratos")
  local c = esta(l, "Tu insignia en los retratos")
  REVISA(c, "no salió «Tu insignia en los retratos»")
  if not c then return end
  c.onClick()
  CUADROS_JUEGO(1, 30)
  REVISA(O.page and O.page.key == "manada", "«Ver» no abrió su página")
  local r = O.resaltado
  REVISA(r and rawget(r, "alfaDatos") and r.alfaDatos.titulo == c.label, "«Ver» no te dejó en su fila")
end)

PASO("«Lo que cambiaste» también los ve, sin armarlas", function()
  local v = armadas()
  N.PonerAjuste("manada.saludo", not N.Ajuste("manada.saludo"))
  N.PonerAjuste("pesca.sonidos", not N.Ajuste("pesca.sonidos"))
  local _, claves = O.Cambiados()
  local s = table.concat(claves, " ")
  REVISA(s:find("manada.saludo", 1, true), "no ve manada.saludo")
  REVISA(armadas() == v, "armó páginas a escondidas")
end)

PASO("lo que dice el índice es lo que hay en cada página", function()
  local indice, ayuda = {}, {}
  for _, p in ipairs(paginas()) do
    if p.custom then
      local t = {}
      for _, c in ipairs(O.FilasKit(p.key) or {}) do t[(c.psClave or "") .. "|" .. c.label] = true ayuda[p.key .. (c.psClave or "") .. "|" .. c.label] = c.help end
      indice[p.key] = t
    end
  end
  local mal, n = {}, 0
  for _, p in ipairs(paginas()) do
    if p.custom and indice[p.key] then
      O.Select(p.key, "")
      CUADROS_JUEGO(0.3, 10)
      local real, todas = {}, {}
      for _, c in ipairs(O.FilasKit(p.key) or {}) do real[(c.psClave or "") .. "|" .. c.label] = true end
      local function bajar(f)
        for _, h in ipairs({ f:GetChildren() }) do
          local d = rawget(h, "alfaDatos")
          if type(d) == "table" and type(d.titulo) == "string" and type(rawget(h, "Control")) == "table" then
            todas[(rawget(h.Control, "alfaClave") or "") .. "|" .. d.titulo] = true
          else bajar(h) end
        end
      end
      bajar(O.view)
      for _, c in ipairs(O.FilasKit(p.key) or {}) do
        local h = ayuda[p.key .. (c.psClave or "") .. "|" .. c.label]
        if h and h ~= c.help then mal[#mal + 1] = "otra descripción " .. p.key .. " " .. c.label end
      end
      for k in pairs(real) do n = n + 1 if not indice[p.key][k] and not k:find("|cff", 1, true) and not k:find("Lo nuevo en Alfa", 1, true) then mal[#mal + 1] = "falta " .. p.key .. " " .. k end end
      for k in pairs(indice[p.key]) do if not todas[k] then mal[#mal + 1] = "sobra " .. p.key .. " " .. k end end
    end
  end
  print(fmt("BUSCADOR: %d ajustes mirados, %d distintos", n, #mal))
  REVISA(n > 300, "solo miró " .. n)
  REVISA(#mal == 0, #mal .. " ajustes del índice no son los de su página (.venv/Scripts/python -I tools/indice_ajustes.py): " .. table.concat(mal, "; ", 1, math.min(5, #mal)))
end)
PRUEBA_FIN()
