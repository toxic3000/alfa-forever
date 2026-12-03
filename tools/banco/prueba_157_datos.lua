-- Prueba de la 1.5.7: datos (equipo 1). H2, H4 y H6 de docs/notas-1.5.7/analisis-mapa.md y C1-C5, C8 de
-- analisis-contenido.md; contrato en docs/notas-1.5.7/datos.md.
-- banco: BANCO_FIEL=1
--
-- Lo que se notaba:
--   * Forever no trae ningún plano de mazmorra y Alfa no tenía con qué dibujar el suyo: la M abría una
--     caja vacía (H1/H2);
--   * el juego usa otros números de encuentro que las bases (Alfa comparte 143 de 229): al vencer a
--     Mr. Smite en las Minas (2744) Alfa no sabía quién era y metía un «jefe fantasma» (H4);
--   * las 4 mazmorras de Forever no tenían lista de jefes hasta pelear: «¡Ya cayeron todos los jefes!»
--     desde la puerta (H6);
--   * para el contenido nuevo faltaban los datos: qué bestia enseña cada habilidad de mascota, quién
--     enseña cada arma, las bolsas y de dónde salen, las especializaciones, la reputación por muerte y las
--     misiones de cada fiesta.
-- Ahora todo sale de AlfaDatos (tools/datos.py: VMaNGOS/CMaNGOS y DungeonEncounter del juego instalado).
PRUEBA_AREA("1.5.7 datos")
PRUEBA_ENTRAR()
local AD = rawget(_G, "AlfaDatos")
local reloj = PERFIL_RELOJ or os.clock
local function tiene(l, x) for _, v in ipairs(l or {}) do if v == x then return true end end return false end
local function hay(nombre) return AD and type(AD[nombre]) == "function" end

PASO("lo nuevo cuesta poco la primera vez que se pide (nada se arma al entrar)", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargaron los datos de Alfa")
  if not (AD and AD.Listo and AD.Listo() and AD.PlanoMazmorra and AD.RepPorMuerte) then
    REVISA(false, "faltan las funciones nuevas de AlfaDatos (contrato)")
    return
  end
  collectgarbage("collect")
  collectgarbage("stop")
  local m0, t0 = collectgarbage("count"), reloj()
  for mapa in pairs(AD.CLAVES_MAZMORRA or {}) do AD.JefesMazmorra(mapa) AD.PlanoMazmorra(mapa) end
  local ms1, kb1 = (reloj() - t0) * 1000, collectgarbage("count") - m0
  m0, t0 = collectgarbage("count"), reloj()
  AD.RepPorMuerte(576) AD.DeFiesta(141) AD.BestiasQueEnsenan(17253) AD.MaestrosDeArmas() AD.Bolsas()
  AD.Especializaciones(164) AD.HabilidadesMascota()
  local ms2, kb2 = (reloj() - t0) * 1000, collectgarbage("count") - m0
  collectgarbage("restart")
  print(string.format("MEDIDA 1.5.7: los 30 planos y listas de jefes, en frío: %.1f ms, %.0f KB", ms1, kb1))
  print(string.format("MEDIDA 1.5.7: los índices del contenido nuevo, en frío: %.1f ms, %.0f KB", ms2, kb2))
  -- (la memoria es el tope de verdad; el tiempo cambia mucho con el banco cargado: prueba.py corre 8
  -- escenas a la vez. Solo, 7-14 ms y 17-34 ms; con prueba.py, hasta ~65 ms. El tope de tiempo es
  -- para un error grueso: armar los 30 planos de una vez nunca lo pide nadie)
  REVISA(kb1 < 1500, string.format("los 30 planos dejan %.0f KB (se piden al abrir el mapa)", kb1))
  REVISA(ms1 < 300, string.format("los 30 planos tardan %.0f ms", ms1))
  REVISA(kb2 < 1500, string.format("los índices del contenido dejan %.0f KB", kb2))
  REVISA(ms2 < 300, string.format("los índices del contenido tardan %.0f ms", ms2))
end)

PASO("H6: las 4 mazmorras de Forever traen su lista de jefes del juego", function()
  REVISA(AD and AD.Cargar and AD.Cargar(), "no cargaron los datos de Alfa")
  REVISA(hay("JefesMazmorra"), "falta AlfaDatos.JefesMazmorra (contrato)")
  if not hay("JefesMazmorra") then return end
  local esperado = { ["city-of-dalaran"] = 9, ["excavation-site-wetlands"] = 4, ["ruins-of-lordaeron"] = 7,
    ["the-hall-of-thanes"] = 4 }
  for key, n in pairs(esperado) do
    local jefes, total = AD.JefesMazmorra(key)
    REVISA(jefes and total == n, string.format("%s: %s jefes (el juego trae %d)", key, tostring(total), n))
  end
  -- el Salón, en el orden del juego: 3493, 3495, 3494, 3496 (lo que Toxic venció fue el 3495, el 2.º)
  local jefes = AD.JefesMazmorra(3065) or {}
  local orden = {}
  for i, j in ipairs(jefes) do orden[i] = j.principal end
  REVISA(table.concat(orden, ",") == "3493,3495,3494,3496", "el Salón no trae los jefes en el orden del juego: " .. table.concat(orden, ","))
  REVISA(jefes[2] and jefes[2].como == "juego" and jefes[2].npc == nil, "un jefe de Forever sin aprender no debe traer PNJ")
  local e = hay("EncuentroJuego") and AD.EncuentroJuego(3495)
  REVISA(e and e.key == "the-hall-of-thanes" and e.n == 2, "AlfaDatos.EncuentroJuego(3495) no dice que es el 2.º jefe del Salón")
  REVISA(AD.MazmorraDeEncuentro(3495) == 3065, "AlfaDatos.MazmorraDeEncuentro(3495) no da el Salón")
end)

PASO("H4: los números de encuentro del juego dan el jefe correcto (sin jefes fantasma)", function()
  if not hay("JefesMazmorra") then REVISA(false, "falta AlfaDatos.JefesMazmorra") return end
  -- Las Minas: el juego da 2741-2747 (y 3676, que las bases no traen); las bases, 161-167.
  REVISA(AD.JefeDeEncuentro(2744) == 646, "AlfaDatos.JefeDeEncuentro(2744) no da a Mr. Smite (646): " .. tostring(AD.JefeDeEncuentro(2744)))
  REVISA(AD.MazmorraDeEncuentro(2741) == 36, "AlfaDatos.MazmorraDeEncuentro(2741) no da las Minas")
  local jefes, total = AD.JefesMazmorra("deadmines")
  REVISA(total == 7, "las Minas no cuentan 7 jefes: " .. tostring(total))
  REVISA(jefes and jefes[4] and jefes[4].npc == 646 and tiene(jefes[4].juego, 2744), "el 4.º jefe de las Minas no trae su número del juego (2744)")
  local e = AD.EncuentroJuego(3676)
  REVISA(e and e.soloJuego and e.mapa == 36, "3676 (solo del juego) no queda aparte en las Minas")
  -- Naxxramas: los 15 en su orden (1121 son los Cuatro Jinetes, el 9.º; 1119 Sapphiron, el 14.º)
  REVISA(AD.EncuentroJuego(1121) and AD.EncuentroJuego(1121).n == 9, "Naxxramas: 1121 no es el 9.º jefe")
  REVISA(AD.JefeDeEncuentro(1119) == 15989, "Naxxramas: 1119 no es Sapphiron (15989)")
  -- Colmillo Oscuro (464-471 contra 2748-2755) y el Templo Sumergido (por «par»: 3583 es el mismo que 492)
  REVISA(AD.JefeDeEncuentro(2748) == 3914, "Colmillo Oscuro: 2748 no es su primer jefe (3914)")
  REVISA(AD.JefeDeEncuentro(3583) == 8443, "Templo Sumergido: 3583 no es el mismo jefe que 492 (8443)")
  -- Las bases siguen respondiendo lo de antes
  REVISA(AD.JefeDeEncuentro(164) == 646, "el número de las bases (164) dejó de dar a Mr. Smite")
end)

PASO("H2: el plano esquemático de cada mazmorra clásica", function()
  REVISA(hay("PlanoMazmorra"), "falta AlfaDatos.PlanoMazmorra (contrato)")
  if not hay("PlanoMazmorra") then return end
  local ms0 = reloj()
  local p = AD.PlanoMazmorra("deadmines")
  print(string.format("MEDIDA plano: armar el de las Minas %.2f ms", (reloj() - ms0) * 1000))
  REVISA(p and #p.alas == 1 and p.total == 7 and p.conLugar == 6, "las Minas: plano sin su parte o sin sus 6 jefes con lugar")
  if not p then return end
  local ala = p.alas[1]
  REVISA(ala.entrada and ala.entrada.px and ala.entrada.px >= 0 and ala.entrada.px <= 1 and ala.entrada.py >= 0 and ala.entrada.py <= 1,
    "las Minas: la entrada no cae dentro del plano")
  local fuera = 0
  for _, j in ipairs(p.jefes) do
    if j.wx and not (j.px >= 0 and j.px <= 1 and j.py >= 0 and j.py <= 1) then fuera = fuera + 1 end
  end
  REVISA(fuera == 0, fuera .. " jefes de las Minas caen fuera del plano")
  -- el barco (Capitán Verdepiel, 647) queda arriba de la caleta (Cocinitas, 645): dos niveles
  REVISA(#ala.niveles == 2 and p.jefes[6].nivel < p.jefes[5].nivel, "las Minas: el barco no queda en otro nivel, arriba de la caleta")
  -- las coordenadas son las de UnitPosition dentro de la instancia: el norte arriba y el oeste a la izquierda
  local px1, py1 = AD.PuntoEnPlano(ala.caja, ala.caja.norte, ala.caja.oeste)
  REVISA(px1 == 0 and py1 == 0, "AlfaDatos.PuntoEnPlano: la esquina noroeste no es 0, 0")
  REVISA(AD.AlaDe(p, p.jefes[1].wx, p.jefes[1].wy, p.jefes[1].z) == 1, "AlfaDatos.AlaDe no encuentra el ala del primer jefe")
  -- el Monasterio Escarlata: 4 partes, cada una con su entrada; Gnomeregan solo baja: un nivel
  local sm = AD.PlanoMazmorra(189)
  local conEntrada = 0
  for _, a in ipairs(sm and sm.alas or {}) do if a.entrada then conEntrada = conEntrada + 1 end end
  REVISA(sm and #sm.alas == 4 and conEntrada == 4, "el Monasterio Escarlata no son 4 partes con su entrada")
  local gn = AD.PlanoMazmorra("gnomeregan")
  REVISA(gn and #gn.alas[1].niveles == 1, "Gnomeregan (solo baja) no debe partirse en niveles")
  -- Alanegra se entra desde la Cumbre: también trae su entrada por dentro
  local bwl = AD.PlanoMazmorra("blackwing-lair")
  REVISA(bwl and bwl.alas[1].entrada, "Alanegra no trae su entrada por dentro")
  -- las 26 clásicas con jefes tienen plano; las de Forever todavía no (no hay lugares)
  local con, lugar = 0, 0
  for mapa, key in pairs(AD.CLAVES_MAZMORRA or {}) do
    local x = AD.PlanoMazmorra(mapa)
    if x then con, lugar = con + 1, lugar + x.conLugar end
  end
  print(string.format("MEDIDA plano: %d mazmorras con plano, %d jefes con lugar", con, lugar))
  REVISA(con == 26 and lugar >= 195, string.format("solo %d mazmorras con plano y %d jefes con lugar", con, lugar))
  REVISA(AD.PlanoMazmorra("the-hall-of-thanes") == nil, "el Salón no tiene lugares: no debe prometer un plano")
end)

PASO("C1-C5, C8: los datos del contenido nuevo", function()
  for _, f in ipairs({ "Bestia", "BestiasQueEnsenan", "HabilidadMascota", "HabilidadesMascota", "Domables",
    "MaestrosDeArmas", "QuienEnsenaArma", "Bolsas", "Bolsa", "Especializaciones", "Especializacion", "RepDe",
    "RepPorMuerte", "MisionesDeFiesta", "FiestaDeMision", "DeFiesta" }) do
    REVISA(hay(f), "falta AlfaDatos." .. f .. " (contrato)")
  end
  if not hay("Bestia") then return end
  -- C1: la araña del bosque (30) es domable y enseña Mordedura 1 (17253); 17255 es su rango 2
  local b = AD.Bestia(30)
  REVISA(b and b.familia == 3 and tiene(b.habilidades, 17253), "la araña del bosque (30) no enseña Mordedura 1")
  REVISA(tiene(AD.BestiasQueEnsenan(17253), 30), "AlfaDatos.BestiasQueEnsenan(17253) no trae a la araña del bosque")
  local h = AD.HabilidadMascota(17255)
  REVISA(h and h.grupo == 17253 and h.rango == 2, "Mordedura 2 (17255) no es el rango 2 de 17253")
  REVISA(#AD.HabilidadesMascota() >= 50 and #AD.Domables() >= 500, "faltan habilidades de mascota o bestias domables")
  -- C2: las armas de asta (229) las enseñan dos maestros a nivel 20 por 10 de plata
  local q = AD.QuienEnsenaArma(229)
  REVISA(#q == 2 and q[1].costo == 10000 and q[1].nivel == 20, "las armas de asta no las enseñan dos maestros a nivel 20 por 10 de plata")
  REVISA(#AD.MaestrosDeArmas() == 8 and #AD.QuienEnsenaArma(196) > 0, "no están los 8 maestros de armas")
  -- C3: la bolsa pequeña de cuero (4496) tiene 6 casillas y la venden comerciantes
  local bo = AD.Bolsa(4496)
  REVISA(bo and bo.casillas == 6 and #bo.vende > 10, "la bolsa 4496 no trae sus 6 casillas o sus comerciantes")
  REVISA(#AD.Bolsas() >= 80 and AD.Bolsa(AD.Bolsas()[1]).casillas <= 6, "faltan bolsas o no van de menos a más casillas")
  -- C4: Armero (9788) es de Herrería a 200, con sus misiones y recetas
  local e = AD.Especializacion(9788)
  REVISA(e and e.oficio == 164 and e.rango == 200 and tiene(e.misiones, 5283) and #e.recetas > 10, "Armero (9788) no trae oficio, rango, misiones y recetas")
  REVISA(#AD.Especializaciones(164) == 5 and #AD.Especializaciones(165) == 3 and #AD.Especializaciones(202) == 2, "no están las 10 especializaciones")
  -- C5: la reputación por muerte (Fauces de Madera, 576) y las misiones repetibles
  REVISA(#AD.RepPorMuerte(576) > 10, "nadie da reputación con Fauces de Madera al morir")
  local r = AD.RepDe(AD.RepPorMuerte(576)[1] and AD.RepPorMuerte(576)[1].npc)
  REVISA(r and r[1] and r[1].faccion and r[1].tope, "AlfaDatos.RepDe no trae facción y tope")
  REVISA(AD.Mision(5201) and AD.Mision(5201).repetible == true, "la misión 5201 (repetible) no lo dice")
  -- C8: Halloween (324) y el Festival de Invierno (141) traen sus misiones
  REVISA(#AD.MisionesDeFiesta(324) >= 10 and #AD.MisionesDeFiesta(141) >= 10, "Halloween o el Festival de Invierno sin misiones")
  REVISA(tiene(AD.FiestaDeMision(8311), 324), "la misión 8311 no es de Halloween")
  local f = AD.DeFiesta(141)
  REVISA(#f.pnj > 0 and #f.misiones > 0, "el Festival de Invierno sin PNJ ni misiones")
end)

PASO("[objetos] casillas, especialización de las recetas y de los objetos", function()
  REVISA(AD and AD.CargarObjetos and AD.CargarObjetos(), "no cargó el catálogo de objetos")
  if not (AD and AD.ObjetosListos and AD.ObjetosListos()) then return end
  local o = AD.Objeto(4496)
  REVISA(o and o.casillas == 6, "AlfaDatos.Objeto(4496).casillas no es 6")
  REVISA(AD.Receta(16970) and AD.Receta(16970).pide == 17041, "el Filo del Alba (16970) no pide Maestro hachero (17041)")
  REVISA(AD.Objeto(12821) and AD.Objeto(12821).pide == 17041, "los planos 12821 no piden Maestro hachero")
  REVISA(AD.Receta(2738) and AD.Receta(2738).pide == nil, "una receta común no debe pedir especialización")
end)

PRUEBA_FIN()
