-- Prueba de la 1.9.6 (punto 7): consejos por jefe de Zul'Farrak, Maraudon y el Templo Sumergido.
--
-- Eran las tres mazmorras de 45 a 55 cuyos jefes no decían nada. Aquí:
--   * cada jefe de esas tres tiene consejo (o su razón en SIN), en español y en inglés, y corto
--   * hay consejo de papel (tanque, cura, daño), no solo general
--   * cada habilidad que cita (hz) es de ese jefe en los datos libres (la tabla de abajo la saca
--     tools/consejos_fuente.py --tabla de las bases de VMaNGOS y CMaNGOS)
--   * el jugador lo ve en la página de la mazmorra y donde se pide el consejo de un jefe
-- Falla con la 1.9.5: no hay consejos de esas mazmorras.
PRUEBA_AREA("1.9.6 consejos por jefe")
PRUEBA_ENTRAR()
local AD, Mz = AlfaDatos, NS_OF("Alfa_Mazmorras")
local D, V = Mz.D, Mz.V
AD.Cargar()
AlfaNucleo.Set(D.ID, "historia", false)
D.OlvidarCaches()

local HZ = {
  [13282]={21547,21687,21707}, [12258]={3391,8876,11427,12787,15976,15978}, [12236]={7964,8817,16100,21080,21390,21655},
  [12225]={12747,21793,21807,21968}, [12203]={5568,18670,21808}, [13601]={9143,16100,21833,29419}, [13596]={15976,15978,16495},
  [12201]={3391,21832,21869,21896,21909},
  [8580]={6524,12887}, [5721]={12882,12884,16359}, [5720]={12882,12884,16359}, [5710]={8376,10893,12468,12479,12480,12483,12492,13540},
  [5719]={12882,12884}, [5722]={12882,12884}, [8443]={6607,10893,12888,12889}, [5709]={3391,11876,12535,12890,12891},
  [7795]={11086,12491,12739,15245}, [7273]={11131,11836,11902,33007}, [8127]={8376,10413,10915,11314,11893,11894,11895,11899},
  [7272]={8600,11089}, [7271]={10731,11086,12491,12739,15245}, [7796]={8600}, [7275]={8362,12039,13704,15537},
  [7267]={7366,8269,11837,11838,11904,15496,15623},
}
-- Jefes de esas mazmorras sin consejo, y por qué.
local SIN = {}
local PAPEL = { tanque = true, cura = true, dano = true, solo = true }

PASO("cada jefe con su consejo, y cada habilidad citada es suya", function()
  local total, consejos, citas = 0, 0, 0
  for _, mapa in ipairs({ 209, 349, 109 }) do
    local key = D.Clave(mapa)
    local papeles = {}
    REVISA(D.Consejos(key), "sin consejo general: " .. key)
    for _, j in ipairs(D.Jefes(key)) do
      local npc = tonumber(j.npc)
      if npc and not j.rol then
        total = total + 1
        local l = j.consejos
        if not (type(l) == "table" and #l > 0) then
          REVISA(SIN[npc], ("%s: el jefe %d (%s) no dice qué hacer"):format(key, npc, tostring(j.nombre)))
        else
          local suyas = {}
          for _, h in ipairs(HZ[npc] or {}) do suyas[h] = true end
          for _, c in ipairs(l) do
            consejos = consejos + 1
            REVISA(type(c[1]) == "string" and type(c[2]) == "string" and c[1] ~= c[2], "un consejo sin sus dos idiomas: " .. npc)
            REVISA(#c[1] <= 220, ("consejo largo (%d letras) del jefe %d"):format(#c[1], npc))
            for p in pairs(PAPEL) do if c[p] or c.rol == p or c.papel == p or c[3] == p then papeles[p] = true end end
            for _, h in ipairs(c.hz or {}) do
              citas = citas + 1
              REVISA(suyas[h], ("el jefe %d no tiene la habilidad %d en los datos"):format(npc, h))
            end
          end
          local texto = AlfaMazmorras.ConsejoJefe(key, npc, "tanque")
          REVISA(type(texto) == "string" and #texto > 10, "pedir el consejo del jefe " .. npc .. " no da nada")
        end
      end
    end
    REVISA(papeles.tanque and papeles.cura and papeles.dano, "sin consejos por papel: " .. key)
    V.AbrirMazmorra(key, "consejos") TIEMPO(1)
  end
  print(("CONSEJOS %d jefes, %d consejos, %d habilidades citadas"):format(total, consejos, citas))
  REVISA(total >= 22 and citas >= 20, "se revisaron muy pocos: " .. total .. " jefes, " .. citas .. " citas")
  local o = Alfa.UI.Options and Alfa.UI.Options.frame if o then o:Hide() end
end)
PASO("el ratón sigue siendo del jugador", function() TIEMPO(3) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
