-- E2-25: dos juegos de reacción para el usuario común, elegidos por Wanda (29/12/2026).
--  * TIME_STOP (Frená justo, Atención): corre un reloj y hay que frenarlo en el segundo pedido.
--    params attempts, hideClock, visibleSeconds, varied, toleranceSeconds. content targetSeconds (el de siempre) y
--    variedTargets (los que se usan con varied). metrics {attempts, perfect, meanErrorMs}.
--    Sin tiempo objetivo, y sus tiempos van en segundos y no en Ms a propósito: el ritmo (E2-05) escala lo que termina
--    en Ms, y acá los 7 segundos tienen que ser 7 para todos.
--  * TAP_LIGHT (Tocá la luz, Atención): se enciende un cuadrado y hay que tocarlo antes de que se apague.
--    params gridSize, lights, litMs, gapMs, doubleRatio. content symbol (lo que se ve en el cuadrado encendido).
--    metrics {hits, misses, falseAlarms}; accuracy = max(0, (hits − falseAlarms) / (hits + misses)).
-- Tramos: Inicial = niveles 1 a 5, Intermedio = 6 a 12, Avanzado = 13 en adelante.
-- Quedan con active = FALSE hasta que el front tenga las dos mecánicas.

-- Público de un juego. NULL: es para todos. Con valor, ese juego solo existe para ese público.
ALTER TABLE exercises ADD COLUMN audience VARCHAR(20);
ALTER TABLE exercises ADD CONSTRAINT ck_exercises_audience CHECK (audience IN ('GENERAL', 'SUPERVISED'));

INSERT INTO exercises (id, code, name, type, category_id, modality, instructions, active, post_mvp, audience)
SELECT gen_random_uuid(), v.code, v.name, v.code, c.id, 'VISUAL', v.instructions, FALSE, FALSE, 'GENERAL'
FROM (VALUES
    ('TIME_STOP', 'Frená justo',
     'Arrancá el reloj y frenalo lo más cerca que puedas del segundo que se pide. Tenés cinco intentos.'),
    ('TAP_LIGHT', 'Tocá la luz',
     'Se van a ir encendiendo cuadrados. Tocá cada uno antes de que se apague.')
) AS v(code, name, instructions)
JOIN categories c ON c.code = 'ATENCION';

INSERT INTO exercise_level_curves (exercise_id, audience, curve)
SELECT e.id, 'GENERAL',
       CASE e.code
           WHEN 'TIME_STOP' THEN '{
               "params": {
                   "attempts":         {"base": 5},
                   "hideClock":        {"tiers": [{"from": 1, "value": false}, {"from": 6, "value": true}]},
                   "visibleSeconds":   {"tiers": [{"from": 1, "value": 3}, {"from": 13, "value": 2}]},
                   "varied":           {"tiers": [{"from": 1, "value": false}, {"from": 13, "value": true}]},
                   "toleranceSeconds": {"tiers": [
                       {"from": 1,  "value": {"base": 1.0, "step": -0.1,  "min": 0.6, "decimals": 2}},
                       {"from": 6,  "value": {"base": 2.0, "step": -0.15, "min": 1.1, "decimals": 2}},
                       {"from": 13, "value": {"base": 2.0, "step": -0.1,  "min": 0.8, "decimals": 2}}]}},
               "estimatedSeconds": {"base": 60}}'
           WHEN 'TAP_LIGHT' THEN '{
               "params": {
                   "gridSize":    {"tiers": [{"from": 1, "value": 3}, {"from": 13, "value": 4}]},
                   "lights":      {"base": 20, "step": 1, "every": 2, "max": 30},
                   "litMs":       {"tiers": [
                       {"from": 1,  "value": {"base": 1200, "step": -75, "min": 900}},
                       {"from": 6,  "value": {"base": 880,  "step": -30, "min": 700}},
                       {"from": 13, "value": {"base": 700,  "step": -20, "min": 500}}]},
                   "gapMs":       {"base": 450, "step": -10, "min": 300},
                   "doubleRatio": {"tiers": [
                       {"from": 1,  "value": 0},
                       {"from": 13, "value": {"base": 0.2, "step": 0.02, "max": 0.4, "decimals": 2}}]}},
               "estimatedSeconds": {"base": 35, "step": 1, "max": 50},
               "targetResponseMs": {"tiers": [
                   {"from": 1,  "value": {"base": 750, "step": -30, "min": 630}},
                   {"from": 6,  "value": {"base": 620, "step": -15, "min": 530}},
                   {"from": 13, "value": {"base": 530, "step": -10, "min": 420}}]}}'
       END::jsonb
FROM exercises e
WHERE e.code IN ('TIME_STOP', 'TAP_LIGHT');

-- Los objetivos variados promedian parecido entre variantes, para que ninguna sea más larga que las otras.
INSERT INTO exercise_variants (id, exercise_id, variant_key, content, active)
SELECT gen_random_uuid(), e.id, v.variant_key, v.content::jsonb, TRUE
FROM (VALUES
    ('TIME_STOP', 'pares',    '{"targetSeconds": 7, "variedTargets": [4, 6, 8, 10]}'),
    ('TIME_STOP', 'impares',  '{"targetSeconds": 7, "variedTargets": [5, 7, 9, 8]}'),
    ('TIME_STOP', 'salteados', '{"targetSeconds": 7, "variedTargets": [5, 6, 9, 11]}'),

    ('TAP_LIGHT', 'estrella', '{"symbol": "⭐"}'),
    ('TAP_LIGHT', 'pez',      '{"symbol": "🐠"}'),
    ('TAP_LIGHT', 'lamparita', '{"symbol": "💡"}')
) AS v(exercise_code, variant_key, content)
JOIN exercises e ON e.code = v.exercise_code;

INSERT INTO unlock_rules (exercise_id, min_level)
SELECT e.id, v.min_level
FROM (VALUES ('TAP_LIGHT', 2), ('TIME_STOP', 4)) AS v(code, min_level)
JOIN exercises e ON e.code = v.code;
