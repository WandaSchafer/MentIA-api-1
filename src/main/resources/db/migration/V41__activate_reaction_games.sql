-- E2-25: el front ya tiene Frená justo y Tocá la luz (V40), así que se encienden.
UPDATE exercises SET active = TRUE WHERE code IN ('TIME_STOP', 'TAP_LIGHT');
