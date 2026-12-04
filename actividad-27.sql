
-- 1. Crear el rol limitado para la aplicación
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles
        WHERE rolname = 'omnibank_app'
    ) THEN
        CREATE ROLE omnibank_app NOLOGIN;
    END IF;
END;
$$;

-- Evitar que el rol pueda omitir las políticas RLS
ALTER ROLE omnibank_app NOBYPASSRLS;

-- 2. Conceder únicamente los permisos necesarios
GRANT USAGE ON SCHEMA core TO omnibank_app;
GRANT SELECT ON core.accounts TO omnibank_app;

-- 3. Activar la seguridad por fila
ALTER TABLE core.accounts ENABLE ROW LEVEL SECURITY;

-- 4. Crear la política de lectura por titular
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

-- 5. Probar el aislamiento con el rol de aplicación
BEGIN;

SET LOCAL ROLE omnibank_app;

-- Primera prueba: sin contexto debe mostrar cero cuentas
SELECT COUNT(*) AS cuentas_sin_contexto
FROM core.accounts;

-- Segunda prueba: establecer el contexto de John
SELECT set_config(
    'omnibank.customer_id',
    '11111111-1111-1111-1111-111111111111',
    true
);

-- Consultar únicamente las cuentas pertenecientes a John
SELECT account_number, customer_id
FROM core.accounts
ORDER BY account_number;

-- Limpiar el rol y el contexto mediante rollback
ROLLBACK;
