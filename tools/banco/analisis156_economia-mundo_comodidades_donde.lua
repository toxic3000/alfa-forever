-- Análisis 1.5.6 (economía y mundo): ¿dónde queda cada ajuste de Comodidades en la ventana de Alfa?
PRUEBA_AREA("1.5.6 análisis comodidades: dónde está cada ajuste")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local O = N.Ventana
PASO("dónde está", function()
  Alfa.Fire("SHOW_OPTIONS", "comodidades")
  RUN_TIMERS(3)
  for _, k in ipairs({ "qol.questDB", "qol.questTooltips", "qol.questLevels", "qol.questSellWarning", "qol.questTimerAlerts",
      "ui.newInForever", "lookup.tooltip", "lookup.mounts", "qol.instantQuestText", "qol.fastLoot", "qol.sellJunk",
      "qol.autoRepair", "qol.bagSpace", "qol.restock", "qol.wearOffer", "gear.tooltip", "qol.rewardHighlight",
      "qol.deathHelper", "qol.breathWarning", "qol.stepInteract", "qol.itemButton", "qol.questLoot", "maps.flightTimer",
      "comodidades.vueloParada", "comodidades.recargas", "comodidades.info", "comodidades.misiones", "qol.trainReminder",
      "qol.levelUpSpells", "qol.ridingReminder", "qol.instanceTrack", "qol.xpTracker",
      "gear.enabled", "gear.bagArrows", "gear.pickTooltip", "gear.hideForPawn", "gear.rewards", "gear.useBags", "gear.minUpgrade", "behavior.trainReminder", "qol.oldRanks", "qol.bagGlow", "qol.questBagMarks" }) do
    local c = O.ControlDe(k)
    local ns = (type(N.AjusteDeFabrica) == "function" and N.AjusteDeFabrica(k))
    print(string.format("MEDIDA %-26s [fábrica %s] -> %s", k, tostring(ns), c and ((c.pageLabel or c.page or "?") .. " > " .. tostring(c.tab or "(su vista)") .. " : " .. tostring(c.label)) or "NO SALE EN NINGUNA PÁGINA", tostring(ns)))
  end
end)
PRUEBA_FIN()
