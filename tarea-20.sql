
-- 1. Resumen del catálogo real
WITH RECURSIVE jerarquia(unit_id, parent_unit_id, depth) AS (
    SELECT unit_id, parent_unit_id, 0
    FROM core.review_units
    WHERE parent_unit_id IS NULL

    UNION ALL

    SELECT u.unit_id, u.parent_unit_id, j.depth + 1
    FROM core.review_units u
    JOIN jerarquia j ON u.parent_unit_id = j.unit_id
)
CYCLE unit_id SET is_cycle USING ruta
SELECT
    COUNT(*) AS visited_rows,
    MAX(depth) AS max_depth,
    COUNT(*) FILTER (WHERE is_cycle) AS cycle_rows
FROM jerarquia;

-- 2. Resumen de la muestra cíclica
WITH RECURSIVE aristas(origen, destino) AS (
    VALUES (1,2), (2,3), (3,1), (1,4)
),
recorrido(nodo, depth) AS (
    SELECT 1, 0

    UNION ALL

    SELECT a.destino, r.depth + 1
    FROM recorrido r
    JOIN aristas a ON a.origen = r.nodo
)
CYCLE nodo SET is_cycle USING ruta
SELECT
    COUNT(*) AS visited_rows,
    MAX(depth) AS max_depth,
    COUNT(*) FILTER (WHERE is_cycle) AS cycle_rows
FROM recorrido;
