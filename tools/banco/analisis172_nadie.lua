-- banco: BANCO_FIEL=1
-- Análisis (1.7.2, tanda 2, punto 16): las misiones que Alfa da por disponibles (Disp.Estado) y nadie da.
-- ALFA_BANDO=Alianza|Horda; ALFA_NIVEL=36; ALFA_DETALLE=1: una línea por misión (SIN misión nivel motivo).
-- Una cuenta nueva (nada hecho), de guerrero: como en la base del plan.
local BANDO, NIVEL = os.getenv("ALFA_BANDO") or "Alianza", tonumber(os.getenv("ALFA_NIVEL") or 36)
JUGADOR({ bando = BANDO, raza = BANDO == "Horda" and "Orco" or "Humano", clase = "WARRIOR", nivel = NIVEL })
PRUEBA_AREA("1.7.2 misiones que nadie da")
PRUEBA_ENTRAR()
local N, Ru = AlfaNucleo, NS_OF("Alfa_Rutas")
local AD, I, BD, D = AlfaDatos, Ru.Indice, Ru.BD, Ru.Disp
AD.Cargar()
local detalle = os.getenv("ALFA_DETALLE")
local n, sinDador, sinFin, sinNada, otroBando, elegibles, porMotivo = 0, 0, 0, 0, 0, 0, {}
local p = I.Jugador()
for _, id in ipairs(AD.Ids("misiones")) do
  local ok, motivo = D.Estado(id)
  if not ok and motivo then porMotivo[motivo] = (porMotivo[motivo] or 0) + 1 end
  if AD.Elegible(id) then elegibles = elegibles + 1 end
  if ok then
    n = n + 1
    local m = AD.Mision(id)
    local q = BD.Mision(id)
    local da = q and BD.FinDe(q.start, nil, p)
    local re = q and BD.FinDe(q["end"], nil, p)
    local que
    if #(m.conObjeto or {}) > 0 then que = nil
    elseif #(m.inicio or {}) == 0 then que = #(m.fin or {}) == 0 and "nadieNada" or "nadie"
    elseif not da then
      local todosDentro = true
      for _, ref in ipairs(m.inicio) do local w = AD.Mundo(ref) if not (w[1] and w[1].c ~= 0 and w[1].c ~= 1) then todosDentro = false end end
      que = todosDentro and "dentro" or "sinLugar"
    elseif da.hostile then que = "otroBando" end
    if que then
      porMotivo["DISP " .. que] = (porMotivo["DISP " .. que] or 0) + 1
      if detalle then print(("SIN %d %d %s"):format(id, m.nivel or 0, que)) end
    end
    if not re or re.hostile then sinFin = sinFin + 1 if not que and detalle then print(("SINFIN %d %d %s | %s"):format(id, m.nivel or 0, #(m.fin or {}) == 0 and "vacio" or "fin",
      Ru.SinLugar and tostring((Ru.SinLugar.Que(id, q and I.PasosMision(q, nil)))) or "Sin datos")) end end
  end
end
print(("NADIE %s nivel %d: disponibles %d (AD.Elegible %d); sin quien la reciba %d"):format(BANDO, NIVEL, n, elegibles, sinFin))
local l = {}
for k, v in pairs(porMotivo) do l[#l + 1] = k end
table.sort(l)
for _, k in ipairs(l) do print(("  %4d  %s"):format(porMotivo[k], k)) end
PRUEBA_FIN()
