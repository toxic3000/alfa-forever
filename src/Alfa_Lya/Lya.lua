-- Alfa - Lya: la loba en pantalla y su globo (toxic3000 / La Jauría). GPL-3.0.
--
-- Lya es una loba negra de perfil, con su pañoleta verde de Alfa. 1.8.0: en
-- ilustración lisa (tools/lya_hd.py --juego, sobre las poses de
-- tools/lya_cuerpo.py): dos hojas de 1024 x 1024 con 61 cuadros de 120 x 108
-- texeles (el doble de detalle que el dibujo de 60 x 54 de antes; cada cuadro
-- empieza cada 128 texeles, con margen vacío para el filtro), una con el pelaje,
-- la pañoleta y la salchicha (Media/lya-cuerpo) y otra en blanco con su
-- contorno y sus adornos (Media/lya-cuerpo-borde), que se tiñe con el acento del
-- estilo (el oro en Clásico WoW) para que se lea sobre fondos oscuros. Cada cuadro se
-- elige con SetTexCoord (y se voltea igual): mira siempre hacia el centro de
-- la pantalla. Su marco (tools/lya_marco.py): una sombra ovalada bajo las
-- patas, que va con ella, y en el suelo, en su lugar, una elipse fina del
-- color del acento con el rombo de Alfa que respira despacio. Sin cuadro de
-- fondo. Es un marco chico que se arrastra y recuerda su lugar (lya.pos;
-- lya.bloqueado lo fija); lya.tamano (64) es la escala: a 64, cada pixel del
-- dibujo de antes mide 1 px (ella, unos 57 x 50 parada; el mismo tamaño que
-- antes en cada valor), con filtro LINEAR: lisa a cualquier tamaño (con NEAREST,
-- 12 de los 13 tamaños daban pixeles disparejos). Todo se repinta solo al
-- cambiar de estilo (K.Pintar).
--
-- Vida (nada en OnUpdate): una tarea del reloj de Alfa (N.Ticker, de 1 a 10
-- cuadros por segundo según la pose) pasa los cuadros, y solo corre con Lya a
-- la vista y fuera de combate. Poses:
--   quieta (respira y mueve la cola), atenta (las orejas paradas, la cola
--   rápida), sentada, pedir (sentada, la manita arriba, la lengua y una
--   salchicha; al final, con las dos manos), correr (un galope de 6 tiempos;
--   va y vuelve hacia el centro y regresa a su lugar; nunca
--   cambia su lugar guardado), cola (se busca la cola dando vueltas), dormir
--   (enroscada, con sus "z"), aullar, saltar y estirarse (la reverencia y un
--   bostezo). 1.8.0: feliz (la cola que se menea y la lengua), triste (sentada,
--   las orejas caídas), comer (la salchicha del suelo, una vez) y olfatear (la
--   nariz al suelo). 1.8.1: bostezo (sentada, cuando llevas un rato quieto:
--   Cerebro.lua) y rascarse (detrás de la oreja, entre globos), cada una como
--   mucho una vez cada 10 min (CADA_TANTO). Parpadea con otro temporizador al
--   azar. En combate se queda quieta y tenue; oculta, todo se detiene.
--
-- 1.8.0: el globo lleva una colita (Media/lya-colita y su borde, de
-- tools/lya_hd.py) que sale de su borde de abajo hacia la cabeza de Lya y se
-- voltea con ella; con el globo debajo o en Clásico WoW no sale.
--
-- El globo: una caja del Kit junto a su cabeza, "Lya: texto" en hasta 3 líneas
-- y hasta dos botones; se va solo a los 8 s (12 con botones, no con el ratón
-- encima), con su X o al hacer clic en un botón.
--
--   M.UI.Aplicar()               mostrar u ocultar según los ajustes y la bienvenida
--   M.UI.Hablar(c)               c = { texto, acciones = { { texto, fn }, ... }, cara, salto, aullar, segundos, pose }
--   M.UI.Callar()  M.UI.Hablando()  M.UI.Visible()  M.UI.Frame()
--   M.UI.Actual()                1.3.1: lo que dice ahora (la c de Hablar), o nil
--   M.UI.Llegando()              1.3.1: si viene corriendo a su lugar (la llegada)
--   M.UI.Dormir(si)  M.UI.Dormida()  M.UI.Saltar()  M.UI.Aullar()  M.UI.Combate(si)
--   M.UI.Gesto()                 un gesto sin palabras (un saltito, ponerse atenta)
--   M.UI.Pose(nombre, segundos)  una pose un rato y de vuelta a quieta; sin nombre,
--                                una al azar del momento (cola, correr, estirarse, sentada, rascarse);
--                                false si no se pudo (oculta, en combate, o 1.8.1: con su freno puesto)
--   M.UI.Toca(nombre)            1.8.1: si esa pose ya puede salir (bostezo y rascarse: 10 min de freno)

local ADDON, M = ...
local N = AlfaNucleo
local K = N.Kit
local L = M.L
local ID = M.ID

local floor, max, min, random, type, tonumber, ipairs = math.floor, math.max, math.min, math.random, type, tonumber, ipairs
local function ahora() return GetTime and GetTime() or 0 end

local UI = {}
M.UI = UI

local MEDIA = "Interface\\AddOns\\Alfa_Lya\\Media\\"
local DEFAULT = { "BOTTOMRIGHT", -330, 150 }
local ANCHO_MAX, ANCHO_MIN, PAD = 300, 170, 12
-- 1.8.0: la colita del globo (px) y cuánto sube sobre su borde de abajo (tools/lya_hd.py).
local COLITA = { 32, 16, solape = 1 }
-- 1.2.6: el tamaño de su letra (rol del Kit) y cuánto más ancho va el globo.
local LETRA = { normal = "texto", grande = "globoGrande", enorme = "globoEnorme" }
local ESCALA = { normal = 1, grande = 1.15, enorme = 1.35 }

---------------------------------------------------------------------------
-- La hoja de cuadros (el mismo orden que cuadros_juego en tools/lya_hd.py)
---------------------------------------------------------------------------
-- 1.8.0: cada cuadro mide CW x CH texeles y empieza cada PASO (el margen vacío
-- evita que el filtro lineal tome pixeles del vecino); COLS por fila.
local CW, CH, PASO, HOJA_W, HOJA_H, COLS = 120, 108, 128, 1024, 1024, 8
local DIBUJO_W, DIBUJO_H = 60, 54  -- el cuadro, en pixeles del dibujo de antes (el tamaño en pantalla)
local PISO = 3                     -- de abajo del cuadro a donde pisan las patas (pixeles del dibujo)
local ORDEN = {
	"quieta1", "quieta2", "quieta3", "quieta4",
	"quieta1-parpadeo", "quieta2-parpadeo", "quieta3-parpadeo", "quieta4-parpadeo",
	"atenta1", "atenta2", "atenta1-parpadeo", "atenta2-parpadeo",
	"sentada1", "sentada2", "sentada1-parpadeo", "sentada2-parpadeo",
	"pedir1", "pedir2", "pedir3",
	"correr1", "correr2", "correr3", "correr4", "correr5", "correr6",
	"cola1", "cola2", "cola3", "cola4",
	"dormir1", "dormir2",
	"aullar1", "aullar2",
	"saltar1", "saltar2", "saltar3",
	"estirarse1", "estirarse2", "estirarse3",
	-- 1.8.0
	"feliz1", "feliz2", "feliz3",
	"triste1", "triste2", "triste1-parpadeo", "triste2-parpadeo",
	"comer1", "comer2", "comer3", "comer4",
	"olfatear1", "olfatear2", "olfatear3",
	-- 1.8.1
	"bostezo1", "bostezo2", "bostezo3", "bostezo4",
	"rascarse1", "rascarse2", "rascarse3", "rascarse4",
}
local CELDA = {}
for i, n in ipairs(ORDEN) do CELDA[n] = i - 1 end

-- Cada pose: sus cuadros en orden, cada cuánto pasa uno (s), si tiene
-- parpadeo y si se hace una sola vez (y luego vuelve a la de fondo).
local POSES = {
	quieta    = { cada = 0.35, parpadeo = true, "quieta1", "quieta2", "quieta3", "quieta4" },
	atenta    = { cada = 0.2, parpadeo = true, "atenta1", "atenta2" },
	sentada   = { cada = 0.7, parpadeo = true, "sentada1", "sentada2" },
	pedir     = { cada = 0.25, "pedir1", "pedir2", "pedir1", "pedir2", "pedir3", "pedir3" },
	correr    = { cada = 0.1, "correr1", "correr2", "correr3", "correr4", "correr5", "correr6" },
	cola      = { cada = 0.12, "cola1", "cola2", "cola3", "cola4" },
	dormir    = { cada = 1.1, "dormir1", "dormir2" },
	aullar    = { cada = 0.45, "aullar1", "aullar2" },
	saltar    = { cada = 0.1, unaVez = true, "saltar1", "saltar2", "saltar2", "saltar2", "saltar3" },
	estirarse = { cada = 0.2, unaVez = true, "estirarse1", "estirarse2", "estirarse2", "estirarse2",
		"estirarse2", "estirarse3", "estirarse3", "estirarse3", "estirarse3" },
	-- 1.8.0
	feliz     = { cada = 0.12, "feliz1", "feliz2", "feliz3", "feliz2" },
	triste    = { cada = 0.9, parpadeo = true, "triste1", "triste2" },
	comer     = { cada = 0.22, unaVez = true, "comer1", "comer2", "comer2", "comer3", "comer2", "comer3",
		"comer4", "comer4", "comer4", "comer4" },
	olfatear  = { cada = 0.18, "olfatear1", "olfatear2", "olfatear3", "olfatear2" },
	-- 1.8.1: bostezo (abre, bien abierta 1 s, se relame, ojos de sueño) y
	-- rascarse (sube la pata, seis rasqueos, la baja y se queda contenta)
	bostezo   = { cada = 0.22, unaVez = true, "bostezo1", "bostezo2", "bostezo2", "bostezo2", "bostezo2",
		"bostezo2", "bostezo1", "bostezo3", "bostezo3", "bostezo4", "bostezo4", "bostezo4", "bostezo4", "bostezo4" },
	rascarse  = { cada = 0.1, unaVez = true, "rascarse1", "rascarse2", "rascarse3", "rascarse2", "rascarse3",
		"rascarse2", "rascarse3", "rascarse2", "rascarse3", "rascarse2", "rascarse3", "rascarse2", "rascarse3",
		"rascarse1", "rascarse4", "rascarse4", "rascarse4", "rascarse4", "rascarse4", "rascarse4", "rascarse4",
		"rascarse4" },
}
-- 1.8.0: la pose de cada cara mientras habla (c.cara; Voz.lua).
local CARAS = { feliz = "feliz", triste = "triste", atenta = "atenta" }
-- Cuánto dura cada una (s) si no se dice; las de una vez duran lo que sus cuadros.
local DURA = { cola = 2.4, correr = 2.4, sentada = 8, pedir = 4, aullar = 3.5, atenta = 3, dormir = 8,
	feliz = 3, triste = 6, olfatear = 3 }
-- Las del momento, para que se sienta viva entre globos.
local DEL_MOMENTO = { "cola", "correr", "estirarse", "sentada", "rascarse" }
-- 1.8.1: las que no deben cansar salen como mucho una vez cada tanto (s); si
-- su voz las pide con el freno puesto, hace la de antes (EN_SU_LUGAR).
local CADA_TANTO = { bostezo = 600, rascarse = 600 }
local EN_SU_LUGAR = { bostezo = "estirarse", rascarse = "sentada" }
local ultimaVez = {}

local f, g                       -- Lya y su globo
local fondo = "quieta"           -- la pose de fondo: quieta o dormir
local hablaPose                  -- la pose mientras habla (pedir, atenta...)
local pasajera                   -- una pose por un rato, encima de las demás
local actualPose, cuadro = nil, 1
local ticker, tickerCada
local parpadeando = false
local alReves = false            -- mira a la izquierda (está en la mitad derecha)
local vuelta = false             -- de regreso de una carrera (mira al otro lado)
local dormida, combate = false, false
local foco = false               -- 1.2.9: el modo foco (Foco.lua): chiquita, tenue y sin atrapar clics
local turnoGlobo, turnoPose, turnoParpadeo = 0, 0, 0
local actual                     -- lo que dice ahora

local function tam()
	local t = tonumber(N.Get(ID, "tamano")) or 64
	return max(40, min(128, floor(t + 0.5)))
end
-- Un pixel del dibujo, en px de la pantalla (1 a tamaño 64).
local function px() return tam() / 64 end

function UI.Frame() return f end
function UI.Visible() return f and f:IsShown() and true or false end
function UI.Hablando() return g and g:IsShown() and actual ~= nil end
-- 1.3.1: lo que dice ahora (para no pisar lo importante ni un globo con botones).
function UI.Actual() if UI.Hablando() then return actual end return nil end
function UI.Dormida() return dormida end

---------------------------------------------------------------------------
-- Dibujar el cuadro de ahora
---------------------------------------------------------------------------
local function poseAhora()
	return pasajera or hablaPose or fondo
end

local function dibujar()
	if not f then return end
	local p = POSES[actualPose] or POSES.quieta
	local nombre = p[cuadro] or p[1]
	if parpadeando and p.parpadeo and CELDA[nombre .. "-parpadeo"] then nombre = nombre .. "-parpadeo" end
	local i = CELDA[nombre] or 0
	local col, fila = i % COLS, floor(i / COLS)
	local l, r = col * PASO / HOJA_W, (col * PASO + CW) / HOJA_W
	local t, b = fila * PASO / HOJA_H, (fila * PASO + CH) / HOJA_H
	if alReves ~= vuelta then l, r = r, l end -- mirar a la izquierda: el espejo
	f.Pelo:SetTexCoord(l, r, t, b)
	f.Borde:SetTexCoord(l, r, t, b)
end

-- 1.5.0 (O68): los cuadros los pasa una animación del juego (un AnimationGroup
-- que se repite cada `cada` segundos y avisa con OnLoop): corre en el juego, sin
-- despertar el reloj de Alfa, y se detiene sola con Lya oculta. Donde el juego
-- no la deja correr (o no avisa), el temporizador de siempre (N.Ticker).
local reloj -- { grupo, paso }
local function parar()
	if ticker then ticker:Cancel() end
	if reloj and reloj.andando then reloj.grupo:Stop() end
	if reloj then reloj.andando = false end
	ticker, tickerCada = nil, nil
end

local terminarPasajera

local function paso()
	local p = POSES[actualPose]
	if not p then return end
	cuadro = cuadro + 1
	if cuadro > #p then
		if p.unaVez and pasajera == actualPose then
			cuadro = #p
			terminarPasajera()
			return
		end
		cuadro = 1
	end
	dibujar()
end

-- El temporizador de los cuadros: solo con Lya a la vista y fuera de combate.
local function andar()
	local p = POSES[actualPose]
	if not (f and f:IsVisible()) or combate or not p or #p < 2 then parar() return end
	if tickerCada == p.cada and (ticker or (reloj and reloj.andando)) then return end
	parar()
	tickerCada = p.cada
	if UI.ConAnimacion ~= false and f.CreateAnimationGroup then
		if not reloj then
			local ok, g = pcall(f.CreateAnimationGroup, f)
			if ok and type(g) == "table" and g.CreateAnimation and g.SetScript and g.SetLooping then
				local a = g:CreateAnimation("Animation")
				g:SetLooping("REPEAT")
				g:SetScript("OnLoop", function() local okP, e = pcall(paso) if not okP then N.Error(e) end end)
				reloj = { grupo = g, paso = a }
			end
		end
		if reloj and reloj.paso and reloj.paso.SetDuration then
			reloj.paso:SetDuration(p.cada)
			reloj.grupo:Play() -- latido: ok (el reloj de los cuadros de Lya, no se ve)
			-- ¿De verdad anda? (si no, el temporizador)
			if reloj.grupo.IsPlaying and reloj.grupo:IsPlaying() == true then
				reloj.andando = true
				return
			end
			reloj.grupo:Stop()
		end
	end
	ticker = N.Ticker("lya.cuadros", p.cada, paso) -- un solo reloj (1.2.9)
end
-- (para el banco) otra vez desde cero: la próxima pose arma su reloj.
function UI.OlvidarReloj() parar() reloj = nil end
-- (para el banco) cómo pasan sus cuadros: "animacion" | "reloj" | nil
function UI.ComoAnda()
	if reloj and reloj.andando then return "animacion" end
	return ticker and "reloj" or nil
end

-- Pone la pose que toca (si cambió, desde su primer cuadro).
local function ponerPose()
	if not f then return end
	local nueva = poseAhora()
	if combate then nueva = dormida and "dormir" or "quieta" end
	if nueva ~= actualPose then
		actualPose, cuadro = nueva, 1
		parar()
	end
	dibujar()
	andar()
end

---------------------------------------------------------------------------
-- Mirar hacia el centro
---------------------------------------------------------------------------
local function mirar()
	if not f then return end
	local x = f:GetCenter()
	local w = UIParent and UIParent:GetWidth()
	alReves = type(x) == "number" and type(w) == "number" and x > w / 2 or false
	dibujar()
end

---------------------------------------------------------------------------
-- Poses pasajeras
---------------------------------------------------------------------------
local function pararCarrera()
	if f and f.Carrera then f.Carrera:Stop() end
	vuelta = false
end

terminarPasajera = function()
	turnoPose = turnoPose + 1
	pasajera = nil
	pararCarrera()
	ponerPose()
end

-- Correr: va hacia el centro de la pantalla y regresa a su lugar (la carrera
-- mueve solo el dibujo; su lugar guardado no cambia). Sin espacio, en su sitio.
local function carrera()
	if not (f and f.Carrera) or UI.Hablando() then return end
	if K.MenosMovimiento() then return end -- 1.5.1: con «Menos movimiento» no corre por la pantalla
	local d = floor(tam() * 0.9)
	local w = UIParent and UIParent:GetWidth()
	local izq, der = f:GetLeft(), f:GetRight()
	if type(w) == "number" and type(izq) == "number" and type(der) == "number" then
		d = alReves and min(d, floor(izq)) or min(d, floor(w - der))
	end
	if d < 12 then return end
	local dx = alReves and -d or d
	f.Ida:SetOffset(dx, 0)
	f.Regreso:SetOffset(-dx, 0)
	vuelta = false
	f.Carrera:Stop()
	f.Carrera:Play()
end

local function llegando() return f and f.Llegada and f.Llegada:IsPlaying() or false end
function UI.Llegando() return llegando() and true or false end

-- 1.8.1: si la pose ya puede salir (las de CADA_TANTO, una vez cada tanto).
function UI.Toca(nombre)
	local t, antes = CADA_TANTO[nombre], ultimaVez[nombre]
	return not (t and antes and ahora() - antes < t)
end

-- Una del momento al azar, de las que ya pueden salir (rascarse es rápido: con
-- «Menos movimiento», no).
local function delMomento()
	local lista = {}
	for _, n in ipairs(DEL_MOMENTO) do
		if UI.Toca(n) and not (n == "rascarse" and K.MenosMovimiento()) then lista[#lista + 1] = n end
	end
	return #lista > 0 and lista[random(#lista)] or nil
end

function UI.Pose(nombre, segundos)
	if not (f and f:IsVisible()) or combate or llegando() then return false end
	if nombre == nil then
		if dormida or UI.Hablando() then return false end
		-- 1.3.8: de noche, tranquila (HoraReal.lua): se sienta o se estira.
		-- 1.4.3 (76): y según su ánimo (Animo.lua): contenta, cansada o preocupada.
		nombre = (M.Animo and M.Animo.Pose()) or (M.HoraReal and M.HoraReal.Pose()) or delMomento()
	end
	local p = POSES[nombre]
	if not p or not UI.Toca(nombre) then return false end
	if CADA_TANTO[nombre] then ultimaVez[nombre] = ahora() end
	-- "quieta" deja la pose de ahora; "dormir" es una siesta (no la despierta)
	if nombre == "quieta" then terminarPasajera() return true end
	if nombre ~= "dormir" and dormida then UI.Dormir(false) end
	turnoPose = turnoPose + 1
	local mio = turnoPose
	pararCarrera()
	pasajera = nombre
	actualPose = nil -- empieza desde su primer cuadro aunque ya estuviera
	ponerPose()
	if nombre == "correr" then carrera() end
	if not p.unaVez then
		local s = tonumber(segundos) or DURA[nombre] or 3
		if nombre == "sentada" then s = tonumber(segundos) or (6 + random() * 6) end
		K.Despues(s, function()
			if mio == turnoPose and pasajera == nombre then terminarPasajera() end
		end)
	end
	return true
end

---------------------------------------------------------------------------
-- Parpadear, saltar, aullar, dormir
---------------------------------------------------------------------------
local parpadear
local function programarParpadeo()
	turnoParpadeo = turnoParpadeo + 1
	local mio = turnoParpadeo
	K.Despues(3 + random() * 4, function()
		if mio ~= turnoParpadeo then return end
		parpadear(mio)
	end)
end

local function cerrarOjos(segundos)
	parpadeando = true
	dibujar()
	K.Despues(segundos, function()
		parpadeando = false
		dibujar()
	end)
end

parpadear = function(mio)
	if not (f and f:IsVisible()) or dormida or combate then return end -- se reprograma al despertar / mostrarse
	local p = POSES[actualPose]
	if p and p.parpadeo and not parpadeando then
		cerrarOjos(0.13)
		-- a veces dos seguidos
		if random() < 0.25 then
			K.Despues(0.3, function() if mio == turnoParpadeo and not parpadeando then cerrarOjos(0.12) end end)
		end
	end
	programarParpadeo()
end

function UI.Saltar()
	if not (f and f:IsVisible()) or combate then return end
	if f.Salto:IsPlaying() or f.Carrera:IsPlaying() or llegando() then return end
	if dormida then UI.Dormir(false) end
	if not K.MenosMovimiento() then f.Salto:Play() end -- 1.5.1: la pose sí, el brinco no
	UI.Pose("saltar")
end

-- Un gesto sin palabras para que se sienta viva: un saltito, ponerse atenta
-- (las orejas arriba) o las dos cosas. Nunca dormida, en combate ni con otra pose.
function UI.Gesto()
	if not (f and f:IsVisible()) or dormida or combate or pasajera or llegando() then return end
	local r = random()
	if r < 0.4 then
		UI.Saltar()
	elseif r < 0.8 then
		UI.Pose("atenta", 2 + random() * 2)
	else
		UI.Saltar()
		K.Despues(0.6, function() if not pasajera then UI.Pose("atenta", 1.5) end end)
	end
end

function UI.Aullar()
	if not f then return end
	UI.Dormir(false)
	UI.Pose("aullar", 3.5)
end

function UI.Dormir(si)
	si = si and true or false
	if si == dormida then return end
	dormida = si
	fondo = si and "dormir" or "quieta"
	turnoPose = turnoPose + 1
	pasajera = nil
	pararCarrera()
	parpadeando = false
	ponerPose()
	if not si then programarParpadeo() end
end

---------------------------------------------------------------------------
-- La llegada (1.2.1): al entrar al juego, Lya llega corriendo desde la orilla
-- de la pantalla que tiene detrás (mira hacia el centro: corre hacia él)
-- hasta su lugar, da un saltito y luego dice lo suyo. Mientras espera su
-- momento (la intro del lobo), solo se ve su lugar en el suelo. Su lugar
-- guardado no cambia: se mueve solo el dibujo (f.Andar), como en la carrera.
--   UI.EsperarLlegada()  la esconde hasta que llegue
--   UI.Llegar(fn)        llega corriendo y luego llama a fn (en combate, oculta
--                        o sin espacio: aparece en su lugar y llama a fn)
---------------------------------------------------------------------------
local esperando = false

-- El dibujo vuelve a su lugar, a la vista, sin desplazamiento.
local function enSuLugar()
	esperando = false
	if not f then return end
	if f.Llegada then f.Llegada:Stop() end
	f.alLlegar = nil
	f.Andar:ClearAllPoints()
	f.Andar:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.Andar:SetAlpha(1)
end

function UI.EsperarLlegada()
	if not (f and f:IsShown()) then return false end
	esperando = true
	f.Andar:SetAlpha(0)
	return true
end
function UI.Esperando() return esperando end

function UI.Llegar(fn)
	if not f then return false end
	local function listo()
		enSuLugar()
		if fn then K.Llamar(fn) end
	end
	if not esperando then return false end
	local w = UIParent and UIParent:GetWidth()
	local izq, der = f:GetLeft(), f:GetRight()
	-- 1.5.1: con «Menos movimiento» ya está en su lugar (sin cruzar la pantalla).
	if not f:IsVisible() or combate or K.MenosMovimiento() or type(w) ~= "number" or type(izq) ~= "number" or type(der) ~= "number" then
		listo()
		return true
	end
	mirar()
	-- entra por la orilla que tiene detrás: por la derecha si mira a la izquierda
	local ancho = der - izq
	local dx = alReves and floor(w - izq + ancho * 0.6) or -floor(der + ancho * 0.6)
	if dx == 0 then listo() return true end
	local dura = max(1.1, min(2.6, (dx < 0 and -dx or dx) / 650))
	if UI.Hablando() then UI.Callar(true) end
	UI.Dormir(false)
	f.Andar:ClearAllPoints()
	f.Andar:SetPoint("CENTER", f, "CENTER", dx, 0)
	f.Andar:SetAlpha(1)
	f.Viaje:SetOffset(-dx, 0)
	f.Viaje:SetDuration(dura)
	f.alLlegar = fn
	esperando = false
	-- galopa todo el camino (y frena al llegar)
	turnoPose = turnoPose + 1
	pararCarrera()
	pasajera = "correr"
	actualPose = nil
	ponerPose()
	f.Llegada:Play()
	return true
end

-- La transparencia de ahora: tenue en combate, más en el modo foco.
local function alfa()
	if foco then return combate and 0.3 or 0.55 end
	return combate and 0.45 or 1
end

-- 1.2.9: el modo foco (Foco.lua): en mazmorras y en combate se hace chiquita y
-- tenue, se calla y en combate no atrapa clics; al salir vuelve como estaba.
function UI.Foco(si)
	si = si and true or false
	if si == foco then return end
	foco = si
	if not f then return end
	f.Andar:SetScale(si and 0.6 or 1)
	f.Base:SetAlpha(si and 0.4 or 1)
	f:SetAlpha(alfa())
	f:EnableMouse(not combate)
	if si then UI.Callar(true) end
end
function UI.EnFoco() return foco end

function UI.Combate(si)
	combate = si and true or false
	if not f then return end
	f:SetAlpha(alfa())
	-- 1.4.0 (control): en combate no atrapa clics nunca (antes solo en modo
	-- foco): un clic a un bicho junto a ella llega al bicho.
	f:EnableMouse(not combate)
	-- 1.7.8 (pelea): el globo que ya estaba al empezar la pelea se atenúa (su X y Esc lo cierran).
	if g then
		if combate and g:IsShown() then g.alfaAtenuado = true g:SetAlpha(K.AVISO_EN_PELEA or 0.35)
		elseif not combate and g.alfaAtenuado then g.alfaAtenuado = nil g:SetAlpha(1) end
	end
	if combate then
		-- en combate no corre: aparece en su lugar (lo que iba a decir espera)
		if llegando() then
			local fn = f.alLlegar
			enSuLugar()
			if pasajera == "correr" then terminarPasajera() end
			if fn then K.Llamar(fn) end
		end
		f.Salto:Stop()
		pararCarrera()
		f.Pulso:Stop()
	elseif f:IsShown() then
		K.Latir(f.Pulso)
		programarParpadeo()
	end
	ponerPose()
end

---------------------------------------------------------------------------
-- El menú del clic derecho
---------------------------------------------------------------------------
local LETRAS = { normal = "Letra: normal", grande = "Letra: grande", enorme = "Letra: muy grande" }
local SIGUE_LETRA = { normal = "grande", grande = "enorme", enorme = "normal" }
-- (1.3.2) La fila dice lo que hace el clic (no cómo está ahora).
local A_LETRA = { normal = "Letra normal", grande = "Letra más grande", enorme = "Letra muy grande" }
local A_FREC = { muchos = "Más consejos", pocos = "Menos consejos", importantes = "Solo los consejos importantes" }

-- (1.3.2) Lo que cambiaste lo dice Lya en su globo (y, si no puede, el chat).
local function confirmar(texto)
	local Ce = M.Cerebro
	if Ce and Ce.Decir and Ce.Decir({ texto = texto, pedido = true, segundos = 4 }) == true then return end
	N.Imprimir(texto)
end

-- 1.4.7 (U41): «Callada 42 min más · Quitar»: cuánto le queda y que el clic lo quita.
function M.TextoSilencio()
	local Ce = M.Cerebro
	local s = Ce and Ce.SilencioRestante and Ce.SilencioRestante() or 0
	if s <= 0 then return L["Quitar el silencio"] end
	return string.format(L["Callada %s más · Quitar"], N.Duracion(math.max(60, s), true))
end

local function menu()
	local Ce = M.Cerebro
	local silencio = Ce.Silenciada()
	local bloqueado = N.Get(ID, "bloqueado") and true or false
	local Hi = M.Historias
	local Ch = M.Charla
	-- Cuántos consejos: una sola fila que va pasando de muchos a pocos y a solo importantes.
	-- 1.5.0 (U7): los tres niveles (y «A ratos», el de en medio de antes).
	local FREC = { muchos = "Acompáñame", pocos = "Acompáñame, a ratos", importantes = "Lo importante", llamada = "Cuando la llame" }
	local SIGUE = { muchos = "importantes", pocos = "importantes", importantes = "llamada", llamada = "muchos" }
	local frec = Ce.Frecuencia()
	local grupos = {
		-- 1.2.4: lo primero, la guía de todo Alfa («Volver a mostrar los consejos
		-- vistos» se quedó en la página de Lya para que el menú siga en 10 filas).
		-- 1.3.9 (41): «¿Qué hago ahora?», tu siguiente mejor acción (Cerebro.lua).
		{ { valor = "ahora", texto = L["¿Qué hago ahora?"], icono = "ic-flecha" },
		  { valor = "guia", texto = L["¿En qué te ayudo?"], icono = "ic-info" },
		  { valor = "silencio", texto = silencio and M.TextoSilencio() or L["Silenciar 1 hora"], icono = "ic-reloj" } },
		{},
		-- 1.4.0 (64): «Solo lo importante» de un clic (y el mismo clic vuelve a
		-- como estaba); muchos o pocos se eligen en sus ajustes.
		{ { valor = "importante", texto = frec == "importantes" and L["Volver a platicar de todo"] or L["Solo lo importante"], icono = "ic-filtro" },
		  -- 1.2.6: el tamaño de su letra, una fila que pasa al siguiente con cada clic
		  -- («Háblame de mi gente» sigue en el botón de «Cuéntame algo»).
		  { valor = "letra", texto = L[A_LETRA[SIGUE_LETRA[N.Get(ID, "letra")] or "enorme"]], icono = "ic-apariencia" } },
		-- 1.3.9: «Bloquear posición» se quedó en sus ajustes («Bloquear su lugar»)
		-- para que quepa «¿Qué hago ahora?» en las 10 filas.
		{ { valor = "ajustes", texto = L["Ajustes de Lya"], icono = "ic-ajustes" },
		  { valor = "ocultar", texto = L["Ocultar a Lya"], icono = "ic-cerrar" } },
	}
	-- 1.2.9: cambiar de plano (la API la pone Alfa_Manada). Para que el menú
	-- siga en 10 filas, con ella «Bloquear posición» se queda en sus ajustes.
	local Mn = rawget(_G, "AlfaManada")
	local plano = type(Mn) == "table" and type(Mn.CambiarPlano) == "function"
	if plano then
		table.insert(grupos[1], { valor = "plano", texto = L["Cambiar de plano"], icono = "ic-comunidad" })
		-- 1.3.9: con ella, «Ocultar a Lya» se queda en sus ajustes («Mostrar a Lya»).
		table.remove(grupos[4], 2)
	end
	local hist = grupos[2]
	if Hi and Hi.Modo() ~= "nunca" then hist[#hist + 1] = { valor = "dato", texto = L["Cuéntame algo de aquí"], icono = "ic-mundo" } end
	if Ch then
		hist[#hist + 1] = { valor = "algo", texto = L["Cuéntame algo"], icono = "ic-info" }
	end
	if Hi then hist[#hist + 1] = { valor = "historias", texto = L["Historias de tus misiones"], icono = "ic-misiones" } end
	-- El menú muestra 10 filas sin desplazarse: las líneas entre grupos, mientras quepan.
	local n, hay = 0, 0
	for _, gr in ipairs(grupos) do if #gr > 0 then n = n + #gr hay = hay + 1 end end
	local lineas = max(0, min(hay - 1, 10 - n))
	local opciones = {}
	for _, gr in ipairs(grupos) do
		if #gr > 0 then
			if #opciones > 0 and lineas > 0 then
				opciones[#opciones + 1] = { separador = true }
				lineas = lineas - 1
			end
			for _, o in ipairs(gr) do opciones[#opciones + 1] = o end
		end
	end
	K.Menu(f, opciones, nil, function(v)
		if v == "ahora" then Ce.QueHagoAhora()
		elseif v == "guia" then if M.Guia then M.Guia.Abrir() end
		elseif v == "silencio" then Ce.Silenciar(not silencio)
		elseif v == "plano" then
			local Mn2 = rawget(_G, "AlfaManada")
			if type(Mn2) == "table" and type(Mn2.CambiarPlano) == "function" then K.Llamar(Mn2.CambiarPlano) end
		elseif v == "dato" then Hi.Contar()
		elseif v == "algo" then Ch.Contar()
		elseif v == "gente" then Ch.Gente()
		elseif v == "letra" then
			local nueva = SIGUE_LETRA[N.Get(ID, "letra")] or "enorme"
			N.Set(ID, "letra", nueva)
			if UI.Hablando() and actual then UI.Hablar(actual) end
			confirmar(L[LETRAS[nueva]])
		elseif v == "importante" then
			local si = Ce.AlternarImportante()
			confirmar(si and L["Listo: solo te digo lo importante. Con el mismo clic vuelvo a platicar."] or L["¡De vuelta! Te cuento todo otra vez."])
		elseif v == "frec" then
			local nueva = SIGUE[frec] or "muchos"
			N.Set(ID, "frecuencia", nueva)
			confirmar(L[FREC[nueva]])
		elseif v == "historias" then Hi.Abrir()
		elseif v == "bloquear" then N.Set(ID, "bloqueado", not bloqueado)
		elseif v == "vistos" then Ce.OlvidarVistos()
		elseif v == "ajustes" then N.Abrir(ID)
		elseif v == "ocultar" then Ce.Mostrar(false)
		elseif type(v) == "string" and v:find("^frec:") then N.Set(ID, "frecuencia", v:sub(6))
		end
	end, 250)
end

---------------------------------------------------------------------------
-- Construir
---------------------------------------------------------------------------
local function pintarLya(x)
	local tono = K.Clasico() and "oro" or "acento"
	-- El contorno de color: lo justo para que la loba negra se lea en lo oscuro.
	x.Borde:SetVertexColor(K.ConAlfa(tono, K.Cristal() and 0.5 or 0.6))
	x.Pelo:SetVertexColor(1, 1, 1, 1)
	x.Suelo:SetVertexColor(K.ConAlfa(tono, 1))
	x.Sombra:SetVertexColor(1, 1, 1, K.Cristal() and 0.6 or 0.85)
end

N.AjusteLibre("lya", "pos")
local function lugar()
	local p = N.Get(ID, "pos")
	if type(p) ~= "table" or type(p[1]) ~= "string" then p = DEFAULT end
	f:ClearAllPoints()
	f:SetPoint(p[1], UIParent, p[1], tonumber(p[2]) or 0, tonumber(p[3]) or 0)
	mirar()
end

local function medir()
	local t, u = tam(), px()
	local w, h = floor(DIBUJO_W * u + 0.5), floor(DIBUJO_H * u + 0.5)
	f:SetSize(w, h)
	f.Andar:SetSize(w, h)
	f.Cuerpo:SetSize(w, h)
	-- Las patas tocan el suelo a PISO pixeles del dibujo del borde de abajo; la
	-- sombra y la elipse (64 x 16 pixeles, como los del dibujo) se centran ahí.
	local sw, sh, sy = floor(64 * u + 0.5), floor(16 * u + 0.5), floor(PISO * u + 0.5)
	f.Sombra:SetSize(sw, sh)
	f.Sombra:ClearAllPoints()
	f.Sombra:SetPoint("CENTER", f.Andar, "BOTTOM", 0, sy)
	f.Suelo:SetSize(sw, sh)
	f.Suelo:ClearAllPoints()
	f.Suelo:SetPoint("CENTER", f, "BOTTOM", 0, sy)
	f.Salto1:SetOffset(0, floor(t * 0.14))
	f.Salto2:SetOffset(0, -floor(t * 0.14))
end

local function construirLya()
	f = CreateFrame("Button", "AlfaLyaLoba", K.Raiz()) -- no "AlfaLya": ese nombre es el contrato
	f:SetFrameStrata("MEDIUM")
	f:SetFrameLevel(30)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:EnableMouse(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	f:RegisterForDrag("LeftButton")

	-- Su lugar en el suelo (tools/lya_marco.py): una elipse fina con el rombo
	-- de Alfa, del color del estilo, que respira despacio. Se queda aunque ella
	-- corra: es su sitio.
	f.Base = CreateFrame("Frame", nil, f)
	f.Base:SetAllPoints(f)
	f.Suelo = f.Base:CreateTexture(nil, "BACKGROUND", nil, 1)
	f.Suelo:SetTexture(MEDIA .. "lya-suelo")
	local pulso = f.Base:CreateAnimationGroup()
	pulso:SetLooping("BOUNCE")
	local pa = pulso:CreateAnimation("Alpha")
	pa:SetFromAlpha(0.35)
	pa:SetToAlpha(0.8)
	pa:SetDuration(2.6)
	pa:SetSmoothing("IN_OUT")
	f.Pulso = pulso

	-- Ella: su sombra ovalada (va con ella al correr, no al saltar) y las dos
	-- capas del dibujo.
	f.Andar = CreateFrame("Frame", nil, f)
	f.Andar:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.Sombra = f.Andar:CreateTexture(nil, "BACKGROUND", nil, 2)
	f.Sombra:SetTexture(MEDIA .. "lya-sombra")
	f.Cuerpo = CreateFrame("Frame", nil, f.Andar)
	f.Cuerpo:SetPoint("CENTER", f.Andar, "CENTER", 0, 0)
	f.Borde = f.Cuerpo:CreateTexture(nil, "ARTWORK", nil, 1)
	f.Borde:SetAllPoints(f.Cuerpo)
	f.Borde:SetTexture(MEDIA .. "lya-cuerpo-borde", nil, nil, "LINEAR")
	f.Pelo = f.Cuerpo:CreateTexture(nil, "ARTWORK", nil, 2)
	f.Pelo:SetAllPoints(f.Cuerpo)
	f.Pelo:SetTexture(MEDIA .. "lya-cuerpo", nil, nil, "LINEAR")
	for _, tx in ipairs({ f.Borde, f.Pelo }) do
		if tx.SetSnapToPixelGrid then tx:SetSnapToPixelGrid(true) end
		if tx.SetTexelSnappingBias then tx:SetTexelSnappingBias(0) end
	end

	-- Saltar: arriba y abajo, y uno chiquito (con la pose de saltar).
	local s = f.Cuerpo:CreateAnimationGroup()
	local s1 = s:CreateAnimation("Translation")
	s1:SetOffset(0, 10) s1:SetDuration(0.16) s1:SetSmoothing("OUT") s1:SetOrder(1)
	local s2 = s:CreateAnimation("Translation")
	s2:SetOffset(0, -10) s2:SetDuration(0.18) s2:SetSmoothing("IN") s2:SetOrder(2)
	local s3 = s:CreateAnimation("Translation")
	s3:SetOffset(0, 4) s3:SetDuration(0.1) s3:SetSmoothing("OUT") s3:SetOrder(3)
	local s4 = s:CreateAnimation("Translation")
	s4:SetOffset(0, -4) s4:SetDuration(0.12) s4:SetSmoothing("IN") s4:SetOrder(4)
	f.Salto, f.Salto1, f.Salto2 = s, s1, s2

	-- Correr: ida, la vuelta (se voltea) y regreso a su lugar.
	local c = f.Andar:CreateAnimationGroup()
	local ida = c:CreateAnimation("Translation")
	ida:SetDuration(1.1) ida:SetSmoothing("IN_OUT") ida:SetOrder(1)
	ida:SetScript("OnFinished", function() vuelta = true dibujar() end)
	local regreso = c:CreateAnimation("Translation")
	regreso:SetDuration(1.1) regreso:SetSmoothing("IN_OUT") regreso:SetOrder(2)
	c:SetScript("OnFinished", function()
		vuelta = false
		if pasajera == "correr" then terminarPasajera() else dibujar() end
	end)
	f.Carrera, f.Ida, f.Regreso = c, ida, regreso

	-- Llegar (al entrar al juego): desde la orilla de la pantalla hasta su
	-- lugar, frenando al final; luego un saltito y lo que tenga que decir.
	local lle = f.Andar:CreateAnimationGroup()
	local viaje = lle:CreateAnimation("Translation")
	viaje:SetDuration(1.6) viaje:SetSmoothing("OUT")
	lle:SetScript("OnFinished", function()
		local fn = f.alLlegar
		enSuLugar()
		if pasajera == "correr" then terminarPasajera() end
		UI.Saltar()
		if fn then K.Despues(0.45, function() K.Llamar(fn) end) end
	end)
	f.Llegada, f.Viaje = lle, viaje

	K.Pintar(f, pintarLya)
	medir()

	f:SetScript("OnDragStart", function(self)
		if N.Get(ID, "bloqueado") or (N.ArrastreBloqueado and N.ArrastreBloqueado()) then return end
		self.alfaArrastre = true
		K.OcultarInfo(self)
		pararCarrera()
		self:StartMoving()
	end)
	f:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		local point, _, _, x, y = self:GetPoint(1)
		if point then N.Set(ID, "pos", { point, floor((x or 0) + 0.5), floor((y or 0) + 0.5) }) end
		lugar()
		K.Despues(0.05, function() self.alfaArrastre = nil end)
		if UI.Hablando() then UI.Acomodar() end
	end)
	f:SetScript("OnClick", function(self, boton)
		if self.alfaArrastre then return end
		K.OcultarInfo(self)
		if boton == "RightButton" then
			menu()
			return
		end
		if dormida then
			UI.Dormir(false)
			UI.Saltar()
		end
		M.Cerebro.Pedir()
	end)
	f:SetScript("OnEnter", function(self)
		local texto = N.Get(ID, "bloqueado") and L["Clic: un consejo. Clic derecho: «¿En qué te ayudo?» y mis opciones."]
			or L["Clic: un consejo. Clic derecho: «¿En qué te ayudo?» y mis opciones. Arrástrame para moverme."]
		-- 1.4.3 (76): su ánimo de hoy, a la vista.
		local animo = M.Animo and M.Animo.Linea()
		if animo then texto = animo .. "\n" .. texto end
		K.MostrarInfo(self, L["Lya, la loba de confianza del Alfa"], texto)
	end)
	f:SetScript("OnLeave", function(self) K.OcultarInfo(self) end)
	f:SetScript("OnShow", function()
		if not combate then K.Latir(f.Pulso) end
		mirar()
		ponerPose()
		if not dormida then programarParpadeo() end
	end)
	f:SetScript("OnHide", function()
		parar()
		enSuLugar()
		f.Salto:Stop()
		f.Pulso:Stop()
		turnoPose = turnoPose + 1
		pasajera = nil
		pararCarrera()
		parpadeando = false
		turnoParpadeo = turnoParpadeo + 1
		UI.Callar(true)
	end)
	actualPose = nil
	lugar()
	if foco then
		f.Andar:SetScale(0.6)
		f.Base:SetAlpha(0.4)
		f:SetAlpha(alfa())
	end
	f:Hide()
end

---------------------------------------------------------------------------
-- El globo
---------------------------------------------------------------------------
local function clicBoton(b)
	local a = b.alfaAccion
	-- 1.5.7 (oficios, P5): el botón sigue valiendo aunque el globo ya soltó su
	-- mensaje (antes «Volver a Combate» a la vista no hacía nada si `actual` ya era nil).
	if not a then return end
	-- 1.2.8: hiciste algo con lo que dijo (Aprende.lua no lo cuenta como cerrado).
	if actual and M.AlActuarGlobo then N.Intentar("lya.alActuarGlobo", M.AlActuarGlobo, actual) end
	UI.Callar()
	if type(a.fn) == "function" then K.Llamar(a.fn, f) end
end

local function construirGlobo()
	g = CreateFrame("Frame", "AlfaLyaGlobo", K.Raiz())
	g:SetFrameStrata("MEDIUM")
	g:SetFrameLevel(40)
	g:SetClampedToScreen(true)
	-- 1.4.0 (control, bug de Toxic: «cuando habla Lya no puedo mover la
	-- cámara»): el globo solo «ve» el ratón (para el texto completo al pasar
	-- por encima), no se queda con el clic: un clic o el arrastre de la cámara
	-- que empiezan sobre él llegan al mundo, como si no estuviera. Sus botones
	-- y su X sí se clican (son marcos aparte).
	if g.SetMouseClickEnabled and g.SetMouseMotionEnabled then
		g:SetMouseClickEnabled(false)
		g:SetMouseMotionEnabled(true)
	else
		g:EnableMouse(false)
	end
	g:SetSize(ANCHO_MIN, 48)
	g.caja = K.Caja(g, { fondo = "panel", borde = "lineaFuerte", corte = K.CORTE.panel })
	g.Marca = K.Marca(g, K.CORTE.panel, "acento")
	-- 1.8.0: la colita hacia Lya (tools/lya_hd.py): el relleno del color del
	-- panel sobre la línea de abajo de la caja y su orilla con la línea fuerte.
	-- Lado y volteo, en UI.Acomodar; en Clásico WoW (otro marco) no va.
	g.Colita = g:CreateTexture(nil, "BORDER", nil, 7)
	g.Colita:SetTexture(MEDIA .. "lya-colita", nil, nil, "LINEAR")
	g.Colita:SetSize(COLITA[1], COLITA[2])
	g.ColitaBorde = g:CreateTexture(nil, "ARTWORK", nil, 1)
	g.ColitaBorde:SetTexture(MEDIA .. "lya-colita-borde", nil, nil, "LINEAR")
	g.ColitaBorde:SetAllPoints(g.Colita)
	g.Colita:Hide()
	g.ColitaBorde:Hide()
	K.Pintar(g.Colita, function(x)
		x:SetVertexColor(K.Color("panel"))
		g.ColitaBorde:SetVertexColor(K.Color("lineaFuerte"))
		if g.alfaLado then UI.Acomodar() end
	end)
	g.Texto = K.Texto(g, "nota", "texto")
	g.Texto:SetJustifyH("LEFT")
	-- 1.2.8: cerrar con la X sin hacer nada (Aprende.lua cuenta los de cada tipo).
	g.Cerrar = K.BotonIcono(g, "ic-cerrar", function()
		local c = actual
		UI.Callar()
		if c and M.AlCerrarGlobo then K.Llamar(M.AlCerrarGlobo, c) end
	end, { tam = 18, icono = 9, ayuda = L["Cerrar"] })
	g.Cerrar:SetPoint("TOPRIGHT", g, "TOPRIGHT", -4, -4)
	-- 1.7.8 (pelea): en plena pelea, Esc también lo cierra (Kit/Ventanas.lua, K.CerrableEnPelea).
	if K.CerrableEnPelea then
		K.CerrableEnPelea("lya.globo", {
			visible = function() return g ~= nil and g:IsVisible() and actual ~= nil end,
			cerrar = function()
				local c = actual
				UI.Callar(true)
				if c and M.AlCerrarGlobo then K.Llamar(M.AlCerrarGlobo, c) end
			end,
		})
	end
	g.B1 = K.Boton(g, "", clicBoton, { tipo = "acento", tam = "chico" })
	g.B2 = K.Boton(g, "", clicBoton, { tipo = "fantasma", tam = "chico" })
	-- 1.2.7: en el globo compacto, el texto completo con el ratón encima.
	g:SetScript("OnEnter", function(self)
		local t = self.Texto
		if actual and type(actual.texto) == "string" and N.Get(ID, "compacto") == true
			and t.IsTruncated and t:IsTruncated() then
			K.MostrarInfo(self, L["Lya"], actual.texto)
		end
	end)
	g:SetScript("OnLeave", function(self) K.OcultarInfo(self) end)
	-- 1.4.1: otra vez, después de los scripts (ponerlos le prende el ratón en
	-- el juego): el globo solo «ve» el ratón, nunca se queda con el clic.
	if g.SetMouseClickEnabled then g:SetMouseClickEnabled(false) end

	local entra = g:CreateAnimationGroup()
	local a1 = entra:CreateAnimation("Alpha")
	a1:SetFromAlpha(0) a1:SetToAlpha(1) a1:SetDuration(0.18) a1:SetSmoothing("OUT")
	g.Entra = entra
	local sale = g:CreateAnimationGroup()
	local a2 = sale:CreateAnimation("Alpha")
	a2:SetFromAlpha(1) a2:SetToAlpha(0) a2:SetDuration(0.35) a2:SetSmoothing("IN")
	sale:SetScript("OnFinished", function() g:Hide() g:SetAlpha(1) end)
	g.Sale = sale
	g:Hide()
end

local function ponerBoton(b, a)
	b.alfaAccion = a
	-- Una acción que abre algo del juego la hace el juego (K.Seguro); después
	-- Lya se calla como con cualquier otro botón.
	K.SeguroDe(b, a)
	if a and a.seguro then b.alfaTrasClic = function()
		if actual then
			if M.AlActuarGlobo then N.Intentar("lya.alActuarGlobo", M.AlActuarGlobo, actual) end
			UI.Callar()
		end
	end end
	if not a then b:Hide() return 0 end
	b:SetTexto(a.texto or "")
	b:Show()
	return b:AnchoNatural()
end

-- Del lado al que mira (hacia el centro de la pantalla), arriba de su cabeza:
-- la esquina del globo queda frente a su nariz, 4 pixeles del dibujo bajo el
-- borde de arriba del cuadro (sin tapar la salchicha cuando pide).
-- 1.4.3: el globo se aparta de las ventanas del juego abiertas (buzón,
-- subasta, comerciante, banco, comercio): prueba del otro lado de su cabeza y
-- debajo; si en todos lados tapa, se queda donde siempre (no atrapa clics).
UI.VENTANAS_JUEGO = { "MailFrame", "MerchantFrame", "BankFrame", "AuctionFrame", "AuctionHouseFrame", "TradeFrame", "GuildBankFrame" }

local function rect(x)
	local l, b, w, h = x:GetRect()
	if not (l and b and w and h) then return nil end
	local s = x.GetEffectiveScale and x:GetEffectiveScale() or 1
	return l * s, b * s, (l + w) * s, (b + h) * s
end

function UI.Globo() return g end -- (para el banco)
function UI.PoseAhora() return poseAhora() end -- 1.8.0 (para el banco)

-- -> el nombre de la ventana del juego que el globo tapa ahora, o nil.
function UI.TapaJuego()
	if not (g and g:IsShown()) then return nil end
	local l, b, r, t = rect(g)
	if not l then return nil end
	for _, n in ipairs(UI.VENTANAS_JUEGO) do
		local w = rawget(_G, n)
		if type(w) == "table" and w.IsShown and w:IsShown() then
			local wl, wb, wr, wt = rect(w)
			if wl and l < wr and r > wl and b < wt and t > wb then return n end
		end
	end
	return nil
end

-- 1.8.0: la colita sale del borde de abajo del lado de la esquina que queda
-- junto a Lya (BOTTOMLEFT: a la izquierda, apuntando abajo a la izquierda;
-- BOTTOMRIGHT: a la derecha, volteada). Con el globo debajo de ella o en
-- Clásico WoW, sin colita. -> el lado ("izquierda", "derecha") o nil.
local function ponerColita(esquina)
	local lado = (esquina == "BOTTOMLEFT" and "izquierda") or (esquina == "BOTTOMRIGHT" and "derecha") or nil
	if K.Clasico() then lado = nil end
	g.alfaLado = esquina
	local c, b = g.Colita, g.ColitaBorde
	c:ClearAllPoints()
	if lado == "izquierda" then
		c:SetPoint("TOPLEFT", g, "BOTTOMLEFT", 0, COLITA.solape)
		c:SetTexCoord(0, 1, 0, 1)
		b:SetTexCoord(0, 1, 0, 1)
	elseif lado == "derecha" then
		c:SetPoint("TOPRIGHT", g, "BOTTOMRIGHT", 0, COLITA.solape)
		c:SetTexCoord(1, 0, 0, 1)
		b:SetTexCoord(1, 0, 0, 1)
	end
	c:SetShown(lado ~= nil)
	b:SetShown(lado ~= nil)
	g.alfaColita = lado
	return lado
end
-- (para el banco) -> el lado de la colita ("izquierda", "derecha") o nil si no sale.
function UI.Colita() return g and g.Colita and g.Colita:IsShown() and g.alfaColita or nil end

function UI.Acomodar()
	if not (g and f) then return end
	local y = -floor(4 * px() + 0.5)
	local lugares = alReves
		and { { "BOTTOMRIGHT", "TOPLEFT", 0, y }, { "BOTTOMLEFT", "TOPRIGHT", 0, y }, { "TOPRIGHT", "BOTTOMLEFT", 0, 0 }, { "TOPLEFT", "BOTTOMRIGHT", 0, 0 } }
		or { { "BOTTOMLEFT", "TOPRIGHT", 0, y }, { "BOTTOMRIGHT", "TOPLEFT", 0, y }, { "TOPLEFT", "BOTTOMRIGHT", 0, 0 }, { "TOPRIGHT", "BOTTOMLEFT", 0, 0 } }
	for i, p in ipairs(lugares) do
		g:ClearAllPoints()
		g:SetPoint(p[1], f, p[2], p[3], p[4])
		if not g:IsShown() or not UI.TapaJuego() then ponerColita(p[1]) return end
		if i == #lugares then break end
	end
	-- Tapa en todos lados: donde siempre.
	g:ClearAllPoints()
	g:SetPoint(lugares[1][1], f, lugares[1][2], lugares[1][3], lugares[1][4])
	ponerColita(lugares[1][1])
end

-- Al abrirse una de esas ventanas mientras habla, se vuelve a acomodar.
for _, ev in ipairs({ "MAIL_SHOW", "MERCHANT_SHOW", "BANKFRAME_OPENED", "AUCTION_HOUSE_SHOW", "TRADE_SHOW", "GUILDBANKFRAME_OPENED" }) do
	N.Evento(ev, function() N.Despues(0.1, function() if UI.Hablando() then UI.Acomodar() end end) end)
end

-- 1.4.0 (control): con el ratón encima espera, pero no para siempre (el
-- cursor quieto sobre el globo mientras juegas lo dejaba en pantalla), y
-- girando la cámara (el cursor escondido) no cuenta.
local ESPERA_RATON = 8 -- veces de 2 s
local function vencer(mio, vueltas)
	if mio ~= turnoGlobo or not (g and g:IsShown()) then return end
	vueltas = vueltas or 0
	local girando = IsMouselooking and IsMouselooking() and true or false
	if vueltas < ESPERA_RATON and not girando and (g:IsMouseOver() or (f and f:IsMouseOver())) then
		K.Despues(2, function() vencer(mio, vueltas + 1) end)
		return
	end
	UI.Callar()
end

function UI.Hablar(c)
	if not f then return end
	if not g then construirGlobo() end
	actual = c
	turnoGlobo = turnoGlobo + 1
	local mio = turnoGlobo
	g.Sale:Stop()
	g:SetAlpha(1)

	local acciones = type(c.acciones) == "table" and c.acciones or {}
	-- 1.2.6: su letra, más grande y a tu gusto (lya.letra; clic derecho).
	local letra = N.Get(ID, "letra")
	local rol = LETRA[letra] or LETRA.grande
	if g.Texto.alfaRol ~= rol then g.Texto.alfaRol = rol K.Fuente(g.Texto) end
	local escala = ESCALA[letra] or ESCALA.grande
	local w1 = ponerBoton(g.B1, acciones[1])
	local w2 = ponerBoton(g.B2, acciones[2])
	-- 1.8.0: lo que hace con el cuerpo (c.accion, Voz.lua) es su pose; con «Menos
	-- movimiento» no hay pose y el texto lo vuelve a decir, entre paréntesis.
	local menos = K.MenosMovimiento and K.MenosMovimiento() or false
	local dice = c.texto or ""
	if menos and type(c.accion) == "string" and c.accion ~= "" then
		dice = K.Tenir("textoSuave", "(" .. c.accion .. ")") .. " " .. dice
	end
	K.Escribir(g.Texto, K.Tenir(K.Clasico() and "oro" or "acento", L["Lya"] .. ":") .. " " .. dice)
	local botones = w1 + (w2 > 0 and w2 + 6 or 0)
	local natural = K.AnchoTexto(g.Texto) + 2 * PAD + 16
	-- Un dato curioso pide un globo un poco más ancho y alto (c.ancho, c.lineas).
	local tope = floor(max(ANCHO_MAX, min(420, tonumber(c.ancho) or ANCHO_MAX)) * escala)
	local ancho = max(ANCHO_MIN, min(tope, natural), botones + 2 * PAD)
	ancho = min(tope + 40, ancho)
	g:SetWidth(ancho)
	local y = PAD
	g.Texto:ClearAllPoints()
	g.Texto:SetPoint("TOPLEFT", g, "TOPLEFT", PAD, -y)
	-- 1.2.7: el globo compacto (lya.compacto): una sola línea, cortada con los
	-- tres puntos del juego; el texto completo, con el ratón encima.
	if N.Get(ID, "compacto") == true then
		K.Parrafo(g.Texto, ancho - 2 * PAD - 14, 1)
		g.Texto:SetWordWrap(false)
		y = y + K.AltoTexto(g.Texto)
	else
		y = y + K.Parrafo(g.Texto, ancho - 2 * PAD - 14, max(3, min(6, tonumber(c.lineas) or 3)) + (letra == "enorme" and 2 or 1))
	end
	if w1 > 0 then
		y = y + 8
		g.B1:ClearAllPoints()
		g.B1:SetPoint("TOPLEFT", g, "TOPLEFT", PAD, -y)
		if w2 > 0 then
			g.B2:ClearAllPoints()
			g.B2:SetPoint("LEFT", g.B1, "RIGHT", 6, 0)
		end
		y = y + K.ALTO.botonChico
	end
	g:SetHeight(y + PAD)
	local estaba = g:IsShown()
	g:Show()
	if not estaba then g.Entra:Stop() g.Entra:Play() end

	-- La pose mientras habla: la que pida (pedir con hambre), atenta si te
	-- ofrece algo, el aullido en una celebración. Se despierta para hablar y
	-- deja de correr (el globo va pegado a ella); si venía llegando o la
	-- estaban esperando, ya está en su lugar.
	if llegando() or esperando then
		enSuLugar()
		if pasajera == "correr" then pasajera = nil end
	end
	UI.Dormir(false)
	pararCarrera()
	if pasajera and pasajera ~= "saltar" then
		turnoPose = turnoPose + 1
		pasajera = nil
	end
	local pose = type(c.pose) == "string" and POSES[c.pose] and c.pose or nil
	-- 1.8.0: la pose de lo que hace (*se estira y bosteza*) o la de su cara
	-- (feliz menea la cola, triste se sienta con las orejas caídas); las de una
	-- vez (estirarse, buscarse la cola, comer; 1.8.1: bostezo y rascarse) pasan
	-- y vuelve a la de su cara o a la de hablar. Con «Menos movimiento», ninguna.
	local unaVez, brinca
	if not pose and not menos then
		local p = c.poseAccion or CARAS[c.cara]
		-- 1.8.1: con su freno puesto, la de antes (lo dicho y lo hecho no chocan)
		if EN_SU_LUGAR[p] and not UI.Toca(p) then p = EN_SU_LUGAR[p] end
		if p == "saltar" then brinca = true
		elseif p == "cola" or p == "estirarse" or p == "comer" or p == "bostezo" or p == "rascarse" then unaVez = p
		elseif type(p) == "string" and POSES[p] then pose = p end
		if (unaVez or brinca) and CARAS[c.cara] then pose = CARAS[c.cara] end
	end
	hablaPose = pose or ((c.cara == "atenta" or brinca or unaVez or w1 > 0) and "atenta") or nil
	ponerPose()
	UI.Acomodar()
	if c.aullar then
		UI.Aullar()
	elseif (c.salto and unaVez ~= "comer") or brinca then -- (1.8.0: comiendo no brinca)
		UI.Saltar()
	end
	if unaVez and not c.aullar then UI.Pose(unaVez) end
	-- 1.3.7 (70): suena solo en lo importante (y lo que pides); sus comentarios
	-- sueltos van callados. «Sonidos de Alfa» (nucleo.sonidos) manda.
	if N.Get(ID, "sonido") and (c.importante or c.pedido) then
		if N.Sonar then
			N.Sonar("lya", c.importante and 2 or 3)
		elseif SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then
			pcall(N.Sonido, SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON, "SFX")
		end
	end
	local secs = tonumber(c.segundos) or 8
	if w1 > 0 then secs = secs + 4 end
	K.Despues(secs, function() vencer(mio) end)
end

-- Se calla (con su fundido; ya = sin fundido).
-- 1.2.6: la tecla de su botón (Bindings.xml): hace lo del primer botón del
-- globo, como un clic. Uno que abre algo del juego (seguro) no: ese pide el
-- clic del juego. -> true si hizo algo.
function UI.Responder()
	local c = actual
	local a = UI.Hablando() and c and type(c.acciones) == "table" and c.acciones[1]
	if not (a and type(a.fn) == "function") or a.seguro then return false end
	K.Llamar(a.fn)
	UI.Callar()
	return true
end

function UI.Callar(ya)
	local habia = actual ~= nil
	actual = nil
	turnoGlobo = turnoGlobo + 1
	if f and hablaPose then
		hablaPose = nil
		ponerPose()
	end
	if g and g:IsShown() then
		if ya then
			g.Sale:Stop()
			g:Hide()
			g:SetAlpha(1)
		else
			g.Sale:Play()
		end
	end
	-- 1.3.1: lo importante que esperaba su turno (la cola de Cerebro.lua).
	if habia and M.AlCallarGlobo then N.Intentar("lya.alCallarGlobo", M.AlCallarGlobo) end
	if K.ActualizarEscPelea then K.ActualizarEscPelea() end -- 1.7.8 (pelea)
end

---------------------------------------------------------------------------
-- Mostrar u ocultar
---------------------------------------------------------------------------
function UI.Aplicar()
	local ver = M.Cerebro and M.Cerebro.Activa() or false
	if ver and not f then construirLya() end
	if not f then return end
	medir()
	lugar()
	f:SetShown(ver)
end

-- Un ajuste cambió: el tamaño, el lugar o el estilo del borde.
N.Escuchar("SETTING_CHANGED", function(path)
	if type(path) ~= "string" or not f then return end
	-- 1.2.7: el globo compacto se rehace al momento.
	if path == ID .. ".compacto" and UI.Hablando() and actual then UI.Hablar(actual) return end
	if path == ID .. ".tamano" or path == ID .. ".pos" or path == ID or path == "" then
		pararCarrera()
		medir()
		lugar()
		if UI.Hablando() then UI.Acomodar() end
	end
end)
