v
-- 1. Crear la función para contar transacciones por cuenta
CREATE OR REPLACE FUNCTION core.fn_account_tx_count(p_account_id uuid)
RETURNS bigint
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_tx_count bigint;
BEGIN
    SELECT COUNT(*)
    INTO v_tx_count
    FROM core.transactions
    WHERE account_id = p_account_id;

    RETURN v_tx_count;
END;
$$;

-- 2. Probar la función con ACCT-3002 y ACCT-1001
SELECT
    a.account_number,
    core.fn_account_tx_count(a.account_id) AS function_count
FROM core.accounts a
WHERE a.account_number IN ('ACCT-3002', 'ACCT-1001')
ORDER BY a.account_number;

-- 3. Comparar con COUNT(*) directo
SELECT
    a.account_number,
    COUNT(t.transaction_id) AS direct_count
FROM core.accounts a
LEFT JOIN core.transactions t
    ON t.account_id = a.account_id
WHERE a.account_number IN ('ACCT-3002', 'ACCT-1001')
GROUP BY a.account_id, a.account_number
ORDER BY a.account_number;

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
  AND p.proname = 'fn_account_tx_count';
