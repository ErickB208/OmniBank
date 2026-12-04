
SELECT
    t.transaction_id,
    t.account_id,
    a.currency,
    t.amount,
    AVG(t.amount) OVER (
        PARTITION BY t.account_id
    ) AS promedio_cuenta,
    AVG(t.amount) OVER (
        PARTITION BY a.currency
    ) AS promedio_moneda,
    SUM(t.amount) OVER (
        PARTITION BY t.account_id
        ORDER BY t.tx_timestamp, t.transaction_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS volumen_acumulado
FROM transactions t
JOIN accounts a ON t.account_id = a.account_id
ORDER BY t.account_id, t.tx_timestamp, t.transaction_id;
