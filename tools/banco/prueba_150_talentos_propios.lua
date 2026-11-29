-- Prueba de la 1.5.0, oleada 3 (F): el orden de talentos es de Alfa.
--
-- Los builds de paladín, cazador, pícaro, sacerdote, chamán, mago, brujo y druida
-- decían que su orden salía de los planes de nivelación de Polestar. En la 1.5.0
-- nada derivado de Polestar viaja: el orden lo escribe Alfa en tools/talentos.py,
-- con los hechizos, rangos y ramas de VMaNGOS, y el archivo de cada clase sale de
-- ahí. Se revisa que ninguna cabecera nombre a Polestar ni diga que el orden viene
-- del motor, que cada build llegue a 51 puntos al nivel 60 sin saltos de rango, y
-- que el generador valide cada build (filas, flechas y rangos) y los archivos estén
-- al día.
PRUEBA_AREA("1.5.0 o3f: orden de talentos propio")
PRUEBA_ENTRAR()
local M = NS_OF("Alfa_Builds")

local CLASES = {
  DRUID = "Druid", HUNTER = "Hunter", MAGE = "Mage", PALADIN = "Paladin",
  PRIEST = "Priest", ROGUE = "Rogue", SHAMAN = "Shaman", WARLOCK = "Warlock",
}

-- (lo que viaja: el build que corre esta escena; ALFA_DIST lo elige)
local DIST = ((os.getenv and os.getenv("ALFA_DIST")) or "dist"):gsub("\\", "/")

local function leer(ruta)
  local f = io.open(ruta, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end

PASO("ninguna cabecera nombra a Polestar ni al motor", function()
  for clase, archivo in pairs(CLASES) do
    local s = leer(DIST .. "/Alfa_Builds/Builds/" .. archivo .. ".lua")
    REVISA(s ~= nil, "no se pudo leer Builds/" .. archivo .. ".lua")
    if s then
      local cabecera = s:match("^(.-)\r?\nlocal ADDON") or ""
      REVISA(not cabecera:lower():find("polestar", 1, true), archivo .. ": la cabecera todavía nombra a Polestar")
      REVISA(cabecera:lower():find("orden de talentos de alfa", 1, true) ~= nil, archivo .. ": la cabecera no dice que el orden es de Alfa")
      REVISA(not s:find('fuente = "motor"', 1, true), archivo .. ": un build todavía dice fuente = \"motor\"")
      REVISA(s:find("\r\n", 1, true) ~= nil, archivo .. ": perdió los finales de línea CRLF")
    end
  end
end)

PASO("cada build llega a 51 puntos al 60, sin saltos de rango", function()
  local n = 0
  for clase in pairs(CLASES) do
    local def = M.DatosClase(clase)
    REVISA(def and def.clase == clase, "no se armó la clase " .. clase)
    for _, b in ipairs(def and def.builds or {}) do
      n = n + 1
      REVISA(b.total == 51, b.id .. " (" .. clase .. "): " .. tostring(b.total) .. " puntos, no 51")
      local visto, rango = {}, {}
      for _, t in ipairs(b.talentos) do
        local spell, hasta, nombre = t[1], t[2], t[3]
        REVISA(type(spell) == "number" and spell > 0, b.id .. ": un talento sin hechizo")
        REVISA((rango[spell] or 0) < hasta, b.id .. ": el talento " .. tostring(spell) .. " no sube de rango")
        if not visto[spell] then
          REVISA(type(nombre) == "string" and nombre ~= "", b.id .. ": el talento " .. tostring(spell) .. " no trae su nombre en inglés")
          visto[spell] = true
        end
        rango[spell] = math.max(rango[spell] or 0, hasta)
      end
      for i, p in ipairs(b.picks) do
        REVISA(p.i == i and p.rank >= 1, b.id .. ": el punto " .. i .. " está mal armado")
      end
    end
  end
  REVISA(n == 24, "se esperaban 24 builds (3 por clase), hay " .. n)
end)

PASO("el generador valida cada build y los archivos están al día", function()
  local ok, salida = pcall(function()
    local p = io.popen('python -I tools/talentos.py --revisar 2>&1')
    if not p then return nil end
    local s = p:read("*a")
    p:close()
    return s
  end)
  if not ok or salida == nil then print("(sin io.popen: tools/talentos.py --revisar no corre aquí)") return end
  REVISA(salida:find("24 builds, 0 problemas", 1, true) ~= nil,
    "tools/talentos.py --revisar no da 24 builds sin problemas: " .. salida:sub(1, 400))
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)

PRUEBA_FIN()
