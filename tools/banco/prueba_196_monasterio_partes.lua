-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.6 (punto 2): el Monasterio Escarlata y La Masacre, por partes.
--
-- Eran una sola mazmorra: «29 a 48», siete jefes que nunca caen en la misma vuelta, la llave pedida también para el
-- Cementerio y la flecha siempre a la misma puerta. Aquí, como lo usa el jugador:
--   * la lista y la lupa enseñan cada parte, con su nivel, jefes, final, botín, misiones, llave, puerta y plano
--   * se sabe en cuál estás por la puerta que cruzaste; el jefe lo confirma o lo corrige; tras /reload sigue
--   * la vuelta cuenta los jefes de esa parte y se cierra con su jefe final
--   * lo guardado antes (jefes, botín, hechas, vueltas y récord) no se pierde
-- Falla con la 1.9.5: las cuatro partes no existen.
JUGADOR({ bando = "Horda", raza = "Trol", clase = "WARRIOR", nivel = 34 })
PRUEBA_AREA("1.9.6 Monasterio por partes")
local instancia, adentro = 189, false
IsInInstance = function() if adentro then return true, "party" end return false, "none" end
GetInstanceInfo = function()
  if adentro then return instancia == 429 and "La Masacre" or "Monasterio Escarlata", "party", 1, "Normal", 5, 0, false, instancia, 5 end
  return "Reinos del Este", "none", 0, "", 0, 0, false, 0, 0
end
GetRealZoneText = (function(f) return function(id) return id == 189 and "Monasterio Escarlata" or id == 429 and "La Masacre" or f(id) end end)(GetRealZoneText)
local cam = CAMINANTE({ c = 0, wx = 2000, wy = 200, fps = 60, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local N, AD = AlfaNucleo, AlfaDatos
local Mz = NS_OF("Alfa_Mazmorras")
local D, Pt, Vu, V, Md = Mz.D, Mz.Partes, Mz.Vuelta, Mz.V, Mz.MapaDentro
AD.Cargar()
local filas = { [189] = 0, [429] = 0 }
for _, d in ipairs(D.Lista()) do if filas[d.map] then filas[d.map] = filas[d.map] + 1 end end
REVISA(filas[189] == 4, "el Monasterio Escarlata sale en la lista como " .. filas[189] .. " mazmorra(s), no como 4")
REVISA(filas[429] == 3, "La Masacre sale en la lista como " .. filas[429] .. " mazmorra(s), no como 3")
if type(Pt) ~= "table" then return PRUEBA_FIN() end
local C = N.Cliente
N.Set(D.ID, "historia", false)
D.OlvidarCaches()
C_Map.GetBestMapForUnit = (function(f) return function(u) if adentro then return nil end return f(u) end end)(C_Map.GetBestMapForUnit)
local SM = "scarlet-monastery"
local CEM, BIB, ARM, CAT = SM .. "-graveyard", SM .. "-library", SM .. "-armory", SM .. "-cathedral"
local function esperar(s) for _ = 1, s * 5 do TIEMPO(0.2) end end
local function entrar(wx, wy, mapa)
  instancia = mapa or 189
  cam:Poner(mapa == 429 and 1 or 0, wx, wy, true)
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  adentro = true
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  esperar(4)
end
local function salir()
  FIRE_EVENT("PLAYER_LEAVING_WORLD")
  adentro = false
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false) FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  esperar(4)
end
local function vencer(enc)
  FIRE_EVENT("ENCOUNTER_START", enc, "Jefe", 1, 5) TIEMPO(1)
  FIRE_EVENT("ENCOUNTER_END", enc, "Jefe", 1, 5, 1) esperar(4)
end
local function npcs(key) local o = {} for _, j in ipairs(D.Jefes(key)) do if not j.rol then o[#o + 1] = tostring(j.npc) end end table.sort(o) return table.concat(o, " ") end
local function pide(key, id) for _, r in ipairs(D.Requisitos(key)) do if r.item == id then return true end end return false end
local function tiene(key, qid) for _, q in ipairs((D.MazmorraDe(AD, key) or {}).misiones or {}) do if q == qid then return true end end return false end

PASO("la lista: las partes y no la entera", function()
  local hay, n = {}, 0
  for _, d in ipairs(D.Lista()) do hay[d.key] = d n = n + 1 end
  REVISA(not hay[SM] and not hay["dire-maul"], "la mazmorra entera sigue en la lista, junto a sus partes")
  local pinta = {}
  for _, k in ipairs({ CEM, BIB, ARM, CAT, "dire-maul-east", "dire-maul-west", "dire-maul-north" }) do
    if REVISA(hay[k], "falta en la lista " .. k) then
      local d = hay[k]
      pinta[#pinta + 1] = ("%s %d-%d %s jefes"):format(d.name, d.minLevel, d.maxLevel, tostring(d.bosses))
      REVISA(D.Entrada(k), "sin puerta: " .. d.name)
    end
  end
  print("PARTES " .. table.concat(pinta, " | "))
  REVISA(hay[CEM].name ~= hay[BIB].name and hay[CEM].name:find("Cementerio", 1, true), "no se distingue por su nombre: " .. hay[CEM].name)
  REVISA(hay[CEM].minLevel < hay[CAT].minLevel and hay[CEM].maxLevel < hay[CAT].maxLevel, "el Cementerio y la Catedral traen el mismo nivel")
  local a, b = D.Entrada(BIB), D.Entrada(CAT)
  REVISA(a.x ~= b.x or a.y ~= b.y, "la Biblioteca y la Catedral mandan a la misma puerta")
end)

PASO("cada parte, sus jefes, su final, su botín, sus misiones y su llave", function()
  REVISA(npcs(CEM) == "3983 4543", "jefes del Cementerio: " .. npcs(CEM))
  REVISA(npcs(BIB) == "3974 6487", "jefes de la Biblioteca: " .. npcs(BIB))
  REVISA(npcs(ARM) == "3975", "jefes de la Armería: " .. npcs(ARM))
  REVISA(npcs(CAT):find("3977", 1, true) and not npcs(CAT):find("3975", 1, true), "jefes de la Catedral: " .. npcs(CAT))
  for madre, inst in pairs({ [SM] = 189, ["dire-maul"] = 429 }) do
    local veces = {}
    for _, p in ipairs(Pt.Partes(madre)) do
      local final, objetos = nil, 0
      for _, j in ipairs(D.Jefes(p.key)) do
        if j.final then final = j.npc end
        objetos = objetos + #(D.BotinDe(p.key, j) or {})
        if not j.rol then veces[j.npc] = (veces[j.npc] or 0) + 1 end
      end
      REVISA(tonumber(final) == Pt.Finales[p.key][1], ("el final de %s es %s"):format(p.key, tostring(final)))
      REVISA(objetos > 0, "sin botín: " .. p.key)
    end
    for _, j in ipairs(AD.Mazmorra(inst).jefes) do REVISA(veces[j.npc] == 1, ("el jefe %s sale en %s partes"):format(tostring(j.npc), tostring(veces[j.npc]))) end
    for _, q in ipairs(AD.Mazmorra(inst).misiones or {}) do
      local en = 0
      for _, p in ipairs(Pt.Partes(madre)) do if tiene(p.key, q) then en = en + 1 end end
      REVISA(en > 0, "la misión " .. q .. " no sale en ninguna parte")
    end
  end
  REVISA(tiene(BIB, 1049) and not tiene(CEM, 1049), "la misión de la Biblioteca no es solo suya")
  REVISA(not pide(CEM, 7146) and not pide(BIB, 7146), "pide la llave para el Cementerio o la Biblioteca")
  REVISA(pide(ARM, 7146) and pide(CAT, 7146), "no pide la llave para la Armería y la Catedral")
  REVISA(D.Consejos(CAT), "la Catedral se quedó sin los consejos")
end)

PASO("la lupa y «Llévame»", function()
  REVISA(V.Buscar("biblioteca") == BIB, "«biblioteca» no lleva a la Biblioteca: " .. tostring(V.Buscar("biblioteca")))
  local a_secas = V.Buscar("monasterio escarlata")
  REVISA(Pt.Madre(a_secas) == SM, "«monasterio escarlata» a secas no lleva a una de sus partes: " .. tostring(a_secas))
  REVISA(D.Buscar("scarlet-monastery-armory") == ARM and Pt.Madre(D.Buscar("scarlet-monastery")) == SM, "la clave escrita no se encuentra")
  REVISA(AlfaMazmorras.ClaveDeMision(189, 1049) == BIB, "la misión de la Biblioteca no manda a su puerta")
  REVISA(AlfaMazmorras.ClaveDeMision(189, 1113) == SM, "una misión de todas las partes se dio por de una")
  REVISA(AlfaMazmorras.ClaveDeJefe(189, 3975) == ARM and AlfaMazmorras.ClaveDeJefe(36, 644) == D.Clave(36), "el jefe no lleva a su parte")
  V.AbrirMazmorra(BIB, "resumen") TIEMPO(1)
  local o = Alfa.UI.Options and Alfa.UI.Options.frame
  REVISA(o and o:IsVisible(), "la página no abrió")
  for _, p in ipairs({ "botin", "jefes", "misiones", "consejos" }) do V.AbrirMazmorra(CAT, p) TIEMPO(1) end
  if o then o:Hide() end
end)

PASO("el mapa: una puerta por parte, sin la entera encima", function()
  local hay = {}
  for _, e in ipairs(AlfaMazmorras.Entradas()) do hay[e.key] = e end
  REVISA(hay[BIB] and hay[ARM] and hay[CEM] and hay[CAT], "la lupa del mapa no tiene las cuatro puertas")
  REVISA(not hay[SM] and not hay["dire-maul"], "la lupa del mapa enseña además la mazmorra entera")
  if hay[BIB] then REVISA(hay[BIB].nombre:find("Biblioteca", 1, true), "la puerta no dice de qué parte es: " .. hay[BIB].nombre) end
  local I = AlfaNucleo.Zonas and AlfaNucleo.Zonas.InfoMazmorra and AlfaNucleo.Zonas.InfoMazmorra("Monasterio Escarlata")
  if AlfaNucleo.Zonas and AlfaNucleo.Zonas.InfoMazmorra then REVISA(I and I.min == 29 and I.max == 45, "el anuncio al entrar perdió los niveles") end
end)

PASO("junto a las cuatro puertas, un solo repaso y de la más cercana", function()
  local Ct = Mz.Cotejo
  cam:Poner(0, 2924, -812, true) esperar(1)
  Ct.OlvidarCerca()
  local pedidas, l0 = {}, Ct.Lista
  Ct.Lista = function(key, ...) pedidas[key] = true return l0(key, ...) end
  for _ = 1, 6 do Ct.RevisarCerca() end
  Ct.Lista = l0
  local n, una = 0, nil
  for k in pairs(pedidas) do n, una = n + 1, k end
  REVISA(n <= 1, "junto al Monasterio repasó " .. n .. " veces")
  REVISA(n == 0 or una == CAT, "repasó otra parte que la de la puerta de al lado: " .. tostring(una))
  print("REPASO " .. n .. " " .. tostring(una))
end)

PASO("el plano de cada parte, sin pisarse", function()
  local ids = {}
  for madre in pairs({ [SM] = 1, ["dire-maul"] = 1 }) do
    for _, p in ipairs(Pt.Partes(madre)) do
      local pp = Md.PlanoPropio(p.key)
      if REVISA(pp and #pp.vistas > 0, "sin plano: " .. p.key) then
        for _, v in ipairs(pp.vistas) do
          local id = v.id or v.mapa
          REVISA(id and not ids[id], ("el plano de %s usa el número %s, que ya es de %s"):format(p.key, tostring(id), tostring(ids[id])))
          if id then ids[id] = p.key end
        end
        for jid in pairs(pp.jefes) do local otra = Pt.DeJefe(madre, jid) REVISA(not otra or otra.key == p.key, "un jefe de otra parte en el plano de " .. p.key) end
      end
    end
  end
end)

PASO("la puerta dice en cuál estás; la vuelta es de esa parte y se cierra con su final", function()
  Vu.Olvidada = nil
  entrar(2860, -825)
  REVISA(D.MazmorraActual() == BIB, "entró por la Biblioteca y Alfa dice " .. tostring(D.MazmorraActual()))
  local n, total = Vu.Cuenta(BIB)
  REVISA(n == 0 and total == 2, ("la Biblioteca cuenta %s de %s"):format(tostring(n), tostring(total)))
  vencer(446)
  REVISA((Vu.Cuenta(BIB)) == 1, "el jefe no contó en la Biblioteca")
  FIRE_EVENT("PLAYER_LEAVING_WORLD") FIRE_EVENT("PLAYER_ENTERING_WORLD", false, true) esperar(3)
  REVISA(D.MazmorraActual() == BIB, "tras /reload ya no sabe en qué parte estás")
  vencer(447)
  REVISA((Vu.Cuenta(BIB)) == 2 or not Vu.De(BIB), "el segundo jefe no contó")
  local h = D.Hecha(BIB)
  REVISA(h and h.veces == 1, "vencer al final de la Biblioteca no la dio por hecha")
  REVISA(not D.Hecha(CAT), "dio por hecha la Catedral")
  salir()
  REVISA(D.MazmorraActual() == nil, "afuera sigue diciendo que estás adentro")
end)

PASO("sin puerta conocida es la entera, y el jefe dice la parte", function()
  entrar(2000, 200) -- (lejos de toda puerta: te invocaron)
  REVISA(D.MazmorraActual() == SM, "sin saber la parte, adivinó " .. tostring(D.MazmorraActual()))
  FIRE_EVENT("ENCOUNTER_START", 448, "Herod", 1, 5) TIEMPO(1)
  REVISA(D.MazmorraActual() == ARM, "con Herod delante no supo que es la Armería: " .. tostring(D.MazmorraActual()))
  FIRE_EVENT("ENCOUNTER_END", 448, "Herod", 1, 5, 1) esperar(4)
  REVISA(D.Hecha(ARM), "Herod no dio por hecha la Armería")
  salir()
  -- (y si la puerta se leyó mal, el jefe la corrige)
  entrar(2860, -825)
  vencer(450)
  REVISA(D.MazmorraActual() == CAT and D.Hecha(CAT), "el jefe de la Catedral no corrigió la parte: " .. tostring(D.MazmorraActual()))
  salir()
  entrar(-3521, 1069, 429)
  REVISA(D.MazmorraActual() == "dire-maul-north", "La Masacre, puerta norte: " .. tostring(D.MazmorraActual()))
  salir()
end)

PASO("lo guardado antes no se pierde", function()
  local d = N.DatosPersonaje("mazmorras")
  for _, p in ipairs(Pt.Partes(SM)) do d.hechas[p.key], d.jefes[p.key], d.crono[p.key] = nil, nil, nil if d.vueltas then d.vueltas[p.key] = nil end end
  d.partes196 = nil
  d.hechas[SM] = { veces = 3, t = 1000, desde = 500 }
  d.jefes[SM] = { ["3983"] = { t = 400 }, ["6487"] = { t = 450 }, ["3977"] = { t = 1000 } }
  d.botin[7720] = { k = SM, j = "3977", t = 1000 }
  local _, j0 = D.Resumen()
  Pt.Migrar(d)
  REVISA(d.jefes[CEM]["3983"].t == 400 and d.jefes[BIB]["6487"].t == 450 and d.jefes[CAT]["3977"].t == 1000, "un jefe vencido se perdió")
  REVISA(D.Hecha(CAT) and D.Hecha(CAT).veces == 3 and D.Hecha(BIB) and not D.Hecha(ARM), "lo hecho no pasó a su parte")
  REVISA(d.botin[7720].k == CAT, "el botín no pasó a su parte")
  REVISA(d.hechas[SM].veces == 3 and d.jefes[SM]["3983"], "se borró lo guardado de la mazmorra entera")
  local _, j1 = D.Resumen()
  REVISA(j1 >= 3, "«Tu progreso» perdió jefes: " .. tostring(j1) .. " (antes " .. tostring(j0) .. ")")
  d.crono[SM] = { veces = 3, mejor = 2400, ultima = 2500 }
  V.AbrirMazmorra(CAT, "resumen") TIEMPO(1)
  local function buscar(m, prof)
    for _, r in ipairs({ m:GetRegions() }) do
      local s = r.GetText and r:IsVisible() and r:GetText()
      if type(s) == "string" and s:find("partes juntas", 1, true) then return s end
    end
    for _, h in ipairs(prof < 14 and { m:GetChildren() } or {}) do local s = h:IsVisible() and buscar(h, prof + 1) if s then return s end end
  end
  local linea = buscar(Alfa.UI.Options.frame, 0)
  REVISA(linea and linea:find("3 vueltas", 1, true), "la página no enseña las vueltas de cuando era una sola: " .. tostring(linea))
  print("ANTES " .. tostring(linea))
  V.Ir("progreso") TIEMPO(1)
  Pt.Migrar(d)
  REVISA(D.Hecha(CAT).veces == 3, "se repartió dos veces")
  local o = Alfa.UI.Options and Alfa.UI.Options.frame if o then o:Hide() end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
