
-- 1. Crear el esquema
CREATE SCHEMA IF NOT EXISTS analytics;

-- 2. Vista normal: conserva las cinco cuentas
CREATE OR REPLACE VIEW analytics.vw_customer_activity AS
SELECT
    a.account_id,
    a.account_number,
    COALESCE(m.tx_count, 0) AS tx_count,
    COALESCE(m.gross_volume, 0) AS gross_volume
FROM core.accounts a
LEFT JOIN (
    SELECT
        account_id,
        COUNT(*) AS tx_count,
        SUM(amount) AS gross_volume
    FROM core.transactions
    GROUP BY account_id
) m ON a.account_id = m.account_id;

-- 3. Vista materializada: volumen por cuenta y mes
CREATE MATERIALIZED VIEW analytics.mv_monthly_account_volume AS
SELECT
    account_id,
    DATE_TRUNC('month', tx_timestamp)::date AS month,
    COUNT(*) AS tx_count,
    SUM(amount) AS gross_volume
FROM core.transactions
GROUP BY account_id, DATE_TRUNC('month', tx_timestamp)::date;

-- 4. Índice único para permitir el refresco concurrente
CREATE UNIQUE INDEX uq_monthly_account_volume
ON analytics.mv_monthly_account_volume (account_id, month);

-- 5. Verificar la vista normal
SELECT *
FROM analytics.vw_customer_activity
ORDER BY account_id;

-- 6. Verificar la vista materializada
SELECT *
FROM analytics.mv_monthly_account_volume
ORDER BY account_id, month;

-- 7. Comprobar las sumas de la vista materializada
SELECT
    SUM(tx_count) AS total_events,
    SUM(gross_volume) AS total_volume
FROM analytics.mv_monthly_account_volume;

-- 8. Refrescar la vista materializada cuando sea necesario
REFRESH MATERIALIZED VIEW CONCURRENTLY
analytics.mv_monthly_account_volume;
