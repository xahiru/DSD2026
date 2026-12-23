-- Structural and fixture assertions. Raises an error if any requirement fails.
DO $$
DECLARE
    table_count INTEGER;
    foreign_key_count INTEGER;
    primary_key_count INTEGER;
    unique_count INTEGER;
    column_difference_count INTEGER;
    primary_key_difference_count INTEGER;
    foreign_key_difference_count INTEGER;
    nullable_required_fk_count INTEGER;
    total_rows BIGINT;
BEGIN
    SELECT COUNT(*) INTO table_count
    FROM information_schema.tables
    WHERE table_schema = 'university'
      AND table_type = 'BASE TABLE';

    IF table_count <> 12 THEN
        RAISE EXCEPTION 'Expected 12 ERD tables, found %', table_count;
    END IF;

    SELECT COUNT(*) INTO foreign_key_count
    FROM pg_constraint AS c
    JOIN pg_namespace AS n ON n.oid = c.connamespace
    WHERE n.nspname = 'university'
      AND c.contype = 'f';

    IF foreign_key_count <> 15 THEN
        RAISE EXCEPTION 'Expected 15 foreign keys, found %', foreign_key_count;
    END IF;

    SELECT COUNT(*) INTO primary_key_count
    FROM pg_constraint AS c
    JOIN pg_namespace AS n ON n.oid = c.connamespace
    WHERE n.nspname = 'university'
      AND c.contype = 'p';

    SELECT COUNT(*) INTO unique_count
    FROM pg_constraint AS c
    JOIN pg_namespace AS n ON n.oid = c.connamespace
    WHERE n.nspname = 'university'
      AND c.contype = 'u';

    IF primary_key_count <> 12 OR unique_count <> 6 THEN
        RAISE EXCEPTION 'Expected 12 primary keys and 6 unique constraints; found % and %',
            primary_key_count, unique_count;
    END IF;

    WITH expected(table_name, column_name) AS (
        VALUES
            ('buildings','building_id'), ('buildings','building_name'),
            ('buildings','building_code'), ('buildings','location'), ('buildings','description'),
            ('facilities','facility_id'), ('facilities','facility_name'), ('facilities','description'),
            ('floors','floor_id'), ('floors','building_id'), ('floors','floor_number'), ('floors','floor_name'),
            ('maintenance_logs','log_id'), ('maintenance_logs','request_id'),
            ('maintenance_logs','technician_id'), ('maintenance_logs','action_description'),
            ('maintenance_logs','created_at'),
            ('maintenance_requests','request_id'), ('maintenance_requests','room_id'),
            ('maintenance_requests','reported_by'), ('maintenance_requests','assigned_to'),
            ('maintenance_requests','title'), ('maintenance_requests','description'),
            ('maintenance_requests','priority'), ('maintenance_requests','status'),
            ('maintenance_requests','created_at'),
            ('notifications','notification_id'), ('notifications','user_id'),
            ('notifications','title'), ('notifications','message'), ('notifications','is_read'),
            ('notifications','created_at'),
            ('reservation_history','history_id'), ('reservation_history','reservation_id'),
            ('reservation_history','old_status'), ('reservation_history','new_status'),
            ('reservation_history','changed_by'), ('reservation_history','changed_at'),
            ('reservations','reservation_id'), ('reservations','user_id'), ('reservations','room_id'),
            ('reservations','start_at'), ('reservations','end_at'), ('reservations','attendee_count'),
            ('reservations','status'), ('reservations','created_at'),
            ('roles','role_id'), ('roles','role_name'), ('roles','description'),
            ('room_facilities','room_id'), ('room_facilities','facility_id'), ('room_facilities','quantity'),
            ('rooms','room_id'), ('rooms','floor_id'), ('rooms','room_name'), ('rooms','room_code'),
            ('rooms','room_type'), ('rooms','capacity'), ('rooms','status'), ('rooms','description'),
            ('users','user_id'), ('users','role_id'), ('users','full_name'), ('users','email'),
            ('users','password_hash'), ('users','student_number'), ('users','account_status'),
            ('users','created_at')
    ),
    actual AS (
        SELECT table_name, column_name
        FROM information_schema.columns
        WHERE table_schema = 'university'
    ),
    differences AS (
        (SELECT table_name, column_name FROM expected
         EXCEPT
         SELECT table_name, column_name FROM actual)
        UNION ALL
        (SELECT table_name, column_name FROM actual
         EXCEPT
         SELECT table_name, column_name FROM expected)
    )
    SELECT COUNT(*) INTO column_difference_count FROM differences;

    IF column_difference_count <> 0 THEN
        RAISE EXCEPTION 'Approved ERD column mismatch count: %', column_difference_count;
    END IF;

    WITH expected(table_name, ordinal, column_name) AS (
        VALUES
            ('roles',1,'role_id'), ('users',1,'user_id'),
            ('buildings',1,'building_id'), ('floors',1,'floor_id'),
            ('rooms',1,'room_id'), ('facilities',1,'facility_id'),
            ('room_facilities',1,'room_id'), ('room_facilities',2,'facility_id'),
            ('reservations',1,'reservation_id'),
            ('reservation_history',1,'history_id'),
            ('maintenance_requests',1,'request_id'),
            ('maintenance_logs',1,'log_id'), ('notifications',1,'notification_id')
    ),
    actual AS (
        SELECT child.relname::TEXT AS table_name,
               key_column.ordinality::INTEGER AS ordinal,
               attribute.attname::TEXT AS column_name
        FROM pg_constraint AS c
        JOIN pg_class AS child ON child.oid = c.conrelid
        JOIN pg_namespace AS n ON n.oid = child.relnamespace
        CROSS JOIN LATERAL unnest(c.conkey) WITH ORDINALITY
            AS key_column(attnum, ordinality)
        JOIN pg_attribute AS attribute
          ON attribute.attrelid = child.oid
         AND attribute.attnum = key_column.attnum
        WHERE n.nspname = 'university'
          AND c.contype = 'p'
    ),
    differences AS (
        (SELECT table_name, ordinal, column_name FROM expected
         EXCEPT
         SELECT table_name, ordinal, column_name FROM actual)
        UNION ALL
        (SELECT table_name, ordinal, column_name FROM actual
         EXCEPT
         SELECT table_name, ordinal, column_name FROM expected)
    )
    SELECT COUNT(*) INTO primary_key_difference_count FROM differences;

    IF primary_key_difference_count <> 0 THEN
        RAISE EXCEPTION 'Approved ERD primary-key mapping mismatch count: %',
            primary_key_difference_count;
    END IF;

    WITH expected(table_name, constraint_name, referenced_table, local_column, referenced_column) AS (
        VALUES
            ('users','fk_users_roles','roles','role_id','role_id'),
            ('floors','fk_floors_buildings','buildings','building_id','building_id'),
            ('rooms','fk_rooms_floors','floors','floor_id','floor_id'),
            ('room_facilities','fk_room_facilities_rooms','rooms','room_id','room_id'),
            ('room_facilities','fk_room_facilities_facilities','facilities','facility_id','facility_id'),
            ('reservations','fk_reservations_users','users','user_id','user_id'),
            ('reservations','fk_reservations_rooms','rooms','room_id','room_id'),
            ('reservation_history','fk_history_reservations','reservations','reservation_id','reservation_id'),
            ('reservation_history','fk_history_users','users','changed_by','user_id'),
            ('maintenance_requests','fk_maintenance_rooms','rooms','room_id','room_id'),
            ('maintenance_requests','fk_maintenance_reported_by','users','reported_by','user_id'),
            ('maintenance_requests','fk_maintenance_assigned_to','users','assigned_to','user_id'),
            ('maintenance_logs','fk_logs_requests','maintenance_requests','request_id','request_id'),
            ('maintenance_logs','fk_logs_technicians','users','technician_id','user_id'),
            ('notifications','fk_notifications_users','users','user_id','user_id')
    ),
    actual AS (
        SELECT child.relname::TEXT AS table_name,
               c.conname::TEXT AS constraint_name,
               parent.relname::TEXT AS referenced_table,
               local_attribute.attname::TEXT AS local_column,
               referenced_attribute.attname::TEXT AS referenced_column
        FROM pg_constraint AS c
        JOIN pg_class AS child ON child.oid = c.conrelid
        JOIN pg_namespace AS n ON n.oid = child.relnamespace
        JOIN pg_class AS parent ON parent.oid = c.confrelid
        CROSS JOIN LATERAL unnest(c.conkey) WITH ORDINALITY
            AS local_key(attnum, ordinality)
        JOIN LATERAL unnest(c.confkey) WITH ORDINALITY
            AS referenced_key(attnum, ordinality)
          ON referenced_key.ordinality = local_key.ordinality
        JOIN pg_attribute AS local_attribute
          ON local_attribute.attrelid = child.oid
         AND local_attribute.attnum = local_key.attnum
        JOIN pg_attribute AS referenced_attribute
          ON referenced_attribute.attrelid = parent.oid
         AND referenced_attribute.attnum = referenced_key.attnum
        WHERE n.nspname = 'university'
          AND c.contype = 'f'
    ),
    differences AS (
        (SELECT table_name, constraint_name, referenced_table, local_column, referenced_column
         FROM expected
         EXCEPT
         SELECT table_name, constraint_name, referenced_table, local_column, referenced_column
         FROM actual)
        UNION ALL
        (SELECT table_name, constraint_name, referenced_table, local_column, referenced_column
         FROM actual
         EXCEPT
         SELECT table_name, constraint_name, referenced_table, local_column, referenced_column
         FROM expected)
    )
    SELECT COUNT(*) INTO foreign_key_difference_count FROM differences;

    IF foreign_key_difference_count <> 0 THEN
        RAISE EXCEPTION 'Approved ERD foreign-key mapping mismatch count: %',
            foreign_key_difference_count;
    END IF;

    SELECT COUNT(*) INTO nullable_required_fk_count
    FROM pg_constraint AS c
    JOIN pg_class AS child ON child.oid = c.conrelid
    JOIN pg_namespace AS n ON n.oid = child.relnamespace
    CROSS JOIN LATERAL unnest(c.conkey) AS key_column(attnum)
    JOIN pg_attribute AS attribute
      ON attribute.attrelid = child.oid
     AND attribute.attnum = key_column.attnum
    WHERE n.nspname = 'university'
      AND c.contype = 'f'
      AND NOT attribute.attnotnull
      AND NOT (child.relname = 'maintenance_requests'
               AND attribute.attname = 'assigned_to');

    IF nullable_required_fk_count <> 0
       OR NOT EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_schema = 'university'
             AND table_name = 'users'
             AND column_name = 'student_number'
             AND is_nullable = 'YES'
       )
       OR NOT EXISTS (
           SELECT 1 FROM information_schema.columns
           WHERE table_schema = 'university'
             AND table_name = 'maintenance_requests'
             AND column_name = 'assigned_to'
             AND is_nullable = 'YES'
       ) THEN
        RAISE EXCEPTION 'Approved ERD nullability mismatch';
    END IF;

    SELECT SUM(row_count) INTO total_rows
    FROM (
        SELECT COUNT(*) AS row_count FROM university.roles
        UNION ALL SELECT COUNT(*) FROM university.users
        UNION ALL SELECT COUNT(*) FROM university.buildings
        UNION ALL SELECT COUNT(*) FROM university.floors
        UNION ALL SELECT COUNT(*) FROM university.rooms
        UNION ALL SELECT COUNT(*) FROM university.facilities
        UNION ALL SELECT COUNT(*) FROM university.room_facilities
        UNION ALL SELECT COUNT(*) FROM university.reservations
        UNION ALL SELECT COUNT(*) FROM university.reservation_history
        UNION ALL SELECT COUNT(*) FROM university.maintenance_requests
        UNION ALL SELECT COUNT(*) FROM university.maintenance_logs
        UNION ALL SELECT COUNT(*) FROM university.notifications
    ) AS records;

    IF total_rows < 50 THEN
        RAISE EXCEPTION 'Expected at least 50 mock records, found %', total_rows;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM (VALUES
            ('roles'), ('users'), ('buildings'), ('floors'), ('rooms'),
            ('facilities'), ('room_facilities'), ('reservations'),
            ('reservation_history'), ('maintenance_requests'),
            ('maintenance_logs'), ('notifications')
        ) AS expected(table_name)
        WHERE NOT EXISTS (
            SELECT 1
            FROM information_schema.tables AS t
            WHERE t.table_schema = 'university'
              AND t.table_name = expected.table_name
              AND t.table_type = 'BASE TABLE'
        )
    ) THEN
        RAISE EXCEPTION 'One or more approved ERD tables are missing';
    END IF;
END;
$$;

SELECT 'database structure and seed assertions passed' AS result;
