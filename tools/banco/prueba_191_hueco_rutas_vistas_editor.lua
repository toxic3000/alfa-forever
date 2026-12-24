-- banco: BANCO_FIEL=1
-- Prueba de la 1.9.1 (huecos): el editor de un plan, hecho a clics. Ninguna escena guardaba una meta desde sus formularios.
--   E1  «Agregar una meta» → su clase → escribir → «Guardar»: oro, nivel, nota, profesión y lugar (servicio y aquí) quedan bien
--   E2  un formulario a medias no guarda: dice qué falta y te deja ahí
--   E3  buscar un objeto y una misión por su nombre, elegir el renglón y guardar
--   E4  los renglones: subir, bajar, marcar, cambiar (llega con lo tuyo escrito) y quitar
--   E5  el pie: seguir y dejar, empezar de nuevo, duplicar (una copia aparte) y borrar con su pregunta
dofile("tools/banco/ruta170.lua")
R170.nivel = 38
PRUEBA_AREA("1.9.1 editor de planes")
-- (los nombres los da el juego: aquí, ya vistos)
FIEL_NOMBRES = { [2840] = "Barra de cobre" }
FIEL_OBJETOS_TODOS_LISTOS(true)
local N = R170.Entrar()
local K, Ru = N.Kit, R170.Ru
local Pl, VP = Ru.Planes, Ru.VistaPlanes
AlfaDatos.CargarObjetos()

local function dentro(f, raiz)
  while f do if f == raiz then return true end f = f:GetParent() end
  return false
end
local function V() return rawget(_G, "AlfaPlanEditor") end
local function boton(texto, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    local t = rawget(f, "Texto")
    if rawget(f, "_kind") == "Button" and not rawget(f, "alfaTarjeta") and type(t) == "table" and t.GetText and t:GetText() == texto
      and f:IsVisible() and dentro(f, raiz or V()) then return f end
  end
end
local function clic(b, que)
  if not REVISA(b, "no está a la vista «" .. tostring(que) .. "»") then return false end
  FIRE(b, "OnClick", "LeftButton")
  RUN_TIMERS(2)
  return true
end
local function toca(texto, raiz) return clic(boton(texto, raiz), texto) end
local function tarjeta(titulo)
  for _, f in ipairs(ALL_FRAMES()) do
    local d = rawget(f, "alfaTarjeta") and rawget(f, "alfaDatos")
    if d and d.titulo == titulo and f:IsVisible() and dentro(f, V()) then return f end
  end
end
local function seVe(trozo, raiz)
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "FontString" and type(rawget(f, "_text")) == "string" and f._text:find(trozo, 1, true)
      and f:IsVisible() and dentro(f, raiz or V()) then return f._text end
  end
end
-- Los campos a la vista del editor, de arriba abajo (como se crearon).
local function campos()
  local out = {}
  for _, f in ipairs(ALL_FRAMES()) do
    if rawget(f, "_kind") == "EditBox" and f:IsVisible() and dentro(f, V()) then out[#out + 1] = f end
  end
  return out
end
local function escribe(i, t) local c = campos()[i] if REVISA(c, "no hay campo " .. i) then c:SetText(t) RUN_TIMERS(2) end end
local function nueva(clase)
  toca("Agregar una meta")
  return clic(tarjeta(Pl.NOMBRE[clase]), Pl.NOMBRE[clase])
end
local function fila(i) local f = VP._filas[i] return f and f:IsShown() and f or nil end
local function titulos()
  local t = {}
  for i = 1, 20 do local f = fila(i) if f then t[#t + 1] = f.Titulo:GetText() end end
  return table.concat(t, " | ")
end

local id
local function pl() return Pl.De(id) end

PASO("E1: cada formulario guarda lo que escribiste", function()
  local p = VP.Nuevo()
  id = p.id
  RUN_TIMERS(2)
  REVISA(tarjeta(Pl.NOMBRE.oro), "«Nuevo plan» no te lleva a elegir la clase de meta")
  toca("Atrás")
  REVISA(seVe("Tu plan no tiene metas todavía"), "un plan vacío no lo dice")
  nueva("oro") escribe(1, "25") toca("Guardar")
  REVISA(#pl().metas == 1 and pl().metas[1].cobre == 250000, "25 de oro no quedó en 250000 de cobre")
  nueva("nivel")
  REVISA(campos()[1] and campos()[1]:GetText() == "39", "el nivel no propone el que sigue del tuyo (39)")
  escribe(1, "42") toca("Guardar")
  REVISA(pl().metas[2] and pl().metas[2].nivel == 42, "no guardó el nivel 42")
  nueva("nota") escribe(1, "  Comprar flechas  ") toca("Guardar")
  REVISA(pl().metas[3] and pl().metas[3].texto == "Comprar flechas", "la nota no quedó limpia")
  nueva("prof") escribe(1, "150") toca("Guardar")
  local m = pl().metas[4]
  REVISA(m and m.tipo == "prof" and m.nivel == 150 and type(m.linea) == "number", "no guardó la profesión a 150")
  nueva("lugar") toca("Guardar")
  m = pl().metas[5]
  REVISA(m and m.modo == "servicio" and type(m.servicio) == "string", "no guardó el servicio elegido")
  nueva("lugar") toca("Aquí")
  REVISA(seVe("Se guarda este punto"), "«Aquí» no dice qué punto guarda")
  escribe(1, "Mi campamento") toca("Guardar")
  m = pl().metas[6]
  REVISA(m and m.modo == "punto" and m.mapa == 1417 and math.abs(m.x - 50.6) < 0.2 and math.abs(m.y - 45) < 0.2 and m.nombre == "Mi campamento",
    "«Aquí» no guardó donde estás: " .. tostring(m and m.mapa) .. " " .. tostring(m and m.x))
  print("   " .. titulos())
  REVISA(titulos():find("^Juntar .-25") and titulos():find("Llegar a nivel 42", 1, true) and titulos():find("Mi campamento", 1, true), "la lista no enseña lo guardado: " .. titulos())
end)

PASO("E2: a medias no guarda y dice qué falta", function()
  local n = #pl().metas
  for _, c in ipairs({ { "oro", "Escribe cuánto oro (1 o más)." }, { "nota", "Escribe tu nota." }, { "objeto", "Busca y elige un objeto." }, { "mision", "Busca y elige una misión." } }) do
    nueva(c[1])
    toca("Guardar")
    REVISA(seVe(c[2]), c[1] .. ": no dice «" .. c[2] .. "»")
    REVISA(boton("Guardar"), c[1] .. ": te sacó del formulario")
    toca("Atrás") toca("Atrás")
  end
  REVISA(#pl().metas == n, "guardó una meta a medias")
end)

local function buscaYElige(clase, texto, esperado)
  nueva(clase)
  escribe(1, texto)
  local f
  -- (la primera búsqueda arma el catálogo: se vuelve a escribir hasta que está)
  for _ = 1, 40 do
    R170.Correr()
    for _, x in ipairs(ALL_FRAMES()) do
      local d = rawget(x, "alfaDato")
      if type(d) == "table" and d.titulo == esperado and x:IsVisible() and dentro(x, V()) then f = x break end
    end
    if f then break end
    escribe(1, texto)
  end
  if not REVISA(f, "buscar «" .. texto .. "» no enseña «" .. esperado .. "»: " .. tostring(seVe("Buscando") or seVe("Nada con") or "?")) then return end
  local d = f.alfaDato
  clic(f, esperado)
  REVISA(seVe("Elegiste: " .. esperado), "el clic en el renglón no lo elige")
  return d.id
end

PASO("E3: buscar por nombre, elegir y guardar", function()
  local n = #pl().metas
  local item = buscaYElige("objeto", "barra de cobre", "Barra de cobre")
  if item then
    escribe(2, "12")
    toca("Guardar")
    local m = pl().metas[n + 1]
    REVISA(m and m.item == item and m.cantidad == 12, "no guardó 12 barras de cobre")
  else toca("Atrás") toca("Atrás") end
  n = #pl().metas
  local t = AlfaDatos.TituloMision and AlfaDatos.TituloMision(322) or "Brazo bendito"
  local q = buscaYElige("mision", t, t)
  if q then
    toca("Completarla") toca("Guardar")
    local m = pl().metas[n + 1]
    REVISA(m and m.quest == q and m.verbo == "complete", "no guardó completar la misión")
  else toca("Atrás") toca("Atrás") end
end)

PASO("E4: los renglones ordenan, marcan, cambian y quitan", function()
  local m = pl().metas
  local a, b = m[1].uid, m[2].uid
  clic(fila(1).Bajar, "Bajar")
  REVISA(pl().metas[1].uid == b and pl().metas[2].uid == a and fila(1).Titulo:GetText() == "Llegar a nivel 42", "«Bajar» no la bajó")
  REVISA(not fila(1).Subir:IsEnabled() and fila(2).Subir:IsEnabled(), "la primera deja subir")
  clic(fila(2).Subir, "Subir")
  REVISA(pl().metas[1].uid == a, "«Subir» no la subió")
  clic(fila(3).Hecha, "Hecha")
  REVISA(Pl.EstaHecha(pl(), pl().metas[3]) and fila(3).Sub:GetText() == "Hecha", "marcar la nota no se ve")
  clic(fila(3).Hecha, "Hecha")
  REVISA(not Pl.EstaHecha(pl(), pl().metas[3]), "otro clic no la desmarca")
  clic(fila(2), "el renglón")
  REVISA(campos()[1] and campos()[1]:GetText() == "42", "el formulario no llega con lo que tenías")
  escribe(1, "45") toca("Guardar")
  REVISA(pl().metas[2].nivel == 45 and pl().metas[2].uid == b and fila(2).Titulo:GetText() == "Llegar a nivel 45", "cambiar la meta no la cambió en su lugar")
  local n = #pl().metas
  clic(fila(2).Quitar, "Quitar")
  REVISA(#pl().metas == n - 1 and pl().metas[2].uid ~= b, "«Quitar» no la quitó")
  REVISA(Pl.DeshacerQuitar() and pl().metas[2].uid == b, "no volvió a su lugar")
end)

PASO("E5: el pie sigue, reinicia, duplica y borra", function()
  RUN_TIMERS(2)
  toca("Seguir este plan")
  REVISA(Pl.Activo() and Pl.Activo().id == id, "no quedó seguido")
  VP.Abrir(id) -- (seguir quita las ventanas de en medio)
  RUN_TIMERS(2)
  toca("Dejar de seguirlo")
  REVISA(Pl.Activo() == nil and boton("Seguir este plan"), "no lo dejó de seguir")
  Pl.MarcarHecha(pl(), pl().metas[3], true)
  toca("Empezar de nuevo")
  REVISA(not Pl.EstaHecha(pl(), pl().metas[3]), "«Empezar de nuevo» no desmarcó")
  -- el nombre, con Enter
  local c = campos()[1]
  c:SetFocus() c:SetText("Mi semana") FIRE(c, "OnEnterPressed") RUN_TIMERS(1)
  REVISA(pl().nombre == "Mi semana", "Enter no le puso el nombre")
  local n, antes = #Pl.Lista(), #pl().metas
  toca("Duplicar")
  local copia
  for _, x in ipairs(Pl.Lista()) do if x.nombre == "Mi semana (copia)" then copia = x end end
  if REVISA(copia and #Pl.Lista() == n + 1 and #copia.metas == antes and VP.Mostrando(copia.id), "no abrió una copia entera") then
    clic(fila(1).Quitar, "Quitar")
    REVISA(#copia.metas == antes - 1 and #pl().metas == antes, "tocar la copia cambió el original")
    toca("Borrar")
    REVISA(K.DialogoAbierto() and Pl.De(copia.id), "borra sin preguntar")
    toca("Cancelar", UIParent)
    REVISA(Pl.De(copia.id) and VP.Mostrando(copia.id), "cancelar la borró")
    toca("Borrar")
    local b
    for _, f in ipairs(ALL_FRAMES()) do
      local t = rawget(f, "Texto")
      if rawget(f, "_kind") == "Button" and type(t) == "table" and t.GetText and t:GetText() == "Borrar" and f:IsVisible() and not dentro(f, V()) then b = f end
    end
    clic(b, "Borrar (la pregunta)")
    REVISA(not Pl.De(copia.id) and not V():IsShown() and pl(), "no borró la copia o dejó el editor abierto")
  end
end)

PASO("el ratón sigue siendo del jugador", function() TIEMPO(5) RATON_LIMPIO("al final") end)
PRUEBA_FIN()
