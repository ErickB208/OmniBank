SELECT CASE WHEN GROUPING(currency)=1 THEN 'TODAS' ELSE currency::text END AS currency,
       CASE WHEN GROUPING(account_type)=1 THEN 'TODOS' ELSE account_type::text END AS account_type,
       GROUPING(currency,account_type) AS subtotal_level, SUM(balance) AS balance_total
FROM core.accounts WHERE is_active
GROUP BY ROLLUP(currency,account_type) ORDER BY GROUPING(currency,account_type),currency,account_type;

SELECT CASE WHEN GROUPING(currency)=1 THEN 'TODAS' ELSE currency::text END AS currency,
       CASE WHEN GROUPING(account_type)=1 THEN 'TODOS' ELSE account_type::text END AS account_type,
       GROUPING(currency,account_type) AS subtotal_level,SUM(balance) AS balance_total
FROM core.accounts WHERE is_active
GROUP BY GROUPING SETS ((currency,account_type),(currency),())
ORDER BY GROUPING(currency,account_type),currency,account_type;
SELECT SUM(balance) AS direct_total FROM core.accounts WHERE is_active;