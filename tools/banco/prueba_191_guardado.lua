-- banco: BANCO_FIEL=1
-- banco: BANCO_CUENTA_COPIA=cuenta_actual
-- Prueba de la 1.9.1 (23): lo guardado, más chico, sin perder nada.
--
--   A. Al salir del juego, los precios quedan en su texto corto. La 1.8.7 ya los cerraba, pero el oyente que seguía (el
--      recetario) los volvía a abrir y se guardaban enteros: en la cuenta de Toxic, 175 KB por 4 000 precios.
--   B. Ida y vuelta: lo guardado por la versión de antes (tablas y el texto de la 1.8.7) se abre, se cierra y se vuelve a
--      abrir igual, precio por precio; ninguno se recorta. Lo raro usa el formato de antes.
--   C. La copia de la limpieza (y la de tus datos) se comprime con lo que trae el juego; «volver» y «Restaurar» la regresan;
--      si comprimir no queda idéntico, o el juego no lo trae, se queda como estaba; y sigue venciendo a los 14 días.
PRUEBA_AREA("1.9.1 guardado")
JUGADOR_TOXIC()
ENTRAR_FIEL({ asentado = true })
local N = AlfaNucleo
local Co = NS_OF("Alfa_Comercio")
local format = string.format
local function pesa(v)
  local t = type(v)
  if t == "string" then return #v + 2 end
  if t ~= "table" then return #tostring(v) end
  local n = 4
  for k, x in pairs(v) do n = n + (type(k) == "number" and #tostring(k) + 2 or #tostring(k) + 4) + 5 + pesa(x) end
  return n
end
local function copia(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = copia(v) end return o end
local function distinto(a, b, ruta)
  if type(a) ~= "table" or type(b) ~= "table" then if a ~= b then return ruta .. ": " .. tostring(a) .. " / " .. tostring(b) end return nil end
  for k, v in pairs(a) do local d = distinto(v, b[k], ruta .. "." .. tostring(k)) if d then return d end end
  for k in pairs(b) do if a[k] == nil then return ruta .. "." .. tostring(k) .. " de más" end end
end
local function cuenta(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end
local function reinoCon(reinos, campo) for _, r in pairs(reinos) do if type(r) == "table" and (r[campo] or r[campo .. "s"] or r[campo .. "s2"]) then return r end end end

-- El compresor del juego, de mentiras: guarda la tabla y da un texto corto (lo que se prueba es el camino, no Deflate).
local guardadas, rompe = {}, false
local function compresor()
  return {
    SerializeCBOR = function(t) guardadas[#guardadas + 1] = copia(t) return "c" .. #guardadas end,
    CompressString = function(s) return "z" .. s end, EncodeBase64 = function(s) return "b" .. s end,
    DecodeBase64 = function(s) return s:sub(2) end, DecompressString = function(s) return s:sub(2) end,
    DeserializeCBOR = function(s) local t = copia(guardadas[tonumber(s:sub(2))]) if rompe then t.pj = nil t.x = 1 end return t end,
  }
end

local antes
PASO("A. al salir del juego quedan cerrados, y nada los vuelve a abrir", function()
  local d = Co.Datos()
  Co.Catalogo()
  -- (la cuenta del banco trae sus textos cambiados: 4 000 precios como los de la cuenta de verdad)
  local r, ayer = { p = {}, h = {}, b = {} }, 1797638569
  for i = 1, 4000 do
    local precio = 37 + (i * 7919) % 45000
    local fecha = i % 9 == 0 and ayer - (i % 13) * 86400 - i or ayer
    r.p[1000 + i * 3 + i % 2] = Co.EscribirPrecio(precio, fecha, 1 + i % 400, i % 50 == 0 and 2 or 1, 1 + (i * 131) % 16383, i % 11 ~= 0 and precio + (i * 37) % 900 - 400 or nil)
    if i % 17 == 0 then r.h[1000 + i * 3 + i % 2] = "20797:200,+1:90,+1:113,+4:105" end
    if i % 57 == 0 then r.b[1000 + i * 3 + i % 2] = "1100:9,1136:48,1154:20" end
  end
  d.reinos = { [Co.ClaveReino()] = r }
  antes = copia(d.reinos)
  local n, enteros = cuenta(reinoCon(antes, "p").p), pesa(d.reinos)
  FIRE_EVENT("PLAYER_LOGOUT")
  local crudo = N.Datos("comercio")
  local r = reinoCon(crudo.reinos, "p")
  print(format("MEDIDA 23: %d precios; los reinos pesan %d bytes al salir (abiertos, %d)", n, pesa(crudo.reinos), enteros))
  REVISA(n == 4000, "no son los 4 000 precios: " .. n)
  REVISA(type(r.ps2) == "string" and #r.ps < 100 and r.p == nil, "al salir, los precios quedaron abiertos en miles de renglones")
  REVISA(pesa(crudo.reinos) <= enteros * 0.55, "lo guardado no bajó a casi la mitad")
end)
PASO("B. al volver a entrar, precio por precio, lo mismo", function()
  local d = Co.Datos()
  local que = distinto(antes, d.reinos, "reinos")
  REVISA(que == nil, "algo cambió al ir y volver: " .. tostring(que))
  if not Co.CerrarPrecios then REVISA(false, "no está el formato corto") return end
  -- lo que guardó la 1.8.7 (texto de antes) se abre y se cierra ya corto
  local x = { reinos = { ["Uno-Horde"] = { ps = "100=250,1797638569,3,1;205=9,1797638500,12,2,5;90=7,1797638569,1,1,3057,4;" } } }
  Co.AbrirDatos(x)
  REVISA(x.reinos["Uno-Horde"].p and x.reinos["Uno-Horde"].p[205] == "9,1797638500,12,2,5", "no abrió el texto de la 1.8.7")
  local raros = { [1] = "0,0,0,1", [2] = "1,1797638569,0,2,0,0", [40000] = "2147483647,1,2147483647,1,16383,1", [40001] = "5,1797638569,1,1,1,99999999" }
  local s, otra = Co.CerrarPrecios(raros), {}
  REVISA(type(s) == "string" and s:sub(1, 2) == "2;", "no cerró los precios de los extremos")
  if s then Co.AbrirPrecios(s, otra) end
  REVISA(distinto(raros, otra, "p") == nil, "un precio de los extremos cambió: " .. tostring(distinto(raros, otra, "p")))
  for _, malo in ipairs({ "5,9000000000,1,1", "007,1,1,1", "5,1,,2", "5,1" }) do
    REVISA(Co.CerrarPrecios({ [1] = "1,1,1,1", [2] = malo }) == nil, "«" .. malo .. "» no cabe en el formato y lo aceptó")
  end
  Co.AbrirDatos(d)
end)
PASO("C. la copia de la limpieza: se comprime, vuelve y vence", function()
  local Li = NS_OF("Alfa_Comodidades").Limpieza
  local arch = N.ArchivoRespaldos()
  local base = N.BaseAjustes()
  local function nueva()
    base.names, base.gearScaleSeq = nil, nil
    arch.limpieza = { t = time(), hasta = time() + 14 * 86400, v = "1.7.7", cuenta = { names = { "uno", "dos" }, gearScaleSeq = 7 }, pj = {},
      nucleo = { ["lya.historias"] = { q = { [90001] = { t = "Había una vez" } } } } }
    return arch.limpieza
  end
  if not Li.Cerrar then REVISA(false, "la copia se guarda entera") return end
  local verdad = rawget(_G, "C_EncodingUtil")
  C_EncodingUtil = nil
  nueva()
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(arch.limpieza.z == nil and arch.limpieza.cuenta.gearScaleSeq == 7, "sin el compresor del juego, la copia cambió")
  C_EncodingUtil = compresor()
  rompe = true
  REVISA(Li.Cerrar() == false and arch.limpieza.cuenta.gearScaleSeq == 7, "comprimió algo que no vuelve idéntico")
  rompe = false
  local r = nueva()
  FIRE_EVENT("PLAYER_LOGOUT")
  REVISA(type(r.z) == "string" and r.cuenta == nil and r.nucleo == nil and r.hasta, "al salir no quedó comprimida")
  -- otra parte de Alfa copia algo más sin saber que está comprimida (Historias, Manada)
  r.nucleo = { ["lya.historias"] = "nueva", otra = { 1 } }
  REVISA(Li.Cerrar() and r.nucleo == nil, "no juntó lo nuevo con lo comprimido")
  REVISA(Li.HayQueVolver(), "comprimida, ya no sabe que hay algo que volver")
  REVISA(r.nucleo.otra[1] == 1 and type(r.nucleo["lya.historias"]) == "table", "lo copiado primero se perdió")
  Li.Cerrar()
  REVISA(Li.Volver() == 2 and base.names[2] == "dos" and base.gearScaleSeq == 7, "«/alfa limpieza volver» no la regresó")
  Li.Cerrar()
  arch.limpieza.hasta = time() - 1
  REVISA(Li.Caducar() and arch.limpieza == nil, "a los 14 días ya no se borra")
  base.names, base.gearScaleSeq = nil, nil
  -- la copia de tus datos
  AlfaNucleoDB.candado = { prueba = { 6948 } }
  N.RespaldarDatos(true)
  N.AlSalirRespaldos()
  REVISA(type(arch.datos.z) == "string" and arch.datos.datos == nil, "la copia de tus datos no se comprimió")
  AlfaNucleoDB.candado = nil
  REVISA(N.RestaurarDatos() >= 1 and AlfaNucleoDB.candado.prueba[1] == 6948, "«Restaurar» no regresó tus datos")
  REVISA(select(2, N.RespaldarDatos()) == "igual", "la misma copia se volvió a hacer")
  C_EncodingUtil = verdad
end)
PRUEBA_FIN()
