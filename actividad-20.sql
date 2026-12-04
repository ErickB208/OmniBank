
-- 1. Comprobar ciclos en la jerarquía real
WITH RECURSIVE jerarquia(unit_id, parent_unit_id, profundidad) AS (
    SELECT unit_id, parent_unit_id, 0
    FROM core.review_units
    WHERE parent_unit_id IS NULL

    UNION ALL

    SELECT u.unit_id, u.parent_unit_id, j.profundidad + 1
    FROM core.review_units u
    JOIN jerarquia j ON u.parent_unit_id = j.unit_id
)
CYCLE unit_id SET ciclo USING ruta
SELECT * FROM jerarquia
ORDER BY profundidad, unit_id;

-- 2. Demostrar CYCLE con datos aislados
WITH RECURSIVE aristas(origen, destino) AS (
    VALUES (1, 2), (2, 3), (3, 1), (1, 4)
),
recorrido(nodo) AS (
    SELECT 1

    UNION ALL

    SELECT a.destino
    FROM recorrido r
    JOIN aristas a ON a.origen = r.nodo
)
CYCLE nodo SET ciclo USING ruta
SELECT nodo, ciclo, ruta
FROM recorrido;
