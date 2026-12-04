
-- Comprobar el número total de movimientos
SELECT COUNT(*) AS total_eventos
FROM transactions;

-- Comprobar los movimientos de ACCT-1001
SELECT
    account_id,
    COUNT(*) AS cantidad_movimientos,
    AVG(amount) AS promedio,
    SUM(amount) AS volumen_total
FROM transactions
WHERE account_id = 'ACCT-1001'
GROUP BY account_id;
