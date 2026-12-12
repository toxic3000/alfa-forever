-- Fotos (1.7.2, 28 a 30): la lista con «sin fuente conocida», las fichas que dicen de dónde sale (o que no se sabe),
-- «Se sabe cómo» en Más filtros y cuánto falta para los nombres. Solo fotos, para mirar anchos.
PRUEBA_AREA("1.7.2 fotos enciclopedia")
PRUEBA_ENTRAR()
local N = AlfaNucleo
local E = NS_OF("Alfa_Enciclopedia")
local V, Cat = E.V, E.Cat
SNAPSHOTS = SNAPSHOTS or {}
local function foto(nombre)
  local entries, l, b, w, h = DUMP(rawget(_G, "AlfaEnciclopediaVentana"))
  SNAPSHOTS["172e-" .. nombre] = { entries = entries, l = l, b = b, w = w, h = h }
end
local function ver(nombre, p)
  V.Abrir(p)
  for _ = 1, 4000 do if Cat.Listo(V.est.tipo) and #(V.est.resultados[V.est.tipo] or {}) > 0 then break end RUN_TIMERS(1) end
  TIEMPO(3)
  foto(nombre)
end
PASO("fotos", function()
  V.Abrir({ tipo = "objeto" })
  for _ = 1, 4000 do if Cat.Listo("objeto") then break end RUN_TIMERS(1) end
  for _, c in ipairs(V.barras.objeto.controles) do if c.alfaFiltro == "sabido" then FIRE(c, "OnClick", "LeftButton") end end
  for _, f in ipairs(ALL_FRAMES()) do
    local fs = f:IsVisible() and f.alfaBoton and f.Texto
    if fs and fs.GetText and fs:GetText() == E.L["Más filtros"] then FIRE(f, "OnClick", "LeftButton") end
  end
  TIEMPO(3)
  foto("filtros")
  for _, c in ipairs(V.barras.objeto.controles) do if c.alfaFiltro == "sabido" then FIRE(c, "OnClick", "LeftButton") end end
  ver("prueba", { kind = "item", id = 42 })
  ver("nosabe", { kind = "item", id = 813 })
  ver("aceptar", { kind = "item", id = 735 })
  ver("rango", { kind = "item", id = tonumber((E.OTRAS_FORMAS.v):match("%d+")) })
  ver("mago", { kind = "item", id = tonumber((E.OTRAS_FORMAS.h):match("%d+")) })
  ver("correo", { kind = "item", id = 21746 })
  -- (¿y en otro idioma, más largo?)
  E.FORMA.v.texto = "Verkauft ein NSC mit Bedingung, etwa einem Rang (und dann noch etwas mehr)"
  local fn = E.FilaNoSabe
  E.FilaNoSabe = function(...) local f = fn(...) f.texto = "Wenn du es plünderst oder bei einem Händler siehst, merkt Alfa es sich von selbst." return f end
  ver("largo1", { kind = "item", id = tonumber((E.OTRAS_FORMAS.v):match("%d+")) })
  ver("largo2", { kind = "item", id = 875 })
  E.FilaNoSabe = fn
  local falta, av = E.Nombres.Falta, E.Nombres.Avance
  E.Nombres.Falta, E.Nombres.Avance = function() return 190 end, function() return 9999, 15844 end
  V.Abrir({ tipo = "objeto", texto = "a" }) TIEMPO(3)
  foto("falta")
  V.Abrir({ tipo = "objeto", texto = "zzqx" }) TIEMPO(3)
  foto("falta-nada")
  E.Nombres.Falta, E.Nombres.Avance = falta, av
end)
PRUEBA_FIN()
