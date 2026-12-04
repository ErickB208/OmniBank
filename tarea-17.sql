
-- 1. Reporte de los seis movimientos reales
SELECT
    transaction_id,
    account_id,
    tx_timestamp,
    amount,
    SUM(amount) OVER (
        PARTITION BY account_id
        ORDER BY tx_timestamp, transaction_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS acumulado_rows,
    SUM(amount) OVER (
        PARTITION BY account_id
        ORDER BY tx_timestamp
        RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS acumulado_range
FROM transactions
ORDER BY account_id, tx_timestamp, transaction_id;

-- 2. Prueba aislada con fechas repetidas
WITH muestra(id, fecha, amount) AS (
    VALUES
        (1, DATE '2026-10-01', 10),
        (2, DATE '2026-10-01', 20),
        (3, DATE '2026-10-02', 30)
)
SELECT
    id,
    fecha,
    amount,
    SUM(amount) OVER (
        ORDER BY fecha, id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS acumulado_rows,
    SUM(amount) OVER (
        ORDER BY fecha
        RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS acumulado_range
FROM muestra
ORDER BY fecha, id;

