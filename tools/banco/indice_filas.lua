-- banco: BANCO_FIEL=1
-- 1.7.2 (punto 7): las filas de ajustes de las páginas propias, para tools/indice_ajustes.py (motor/Alfa/UI/IndiceFilas.lua):
-- el buscador ya no arma todas las páginas para saber qué hay en cada una. Imprime una línea por fila.
PRUEBA_AREA("1.7.2 índice")
local clase = os.getenv("ALFA_CLASE") or "WARRIOR"
JUGADOR({ bando = os.getenv("ALFA_BANDO") or "Alianza", raza = os.getenv("ALFA_RAZA") or "Humano", clase = clase, nivel = 40, vuelos = {} })
ENTRAR_FIEL({ asentado = true })
CUADROS_JUEGO(5, 20)
local O = Alfa.Options or Alfa.UI and Alfa.UI.Options
AlfaNucleo.PonerAjuste("bienvenida.modo", os.getenv("ALFA_MODO") or "completo")
Alfa.Fire("SHOW_OPTIONS", "guia")
CUADROS_JUEGO(1, 20)
local function limpio(s) return type(s) == "string" and (s:gsub("[\t\r\n]", "\1")) or "" end
local function bajar(p, f, hondo, seccion, oculto)
  if hondo > 14 or not f.GetChildren then return end
  for _, h in ipairs({ f:GetChildren() }) do
    local d = rawget(h, "alfaDatos")
    local oc = oculto or ((rawget(h, "alfaOculto") or not h:IsShown()) and (rawget(h, "alfaDatos") and 1 or 2))
    if type(d) == "table" and type(d.titulo) == "string" and d.titulo ~= "" and type(rawget(h, "Control")) == "table" and rawget(h, "Titulo") ~= nil then
      local clave = rawget(h.Control, "alfaClave")
      print("FILA\t" .. p .. "\t" .. (type(clave) == "string" and clave or "") .. "\t" .. limpio(d.titulo) .. "\t" .. limpio(d.texto) .. "\t" .. (oc or 0))
    else
      bajar(p, h, hondo + 1, seccion, oc)
    end
  end
end
for _, p in ipairs(O._paginas()) do
  if p.custom then
    O.Select(p.key, "")
    CUADROS_JUEGO(0.3, 10)
    if O.page == p and O.view then bajar(p.key, O.view, 0, nil, false) end
  end
end
PRUEBA_FIN()
