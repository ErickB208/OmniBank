SELECT account_id, transaction_id, amount,
       SUM(amount) OVER (PARTITION BY account_id ORDER BY tx_timestamp, transaction_id
                         ROWS BETWEEN 1 PRECEDING AND CURRENT ROW) AS last_two_gross,
       AVG(amount) OVER (PARTITION BY account_id ORDER BY tx_timestamp, transaction_id
                         ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
                         EXCLUDE CURRENT ROW) AS other_movements_average
FROM core.transactions ORDER BY account_id, tx_timestamp, transaction_id;