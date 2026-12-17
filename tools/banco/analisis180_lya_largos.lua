-- Análisis de la 1.8.0 (voz de Lya, punto 7): cuántos textos de Lya pasan de 120 letras en cada idioma y
-- si Vz.Partir los deja todos en 120 o menos (una letra china o coreana cuenta doble). No es una prueba.
--   LYA_IDIOMAS=<archivo.lua> python -I tools/escena.py analisis180_lya_largos.lua
--   (el archivo lo arma un script con { esMX = {...}, enUS = {...}, deDE = {...}, ... }: Textos.lua y textos/<loc>/*.json)
PRUEBA_AREA("1.8.0 lya largos")
PRUEBA_ENTRAR()
local Vz = NS_OF("Alfa_Lya").Voz
local textos = dofile(os.getenv("LYA_IDIOMAS"))
local orden = { "esMX", "enUS", "deDE", "frFR", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }
for _, loc in ipairs(orden) do
  local largos, quedan, frase, pausa, partes = 0, 0, 0, 0, 0
  for _, t in ipairs(textos[loc] or {}) do
    if Vz.Letras(t) > Vz.TOPE then
      largos = largos + 1
      local p = Vz.Partir(t)
      partes = partes + #p
      local mal = false
      for _, x in ipairs(p) do if Vz.Letras(x) > Vz.TOPE then mal = true end end
      if mal then quedan = quedan + 1 end
      if #p > 1 and p[1]:sub(-3) == "…" and p[2]:sub(1, 3) == "…" then pausa = pausa + 1 else frase = frase + 1 end
    end
  end
  print(("LARGOS %s: %d textos, %d de más de 120 letras → %d globos; cortados al final de una frase %d, en una pausa con «…» %d; siguen largos %d")
    :format(loc, #(textos[loc] or {}), largos, partes, frase, pausa, quedan))
end
PRUEBA_FIN()
