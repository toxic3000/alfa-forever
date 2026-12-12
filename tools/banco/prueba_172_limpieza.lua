-- Prueba de la 1.7.2 (38 y 45): páginas vacías con salida y «Restablecer todos los ajustes».
-- (44, los avisos que ya nadie mandaba: tools/mensajes.py y la llegada de la flecha en prueba_129_rutas.lua)
PRUEBA_AREA("1.7.2 limpieza")
PRUEBA_ENTRAR()
local N = AlfaNucleo

PASO("45. «Restablecer todos los ajustes» regresa también lo que moviste", function()
  N.PonerAjuste("nav.arrowPos", { point = "CENTER", relPoint = "CENTER", x = 10, y = 20 })
  N.PonerAjuste("nav.placasPos", { point = "TOPLEFT", relPoint = "BOTTOMLEFT", x = 10, y = 20 })
  N.PonerAjuste("ui.launcherPos", { 300, 300 })
  N.PonerAjuste("anuncios.pos", { x = 5, y = 9 })
  N.Set("inicio", "avisoPos", { "CENTER", 1, 2 })
  N.PonerAjuste("inicio.orden", { "campo", "guia" })
  N.PonerAjuste("inicio.ocultas", { campo = true })
  N.Set("lya", "pos", { "CENTER", 1, 2 })
  TIEMPO(1)
  N.RestablecerAjustes()
  TIEMPO(1)
  for _, r in ipairs({ "nav.arrowPos", "nav.placasPos", "ui.launcherPos", "anuncios.pos", "inicio.avisoPos", "inicio.orden", "inicio.ocultas", "lya.pos" }) do
    REVISA(N.Ajuste(r) == nil, r .. " se quedó como lo habías puesto")
  end
end)

PASO("38. cada página vacía tiene su botón", function()
  -- Recolección sin nada: lo mismo que ofrece su tarjeta de arriba; nunca un vacío mudo.
  local function vacioDe(raiz, titulo)
    local hallado
    local function ver(f, d)
      if hallado or d > 40 then return end
      if rawget(f, "alfaVacio") and f.Titulo and (f.Titulo:GetText() or "") == titulo then hallado = f return end
      for _, h in ipairs(rawget(f, "_children") or {}) do if h._kind ~= "Texture" and h._kind ~= "FontString" then ver(h, d + 1) end end
    end
    ver(raiz, 0)
    return hallado
  end
  N.Abrir("recoleccion") TIEMPO(2)
  local v = vacioDe(_G.AlfaOptions, "Todavía no recolectas nada")
  REVISA(v and v.Accion and v.Accion:IsShown() and v.Accion.alClic, "Recolección vacía no dice qué hacer")
  -- Tus marcadores: el primero, donde estás.
  local PM = NS_OF("Alfa_Mundo").PanelMarcadores
  local Mk = NS_OF("Alfa_Mundo").Marcadores
  if PM and PM.Alternar then
    PM.Alternar(UIParent) TIEMPO(1)
    local m = vacioDe(PM.Marco(), "Todavía no tienes marcadores")
    REVISA(m and m.Accion and m.Accion:IsShown(), "los marcadores vacíos no tienen botón")
    if m and m.Accion and m.Accion.alClic then
      CON(N, { MiPosicion = function() return 1411, 43, 68 end }, function() m.Accion.alClic(m.Accion) TIEMPO(1) end)
      local Ed = NS_OF("Alfa_Mundo").Editor
      REVISA(Ed.Abierto == nil or Ed.Abierto(), "«Marcar donde estoy» no abrió la ficha del marcador")
    end
  end
end)

---------------------------------------------------------------------------
-- Dos frases vistas en avisos de verdad (12/12)
---------------------------------------------------------------------------
PASO("«Llévame» sin saber el nombre: «con quien la recibe», no «con Quien recibe la misión»", function()
  local Ru = NS_OF("Alfa_Rutas")
  local Ir = Ru.IrMision
  local dicho
  CON(Ru, { Aviso = function(_, texto) dicho = texto end }, function()
    local p = { map = 1411, x = 43, y = 68, nombre = "Quien recibe la misión", sinNombre = true }
    CON(Ir, { Punto = function() return p, "pregunta" end, Viajar = function() return true end }, function() Ir.Ir(790) end)
  end)
  REVISA(dicho ~= nil, "«Llévame» no dijo nada")
  REVISA(dicho and not dicho:find("a Quien", 1, true), "mayúscula a media frase: " .. tostring(dicho))
end)

PASO("lo barato de tu lista espera el nombre del objeto (salía «Objeto 16110»)", function()
  local Co = NS_OF("Alfa_Comercio")
  local TORIO, sabe, avisos = 987654, false, {}
  Co.OlvidarBuscados()
  CON(N.Cliente, { NombreObjeto = function(id) if id == TORIO then return sabe and "Mena rara" or nil end return nil end }, function()
    CON(Co, { SubastaAbierta = function() return true end, Buscados = function() return { [TORIO] = 12 } end,
      ValorNormal = function() return 10000 end }, function()
      CON(N.Kit, { Aviso = function(o) avisos[#avisos + 1] = o end }, function()
        FIRE_EVENT("AUCTION_HOUSE_SHOW")
        REVISA(Co.RevisarBuscado(TORIO, 100, nil), "no lo tomó como barato")
        RUN_TIMERS(1)
        REVISA(#avisos == 0, "avisó sin saber el nombre: " .. tostring(avisos[1] and avisos[1].texto))
        sabe = true
        RUN_TIMERS(2)
        REVISA(#avisos == 1 and avisos[1].texto:find("Mena rara", 1, true), "con el nombre ya no avisó: " .. tostring(avisos[1] and avisos[1].texto))
      end)
    end)
  end)
end)

PRUEBA_FIN()
