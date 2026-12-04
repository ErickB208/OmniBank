WITH monthly AS (
 SELECT account_id, date_trunc('month',tx_timestamp)::date AS month, SUM(amount) AS gross_volume
 FROM core.transactions GROUP BY account_id, date_trunc('month',tx_timestamp)::date
), compared AS (
 SELECT *, LAG(month) OVER w AS previous_month,
           LAG(gross_volume) OVER w AS previous_volume
 FROM monthly WINDOW w AS (PARTITION BY account_id ORDER BY month)
)
SELECT account_id, month, gross_volume, previous_month, previous_volume,
       gross_volume - previous_volume AS observed_month_delta,
       (previous_month = (month - INTERVAL '1 month')::date) AS consecutive_month
FROM compared ORDER BY account_id, month;
SELECT date_trunc('month',tx_timestamp)::date AS month,
       COUNT(*) AS event_count,COUNT(DISTINCT account_id) AS account_month_groups
FROM core.transactions GROUP BY 1 ORDER BY 1;