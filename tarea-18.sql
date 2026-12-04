SELECT GROUPING(currency,account_type) AS subtotal_level,
       currency, account_type, COUNT(*) AS account_count, SUM(balance) AS balance_total
FROM core.accounts WHERE is_active
GROUP BY CUBE(currency,account_type)
ORDER BY subtotal_level,currency,account_type;
SELECT SUM(balance) AS direct_total FROM core.accounts WHERE is_active;