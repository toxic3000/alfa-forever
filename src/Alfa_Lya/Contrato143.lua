-- Alfa - Lya: lo nuevo de la 1.4.3 para los demás módulos. toxic3000 / La Jauría.
-- GPL-3.0. Todo opcional: quien lo use, con guardas (type(fn) == "function").
--
--   AlfaLya.LoNuevoParaTi(puntos, n) -> { { icono, titulo, texto, ver }, ... }   (LoNuevo.lua)
--   AlfaLya.Esencial()  AlfaLya.EsencialPendiente() -> bool                       (Esencial.lua)
--   AlfaLya.AjustesNivel() -> { nivel, titulo, texto, cambios } | nil              (Sugerencias.lua)
--   AlfaLya.AplicarAjustesNivel(nivel)  AlfaLya.DescartarAjustesNivel(nivel)
--   AlfaLya.ComentarFicha(datosDeLaFicha) -> true si habló                        (TuFicha.lua)
--   AlfaLya.Animo() -> { clave, nombre, porque, icono, tono }                     (Animo.lua)
--   AlfaLya.Logros() -> lista   AlfaLya.AbrirLogros()                             (Logros.lua)
--   AlfaLya.Descanso() -> { pct, lleno, descansando, nivel } | nil                (Descanso.lua)
--   AlfaLya.HistoriaParaDiscord() -> texto   AlfaLya.CopiarHistoria()            (Compartir.lua)
--   AlfaLya.YaLoDijo(texto) -> bool (esta semana)                                 (Memoria.lua)

local ADDON, M = ...

local API = type(AlfaLya) == "table" and AlfaLya or {}
AlfaLya = API

local function de(t, nombre) return function(...) local x = M[t] if x and x[nombre] then return x[nombre](...) end return nil end end

API.LoNuevoParaTi = de("LoNuevo", "Para")
-- 1.4.5 (24): cada módulo le pasa a Lya sus puntos de la versión (LoNuevo.lua).
API.LoNuevoAgregar = de("LoNuevo", "Agregar")
API.LoNuevoTodos = de("LoNuevo", "Todos")
API.Esencial = de("Esencial", "Empezar")
API.EsencialPendiente = function() local Es = M.Esencial return Es and Es.Pendiente() or false end
API.AjustesNivel = de("Sugerencias", "Pendiente")
API.AplicarAjustesNivel = de("Sugerencias", "Aplicar")
API.DescartarAjustesNivel = de("Sugerencias", "Descartar")
API.ComentarFicha = de("TuFicha", "Comentar")
API.Animo = de("Animo", "Estado")
API.Logros = de("Logros", "Lista")
API.AbrirLogros = de("Logros", "Abrir")
API.Descanso = de("Descanso", "Leer")
API.HistoriaParaDiscord = de("Compartir", "Texto")
API.CopiarHistoria = de("Compartir", "Abrir")
API.YaLoDijo = de("Memoria", "EstaSemana")
