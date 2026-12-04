
-- 1. Preparar los permisos del rol de aplicación
GRANT USAGE ON SCHEMA core TO omnibank_app;
GRANT SELECT ON core.accounts TO omnibank_app;
GRANT UPDATE (balance) ON core.accounts TO omnibank_app;

ALTER ROLE omnibank_app NOBYPASSRLS;

-- 2. Mantener la política de lectura por titular
DROP POLICY IF EXISTS accounts_select_by_customer
ON core.accounts;

CREATE POLICY accounts_select_by_customer
ON core.accounts
FOR SELECT
TO omnibank_app
USING (
    customer_id =
    NULLIF(current_setting('omnibank.customer_id', true), '')::uuid
);

-- 3. Crear la política de actualización
DROP POLICY IF EXISTS accounts_update_by_customer
ON core.accounts;

CREATE POLICY accounts_update_by_customer
ON core.accounts
FOR UPDATE
TO omnibank_app
USING (
    customer_id =
    NULLIF(current_setting('omnibank.customer_id', true), '')::uuid
    AND is_active = true
)
WITH CHECK (
    customer_id =
    NULLIF(current_setting('omnibank.customer_id', true), '')::uuid
    AND is_active = true
);

-- 4. Prueba reversible con el contexto de John
BEGIN;

SET LOCAL ROLE omnibank_app;

SELECT set_config(
    'omnibank.customer_id',
    '11111111-1111-1111-1111-111111111111',
    true
);

-- Comprobar que John puede consultar sus dos cuentas
SELECT account_number, customer_id, balance
FROM core.accounts
ORDER BY account_number;

-- Actualizar ACCT-1001: debe afectar una fila
UPDATE core.accounts
SET balance = balance + 1
WHERE account_number = 'ACCT-1001'
RETURNING account_number, balance;

-- Comprobar el cambio dentro de la transacción
SELECT account_number, balance
FROM core.accounts
WHERE account_number = 'ACCT-1001';

-- Comprobar que la cuenta de Jane no es visible
SELECT account_number, customer_id
FROM core.accounts
WHERE account_number = 'ACCT-2001';

-- Intentar actualizar ACCT-2001: debe afectar cero filas
WITH updated AS (
    UPDATE core.accounts
    SET balance = balance + 1
    WHERE account_number = 'ACCT-2001'
    RETURNING account_number
)
SELECT COUNT(*) AS filas_actualizadas
FROM updated;

-- Revertir el cambio y cualquier auditoría asociada
ROLLBACK;

-- 5. Verificar el balance original como administrador
SELECT account_number, balance
FROM core.accounts
WHERE account_number = 'ACCT-1001';

-- 6. Comprobar nuevamente la lectura sin contexto
BEGIN;

SET LOCAL ROLE omnibank_app;

SELECT COUNT(*) AS cuentas_sin_contexto
FROM core.accounts;

ROLLBACK;
