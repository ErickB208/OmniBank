-- Carga incremental con identificadores estables: repetirla no duplica eventos.
INSERT INTO core.transactions(transaction_id,account_id,tx_type,amount,tx_timestamp,description)
VALUES
 ('10000000-0000-0000-0000-000000000005',
  'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','WITHDRAWAL',75,
  '2026-10-01 10:00+00','Retiro histórico de octubre'),
 ('10000000-0000-0000-0000-000000000006',
  'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb','DEPOSIT',125,
  '2026-10-02 10:00+00','Depósito histórico de octubre')
ON CONFLICT (transaction_id) DO NOTHING;

-- Una fila por cuenta activa, incluso si no tiene eventos.
WITH account_volume AS (
 SELECT a.account_id,a.account_number,a.currency,
        COALESCE(SUM(t.amount),0) AS gross_volume
 FROM core.accounts a
 LEFT JOIN core.transactions t ON t.account_id=a.account_id
 WHERE a.is_active
 GROUP BY a.account_id,a.account_number,a.currency
)
SELECT account_number,currency,gross_volume,
       DENSE_RANK() OVER (PARTITION BY currency ORDER BY gross_volume DESC) AS volume_rank,
       NTILE(4) OVER (PARTITION BY currency ORDER BY gross_volume DESC,account_id) AS volume_quartile
FROM account_volume
ORDER BY currency,volume_rank,account_number;

SELECT account_id,transaction_id,amount,
       LAG(amount) OVER (PARTITION BY account_id ORDER BY tx_timestamp,transaction_id) AS previous_amount,
       LEAD(amount) OVER (PARTITION BY account_id ORDER BY tx_timestamp,transaction_id) AS next_amount
FROM core.transactions
ORDER BY account_id,tx_timestamp,transaction_id;

SELECT COUNT(*) AS events_after_load FROM core.transactions;