-- E2-26: Caza de Símbolos Cambiante (catálogo de Wanda), sobre «Buscar el símbolo» (SYMBOL_SEARCH), con escala por
-- público (E2-23) y tramos: Inicial = niveles 1 a 5, Intermedio = 6 a 12, Avanzado = 13 en adelante.
--
-- La partida tiene una o más consignas (phases). Cada consigna arma una grilla nueva con su objetivo; los objetivos de
-- las otras consignas aparecen como distractores, así hay que soltar la regla vieja. Una consigna termina al encontrar
-- todos sus objetivos, al tocar «Listo» o, si hay tiempo, al terminarse su parte del tiempo (timeLimitMs / phases).
--
-- Usuario común: crece en velocidad, cantidad de cambios y parecido de los distractores.
--   Inicial: grilla 4x4, 1 objetivo fijo, pocos tipos de distractor.
--   Intermedio: grilla 5x5, la consigna cambia 1 vez.
--   Avanzado: grilla 6x6, la consigna cambia cada 8 segundos, distractores muy parecidos al objetivo y cada error
--   resta 1,5 s.
-- Supervisado: crece en precisión y regla, sin apuro y sin tiempo objetivo.
--   Inicial: grilla 3x3 con íconos grandes, 1 objetivo, sin límite de tiempo.
--   Intermedio: grilla de 3 columnas por 4 filas, más tipos de distractor, una sola consigna.
--   Avanzado: grilla 4x4 y un cambio de consigna suave, avisado con un sonido y una pausa de 2 segundos.
--
-- Parámetros: gridSize (grilla cuadrada) o gridCols y gridRows, targets (objetivos por consigna), phases,
-- timeLimitMs (de toda la partida; no está si timed es false), timed, distractorKinds (cuántos símbolos distintos de
-- distractor), similar (usa los parecidos de lookalikes), penaltyMs (tiempo que resta cada error) y switchPauseMs
-- (pausa al cambiar de consigna).
-- Contenido: targets (objetivos posibles, en orden), symbols (distractores) y lookalikes (objetivo → parecidos). Se
-- conserva target, el objetivo de siempre, para las sesiones abiertas.
-- metrics {hits, misses, falseAlarms} de toda la partida; accuracy = max(0, (hits − falseAlarms) / objetivos).

UPDATE exercises
SET name = 'Caza de símbolos',
    instructions = 'Mirá el símbolo de arriba y tocá todas las veces que aparece en la grilla. Atento: la consigna puede cambiar.'
WHERE code = 'SYMBOL_SEARCH';

UPDATE exercise_level_curves
SET curve = '{
    "params": {
        "gridSize":        {"tiers": [{"from": 1, "value": 4}, {"from": 6, "value": 5}, {"from": 13, "value": 6}]},
        "targets":         {"tiers": [{"from": 1,  "value": {"base": 3, "step": 1, "max": 5}},
                                      {"from": 6,  "value": {"base": 4, "step": 1, "every": 2, "max": 6}},
                                      {"from": 13, "value": {"base": 4, "step": 1, "every": 3, "max": 7}}]},
        "phases":          {"tiers": [{"from": 1,  "value": 1}, {"from": 6, "value": 2},
                                      {"from": 13, "value": {"base": 3, "step": 1, "every": 3, "max": 6}}]},
        "timeLimitMs":     {"tiers": [{"from": 1,  "value": {"base": 20000, "step": -1000, "min": 16000}},
                                      {"from": 6,  "value": {"base": 30000, "step": -1000, "min": 22000}},
                                      {"from": 13, "value": {"base": 24000, "step": 8000, "every": 3, "max": 48000}}]},
        "timed":           {"tiers": [{"from": 1, "value": true}]},
        "distractorKinds": {"tiers": [{"from": 1,  "value": {"base": 2, "step": 1, "every": 2, "max": 4}},
                                      {"from": 6,  "value": {"base": 4, "step": 1, "every": 3, "max": 6}},
                                      {"from": 13, "value": 6}]},
        "similar":         {"tiers": [{"from": 1, "value": false}, {"from": 13, "value": true}]},
        "penaltyMs":       {"tiers": [{"from": 1, "value": 0}, {"from": 13, "value": 1500}]},
        "switchPauseMs":   {"tiers": [{"from": 1, "value": 1000}]}},
    "estimatedSeconds": {"tiers": [{"from": 1, "value": 30}, {"from": 6, "value": 40},
                                   {"from": 13, "value": {"base": 35, "step": 8, "every": 3, "max": 60}}]},
    "targetResponseMs": {"tiers": [{"from": 1,  "value": {"base": 12000, "step": -300, "min": 9000}},
                                   {"from": 6,  "value": {"base": 11000, "step": -300, "min": 8000}},
                                   {"from": 13, "value": {"base": 6000, "step": -100, "min": 5000}}]}
}'::jsonb
WHERE audience = 'GENERAL' AND exercise_id = (SELECT id FROM exercises WHERE code = 'SYMBOL_SEARCH');

INSERT INTO exercise_level_curves (exercise_id, audience, curve)
SELECT e.id, 'SUPERVISED', '{
    "params": {
        "gridCols":        {"tiers": [{"from": 1, "value": 3}, {"from": 13, "value": 4}]},
        "gridRows":        {"tiers": [{"from": 1, "value": 3}, {"from": 6, "value": 4}]},
        "targets":         {"tiers": [{"from": 1, "value": 2}, {"from": 6, "value": 3}]},
        "phases":          {"tiers": [{"from": 1, "value": 1}, {"from": 13, "value": 2}]},
        "timed":           {"tiers": [{"from": 1, "value": false}]},
        "distractorKinds": {"tiers": [{"from": 1, "value": 2}, {"from": 6, "value": {"base": 3, "step": 1, "every": 2, "max": 5}},
                                      {"from": 13, "value": 4}]},
        "similar":         {"tiers": [{"from": 1, "value": false}]},
        "penaltyMs":       {"tiers": [{"from": 1, "value": 0}]},
        "switchPauseMs":   {"tiers": [{"from": 1, "value": 2000}]}},
    "estimatedSeconds": {"tiers": [{"from": 1, "value": 45}, {"from": 6, "value": 55}, {"from": 13, "value": 70}]}
}'::jsonb
FROM exercises e WHERE e.code = 'SYMBOL_SEARCH';

-- Las variantes de siempre suman más objetivos (para cambiar de consigna) y sus parecidos.
UPDATE exercise_variants v SET content = c.content::jsonb
FROM (VALUES
    ('letras',  '{"target": "E", "targets": ["E", "R", "P"], "symbols": ["F", "B", "L", "H", "T", "K"],
                  "lookalikes": {"E": ["F", "B"], "R": ["B", "K"], "P": ["F", "B"]}}'),
    ('numeros', '{"target": "6", "targets": ["6", "9", "3"], "symbols": ["8", "0", "5", "2"],
                  "lookalikes": {"6": ["8", "0", "5"], "9": ["8", "0"], "3": ["8", "5"]}}'),
    ('figuras', '{"target": "★", "targets": ["★", "▲", "●"], "symbols": ["☆", "✦", "✶", "✩", "△", "○"],
                  "lookalikes": {"★": ["☆", "✶", "✩"], "▲": ["△"], "●": ["○"]}}')
) AS c(variant_key, content)
WHERE v.variant_key = c.variant_key
  AND v.exercise_id = (SELECT id FROM exercises WHERE code = 'SYMBOL_SEARCH');

-- Objetos cotidianos, bien distintos entre sí, solo para el supervisado.
INSERT INTO exercise_variants (id, exercise_id, variant_key, content, active, audience)
SELECT gen_random_uuid(), e.id, v.variant_key, v.content::jsonb, TRUE, 'SUPERVISED'
FROM (VALUES
    ('cotidianos-casa', '{"target": "☕", "targets": ["☕", "🔑", "👓"],
        "symbols": ["🍞", "⌚", "🧦", "🌻", "🍎", "📞", "☂️"],
        "names": {"☕": "tazas", "🔑": "llaves", "👓": "anteojos"}}'),
    ('cotidianos-comida', '{"target": "🍎", "targets": ["🍎", "🍞", "🧀"],
        "symbols": ["🔑", "👕", "🌳", "⌚", "🐶", "🥛", "🌂"],
        "names": {"🍎": "manzanas", "🍞": "panes", "🧀": "quesos"}}')
) AS v(variant_key, content)
CROSS JOIN exercises e WHERE e.code = 'SYMBOL_SEARCH';
