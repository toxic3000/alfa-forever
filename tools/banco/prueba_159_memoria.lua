-- banco: BANCO_FIEL=1
-- Prueba de la 1.5.9 (memoria y tirones): la Enciclopedia como la usa Toxic.
--
-- Lo que midió su juego con la 1.5.8 (AlfaNucleoDB.medidas, 4 y 5 de diciembre): el Núcleo de 12 a 24, 29 y 35 MB; la
-- Enciclopedia a 24; trozos de trabajo de fondo de 44,7, 49,2 y 57 ms (el presupuesto es de 8), y en 18 minutos
-- 252 cuadros de más de 10 ms. Todo sale de lo mismo, usar la Enciclopedia:
--   1. AlfaDatos sujetaba 3 000 registros pesaran lo que pesaran (11 MB, del Núcleo);
--   2. armar los raros y los servicios leía 100-120 registros enteros por paso sin mirar el reloj;
--   3. al terminar una tarea, pintar la lista iba encima de lo que la tarea ya había gastado;
--   4. mientras llegan nombres, los catálogos se volvían a ordenar (y la lista a buscar) cada 30 s.
-- Debe fallar con la 1.5.8 (python -I tools/falla_antes.py prueba_159_memoria.lua).
PRUEBA_AREA("1.5.9 memoria")
local f = io.open("tools/banco/huella_memoria.lua", "rb") assert(loadstring(f:read("*a"), "@huella_memoria.lua"))() f:close()
local HM = HUELLA_MEMORIA
local format = string.format
JUGADOR({ bando = "Alianza", raza = "Humano", clase = "WARRIOR", nivel = 35, vuelos = {} })
CAMINANTE({ c = 0, wx = -3827.93, wy = -831.90, fps = 20, vel = VEL_PIE })
ENTRAR_FIEL({ asentado = true })
local AD = AlfaDatos
local E = NS_OF("Alfa_Enciclopedia")
local function quieto(seg, fps) fps = fps or 10 for _ = 1, seg * fps do CUADRO_JUEGO(1 / fps) end end
local function nucleo(h) return (h.addon.Alfa_Nucleo or 0) / 1048576 end

PASO("usar la Enciclopedia no llena la memoria del Núcleo", function()
  quieto(10)
  local antes = HM.Tomar()
  SlashCmdList.ALFA("enciclopedia")
  E.Cat.Pedir("pnj")
  for _ = 1, 900 do CUADRO_JUEGO(0.1) if E.Cat.Listo("objeto") and E.Cat.Listo("pnj") and next(E.tareas) == nil then break end end
  REVISA(E.Cat.Listo("objeto") and E.Cat.Listo("pnj"), "la Enciclopedia no armó sus catálogos: la escena no mide nada")
  local obj, pnj = E.Cat.Col("objeto").id, E.Cat.Col("pnj").id
  for k = 1, 60 do
    E.V.Abrir({ kind = "item", id = obj[(k * 283) % #obj + 1] })
    quieto(0.5)
    E.V.Abrir({ kind = "npc", id = pnj[(k * 97) % #pnj + 1] })
    quieto(0.5)
  end
  local pico = HM.Tomar()
  HM.Imprimir(pico, "MEDIDA [120 fichas]", tonumber(os.getenv("MEMORIA_DETALLE") or "") or 0)
  print(format("MEDIDA Núcleo: %.1f MB -> %.1f MB con la Enciclopedia", nucleo(antes), nucleo(pico)))
  -- (2,8 MB son el paquete de objetos, que no se puede descargar)
  REVISA(nucleo(pico) - nucleo(antes) <= 8.5, format("tras ver 120 fichas el Núcleo subió %.1f MB (tope 8,5; en el juego, 23)", nucleo(pico) - nucleo(antes)))
  if not AD.CacheRegistros then REVISA(false, "AlfaDatos sujeta sus registros sin mirar cuánto pesan") return end
  local n, kb, tope = AD.CacheRegistros()
  print(format("MEDIDA registros que sujeta AlfaDatos: %d, %.0f KB a ojo (tope %.0f)", n, kb, tope))
  REVISA(n > 50, "AlfaDatos casi no sujeta registros: el mapa los releería a cada rato (" .. n .. ")")
  REVISA(kb <= tope and tope <= 3072, format("los registros que sujeta AlfaDatos pesan %.0f KB", kb))
  E.V.Cerrar()
end)

PASO("un registro que ya se fue se rearma igual", function()
  local function plano(v, d)
    if type(v) ~= "table" then return tostring(v) end
    if d > 5 then return "..." end
    local l = {}
    for k, x in pairs(v) do l[#l + 1] = tostring(k) .. "=" .. plano(x, d + 1) end
    table.sort(l)
    return "{" .. table.concat(l, ",") .. "}"
  end
  local ids = E.Cat.Col("pnj") and E.Cat.Col("pnj").id or {}
  local primero = {}
  for k = 1, 12 do local id = ids[k * 400] if id then primero[id] = plano(AD.Pnj(id), 0) .. plano(AD.Lugares(id), 0) end end
  for k = 1, 1500 do AD.Lugares(ids[k] or 0) end
  collectgarbage("collect") collectgarbage("collect")
  local n, malos = 0, 0
  for id, s in pairs(primero) do
    n = n + 1
    if plano(AD.Pnj(id), 0) .. plano(AD.Lugares(id), 0) ~= s then malos = malos + 1 end
  end
  REVISA(n >= 8 and malos == 0, format("%d de %d criaturas cambiaron al volver a leerlas", malos, n))
end)

-- Un reloj de mentira: cada registro leído «cuesta» 1 ms (así no depende de la PC)
local ms = 0
local function conReloj(fn) return CON(_G, { debugprofilestop = function() return ms end }, fn) end

PASO("armar los raros y los servicios corta a tiempo (antes, 100 registros por paso)", function()
  local I, C = E.Indices or E.I, E.DatosListos()
  if not (I and I.PrepararRaros and C) then REVISA(false, "no está el índice de raros: la escena no mide nada") return end
  E.V.Abrir()
  for _ = 1, 600 do CUADRO_JUEGO(0.1) if next(E.tareas) == nil then break end end
  -- (los pasos de verdad, como si la ventana los pidiera por primera vez)
  local leidos, peor, total = 0, 0, 0
  local function uno(g) return function(...) ms = ms + 1 leidos = leidos + 1 return g(...) end end
  local npc, cosa = C.Npc, C.Object
  local function upvalor(fn, nombre, valor)
    for i = 1, 60 do local n, v = debug.getupvalue(fn, i) if not n then return nil end if n == nombre then if valor ~= nil then debug.setupvalue(fn, i, valor) end return v end end
  end
  local listos = upvalor(I.PrepararRaros, "listos")
  if not listos then REVISA(false, "cambió PrepararRaros: la escena no mide nada") return end
  CON(C, { Npc = uno(npc), Object = uno(cosa) }, function()
    conReloj(function()
      for _, clave in ipairs({ "raros", "servicios" }) do
        listos[clave] = false
        local hecho = false
        I[clave == "raros" and "PrepararRaros" or "PrepararServicios"](function(ok) hecho = ok end)
        for _ = 1, 4000 do
          leidos = 0
          ms = ms + 10
          CUADRO_JUEGO(0.05)
          total = total + leidos
          if leidos > peor then peor = leidos end
          if hecho then break end
        end
        REVISA(hecho == true, "no terminó de armar " .. clave)
      end
    end)
  end)
  print(format("MEDIDA raros y servicios: %d registros en total, %d en el peor cuadro", total, peor))
  REVISA(total > 200, "casi no leyó registros: la escena no mide nada (" .. total .. ")")
  REVISA(peor <= 12, format("un cuadro leyó %d registros de 1 ms (el presupuesto es de 8 ms)", peor))
end)

local function ocupado(n) local t = debugprofilestop() + n while debugprofilestop() < t do end end
PASO("lo que espera a una tarea corre solo en el cuadro que sigue, si el de ahora ya va cargado", function()
  for _ = 1, 600 do CUADRO_JUEGO(0.1) if next(E.tareas) == nil then break end end
  local pasoEn, finEn, otroEn, sigue, tarde
  -- (una tarea que no gastó nada avisa ahí mismo, como siempre)
  local ligeraP, ligeraF
  E.Tarea("prueba159a", function() ligeraP = NOW return true end, function() ligeraF = NOW end)
  for _ = 1, 3 do CUADRO_JUEGO(0.1) end
  REVISA(ligeraP and ligeraP == ligeraF, "una tarea ligera ya no avisa en su mismo cuadro (abrirla tardaría el doble de cuadros)")
  E.Tarea("prueba159", function() pasoEn = NOW ocupado(5) return true end, function(ok)
    finEn, sigue = NOW, ok
  end)
  E.Tarea("prueba159b", function() otroEn = otroEn or NOW return true end)
  REVISA(E.Corriendo("prueba159"), "la tarea no quedó en la cola")
  for _ = 1, 6 do
    CUADRO_JUEGO(0.1)
    -- (pedida otra vez entre que termina y avisa: también se le avisa)
    if pasoEn and not finEn and not tarde then
      REVISA(E.Corriendo("prueba159"), "terminó pero ya no está, y todavía no avisa")
      E.Tarea("prueba159", nil, function() tarde = NOW end)
      tarde = tarde or false
    end
  end
  REVISA(pasoEn and finEn and finEn > pasoEn, "el aviso de una tarea corre en el mismo cuadro que la tarea")
  REVISA(sigue == true, "el aviso no dijo que salió bien")
  REVISA(finEn and otroEn and otroEn > finEn, "la tarea que sigue corrió junto con el aviso de la de antes")
  REVISA(tarde, "a quien la pidió justo al terminar no se le avisó")
  REVISA(not E.Corriendo("prueba159") and not E.Corriendo("prueba159b"), "quedó algo en la cola")
  -- una tarea que truena también avisa (con false) y no detiene a las demás
  local mal, errores0 = nil, #ERRORS
  E.Tarea("prueba159c", function() error("a propósito (prueba 1.5.9)") end, function(ok) mal = ok end)
  for _ = 1, 4 do CUADRO_JUEGO(0.1) end
  for k = #ERRORS, errores0 + 1, -1 do if tostring(ERRORS[k]):find("a propósito (prueba 1.5.9)", 1, true) then table.remove(ERRORS, k) end end
  REVISA(mal == false, "una tarea que truena no avisó a quien la esperaba")
end)

PASO("mientras llegan nombres, la lista no se vuelve a ordenar cada medio minuto", function()
  E.V.Abrir()
  for _ = 1, 600 do CUADRO_JUEGO(0.1) if next(E.tareas) == nil then break end end
  local c = E.Cat.Col("objeto")
  REVISA(c ~= nil, "no hay catálogo: la escena no mide nada")
  if not c then return end
  local veces, reordenar = 0, E.Cat.Reordenar
  CON(E.Cat, { Reordenar = function(tipo, ...) if tipo == "objeto" then veces = veces + 1 end return reordenar(tipo, ...) end }, function()
    for k = 1, 300 do
      local i = k * 31
      E.Nombres.Poner(E.Cat.Kind(c, i), c.id[i], "Nombre de prueba " .. k)
      quieto(1, 4)
    end
    -- (sin esperar a que se reordene: lo que acaba de llegar ya se encuentra)
    local i = 301 * 31
    E.Nombres.Poner(E.Cat.Kind(c, i), c.id[i], "Zafarrancho de prueba")
    local esta = false
    for _, f in ipairs((E.Cat.Buscar("objeto", "zafarrancho de prueba"))) do if f == i then esta = true end end
    REVISA(esta, "un objeto cuyo nombre acaba de llegar no sale al buscarlo hasta que se reordena la lista")
  end)
  print(format("MEDIDA nombres: %d reordenadas en 5 min", veces))
  REVISA(veces >= 1, "con nombres nuevos nunca se volvió a ordenar")
  REVISA(veces <= 4, format("en 5 minutos se volvió a ordenar el catálogo de objetos %d veces", veces))
  E.V.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function() RATON_LIMPIO("al final") end)
PRUEBA_FIN()
