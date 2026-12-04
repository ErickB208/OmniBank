
ANALYZE audit.universal_cdc_ledger;
ANALYZE core.transactions;
SELECT event_id,record_id,recorded_at,payload->>'new_balance' AS new_balance
FROM audit.universal_cdc_ledger
WHERE event_type='BALANCE_UPDATED' AND payload ? 'new_balance';
EXPLAIN (ANALYZE, BUFFERS)
SELECT event_id FROM audit.universal_cdc_ledger WHERE payload ? 'new_balance';
EXPLAIN (ANALYZE, BUFFERS)
SELECT transaction_id FROM core.transactions
WHERE to_tsvector('spanish',coalesce(description,'')) @@ plainto_tsquery('spanish','Abono');
REFRESH MATERIALIZED VIEW CONCURRENTLY analytics.mv_monthly_account_volume;
SELECT (SELECT COUNT(*) FROM core.transactions) AS base_count,
       (SELECT COALESCE(SUM(tx_count),0) FROM analytics.mv_monthly_account_volume) AS materialized_count,
       (SELECT COALESCE(SUM(amount),0) FROM core.transactions) AS base_volume,
       (SELECT COALESCE(SUM(gross_volume),0) FROM analytics.mv_monthly_account_volume) AS materialized_volume;
