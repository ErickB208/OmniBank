
-- CUBE: subtotales y total general
SELECT
    currency,
    account_type,
    SUM(balance) AS saldo,
    GROUPING(currency) AS grupo_moneda,
    GROUPING(account_type) AS grupo_tipo,
    CASE
        WHEN GROUPING(currency) = 1
         AND GROUPING(account_type) = 1 THEN 'TOTAL GENERAL'
        WHEN GROUPING(currency) = 1 THEN 'SUBTOTAL POR TIPO'
        WHEN GROUPING(account_type) = 1 THEN 'SUBTOTAL POR MONEDA'
        ELSE 'DETALLE'
    END AS nivel
FROM accounts
WHERE status = 'ACTIVE'
GROUP BY CUBE(currency, account_type)
ORDER BY grupo_moneda, grupo_tipo, currency, account_type;

-- Comprobar saldo total independiente
SELECT SUM(balance) AS saldo_total
FROM accounts
WHERE status = 'ACTIVE';
