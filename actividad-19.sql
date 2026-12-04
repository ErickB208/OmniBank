
-- 1. Crear tabla e insertar unidades
CREATE TABLE IF NOT EXISTS core.review_units (
    unit_id INTEGER PRIMARY KEY,
    parent_unit_id INTEGER REFERENCES core.review_units(unit_id),
    unit_name TEXT NOT NULL
);

INSERT INTO core.review_units
VALUES
(1, NULL, 'Central'),
(2, 1, 'Revisión norte'),
(3, 1, 'Revisión sur'),
(4, 2, 'Equipo de cuentas')
ON CONFLICT (unit_id) DO NOTHING;

-- 2. Recorrer la jerarquía
WITH RECURSIVE jerarquia AS (
    SELECT unit_id, parent_unit_id, unit_name, 0 AS profundidad,
           ARRAY[unit_id] AS ruta
    FROM core.review_units
    WHERE parent_unit_id IS NULL

    UNION ALL

    SELECT u.unit_id, u.parent_unit_id, u.unit_name,
           j.profundidad + 1,
           j.ruta || u.unit_id
    FROM core.review_units u
    JOIN jerarquia j ON u.parent_unit_id = j.unit_id
)
SELECT * FROM jerarquia
ORDER BY profundidad, unit_id;

-- 3. Comprobar unidades alcanzadas
SELECT COUNT(*) AS total_unidades
FROM core.review_units;

-- 4. Comprobar el linaje del equipo de cuentas
WITH RECURSIVE jerarquia AS (
    SELECT unit_id, parent_unit_id, unit_name, 0 AS profundidad
    FROM core.review_units
    WHERE parent_unit_id IS NULL

    UNION ALL

    SELECT u.unit_id, u.parent_unit_id, u.unit_name,
           j.profundidad + 1
    FROM core.review_units u
    JOIN jerarquia j ON u.parent_unit_id = j.unit_id
)
SELECT *
FROM jerarquia
WHERE unit_id = 4;
