-- Private, non-business security metadata. The approved 12-table ERD remains
-- unchanged; cryptographic functions and the signing-key store are separate
-- from the application schema.
BEGIN;

CREATE SCHEMA IF NOT EXISTS university_crypto;
CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA university_crypto;

CREATE SCHEMA IF NOT EXISTS university_security;

DO $$
DECLARE
    extension_schema NAME;
BEGIN
    SELECT n.nspname
      INTO extension_schema
      FROM pg_extension AS e
      JOIN pg_namespace AS n ON n.oid = e.extnamespace
     WHERE e.extname = 'pgcrypto';

    IF extension_schema <> 'university_crypto' THEN
        EXECUTE 'ALTER EXTENSION pgcrypto SET SCHEMA university_crypto';
    END IF;
END;
$$;

CREATE TABLE IF NOT EXISTS university_security.actor_signing_keys (
    key_name VARCHAR(50) PRIMARY KEY,
    key_material BYTEA NOT NULL CHECK (octet_length(key_material) >= 32),
    rotated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

REVOKE ALL ON SCHEMA university_security FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA university_security FROM PUBLIC;

COMMIT;
