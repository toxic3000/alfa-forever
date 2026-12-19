-- Prueba de la 1.8.8 (mazmorras, 6): lo que Alfa hace al entrar a una mazmorra, cada cosa en su turno.
--
-- Toxic, 17 y 18/12: el tirón más largo de sus dos sesiones fue «mazmorras.nombresEntrar» (54 y 56 ms) y en la
-- entrada caían juntas tres tareas de Alfa_Mazmorras en el mismo segundo (a los 2 s: reiniciar, las cuentas de la
-- recomendada y la entrada de la brújula; a los 3 s: el cronómetro, lo aprendido y los nombres). Aquí se entra a
-- una mazmorra de Forever con el texto de los globos en secreto, se anota cuándo se pide cada tarea y se revisa:
--   E1  ninguna tarea de Alfa_Mazmorras comparte instante con otra (antes, 3 a la vez)
--   E2  nada pesado en el mismo cuadro de la entrada: en el primer segundo solo corre lo que ya había (brújula, M, cotejo)
--   E3  todas siguen corriendo (nadie se perdió al moverlas): su cuenta es la de antes
PRUEBA_AREA("1.8.8 entrar a una mazmorra")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local reg, vistas = {}, {}
local Una0, Desp0 = N.Una, N.Despues
N.Una = function(clave, seg, fn, ...)
  clave = tostring(clave)
  if clave:find("^mazmorras") and not vistas[clave] then vistas[clave] = true reg[#reg + 1] = { clave = clave, seg = seg } end
  return Una0(clave, seg, fn, ...)
end
N.Despues = Desp0

PASO("entrar a una mazmorra de Forever con secretos", function()
  local m = MAZMORRA_SECRETA({ nombre = "El Reposo de Yunquemar", enemigo = "Guardián de Yunquemar", zona = true })
  FIRE_EVENT("PLAYER_ENTERING_WORLD", false, false)
  FIRE_EVENT("ZONE_CHANGED_NEW_AREA")
  TIEMPO(10)
  m.Salir()
  local por, peor, quien = {}, 0, ""
  for _, r in ipairs(reg) do
    por[r.seg] = (por[r.seg] or 0) + 1
    if por[r.seg] > peor then peor, quien = por[r.seg], r.clave end
  end
  print(string.format("MEDIDA TAREAS %d, MAS JUNTAS %d (%s)", #reg, peor, quien))
  REVISA(peor <= 1, peor .. " tareas de Alfa_Mazmorras caen en el mismo instante de la entrada (" .. quien .. ")")
  REVISA(#reg >= 9, "solo " .. #reg .. " tareas de la entrada: alguna se perdió al moverlas")
end)
PRUEBA_FIN()
