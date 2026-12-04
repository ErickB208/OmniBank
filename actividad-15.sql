
-- Una fila por evento: la media se calcula dentro de cada cuenta.
SELECT t.transaction_id,a.account_number,t.tx_timestamp,t.amount,
       ROUND(AVG(t.amount) OVER (PARTITION BY t.account_id),2) AS account_average,
       SUM(t.amount) OVER (
         PARTITION BY t.account_id
         ORDER BY t.tx_timestamp,t.transaction_id
         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_gross_volume
FROM core.transactions t
JOIN core.accounts a ON a.account_id=t.account_id
ORDER BY a.account_number,t.tx_timestamp,t.transaction_id;

SELECT COUNT(*) AS recorded_events FROM core.transactions;
SELECT a.account_number,t.amount,t.tx_timestamp
FROM core.transactions t JOIN core.accounts a USING(account_id)
WHERE a.account_number='ACCT-1001'
ORDER BY t.tx_timestamp,t.transaction_id;