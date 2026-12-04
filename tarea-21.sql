
-- 1. Comprobar que la vista materializada está poblada
SELECT
    schemaname,
    matviewname,
    ispopulated
FROM pg_matviews
WHERE schemaname = 'analytics'
  AND matviewname = 'mv_monthly_account_volume';

-- 2. Comprobar que existe el índice único
SELECT
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'analytics'
  AND tablename = 'mv_monthly_account_volume';

-- 3. Refrescar la vista materializada concurrentemente
REFRESH MATERIALIZED VIEW CONCURRENTLY
analytics.mv_monthly_account_volume;

-- 4. Contar eventos y sumar volumen por mes
SELECT
    month,
    SUM(tx_count) AS total_events,
    SUM(gross_volume) AS total_volume
FROM analytics.mv_monthly_account_volume
GROUP BY month
ORDER BY month;

-- 5. Comparar directamente con la tabla original
SELECT
    DATE_TRUNC('month', tx_timestamp)::date AS month,
    COUNT(*) AS total_events,
    SUM(amount) AS total_volume
FROM core.transactions
GROUP BY DATE_TRUNC('month', tx_timestamp)::date
ORDER BY month;

-- 6. Comprobar que la vista normal conserva las cinco cuentas
SELECT COUNT(*) AS total_accounts
FROM analytics.vw_customer_activity;
