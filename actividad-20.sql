-- Catálogo real: ningún nodo debería quedar marcado como ciclo.
WITH RECURSIVE walk AS (
 SELECT unit_id,parent_unit_id,unit_name,0 AS depth
 FROM core.review_units WHERE unit_id=1
 UNION ALL
 SELECT u.unit_id,u.parent_unit_id,u.unit_name,w.depth+1
 FROM core.review_units u JOIN walk w ON u.parent_unit_id=w.unit_id
)
CYCLE unit_id SET is_cycle USING path
SELECT unit_id,unit_name,depth,is_cycle,path FROM walk ORDER BY depth,unit_id;

-- Control positivo aislado; las aristas no se insertan en core.
WITH RECURSIVE edges(parent_id,child_id) AS (
 VALUES (1,2),(2,3),(3,1),(1,4)
), walk(id,depth) AS (
 SELECT 1,0
 UNION ALL
 SELECT e.child_id,w.depth+1
 FROM edges e JOIN walk w ON e.parent_id=w.id
)
CYCLE id SET is_cycle USING path
SELECT id,depth,is_cycle,path FROM walk ORDER BY depth,id;