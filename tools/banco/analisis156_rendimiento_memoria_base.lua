-- Análisis 1.5.6 (rendimiento): memoria viva con los addons que se pidieron (ver analisis156 en notas).
collectgarbage("collect") collectgarbage("collect")
print(string.format("VIVA %.1f MB", collectgarbage("count") / 1024))
