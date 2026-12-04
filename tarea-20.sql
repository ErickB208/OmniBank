-- Entrega principal: control de la jerarquía real de OmniBank.
WITH RECURSIVE walk AS (
 SELECT unit_id,parent_unit_id,0 AS depth
 FROM core.review_units WHERE unit_id=1
 UNION ALL
 SELECT u.unit_id,u.parent_unit_id,w.depth+1
 FROM core.review_units u JOIN walk w ON u.parent_unit_id=w.unit_id
) CYCLE unit_id SET is_cycle USING path
SELECT COUNT(*) AS visited_rows, MAX(depth) AS max_depth,
       COUNT(*) FILTER (WHERE is_cycle) AS cycle_rows
FROM walk;

-- Control positivo aislado: una arista regresa al nodo inicial.
WITH RECURSIVE edges(parent_id,child_id) AS (
 VALUES (1,2),(2,3),(3,1),(1,4)
), walk(id,depth) AS (
 SELECT 1,0
 UNION ALL
 SELECT e.child_id,w.depth+1 FROM edges e JOIN walk w ON e.parent_id=w.id
) CYCLE id SET is_cycle USING path
SELECT COUNT(*) AS visited_rows, MAX(depth) AS max_depth,
       COUNT(*) FILTER (WHERE is_cycle) AS cycle_rows
FROM walk;