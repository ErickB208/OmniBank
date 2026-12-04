GRANT UPDATE (balance,updated_at) ON core.accounts TO omnibank_app;
CREATE POLICY account_owner_update ON core.accounts FOR UPDATE TO omnibank_app
USING (customer_id=NULLIF(current_setting('omnibank.customer_id',true),'')::uuid AND is_active)
WITH CHECK (customer_id=NULLIF(current_setting('omnibank.customer_id',true),'')::uuid AND is_active);

-- Prueba aislada del comportamiento esperado.
BEGIN;
SET LOCAL ROLE omnibank_app;
DO $$
DECLARE n integer;
BEGIN
 SELECT COUNT(*) INTO n FROM core.accounts;
 ASSERT n=0, 'RLS without context';
 PERFORM set_config('omnibank.customer_id','11111111-1111-1111-1111-111111111111',true);
 SELECT COUNT(*) INTO n FROM core.accounts;
 ASSERT n=2, 'RLS own accounts';
 UPDATE core.accounts SET balance=balance+1 WHERE account_number='ACCT-1001';
 GET DIAGNOSTICS n=ROW_COUNT;
 ASSERT n=1, 'owner UPDATE';
 UPDATE core.accounts SET balance=balance+1 WHERE account_number='ACCT-2001';
 GET DIAGNOSTICS n=ROW_COUNT;
 ASSERT n=0, 'foreign UPDATE';
END $$;
ROLLBACK;
SELECT account_number,balance FROM core.accounts WHERE account_number='ACCT-1001';
BEGIN;
SET LOCAL ROLE omnibank_app;
SELECT COUNT(*) AS without_context_again FROM core.accounts;
ROLLBACK;