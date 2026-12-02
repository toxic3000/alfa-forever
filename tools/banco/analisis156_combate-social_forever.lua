-- Análisis 1.5.6 (combate-social): cuánto sabe Mazmorras de cada mazmorra, sobre todo las propias
-- de Forever (las que más juega Toxic: 6 de sus 9 vueltas guardadas son del Salón de los Señores
-- Feudales y del Sitio de Excavación de Los Humedales). Solo mide (no falla).
PRUEBA_AREA("analisis 1.5.6 mazmorras de Forever")
PRUEBA_ENTRAR()
local Mz = NS_OF("Alfa_Mazmorras")
local D = Mz.D
local AD = rawget(_G, "AlfaDatos")
if AD and AD.Cargar then AD.Cargar() end
RUN_TIMERS(5)
local filas, conJefes, conConsejo, conBotin = {}, 0, 0, 0
for _, d in ipairs(D.Lista()) do
  local jefes = D.Jefes(d.key) or {}
  local consejos, botin, final, encuentro = 0, 0, 0, 0
  for _, j in ipairs(jefes) do
    if (j.consejo and j.consejo ~= "") or (type(j.consejos) == "table" and next(j.consejos)) then consejos = consejos + 1 end
    if j.npc and AD and AD.Botin and #(AD.Botin(j.npc) or {}) > 0 then botin = botin + 1 end
    if j.final then final = final + 1 end
    if j.encuentro then encuentro = encuentro + 1 end
  end
  if #jefes > 0 then conJefes = conJefes + 1 end
  if consejos > 0 then conConsejo = conConsejo + 1 end
  if botin > 0 then conBotin = conBotin + 1 end
  filas[#filas + 1] = ("%-28s %-8s %2s-%-2s jefes %2d, con encuentro %2d, con consejo %2d, con botín %2d, final %d"):format(
    d.key, tostring(d.kind), tostring(d.minLevel or "?"), tostring(d.maxLevel or "?"), #jefes, encuentro, consejos, botin, final)
end
print(("   %d mazmorras en la lista; con jefes %d, con consejos %d, con botín %d"):format(#filas, conJefes, conConsejo, conBotin))
for _, l in ipairs(filas) do print("      " .. l) end
for _, k in ipairs({ "the-hall-of-thanes", "excavation-site-wetlands" }) do
  local j = D.Jefes(k) or {}
  print(("   %s: en la lista=%s, jefes=%d, nombre=%s"):format(k, tostring(D.Info and D.Info(k) ~= nil), #j, tostring(D.Nombre(k))))
end
PRUEBA_FIN()
