-- Prueba de la 1.7.0 (frente G: G5): las herramientas de quien lleva el grupo, en «Cazan contigo».
-- «¿Todos listos?» y «Pasar el mando» con el botón seguro del juego (macro /readycheck y /promote):
-- DoReadyCheck, PromoteToLeader y UninviteUnit son restringidas y, si Alfa las llamara, el juego
-- diría «Alfa se ha bloqueado de una acción» (aquí, un ERROR). Y al entregar la misión del grupo que
-- formaste, «¿Salir del grupo?» con su botón (LeaveParty, tu clic). Antes no existía nada de esto.
PRUEBA_AREA("1.7.0 líder")
PRUEBA_ENTRAR()
dofile("tools/banco/manada170.lua")
local N = AlfaNucleo
local T = M170
local MN = T.MN
local Cc = MN.CazanContigo
if not REVISA(Cc, "falta CazanContigo.lua") then PRUEBA_FIN() return end
T.Compartir(true)
T.Diario()

PASO("sin grupo: ni líder ni mando", function()
  Cc.Abrir(101)
  local v = Cc.Ventana()
  REVISA(not v.Listos:IsShown() and not v.GrupoTitulo:IsShown(), "sale «Tu grupo» sin grupo")
  Cc.Cerrar()
end)

PASO("llevas el grupo: «¿Todos listos?» y «Pasar el mando» con macro segura", function()
  T.enGrupo({ lider = true }, function()
    T.grupoDice("1R|101:3/10,0/5", "Ana")
    Cc.Abrir(101)
    local v = Cc.Ventana()
    REVISA(v.Listos:IsShown(), "quien lleva el grupo no tiene «¿Todos listos?»")
    REVISA(v.GrupoAvance:GetText():find("Ana 3/15", 1, true), "no dice cómo va Ana: " .. tostring(v.GrupoAvance:GetText()))
    REVISA(T.clicSeguro(v.Listos) == "/readycheck", "«¿Todos listos?» no usa la macro del juego")
    local g = Cc.DeGrupo()
    REVISA(g[1] and g[1]:IsShown() and g[1].m.nombre == "Ana" and g[2] and g[2].m.nombre == "Leo", "no salen los de tu grupo")
    REVISA(g[1] and g[1].m.clase == "ROGUE" and g[2] and g[2].m.clase == "MAGE", "los de tu grupo salen sin el color de su clase")
    REVISA(g[2].Mando:IsShown() and T.clicSeguro(g[2].Mando) == "/promote Leo", "«Pasar el mando» no usa la macro del juego")
    -- En combate el seguro no cubre: el clic de Alfa solo lo dice (nunca llama lo restringido).
    local ic = InCombatLockdown
    InCombatLockdown = function() return true end
    T.dichos = {}
    REVISA(T.clicSeguro(v.Listos) == nil and T.clicSeguro(g[2].Mando) == nil, "en combate puso el botón seguro")
    REVISA(#T.dichos == 2, "en combate el clic no dijo por qué no se puede")
    InCombatLockdown = ic
    REVISA(#T.bloqueadas == 0, "Alfa llamó a una función restringida: " .. table.concat(T.bloqueadas, ", "))
  end)
  Cc.Cerrar()
end)

PASO("no llevas el grupo: se dice quién puede y no hay botones del mando", function()
  T.enGrupo({ lider = false }, function()
    Cc.Abrir(101)
    local v = Cc.Ventana()
    Cc.Pintar()
    REVISA(not v.Listos:IsShown() and v.LiderNota:IsShown(), "sin llevar el grupo sale «¿Todos listos?»")
    for _, f in ipairs(Cc.DeGrupo()) do REVISA(not f.Mando:IsShown(), "sin llevar el grupo sale «Pasar el mando»") end
  end)
  Cc.Cerrar()
end)

PASO("al entregar la misión del grupo que formaste: «¿Salir del grupo?» con tu clic", function()
  local salir = 0
  C_PartyInfo.LeaveParty = function() salir = salir + 1 end
  T.enGrupo({ lider = true }, function()
    -- Un grupo que ya traías: entregar una misión no te propone salir.
    T.avisos = {}
    FIRE_EVENT("QUEST_TURNED_IN", 102, 100, 0)
    REVISA(not T.AVISO("¿Salir del grupo?"), "propuso salir de un grupo que no formaste para esa misión")
    -- El que formaste desde la ventana, sí.
    Cc.Abrir(101)
    Cc.Invitar({ destino = "Ana Smith", nombre = "Ana Smith" })
    FIRE_EVENT("QUEST_TURNED_IN", 101, 100, 0)
    local a = T.AVISO("¿Salir del grupo?")
    REVISA(a and a.texto:find("Colmillos del Risco", 1, true) and a.accion and a.accion.texto == "Salir del grupo", "no propuso salir del grupo")
    REVISA(salir == 0, "salió del grupo sin tu clic (regla 7)")
    if a then a.accion.alClic() end
    REVISA(salir == 1, "el clic no te sacó del grupo")
    local n = #T.avisos
    FIRE_EVENT("QUEST_TURNED_IN", 101, 100, 0)
    REVISA(#T.avisos == n, "lo propuso dos veces")
  end)
  Cc.Cerrar()
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
