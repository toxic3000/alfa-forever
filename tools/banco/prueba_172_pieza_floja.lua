-- Prueba de la 1.7.2 (34): tu ficha dice cuál es tu pieza más floja y de dónde sale la siguiente.
--
--   Antes: la ficha no decía nada de tu equipo salvo si estaba roto. Ahora, en UN renglón de «Lo que sigue», la pieza más
--   floja que llevas, la que sigue y de dónde sale (Alfa_Builds/Floja.lua), y su botón te lleva.
--   1. /alfa ficha: el renglón sale solo un momento después de abrirla, entero (nada cortado ni fuera de su caja).
--   2. Once personajes (clase, bando y nivel): todo lo que dice lo puede conseguir y llevar ese personaje.
--   3. De cada lado sale bien: jefe y mazmorra, misión, comerciante, oficio, otro jugador, tus bolsas.
--   4. El clic lleva a algo que ya existe.
--   5. Sin nada mejor, ni una palabra; y no se vuelve a buscar.
--   6. En combate no busca; no hay pedazos largos.
PRUEBA_AREA("1.7.2 pieza floja")
JUGADOR_TOXIC()
GetMoney = function() return 500000 end
PRUEBA_ENTRAR()
dofile("tools/banco/floja172.lua")
local N, K, AD = AlfaNucleo, AlfaNucleo.Kit, AlfaDatos
local B = NS_OF("Alfa_Builds")
local Fl = B.Floja
local Fi = NS_OF("Alfa_Inicio").Ficha
SNAPSHOTS = SNAPSHOTS or {}

local function renglon()
  for _, s in ipairs(Fi.LoQueSigue(Fi.Datos())) do
    if tostring(s.texto):find("Pieza %d") then return s end
  end
  return nil
end
local function esperar(seg) for _ = 1, math.floor(seg / 0.05) do TIEMPO(0.05) end end

PASO("La ficha lo dice sola, en un renglón entero", function()
  F172.Vestir({ floja = 3 })
  if Fl then Fl.Olvidar() end
  Alfa.RunCommand("ficha")
  esperar(6)
  local v = Fi.Ventana()
  REVISA(v and v:IsShown(), "no abrió la ficha")
  local s = renglon()
  REVISA(s, "«Lo que sigue» no dice tu pieza más floja")
  if not s then return end
  REVISA(s.texto:find("tu pieza más floja", 1, true), "no dice que es la más floja: " .. s.texto)
  REVISA(s.alClic and s.boton, "el renglón no lleva a ningún lado")
  local visto = false
  for _, ancho in ipairs({ 900, 640 }) do
    v:SetTamano(ancho, 620)
    Fi.Pintar()
    TIEMPO(0.3)
    for _, f in ipairs(ALL_FRAMES()) do
      local t = f:IsVisible() and rawget(f, "Texto")
      local dice = t and type(t) == "table" and t.GetText and t:GetText()
      if type(dice) == "string" and dice:find("Pieza %d") and rawget(f, "Boton") then
        visto = true
        local fl, fb, fw, fh = f:GetRect()
        local tl, tb, tw, th = t:GetRect()
        REVISA(tb >= fb - 0.5 and tb + th <= fb + fh + 0.5, ("ancho %d: el texto se sale de su renglón (%.0f de %.0f)"):format(ancho, th, fh))
        REVISA(tl + tw <= f.Boton:GetLeft() + 0.5, ("ancho %d: el texto pisa su botón"):format(ancho))
        REVISA(not (t.IsTruncated and t:IsTruncated()), ("ancho %d: el texto sale cortado"):format(ancho))
      end
    end
    local entries, l, b, w, h = DUMP(v)
    SNAPSHOTS["172-ficha-floja-" .. ancho] = { entries = entries, l = l, b = b, w = w, h = h }
  end
  REVISA(visto, "el renglón no está pintado en la ficha")
end)

-- ¿De verdad la puede conseguir y llevar?
local function revisar(r, nivel, quien)
  local Eq, E = N.Equipo, B.Equipo
  local o = AD.Objeto(r.id)
  local function mal(c, t) REVISA(c, quien .. ": la pieza " .. r.id .. " (" .. tostring(r.tipo) .. ") " .. t) end
  mal((r.req or 0) <= nivel + 3 and (o.req or 0) <= nivel + 3, "pide nivel " .. tostring(r.req))
  local ok, porque, desde = Eq.Usable(Eq.DeRegistro({ inv = o.inv, clase = o.clase, subclase = o.subclase, req = o.req, calidad = o.calidad, stats = o.stats, allow = o.clases }, r.id))
  mal(ok and desde <= nivel + 3, "no la puede llevar (" .. tostring(porque) .. ")")
  mal((r.mejora or 0) >= Fl.MINIMO, "no mejora nada (" .. tostring(r.mejora) .. " %)")
  mal(not o.repFaccion and not o.pide and (o.oficio or 0) == 0, "pide algo que no tiene")
  for _, id in pairs(F172.PUESTO) do mal(id ~= r.id, "es la que ya lleva") end
  local lado = UnitFactionGroup("player") == "Alliance" and "A" or "H"
  if r.tipo == "mision" then
    mal(AD.Elegible(r.qid), "es de una misión que no puede tomar (" .. tostring(select(2, AD.Elegible(r.qid))) .. ")")
    mal((AD.Mision(r.qid).nivel or 0) <= nivel + 3, "es de una misión de otro nivel")
    mal(o.calidad < 4, "es épica y de misión: pide reputación o banda")
  elseif r.tipo == "vende" then
    local i = AD.Info(r.npc)
    mal(not (i and i.lado and i.lado ~= lado), "la vende alguien del otro bando")
    mal(o.compra <= GetMoney(), "no le alcanza")
    mal(o.calidad <= 2, "la vende alguien que pide rango")
    mal(r.map or r.zona, "no sabe dónde la venden")
  elseif r.tipo == "jefe" then
    mal((AD.Info(r.npc).nivelMin or 0) <= nivel + Fl.JEFES_ARRIBA, "la suelta un jefe de otro nivel")
    mal(AD.Mazmorra(r.mapa).tipo ~= "raid" or nivel >= 60, "sale de una banda")
  elseif r.tipo == "enemigo" then
    mal(not AD.Alto(r.npc, nivel), "la suelta un enemigo de mucho más nivel")
  elseif r.tipo == "oficio" then
    mal(N.Cliente.RangoOficio(r.oficio), "pide un oficio que no tiene")
  elseif r.tipo == "otro" then
    mal(o.liga ~= 1, "se liga y la hace otro")
  else
    mal(false, "sin origen")
  end
end

PASO("Lo que dice, cada personaje lo puede conseguir", function()
  REVISA(Fl, "no existe Alfa_Builds/Floja.lua")
  if not Fl then return end
  local ul, uf, ur, uc = UnitLevel, UnitFactionGroup, UnitRace, UnitClass
  local CASOS = {
    { "Alianza", "Humano", "WARRIOR", 35 }, { "Alianza", "Humano", "WARRIOR", 12 }, { "Horda", "Orco", "WARRIOR", 22 }, { "Horda", "Orco", "HUNTER", 45 },
    { "Alianza", "Enano", "PRIEST", 18 }, { "Horda", "Trol", "MAGE", 28 }, { "Alianza", "Elfo de la noche", "DRUID", 40 }, { "Horda", "No-muerto", "ROGUE", 52 },
    { "Alianza", "Humano", "PALADIN", 60 }, { "Horda", "Tauren", "SHAMAN", 60 }, { "Alianza", "Gnomo", "WARLOCK", 6 },
  }
  local halladas, peor = 0, 0
  local real = debugprofilestop
  debugprofilestop = function() return os.clock() * 1000 end
  for k, c in ipairs(CASOS) do
    JUGADOR({ bando = c[1], raza = c[2], clase = c[3], nivel = c[4], oficios = { [186] = { 100, 150 }, [164] = { c[4] * 4, 300 } } })
    N.Equipo.Invalidar("jugador")
    for _, f in ipairs({ 7, 16 }) do
      F172.Vestir({ floja = f, vacias = c[4] < 30 and { 2, 13, 14 } or nil })
      local r, _, p, _, listo = F172.Buscar()
      REVISA(listo, c[3] .. " " .. c[4] .. ": la búsqueda no acaba")
      peor = math.max(peor, p or 0)
      if type(r) == "table" then
        halladas = halladas + 1
        revisar(r, c[4], c[3] .. " " .. c[4])
        local t = Fl.Texto(r)
        REVISA(type(t) == "string" and not t:find("%%[ds]") and not t:find("nil"), "texto raro: " .. tostring(t))
      end
    end
  end
  debugprofilestop = real
  REVISA(halladas >= 18, "de 22 búsquedas solo halló algo en " .. halladas)
  REVISA(peor < 40, ("un pedazo de la búsqueda tardó %.0f ms"):format(peor))
  print(("pieza floja: %d de 22 con algo mejor, peor pedazo %.0f ms"):format(halladas, peor))
  UnitLevel, UnitFactionGroup, UnitRace, UnitClass = ul, uf, ur, uc
  N.Equipo.Invalidar("jugador")
end)

PASO("De dónde sale, en corto, y el clic", function()
  if not Fl then return end
  local D = AD.Nombre
  local base = { id = 3841, grupo = "hombros", ranura = 3, req = 1, floja = true, mejora = 20 }
  local function con(t) for k, v in pairs(base) do if t[k] == nil then t[k] = v end end return t end
  local fue = {}
  local Ec, Mz = AlfaEnciclopedia, AlfaMazmorras
  local g0, a0, m0, b0, d0 = Ec.Guiar, Ec.Abrir, Mz.Abrir, N.Abrir, N.Viaje.Destino
  Ec.Guiar = function(t, id) fue[#fue + 1] = "guiar " .. t .. " " .. id return true end
  Ec.Abrir = function(t, id) fue[#fue + 1] = "ficha " .. t .. " " .. id return true end
  Mz.Abrir = function(k, v) fue[#fue + 1] = "mazmorra " .. k .. " " .. v return true end
  N.Abrir = function(p) fue[#fue + 1] = "pagina " .. p return true end
  N.Viaje.Destino = function(m, x, y, n) fue[#fue + 1] = "flecha " .. m .. " " .. tostring(n) return true end
  for _, c in ipairs({
    { con({ tipo = "jefe", npc = 639, mapa = 36 }), "de Pnj 639, en Mazmorra 36", "mazmorra deadmines botin" },
    { con({ tipo = "mision", qid = 176 }), "de la misión «Misión 176»", "guiar mision 176" },
    { con({ tipo = "vende", npc = 3493, map = 1413, x = 0.4, y = 0.4, precio = 5832 }), "que vende Pnj 3493, en Zona 1413, por ", "flecha 1413 Pnj 3493" },
    { con({ tipo = "vende", npc = 3493, map = 1413, x = 0.4, y = 0.4, precio = 5832, aveces = true }), "que a veces vende Pnj 3493", "flecha 1413 Pnj 3493" },
    { con({ tipo = "oficio", oficio = 164 }), "que puedes hacer con ", "ficha item 3841" },
    { con({ tipo = "otro", oficio = 165 }), "que ", "ficha item 3841" },
    { con({ tipo = "enemigo", npc = 500, map = 1429 }), "de Pnj 500, en Zona 1429", "ficha item 3841" },
    { con({ tipo = "bolsas" }), "que ya traes en tus bolsas", "pagina bolsas" },
  }) do
    local t = Fl.Texto(c[1])
    REVISA(type(t) == "string" and t:find(c[2], 1, true), c[1].tipo .. ": no dice de dónde sale: " .. tostring(t))
    fue = {}
    Fl.Ir(c[1])
    REVISA(fue[1] == c[3], c[1].tipo .. ": el clic lleva a «" .. tostring(fue[1]) .. "» y no a «" .. c[3] .. "»")
  end
  Ec.Guiar, Ec.Abrir, Mz.Abrir, N.Abrir, N.Viaje.Destino = g0, a0, m0, b0, d0
  -- Un jefe de mazmorra sale en la cuenta cuando es lo que hay.
  JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 20, oficios = {} })
  local jefes = 0
  AD.CadaObjeto(function(id)
    local o = AD.Objeto(id)
    if o and (o.calidad or 0) == 3 and (o.inv or 0) > 0 and (o.req or 0) >= 14 and (o.req or 0) <= 20 then
      local r = Fl.Fuente(id, 20)
      if r and r.tipo == "jefe" then
        jefes = jefes + 1
        REVISA(AD.Mazmorra(r.mapa).tipo ~= "raid" and (AD.Info(r.npc).nivelMin or 0) <= 24, "pieza " .. id .. ": jefe fuera de tu alcance")
      end
    end
  end)
  REVISA(jefes >= 5, "a nivel 20 solo " .. jefes .. " piezas azules salen de un jefe")
  JUGADOR_TOXIC()
  N.Equipo.Invalidar("jugador")
end)

PASO("Sin nada mejor, ni una palabra", function()
  if not Fl then return end
  esperar(1)
  if not Fi.Ventana():IsShown() then Alfa.RunCommand("ficha") esperar(1) end -- (el clic que te lleva cierra las ventanas)
  F172.Vestir({})
  Fl.Olvidar()
  local m0 = Fl.MINIMO
  Fl.MINIMO = 1e9
  Fi.Pintar()
  esperar(6)
  REVISA(Fi.Ventana():IsShown(), "la ficha no está abierta")
  REVISA(Fl.Actual() == false, "no quedó anotado que no hay nada mejor")
  REVISA(not renglon(), "dice algo sin tener nada mejor")
  local veces, b0 = 0, B.Equipo.Buscar
  B.Equipo.Buscar = function(...) veces = veces + 1 return b0(...) end
  for _ = 1, 3 do Fi.Pintar() esperar(1) end
  REVISA(veces == 0, "vuelve a buscar cada vez que se pinta la ficha (" .. veces .. ")")
  -- Cambiar una pieza sí la hace buscar otra vez.
  Fl.MINIMO = m0
  F172.Vestir({ floja = 7 })
  Fi.Pintar()
  esperar(6)
  REVISA(veces == 1, "al cambiar de equipo buscó " .. veces .. " veces")
  REVISA(renglon(), "al cambiar de equipo no dijo nada")
  B.Equipo.Buscar = b0
end)

PASO("En tus bolsas, hecha la misión, y en combate", function()
  if not Fl then return end
  local r = Fl.Actual()
  REVISA(type(r) == "table", "no quedó nada hallado")
  if type(r) ~= "table" then return end
  F172.BOLSAS[r.id] = 1
  REVISA(Fl.Actual() == nil, "ya la tiene en las bolsas y sigue diciendo de dónde sale")
  REVISA((Fl.Fuente(r.id) or {}).tipo == "bolsas", "no sabe que ya la trae")
  F172.BOLSAS[r.id] = nil
  Fl.Olvidar()
  local ic = InCombatLockdown
  InCombatLockdown = function() return true end
  REVISA(Fl.Buscar(function() end) == false, "busca en combate")
  REVISA(not Fl.Buscando(), "se quedó buscando en combate")
  InCombatLockdown = ic
  -- La pelea empieza a media búsqueda: se espera y acaba después.
  local acabo, dio
  Fl.Buscar(function(x) acabo, dio = true, x end)
  esperar(0.2)
  InCombatLockdown = function() return true end
  FIRE_EVENT("PLAYER_REGEN_DISABLED")
  esperar(2)
  InCombatLockdown = ic
  FIRE_EVENT("PLAYER_REGEN_ENABLED")
  esperar(5)
  REVISA(acabo and not Fl.Buscando(), "la pelea dejó la búsqueda a medias para siempre")
  REVISA(dio ~= nil, "después de la pelea no halló nada")
end)

PASO("Sin el equipo de Alfa, nada", function()
  if not Fl then return end
  N.PonerAjuste("gear.enabled", false)
  REVISA(Fl.Renglon(function() end) == nil and Fl.Buscar(function() end) == false, "con el consejo de equipo apagado sigue buscando")
  N.PonerAjuste("gear.enabled", true)
  local v = Fi.Ventana()
  if v then v:Cerrar() end
end)
RATON_LIMPIO("al final")
PRUEBA_FIN()
