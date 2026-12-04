CREATE SCHEMA IF NOT EXISTS analytics;
CREATE OR REPLACE VIEW analytics.vw_customer_activity AS
SELECT a.account_id,a.account_number,c.email,COUNT(t.transaction_id) AS tx_count,
       COALESCE(SUM(t.amount),0) AS gross_volume
FROM core.accounts a JOIN core.customers c USING (customer_id)
LEFT JOIN core.transactions t USING (account_id)
GROUP BY a.account_id,a.account_number,c.email;

CREATE MATERIALIZED VIEW IF NOT EXISTS analytics.mv_monthly_account_volume AS
SELECT account_id,date_trunc('month',tx_timestamp)::date AS month,
       COUNT(*) AS tx_count,SUM(amount) AS gross_volume
FROM core.transactions
GROUP BY account_id,date_trunc('month',tx_timestamp)::date
WITH DATA;
CREATE UNIQUE INDEX IF NOT EXISTS uq_mv_monthly_account_volume
ON analytics.mv_monthly_account_volume(account_id,month);
SELECT account_id,month,tx_count,gross_volume
FROM analytics.mv_monthly_account_volume ORDER BY account_id,month;