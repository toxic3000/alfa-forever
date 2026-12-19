-- Prueba de la 1.4.9 (R75): Alfa entra con cuentas viejas de verdad.
--
-- tools/fixture_wtf.py arma tools/banco/cuentas/*.lua desde los respaldos del WTF
-- (una cuenta por cada número de migración que existió, sin un solo nombre ni
-- texto de nadie). tools/prueba.py corre esta escena con cada una como variables
-- guardadas (BANCO_GUARDADAS, BANCO_CUENTA = su nombre) dos veces:
--   fase 1: entra como el jugador que actualiza desde esa versión: nada truena,
--           las migraciones corren, los respaldos se mudan a su archivo propio
--           (R8) y la huella de los datos no da una falsa alarma (R9);
--   fase 2: como tras un /reload: nada se muda dos veces y la huella de la
--           salida anterior está, sin alarma.
-- Sin BANCO_GUARDADAS (la escena suelta), solo entra.
PRUEBA_AREA("1.4.9 cuentas viejas")
local FASE = os and os.getenv and os.getenv("BANCO_FASE") or "suelta"
local CUENTA = os and os.getenv and os.getenv("BANCO_CUENTA") or "?"
-- (al cargar Alfa_Nucleo los respaldos viejos ya se mudaron: queda la nota «movido»)
local seMudaron = type(AlfaNucleoDB) == "table" and type(AlfaNucleoDB.respaldos) == "table" and AlfaNucleoDB.respaldos.movido == 1
local esquemaAntes = type(AlfaDB) == "table" and tonumber(AlfaDB.alfaSchema) or 0
local errAntes = #ERRORS
PRUEBA_ENTRAR()
local A, N = Alfa, AlfaNucleo
print("cuenta:", CUENTA, "fase:", FASE, "esquema de antes:", esquemaAntes)

PASO("entra sin errores (" .. CUENTA .. ", fase " .. FASE .. ")", function()
  REVISA(#ERRORS == errAntes, (#ERRORS - errAntes) .. " errores al entrar con la cuenta " .. CUENTA)
end)

if FASE == "1" or FASE == "2" then
  PASO("las migraciones quedaron hechas", function()
    local db = N.BaseAjustes()
    REVISA(type(db) == "table" and type(db.settings) == "table", "los ajustes no quedaron como tabla")
    REVISA(N.Esquema() >= esquemaAntes, "el número de migración bajó: " .. tostring(esquemaAntes) .. " -> " .. tostring(N.Esquema()))
    REVISA(#N.MigracionesSaltadas() == 0, "una migración falló con esta cuenta: " .. table.concat(N.MigracionesSaltadas(), ","))
    -- Otra vuelta no hace nada (cada una corre una sola vez).
    local corridas = N.CorrerMigraciones()
    REVISA((corridas or 0) == 0, "las migraciones volvieron a correr: " .. tostring(corridas))
  end)

  PASO("R8: los respaldos viven en su propio archivo", function()
    REVISA(type(AlfaRespaldosDB) == "table", "no hay AlfaRespaldosDB")
    if seMudaron then
      REVISA(type(AlfaRespaldosDB.lista) == "table" and #AlfaRespaldosDB.lista > 0, "los respaldos viejos no llegaron a AlfaRespaldosDB")
    end
    REVISA(not (type(AlfaNucleoDB.respaldos) == "table" and type(AlfaNucleoDB.respaldos.lista) == "table"),
      "los respaldos se quedaron también en AlfaNucleoDB")
    for _, r in ipairs(N.Respaldos()) do
      REVISA(type(r) == "table" and type(r.ajustes) == "table", "un respaldo sin ajustes")
    end
  end)

  -- 1.8.9 (batería): y juega un rato con esa cuenta: media hora, las páginas más usadas abiertas y una vuelta de todos los
  -- relojes por minuto. Sin un error, y Lya no habla de más: «menos es más» (como mucho TOPE_GLOBOS globos solos).
  if FASE == "1" then
    PASO("juega media hora con esta cuenta sin un error", function()
      local Ly = NS_OF and NS_OF("Alfa_Lya")
      local globos = 0
      local UI = Ly and Ly.UI
      local hablar = UI and UI.Hablar
      if hablar then UI.Hablar = function(c, ...) if type(c) == "table" and not c.pedido then globos = globos + 1 end return hablar(c, ...) end end
      local antes = #ERRORS
      for _, pagina in ipairs({ "inicio", "planes", "rutas", "manada", "lya" }) do
        local ok, e = pcall(N.Abrir, pagina)
        if not ok then NOTE("abrir " .. pagina, e) end
        RUN_TIMERS(2)
      end
      for _ = 1, 6 do TIEMPO(300) RUN_TIMERS(1) end
      if hablar then UI.Hablar = hablar end
      print("globos de Lya sin pedirlos en 30 min:", globos, "cuenta:", CUENTA)
      REVISA(#ERRORS == antes, (#ERRORS - antes) .. " errores al jugar media hora con la cuenta " .. CUENTA)
      REVISA(globos <= 6, "Lya dijo " .. globos .. " globos solos en 30 minutos con la cuenta " .. CUENTA .. " (tope 6)")
    end)
  end

  PASO("R9: la huella no da una falsa alarma", function()
    REVISA(N.DatosDanados() == nil, "con la cuenta " .. CUENTA .. " dijo que los datos llegaron dañados")
    if FASE == "2" then
      REVISA(type(N.HuellaDatos()) == "table", "en la fase 2 no está la huella de la salida anterior")
    end
  end)

  -- Como al salir del juego: la huella y lo valioso (las escribe run.py al terminar).
  PASO("al salir se anota la huella", function()
    FIRE_EVENT("PLAYER_LOGOUT")
    local h = N.HuellaDatos()
    REVISA(type(h) == "table" and (h.total or 0) > 0, "al salir no quedó la huella")
  end)
end

PASO("el ratón sigue siendo del jugador", function() TIEMPO(2) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
