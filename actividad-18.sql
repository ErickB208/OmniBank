
-- 1. Comprobar el saldo total de cuentas activas
SELECT SUM(balance) AS saldo_total
FROM accounts
WHERE status = 'ACTIVE';

-- 2. ROLLUP: detalles, subtotales y total general
SELECT
    currency,
    account_type,
    SUM(balance) AS saldo,
    GROUPING(currency, account_type) AS nivel
FROM accounts
WHERE status = 'ACTIVE'
GROUP BY ROLLUP(currency, account_type)
ORDER BY currency, account_type;

-- 3. GROUPING SETS: grupos específicos
SELECT
    currency,
    account_type,
    SUM(balance) AS saldo,
    GROUPING(currency, account_type) AS nivel
FROM accounts
WHERE status = 'ACTIVE'
GROUP BY GROUPING SETS (
    (currency, account_type),
    (currency),
    ()
)
ORDER BY currency, account_type;
