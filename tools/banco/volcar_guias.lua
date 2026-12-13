-- Vuelca las guías de nivel de un armado (1.7.4): por cada cadena de raza, sus guías (id, desde, hasta) y, en orden,
-- las misiones que acepta cada paso con el nivel al que el plan llega a esa zona. Lo lee tools/guias_antes.py para
-- dejar tools/banco/referencia/guias<versión>.lua (lo que hizo alguien que siguió las guías de esa versión).
-- Uso: ALFA_DIST=<un armado viejo> .venv/Scripts/python -I tools/escena.py volcar_guias.lua
PRUEBA_AREA("volcar guías")
PRUEBA_ENTRAR()
local G = rawget(_G, "AlfaGuia")
local P = G._p
local cargar = (rawget(_G, "C_AddOns") and C_AddOns.LoadAddOn) or LoadAddOn
cargar("Alfa_Guias")

PASO("volcar", function()
  local ids = {}
  for _, f in ipairs(G.Lista() or {}) do
    if (f.categoria or "nivel") == "nivel" and type(f.id) == "string" and f.id:match("^[ah]/[a-z]+/%d+$") then ids[#ids + 1] = f end
  end
  table.sort(ids, function(a, b) return a.id < b.id end)
  REVISA(#ids > 0, "no hay guías de nivel")
  for _, f in ipairs(ids) do
    print(string.format("VOLCAR GUIA %s %d %d", f.id, f.desde or 0, f.hasta or 0))
    P.Cargar(f.id)
    local n = 0
    for _, p in ipairs(P.Pasos(f.id) or {}) do
      n = n + 1
      local qs = {}
      for _, o in ipairs(p.objetivos) do if o.tipo == "aceptar" and o.mision then qs[#qs + 1] = o.mision end end
      print(string.format("VOLCAR PASO %s %d %s %s", f.id, p.nivelPlan or 0, p.clave, #qs > 0 and table.concat(qs, ",") or "-"))
    end
    REVISA(n > 0, f.id .. ": sin pasos")
  end
end)

PRUEBA_FIN()
