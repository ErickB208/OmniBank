-- Entrega principal: extensión del reporte de ventanas sobre OmniBank.
SELECT account_id, transaction_id, tx_timestamp, amount,
       SUM(amount) OVER (
         PARTITION BY account_id ORDER BY tx_timestamp, transaction_id
         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS rows_total,
       SUM(amount) OVER (
         PARTITION BY account_id ORDER BY tx_timestamp
         RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS range_total
FROM core.transactions
ORDER BY account_id, tx_timestamp, transaction_id;

-- Control diagnóstico aislado: dos filas comparten marca temporal.
WITH sample(id, at_time, amount) AS (
 VALUES (1, TIMESTAMPTZ '2026-09-01 10:00+00',10::numeric),
        (2, TIMESTAMPTZ '2026-09-01 10:00+00',20::numeric),
        (3, TIMESTAMPTZ '2026-09-02 10:00+00',30::numeric)
)
SELECT id, amount,
 SUM(amount) OVER (ORDER BY at_time,id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS rows_total,
 SUM(amount) OVER (ORDER BY at_time RANGE BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS range_total
FROM sample ORDER BY id;