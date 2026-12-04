
-- 1. Preagregar las cuentas por titular
CREATE MATERIALIZED VIEW analytics.mv_customer_flow AS
WITH account_totals AS (
    SELECT
        customer_id,
        COUNT(*) AS account_count,
        SUM(balance) AS stored_balance_total
    FROM core.accounts
    GROUP BY customer_id
),

-- 2. Preagregar los movimientos por titular
activity_totals AS (
    SELECT
        a.customer_id,
        COUNT(t.transaction_id) AS total_events,
        SUM(t.amount) AS gross_volume,
        SUM(
            core.fn_signed_amount(t.tx_type, t.amount)
        ) AS net_recorded_flow
    FROM core.accounts AS a
    INNER JOIN core.transactions AS t
        ON t.account_id = a.account_id
    GROUP BY a.customer_id
)

-- 3. Unir los resultados conservando a todos los clientes
SELECT
    c.customer_id,
    COALESCE(ac.account_count, 0) AS account_count,
    COALESCE(ac.stored_balance_total, 0) AS stored_balance_total,
    COALESCE(act.total_events, 0) AS total_events,
    COALESCE(act.gross_volume, 0) AS gross_volume,
    COALESCE(act.net_recorded_flow, 0) AS net_recorded_flow
FROM core.customers AS c
LEFT JOIN account_totals AS ac
    ON ac.customer_id = c.customer_id
LEFT JOIN activity_totals AS act
    ON act.customer_id = c.customer_id;

-- 4. Crear una clave única por titular
CREATE UNIQUE INDEX idx_customer_flow_customer
ON analytics.mv_customer_flow (customer_id);

-- 5. Consultar el resumen ordenado por una clave estable
SELECT
    customer_id,
    account_count,
    stored_balance_total,
    total_events,
    gross_volume,
    net_recorded_flow
FROM analytics.mv_customer_flow
ORDER BY customer_id;

-- 6. Reconciliar clientes, cuentas y movimientos
SELECT
    (SELECT COUNT(*)
     FROM core.customers) AS clientes_fuente,

    (SELECT COUNT(*)
     FROM analytics.mv_customer_flow) AS clientes_materializados,

    (SELECT COUNT(*)
     FROM core.accounts) AS cuentas_fuente,

    (SELECT SUM(account_count)
     FROM analytics.mv_customer_flow) AS cuentas_materializadas,

    (SELECT COUNT(*)
     FROM core.transactions) AS movimientos_fuente,

    (SELECT SUM(total_events)
     FROM analytics.mv_customer_flow) AS movimientos_materializados;

-- 7. Comparar el volumen bruto con la tabla original
SELECT
    (SELECT SUM(amount)
     FROM core.transactions) AS volumen_fuente,

    (SELECT SUM(gross_volume)
     FROM analytics.mv_customer_flow) AS volumen_materializado;

-- 8. Consultar los datos de John
SELECT
    customer_id,
    account_count,
    total_events,
    gross_volume,
    net_recorded_flow
FROM analytics.mv_customer_flow
WHERE customer_id = '11111111-1111-1111-1111-111111111111';

-- 9. Consultar a Humberto y comprobar que conserva sus ceros
SELECT
    c.customer_id,
    COALESCE(m.account_count, 0) AS account_count,
    COALESCE(m.total_events, 0) AS total_events,
    COALESCE(m.gross_volume, 0) AS gross_volume,
    COALESCE(m.net_recorded_flow, 0) AS net_recorded_flow
FROM core.customers AS c
LEFT JOIN analytics.mv_customer_flow AS m
    ON m.customer_id = c.customer_id
WHERE m.customer_id IS NULL
   OR (
       COALESCE(m.account_count, 0) = 0
       AND COALESCE(m.total_events, 0) = 0
   );

-- 10. Para futuras actualizaciones de las tablas fuente:
-- REFRESH MATERIALIZED VIEW CONCURRENTLY
-- analytics.mv_customer_flow;
