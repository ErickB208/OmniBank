CREATE TABLE IF NOT EXISTS core.review_units (
 unit_id integer PRIMARY KEY,
 parent_unit_id integer REFERENCES core.review_units(unit_id),
 unit_name text NOT NULL
);
INSERT INTO core.review_units(unit_id,parent_unit_id,unit_name) VALUES
 (1,NULL,'Central'),(2,1,'Revisión norte'),(3,1,'Revisión sur'),(4,2,'Equipo de cuentas')
ON CONFLICT (unit_id) DO NOTHING;
WITH RECURSIVE tree AS (
 SELECT unit_id,parent_unit_id,unit_name,0 AS depth,ARRAY[unit_id] AS path
 FROM core.review_units WHERE parent_unit_id IS NULL
 UNION ALL
 SELECT child.unit_id,child.parent_unit_id,child.unit_name,tree.depth+1,tree.path||child.unit_id
 FROM core.review_units child JOIN tree ON child.parent_unit_id=tree.unit_id
 WHERE tree.depth < 10
)
SELECT unit_id,parent_unit_id,unit_name,depth,path FROM tree ORDER BY path;