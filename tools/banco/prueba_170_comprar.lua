-- banco: BANCO_FIEL=1
-- Prueba de la 1.7.0 (E9): «¿Qué compro?», una sola lista.
--
-- Antes, lo que te convenía comprar estaba en tres lugares: las gangas en la barra de la subasta, lo
-- barato de un comerciante en un aviso que se iba, y lo que te falta, en tu lista. Aquí:
--   1. Las tres cosas en una lista, lo que más te deja primero.
--   2. «Comprar o juntar»: con tu oro por hora medido, lo que tardas en juntarlo contra lo que cuesta.
--   3. Si lo vende un comerciante más barato que la subasta, lo dice.
--   4. Sin precio ni lugar, lo dice (nada inventado). Lo del comerciante se olvida a las 2 horas.
--   5. En «Vender y subastar» sale como su primera sección.
PRUEBA_AREA("1.7.0 qué compro")
JUGADOR_TOXIC()
PRUEBA_ENTRAR()
local N = AlfaNucleo
if N.Entrando then N.Entrando = function() return false end end
AlfaDatos.Cargar()
local CoM = NS_OF("Alfa_Comercio")
local Co = CoM.Comprar
if not REVISA(Co and type(Co.Lista) == "function", "no hay una sola lista de qué comprar (Comprar)") then return PRUEBA_FIN() end
local function info(x)
  local id = type(x) == "number" and x or tonumber(tostring(x):match("item:(%d+)") or tostring(x):match("^(%d+)$"))
  if not id then return nil end
  return "Cosa " .. id, "|cffffffff|Hitem:" .. id .. "::::::::|h[Cosa " .. id .. "]|h|r", 1, 30, 1, "Varios", "Varios", 20, "", 134400, 10, 7, 0, 0
end
C_Item.GetItemInfo, GetItemInfo = info, info
N.Cliente.NombreObjeto = function(id) return (info(id)) end
local r = CoM.Reino()
local function precio(id, cobre)
  r.p[id], r.h[id] = nil, nil
  if cobre then CoM.Anotar(id, cobre, 30, 1) end
end
local hora, trabajo, clase, fila
local function con(fn)
  CON(AlfaRuta, { Juntar = function(id, n) if not trabajo then return nil end return trabajo, clase, fila end }, function()
    CON(CoM.OroHora, { Datos = function() return hora and { porHora = hora } or nil end }, fn)
  end)
  Co.Olvidar()
end
local HIERRO, HILO, RARO = 3575, 2321, 999999

PASO("comprar o juntar, con tu oro por hora", function()
  precio(HIERRO, 1000) -- 10 lingotes: 1 de oro
  hora, trabajo, clase = 60000, 1500, "recolectar" -- 6 oro/hora medidos; 25 min de trabajo = 2.5 oro
  con(function()
    local x = Co.ComprarOJuntar(HIERRO, 10)
    print("PRUEBA: " .. tostring(x.texto))
    REVISA(x.decision == "comprar", "25 min de trabajo (2.5 o) contra 1 o: debía decir que lo compres, dice " .. tostring(x.decision))
    REVISA(x.texto:find("25 min", 1, true) and x.texto:find("cómpralo", 1, true), "el texto no lo explica: " .. x.texto)
    REVISA(x.medido == true, "no usa tu oro por hora medido")
  end)
  hora = 6000 -- 60 de plata por hora: 25 min = 25 de plata
  con(function()
    local x = Co.ComprarOJuntar(HIERRO, 10)
    REVISA(x.decision == "juntar" and x.texto:find("júntalo", 1, true), "25 min (25 p) contra 1 o: debía decir que lo juntes, dice " .. tostring(x.texto))
  end)
end)

PASO("si lo vende un comerciante, lo dice", function()
  precio(HILO, 300)
  hora, trabajo, clase, fila = 60000, 240, "vende", { precio = 100 }
  con(function()
    local x = Co.ComprarOJuntar(HILO, 5)
    print("PRUEBA: " .. tostring(x.texto))
    REVISA(x.decision == "vende" and x.texto:find("comerciante", 1, true), "no dice que lo vende un comerciante: " .. tostring(x.texto))
  end)
  precio(HILO, 40)
  con(function()
    REVISA(Co.ComprarOJuntar(HILO, 5).decision == "comprar", "con la subasta más barata que el comerciante, debía decir la subasta")
  end)
  hora, trabajo, clase, fila = nil, nil, nil, nil
  con(function()
    local x = Co.ComprarOJuntar(RARO, 1)
    REVISA(x.decision == nil and x.texto:find("Aún no sé", 1, true), "sin precio ni lugar, dice: " .. tostring(x.texto))
  end)
end)

PASO("una sola lista: gangas, comerciantes y lo que te falta", function()
  precio(HIERRO, 1000) precio(HILO, 300)
  hora, trabajo, clase = 60000, 1500, "recolectar"
  CON(CoM, {
    Gangas = function() return { { id = 4306, tipo = "barato", precio = 100, normal = 400, ganancia = 30000, propio = true } } end,
    Buscados = function() return { [HIERRO] = 10 } end,
  }, function()
    con(function()
      Co.AnotarComerciante("npc-7", { { i = 1, id = HILO, nombre = "Hilo fino", precio = 10, vale = 285, gana = 275, cuantos = 20 } })
      local l = Co.Lista()
      local por = {}
      for _, e in ipairs(l) do por[e.fuente] = e print("PRUEBA: [" .. e.fuente .. "] " .. e.titulo .. ": " .. tostring(e.texto)) end
      REVISA(#l == 3 and por.ganga and por.reventa and por.buscado, "no están las tres fuentes en la lista (" .. #l .. ")")
      for i = 2, #l do REVISA(l[i - 1].gana >= l[i].gana, "lo que más deja no va primero") end
      REVISA(Co.Cuantas(l) == 3, "para la portada cuenta " .. Co.Cuantas(l) .. " de 3")
      -- en la página, la primera sección (con la lista puesta)
      N.Emitir("SHOW_OPTIONS", "comercio")
      RUN_TIMERS(3)
      local visto, arriba, llevas
      for _, f in ipairs(ALL_FRAMES()) do
        local t = f.Titulo and f.Titulo.GetText and f.IsVisible and f:IsVisible() and f.Titulo:GetText()
        if t == "¿Qué compro?" then visto, arriba = true, f:GetTop() end
        if t == "Lo que llevas" then llevas = f:GetTop() end
      end
      REVISA(visto, "en «Vender y subastar» no está «¿Qué compro?»")
      if arriba and llevas then REVISA(arriba > llevas, "«¿Qué compro?» no va antes de «Lo que llevas»") end
      SNAPSHOTS = SNAPSHOTS or {}
      local entries, a, b, w, h = DUMP(N.Ventana.frame)
      SNAPSHOTS["170-comprar"] = { entries = entries, l = a, b = b, w = w, h = h }
    end)
  end)
end)

PASO("lo barato de un comerciante se olvida a las 2 horas", function()
  CON(CoM, { Gangas = function() return {} end, Buscados = function() return {} end }, function()
    local t = GetTime()
    CON(_G, { GetTime = function() return t end }, function()
      Co.Olvidar()
      Co.AnotarComerciante("npc-7", { { i = 1, id = HILO, nombre = "Hilo fino", precio = 10, vale = 285, gana = 275, cuantos = 20 } })
      REVISA(#Co.Lista() == 1, "lo del comerciante no salió")
      t = t + 7201
      REVISA(#Co.Lista() == 0, "a las 2 horas sigue saliendo lo del comerciante")
      Co.AnotarComerciante("npc-7", { { i = 1, id = HILO, precio = 10, vale = 285, gana = 275, cuantos = 20 } })
      Co.AnotarComerciante("npc-7", {})
      REVISA(#Co.Lista() == 0, "el comerciante ya no lo vende y sigue saliendo")
    end)
  end)
end)

PRUEBA_FIN()
