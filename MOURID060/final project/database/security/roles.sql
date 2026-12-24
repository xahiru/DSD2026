

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'university_student') THEN
        CREATE ROLE university_student NOLOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'university_technician') THEN
        CREATE ROLE university_technician NOLOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'university_app') THEN
        CREATE ROLE university_app LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'university_db_admin') THEN
        CREATE ROLE university_db_admin LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'university_restore_operator') THEN
        CREATE ROLE university_restore_operator LOGIN INHERIT CREATEDB NOCREATEROLE NOSUPERUSER;
    END IF;
END;
$$;

ALTER ROLE university_student NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER ROLE university_technician NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER ROLE university_app LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER ROLE university_db_admin LOGIN INHERIT NOSUPERUSER NOCREATEDB NOCREATEROLE;
ALTER ROLE university_restore_operator LOGIN INHERIT CREATEDB NOCREATEROLE NOSUPERUSER;

GRANT university_student TO university_app;
GRANT university_student TO university_admin;
GRANT university_technician TO university_admin;
