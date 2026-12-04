
-- 1. Crear la función para calcular el volumen bruto
CREATE OR REPLACE FUNCTION core.fn_customer_gross(p_customer_id uuid)
RETURNS numeric
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_gross_volume numeric;
BEGIN
    SELECT COALESCE(SUM(t.amount), 0)
    INTO v_gross_volume
    FROM core.accounts a
    JOIN core.transactions t
        ON t.account_id = a.account_id
    WHERE a.customer_id = p_customer_id;

    RETURN v_gross_volume;
END;
$$;

-- 2. Probar la función con John y Humberto
SELECT
    c.first_name,
    core.fn_customer_gross(c.customer_id) AS function_volume
FROM core.customers c
WHERE c.first_name IN ('John', 'Humberto')
ORDER BY c.first_name;

-- 3. Comparar con una agregación directa independiente
SELECT
    c.first_name,
    COALESCE(SUM(t.amount), 0) AS direct_volume
FROM core.customers c
LEFT JOIN core.accounts a
    ON a.customer_id = c.customer_id
LEFT JOIN core.transactions t
    ON t.account_id = a.account_id
WHERE c.first_name IN ('John', 'Humberto')
GROUP BY c.customer_id, c.first_name
ORDER BY c.first_name;

-- 4. Consultar las propiedades de la función
SELECT
    n.nspname AS schema_name,
    p.proname AS function_name,
    pg_get_function_result(p.oid) AS return_type,
    p.provolatile AS volatility
FROM pg_proc p
JOIN pg_namespace n
    ON n.oid = p.pronamespace
WHERE n.nspname = 'core'
  AND p.proname = 'fn_customer_gross';
