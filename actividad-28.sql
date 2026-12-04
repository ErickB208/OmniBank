
-- 1. Comprobar que transaction_id no tiene duplicados
-- La clave primaria de core.transactions garantiza su unicidad.
SELECT transaction_id, COUNT(*) AS repeticiones
FROM core.transactions
GROUP BY transaction_id
HAVING COUNT(*) > 1;

-- 2. Crear la vista de flujo registrado por cuenta y evento
CREATE OR REPLACE VIEW analytics.vw_account_recorded_flow AS
SELECT
    t.transaction_id,
    t.account_id,
    a.customer_id,
    a.account_number,
    t.tx_timestamp,
    t.tx_type,
    t.amount AS gross_amount,

    -- Flujo con signo según el tipo de transacción
    core.fn_signed_amount(t.tx_type, t.amount)
        AS net_recorded_flow,

    -- Volumen bruto acumulado por cuenta
    SUM(t.amount) OVER (
        PARTITION BY t.account_id
        ORDER BY t.tx_timestamp, t.transaction_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS gross_volume_cumulative,

    -- Eventos dentro de las 72 horas anteriores, incluida la fila actual
    COUNT(*) OVER (
        PARTITION BY t.account_id
        ORDER BY t.tx_timestamp
        RANGE BETWEEN INTERVAL '72 hours' PRECEDING
                  AND CURRENT ROW
    ) AS events_last_72h

FROM core.transactions AS t
INNER JOIN core.accounts AS a
    ON a.account_id = t.account_id;

-- 3. Consultar los eventos registrados
SELECT
    transaction_id,
    account_number,
    customer_id,
    tx_timestamp,
    tx_type,
    gross_amount,
    net_recorded_flow,
    gross_volume_cumulative,
    events_last_72h
FROM analytics.vw_account_recorded_flow
ORDER BY account_number, tx_timestamp, transaction_id;

-- 4. Crear el resumen materializado por cliente
CREATE MATERIALIZED VIEW analytics.mv_customer_portfolio_close AS
WITH account_totals AS (
    -- Contar cuentas distintas por titular
    SELECT
        customer_id,
        COUNT(DISTINCT account_id) AS distinct_accounts
    FROM core.accounts
    GROUP BY customer_id
),
activity_totals AS (
    -- Preagregar eventos y medidas antes de unir con clientes
    SELECT
        customer_id,
        COUNT(*) AS total_events,
        SUM(gross_amount) AS gross_volume,
        SUM(net_recorded_flow) AS net_recorded_flow,
        MAX(events_last_72h) AS max_events_72h
    FROM analytics.vw_account_recorded_flow
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    COALESCE(at.distinct_accounts, 0) AS distinct_accounts,
    COALESCE(act.total_events, 0) AS total_events,
    COALESCE(act.gross_volume, 0) AS gross_volume,
    COALESCE(act.net_recorded_flow, 0) AS net_recorded_flow,
    COALESCE(act.max_events_72h, 0) AS max_events_72h
FROM core.customers AS c
LEFT JOIN account_totals AS at
    ON at.customer_id = c.customer_id
LEFT JOIN activity_totals AS act
    ON act.customer_id = c.customer_id;

-- 5. Consultar el cierre analítico
SELECT
    customer_id,
    distinct_accounts,
    total_events,
    gross_volume,
    net_recorded_flow,
    max_events_72h
FROM analytics.mv_customer_portfolio_close
ORDER BY customer_id;

-- 6. Comparar el total de movimientos con la tabla original
SELECT
    (SELECT COUNT(*)
     FROM core.transactions) AS transactions_originales,
    (SELECT SUM(total_events)
     FROM analytics.mv_customer_portfolio_close) AS eventos_resumidos;

-- 7. Crear un índice único para permitir refresco concurrente
CREATE UNIQUE INDEX IF NOT EXISTS
    idx_customer_portfolio_close_customer
ON analytics.mv_customer_portfolio_close (customer_id);

-- 8. Refrescar la vista materializada cuando existan cambios
REFRESH MATERIALIZED VIEW CONCURRENTLY
analytics.mv_customer_portfolio_close;
