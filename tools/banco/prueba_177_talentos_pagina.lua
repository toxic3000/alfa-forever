-- Prueba de la 1.7.7 (talentos, 22, 24 y 39): lo que la página Talentos dice de paso.
--
--   22: «Hasta el 40: …. Junta X para entrenar.»: lo que llega en tus próximos niveles (de lo que Alfa leyó en tu
--       instructor), lo del hito primero; sin nada guardado de tus próximos niveles, la pista del filtro.
--   (23, la habilidad que te debe tu clase, va en prueba_177_talentos_clase.lua: necesita el mundo fiel)
--   24: puntos por otro camino: «Seguir desde mi árbol» (gratis, respeta lo que tienes) y «Llévame a reiniciar».
--   39: ningún «Abrir» repetido en «Más para tu personaje»; el enlace del árbol se llama como lo que abre.
PRUEBA_AREA("1.7.7 talentos: lo que la página dice de paso")
dofile("tools/banco/talentos177.lua")
JUGADOR({ clase = "WARRIOR", nivel = 37 })
PRUEBA_ENTRAR()
local N = AlfaNucleo
local K = N.Kit
local M = NS_OF("Alfa_Builds")
local P = M.Pagina

local function textos(marco, out)
  out = out or {}
  if not marco then return out end
  for _, r in ipairs({ marco:GetRegions() }) do
    if r.GetText and r:IsShown() and r:IsVisible() then
      local t = r:GetText()
      if type(t) == "string" and t ~= "" then out[#out + 1] = t end
    end
  end
  for _, h in ipairs({ marco:GetChildren() }) do if h:IsShown() then textos(h, out) end end
  return out
end
local function enPagina(trozo)
  local v = N.Ventana and N.Ventana.frame
  for _, t in ipairs(textos(v)) do if t:find(trozo, 1, true) then return t end end
end
local function abrir()
  AlfaBuilds.Abrir()
  TIEMPO(2)
  P.Rehacer()
  TIEMPO(2)
end

PASO("22: lo que llega en tus próximos niveles y lo que cuesta", function()
  REVISA(N.Proximos, "falta N.Proximos (Alfa_Inicio/Nivel.lua)") if not N.Proximos then return end
  local d = N.Datos("inicio")
  d.instructor = d.instructor or {}
  d.instructor.WARRIOR = { idioma = GetLocale(), hechizos = {
    { n = "Golpe heroico", r = "Rango 5", l = 32, s = true, c = 6000 },
    { n = "Ejecutar", r = "Rango 3", l = 38, c = 11000 },
    { n = "Rajar", r = "Rango 4", l = 40, c = 12000 },
    { n = "Grito de batalla", r = "Rango 5", l = 40, c = 12000 },
    { n = "Abrumar", r = "Rango 3", l = 44, c = 14000 },
  } }
  local x = N.Proximos(3)
  REVISA(x and x.hasta == 40, "no mira hasta el hito del 40 (a 3 niveles)")
  REVISA(x and #x.lista == 3 and x.costo == 35000, "no junta lo de los niveles 38 a 40 y su costo")
  local t = P.TextoProximos({}) or ""
  REVISA(t:find("Hasta el 40:", 1, true) and t:find("Junta", 1, true), "la línea no dice hasta qué nivel ni cuánto juntar: " .. t)
  REVISA(t:find("Rajar (Rango 4) (al 40)", 1, true) and t:find("Rajar", 1, true) < t:find("Ejecutar", 1, true),
    "lo del hito (40) no va primero: " .. t)
  -- sin nada de tus próximos niveles (el filtro lo esconde): la pista
  d.instructor.WARRIOR.hechizos = { { n = "Golpe heroico", r = "Rango 5", l = 32, s = true } }
  local _, por = N.Proximos(3)
  REVISA(por == "filtro", "sin nada de los próximos niveles no dice que es el filtro")
  REVISA((P.TextoProximos({}) or ""):find("No disponible", 1, true), "sin nada guardado no da la pista del filtro")
end)

PASO("24: puntos por otro camino: seguir desde tu árbol, sin quitarte nada", function()
  REVISA(M.Compartir.DesdeArbol, "falta Compartir.DesdeArbol") if not M.Compartir.DesdeArbol then return end
  local b = M.Build("arms-solo-equilibrado")
  for _, x in ipairs(M.Builds()) do if not b and x.spec == "arms" and x.objetivo == "solo" then b = x end end
  REVISA(b, "no hay plan de Armas para subir") if not b then return end
  M.UsarBuild(b.id)
  -- Tus 28 puntos: 5 en el primero de Armas que pide el plan y los demás en Furia (fuera del plan).
  -- (Furia: Estallido, Crueldad, Ira inquebrantable, Aullido penetrante, Frenesí sangriento: filas 1 a 3)
  local POS = { [12321] = { "fury", 1, 2, 5 }, [12320] = { "fury", 1, 3, 5 }, [12322] = { "fury", 2, 2, 5 },
    [12323] = { "fury", 2, 3, 1 }, [16487] = { "fury", 3, 2, 5 } }
  local furia = { 12321, 12320, 12322, 12323, 16487 }
  local activos, n = {}, 0
  activos[b.talentos[1][1]] = b.talentos[1][2]
  n = b.talentos[1][2]
  for _, s in ipairs(furia) do
    if n >= 28 then break end
    local r = math.min(POS[s][4], 28 - n)
    activos[s], n = r, n + r
  end
  local A = ARBOL177(M, "WARRIOR", b, { libres = 0, activos = activos, extra = furia, pos = POS })
  local ok, _ = pcall(abrir)
  REVISA(ok, "la página no abrió")
  local seguir = enPagina("Seguir desde mi árbol")
  REVISA(seguir, "con los puntos por otro camino no ofrece «Seguir desde mi árbol»")
  REVISA(enPagina("Llévame a reiniciar"), "no ofrece «Llévame a reiniciar»")
  local nuevo = M.Compartir.DesdeArbol(b)
  REVISA(nuevo and nuevo.desdeArbol, "no armó el plan desde tu árbol")
  if nuevo then
    local tiene = {}
    for _, t in ipairs(nuevo.talentos) do tiene[t[1]] = math.max(tiene[t[1]] or 0, t[2]) end
    local respeta = true
    for s, r in pairs(activos) do if (tiene[s] or 0) < r then respeta = false end end
    REVISA(respeta, "el plan nuevo no respeta lo que ya pusiste")
    REVISA((nuevo.total or 0) <= 51, "el plan nuevo pasa de 51 puntos")
    M.UsarBuild(nuevo.id)
    local st = M.Estado().st
    REVISA(st and #(st.fuera or {}) == 0, "siguiendo desde tu árbol aún dice que hay puntos fuera del plan")
    REVISA(nuevo.titulo == "Tu plan (desde tu árbol)", "no se llama «Tu plan (desde tu árbol)»")
    -- y no se come el tope de importados: siempre uno
    M.Compartir.DesdeArbol(b)
    local cuantos = 0
    for _, x in ipairs(M.Compartir.Lista()) do if x.id == "imp-arbol" then cuantos = cuantos + 1 end end
    REVISA(cuantos <= 1, "«Seguir desde mi árbol» dos veces dejó dos planes")
  end
  M.UsarBuild(b.id)
  A.devolver()
end)

-- (revisión 1.7.7: humo dio «stack overflow» al entrar; un plan desde tu árbol guardado con su
-- base en sí mismo u otro importado se armaba a sí mismo sin fin en cada PLAYER_LOGIN)
PASO("24: un plan desde tu árbol con su base en sí mismo no se arma sin fin", function()
  local d = N.DatosPersonaje(M.ID)
  d.importados = type(d.importados) == "table" and d.importados or {}
  local antes = d.importados["imp-arbol"]
  for _, base in ipairs({ "imp-arbol", "imp-otro" }) do
    d.importados["imp-otro"] = { clase = "WARRIOR", spec = "arms", titulo = "otro", talentos = {},
      base = "imp-arbol", desdeArbol = true }
    d.importados["imp-arbol"] = { clase = "WARRIOR", spec = "arms", objetivo = "solo", titulo = "x",
      talentos = {}, base = base, desdeArbol = true }
    M.OlvidarSuelto("imp-arbol") M.OlvidarSuelto("imp-otro")
    local ok, r = pcall(M.Importado, "imp-arbol")
    REVISA(ok, "un plan desde tu árbol con base «" .. base .. "» rompe: " .. tostring(r))
    REVISA(ok and r and r.base ~= "imp-arbol" and r.base ~= "imp-otro",
      "un plan desde tu árbol sigue a otro importado (base «" .. base .. "»)")
  end
  d.importados["imp-otro"] = nil
  d.importados["imp-arbol"] = antes
  M.OlvidarSuelto("imp-arbol") M.OlvidarSuelto("imp-otro")
end)

PASO("39: sin «Abrir» repetidos y el enlace del árbol dice lo que abre", function()
  pcall(abrir)
  REVISA(not enPagina("Abrir la ventana del juego"), "el enlace del árbol aún dice «Abrir la ventana del juego»")
  local v = N.Ventana and N.Ventana.frame
  local abrirs = 0
  for _, t in ipairs(textos(v)) do if t == "Abrir" then abrirs = abrirs + 1 end end
  REVISA(abrirs == 0, "quedan " .. abrirs .. " botones «Abrir» en «Más para tu personaje»")
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
