-- E2-27: Secuencia Inversa con Filtro (catálogo de Wanda), sobre «Secuencia inversa» (REVERSE_SEQUENCE), con escala
-- por público (E2-23) y tramos: Inicial = niveles 1 a 5, Intermedio = 6 a 12, Avanzado = 13 en adelante.
--
-- Usuario común: crece en largo, carga y filtro.
--   Inicial: se encienden posiciones de una grilla 3x3 (4 posiciones); se repiten al revés.
--   Intermedio: grilla 4x4 (5 posiciones) y una pregunta rápida que distrae antes de responder.
--   Avanzado: grilla 4x4, 6 elementos de colores distintos (cada color con su forma, por daltonismo); se repite al
--   revés ignorando los de un color.
-- Supervisado: crece en largo y en sostener sin apuro, sin límite de tiempo.
--   Inicial: 2 botones grandes con color y sonido; se tocan al revés.
--   Intermedio: 3 botones, con más tiempo para mirar cada uno.
--   Avanzado: 4 botones y una pausa de 3 segundos antes de poder responder.
--
-- Parámetros: mode ("grid" o "buttons"; sin mode, símbolos como antes), gridSize, buttons, sequenceLength (lo que se
-- muestra), itemDisplayMs, distractorQuestion, colored, ignoreCount (cuántos del color a ignorar; la respuesta es lo
-- que queda), answerDelayMs. El front arma la secuencia esperada y calcula el puntaje parcial como siempre (E2-12):
-- metrics length (largo esperado, ya sin los ignorados), substitutions, omissions, insertions y transpositions.
-- Las filas 1 a 10 de exercise_levels de este juego se borran: eran la escala vieja y mandaban sobre la curva.

UPDATE exercises
SET instructions = 'Mirá el orden en que se encienden y repetilo al revés: empezá por el último.'
WHERE code = 'REVERSE_SEQUENCE';

DELETE FROM exercise_levels
WHERE exercise_id = (SELECT id FROM exercises WHERE code = 'REVERSE_SEQUENCE');

UPDATE exercise_level_curves
SET curve = '{
    "params": {
        "mode":               {"tiers": [{"from": 1, "value": "grid"}]},
        "gridSize":           {"tiers": [{"from": 1, "value": 3}, {"from": 6, "value": 4}]},
        "sequenceLength":     {"tiers": [{"from": 1,  "value": {"base": 4, "step": 1, "every": 3, "max": 6}},
                                         {"from": 6,  "value": {"base": 5, "step": 1, "every": 3, "max": 7}},
                                         {"from": 13, "value": {"base": 6, "step": 1, "every": 3, "max": 10}}]},
        "itemDisplayMs":      {"tiers": [{"from": 1,  "value": {"base": 900, "step": -40, "min": 700}},
                                         {"from": 6,  "value": {"base": 800, "step": -30, "min": 600}},
                                         {"from": 13, "value": {"base": 800, "step": -30, "min": 450}}]},
        "distractorQuestion": {"tiers": [{"from": 1, "value": false}, {"from": 6, "value": true}]},
        "colored":            {"tiers": [{"from": 1, "value": false}, {"from": 13, "value": true}]},
        "ignoreCount":        {"tiers": [{"from": 1, "value": 0},
                                         {"from": 13, "value": {"base": 2, "step": 1, "every": 4, "max": 3}}]},
        "answerDelayMs":      {"tiers": [{"from": 1, "value": 0}]}},
    "estimatedSeconds": {"tiers": [{"from": 1,  "value": {"base": 40, "step": 3, "max": 60}},
                                   {"from": 6,  "value": {"base": 50, "step": 3, "max": 75}},
                                   {"from": 13, "value": {"base": 60, "step": 3, "max": 120}}]}
}'::jsonb
WHERE audience = 'GENERAL' AND exercise_id = (SELECT id FROM exercises WHERE code = 'REVERSE_SEQUENCE');

INSERT INTO exercise_level_curves (exercise_id, audience, curve)
SELECT e.id, 'SUPERVISED', '{
    "params": {
        "mode":               {"tiers": [{"from": 1, "value": "buttons"}]},
        "buttons":            {"tiers": [{"from": 1, "value": 2}, {"from": 6, "value": 3}, {"from": 13, "value": 4}]},
        "sequenceLength":     {"tiers": [{"from": 1,  "value": {"base": 2, "step": 1, "every": 3, "max": 3}},
                                         {"from": 6,  "value": {"base": 3, "step": 1, "every": 4, "max": 4}},
                                         {"from": 13, "value": {"base": 4, "step": 1, "every": 4, "max": 6}}]},
        "itemDisplayMs":      {"tiers": [{"from": 1, "value": 1500}, {"from": 6, "value": 1800}]},
        "distractorQuestion": {"tiers": [{"from": 1, "value": false}]},
        "colored":            {"tiers": [{"from": 1, "value": false}]},
        "ignoreCount":        {"tiers": [{"from": 1, "value": 0}]},
        "answerDelayMs":      {"tiers": [{"from": 1, "value": 0}, {"from": 13, "value": 3000}]}},
    "estimatedSeconds": {"tiers": [{"from": 1, "value": 35}, {"from": 6, "value": 40}, {"from": 13, "value": 50}]}
}'::jsonb
FROM exercises e WHERE e.code = 'REVERSE_SEQUENCE';
