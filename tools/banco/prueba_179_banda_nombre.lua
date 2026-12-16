-- Prueba de la 1.7.9: el ícono de rol ya no pisa el nombre en los cuadros de tu grupo y tu banda.
--
-- El ícono va arriba a la izquierda (3 a 14 px) y el nombre empezaba en el 4. En 72x26, 84x32 y 84x60, con rol, sin
-- rol, con el rol secreto, con % de vida y caído: el renglón del nombre y el ícono a la vista nunca se tocan.
-- Con el % prendido, en un marco chico va solo el número, y nada con la vida llena: los nombres caben.
PRUEBA_AREA("1.7.9 banda: nombre")
dofile("tools/banco/banda179.lua")
local R = B179
R.Entrar()
local N, Cu = AlfaNucleo, R.Cu
local function caja(x) local l, b, w, h = x:GetRect() return l, b, w, h end
local function seTocan(c)
  if not c.rol:IsShown() or (c.rol:GetAlpha() or 1) == 0 then return false end
  local l, b, w, h = caja(c.rol)
  local nl, nb, nw, nh = caja(c.nombre)
  return l and nl and l < nl + nw - 0.1 and nl < l + w - 0.1 and b < nb + nh and nb < b + h
end
local function revisar(momento, minimo)
  local n, conIcono = 0, 0
  for _, x in ipairs(R.Visibles()) do
    local c = x.b.cuerpo
    n = n + 1
    if c.rol:IsShown() and c.rol:GetAlpha() > 0 then conIcono = conIcono + 1 end
    REVISA(not seTocan(c), ("%s: el ícono pisa el nombre de «%s»"):format(momento, tostring(x.b.unidad)))
    REVISA(c.nombre:GetWidth() >= minimo, ("%s: al nombre de «%s» le quedan %.0f px"):format(momento, tostring(x.b.unidad), c.nombre:GetWidth()))
    local l, _, w = caja(x.b)
    local nl, _, nw = caja(c.nombre)
    REVISA(nl >= l and nl + nw <= l + w + 0.1, momento .. ": el nombre se sale del cuadro")
  end
  REVISA(n == 10, momento .. ": se ven " .. n .. " cuadros")
  return conIcono
end
local function medida(w, h) N.Set("curacion", "ancho", w) N.Set("curacion", "alto", h) TIEMPO(1) end

PASO("con rol, en los tres tamaños", function()
  R.Banda(R.Gente(10))
  for _, t in ipairs({ { 72, 26, 50 }, { 84, 32, 50 }, { 84, 60, 50 } }) do
    medida(t[1], t[2])
    REVISA(revisar(t[1] .. "x" .. t[2], t[3]) == 10, "no salieron los diez íconos en " .. t[1] .. "x" .. t[2])
  end
end)

PASO("sin rol, el nombre recupera todo su lugar", function()
  local lista = {}
  for i = 1, 10 do lista[i] = { "Lobo" .. i, "PRIEST", grupo = math.ceil(i / 5) } end
  R.Banda(lista)
  medida(72, 26)
  REVISA(revisar("72x26 sin rol", 64) == 0, "un sacerdote sin rol lleva ícono")
  medida(84, 32)
  revisar("84x32 sin rol", 76)
end)

-- (el banco no trae la curva del juego ni UnitHealthPercent: sin esto el % nunca sale)
local secretaVida = false
local function conCurva()
  C_CurveUtil = C_CurveUtil or {}
  C_CurveUtil.CreateCurve = function()
    local c = { p = {} }
    function c:AddPoint(x, y) self.p[#self.p + 1] = { x, y } end
    return c
  end
  UnitHealthPercent = function(u, _, c)
    local p = UnitHealth(u) / UnitHealthMax(u) * (c and 100 or 1)
    if secretaVida then return SECRETO(p) end
    return p
  end
  Cu.ArmarPorcentaje(1)
end

PASO("con % de vida y con alguien caído", function()
  conCurva()
  R.Banda(R.Gente(10))
  N.Set("curacion", "porcentaje", true)
  medida(72, 26)
  revisar("72x26, vida llena", 50)
  for _, x in ipairs(R.Visibles()) do REVISA(not x.b.cuerpo.estado:IsShown(), "con la vida llena dice " .. tostring(x.b.cuerpo.estado:GetText())) end
  for i, m in ipairs(R.B.miembros) do m.vida = 35 + i FIRE_EVENT("UNIT_HEALTH", R.B:Unidades()[i]) end
  revisar("72x26 con %", 42)
  for _, x in ipairs(R.Visibles()) do
    local e = x.b.cuerpo.estado
    REVISA(e:IsShown() and tostring(e:GetText()):match("^%d%d$"), "en uno chico no dice su número: " .. tostring(e:GetText()))
    REVISA(e:GetUnboundedStringWidth() <= e:GetWidth() + 0.5, "el número no cabe")
  end
  -- (el juego sí pinta un número secreto; el banco no sabe: se lo damos hecho, y su ancho también es secreto)
  secretaVida = true
  for _, x in ipairs(R.Visibles()) do
    local e = x.b.cuerpo.estado
    local pinta, mide = e.SetFormattedText, e.GetUnboundedStringWidth
    e.SetFormattedText = function(self, f, p) if not issecretvalue(p) then return pinta(self, f, p) end self:SetText(f == "%.0f" and "77" or "77%") end
    e.GetUnboundedStringWidth = function(self) if secretaVida then return SECRETO(20) end return mide(self) end
  end
  for _, u in ipairs(R.B:Unidades()) do FIRE_EVENT("UNIT_HEALTH", u) end
  revisar("72x26 con la vida secreta", 36)
  REVISA(R.Visibles()[1].b.cuerpo.estado:IsShown(), "con la vida secreta el % que prendiste no sale")
  secretaVida = false
  medida(84, 32)
  for _, x in ipairs(R.Visibles()) do REVISA(tostring(x.b.cuerpo.estado:GetText()):match("^%d%d%%$"), "en uno alto cambió el %: " .. tostring(x.b.cuerpo.estado:GetText())) end
  medida(72, 26)
  local u = R.B:Unidad("Lobo04")
  R.B.miembros[4].vida = 0
  FIRE_EVENT("UNIT_HEALTH", u)
  local c
  for _, x in ipairs(R.Visibles()) do if x.unidad == u then c = x.b.cuerpo end end
  REVISA(c.estado:IsShown() and c.estado:GetText() == "Muerto", "no dice Muerto: " .. tostring(c.estado:GetText()))
  REVISA(c.caido:IsShown() and c.estado:GetAlpha() == 0 and c.rol:GetAlpha() == 0, "caído, en un marco chico no va su calavera")
  REVISA(c.nombre:GetWidth() >= 50, "caído, a su nombre le quedan " .. c.nombre:GetWidth() .. " px")
  revisar("72x26 con un caído", 42)
  medida(120, 26)
  REVISA(not c.caido:IsShown() and c.estado:GetAlpha() == 1, "donde cabe, ya no dice «Muerto»")
  medida(84, 32)
  REVISA(not c.caido:IsShown() and c.estado:GetAlpha() == 1, "en uno alto ya no dice «Muerto»")
  medida(72, 26)
  R.B.miembros[4].vida = 100
  FIRE_EVENT("UNIT_HEALTH", u)
  REVISA(c.rol:GetAlpha() == 1 and not c.caido:IsShown() and c.estado:GetAlpha() == 1, "al levantarse no volvió su ícono")
  N.Set("curacion", "porcentaje", false)
end)

PASO("«Ver con 40» con el %: los nombres caben", function()
  R.Banda(nil)
  N.Set("curacion", "porcentaje", true)
  Cu.Tamanos.PonerAcomodo("rol")
  Cu.Prueba(40)
  local cortos, n = {}, 0
  for _, f in ipairs({ Cu.ancla:GetChildren() }) do
    for _, x in ipairs({ f:GetChildren() }) do
      if x.alfaEjemplo and x:IsShown() then
        n = n + 1
        local t = x.cuerpo.nombre
        if t:GetUnboundedStringWidth() > t:GetWidth() + 0.5 then cortos[#cortos + 1] = ("%s %.0f/%.0f"):format(t:GetText(), t:GetUnboundedStringWidth(), t:GetWidth()) end
      end
    end
  end
  print("MEDIDA nombres que no caben con %:", #cortos, table.concat(cortos, ", "))
  REVISA(n == 40, "se ven " .. n)
  REVISA(#cortos <= 8, #cortos .. " de 40 nombres no caben")
  Cu.Prueba(nil)
  N.Set("curacion", "porcentaje", false)
end)

PASO("con el rol secreto se aparta el lugar sin preguntar cuál es", function()
  R.Banda(R.Gente(10))
  UnitFrameUtil = { UpdateUnitFrameRoleIcon = function(f) f.roleIcon:SetSize(11, 11) f.roleIcon:Show() end }
  R.rolSecreto = true
  FIRE_EVENT("PLAYER_ROLES_ASSIGNED")
  medida(72, 26)
  REVISA(revisar("72x26 con rol secreto", 50) == 10, "con el rol secreto no salió el ícono del juego")
  medida(84, 32)
  revisar("84x32 con rol secreto", 50)
  R.rolSecreto = false
end)

PRUEBA_FIN()
