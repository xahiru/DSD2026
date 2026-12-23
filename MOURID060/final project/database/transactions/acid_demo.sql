-- Atomicity and durability: this idempotent marker is committed once.
BEGIN;
INSERT INTO university.notifications (user_id, title, message)
SELECT user_id, 'ACID demo durable marker',
       'Committed transaction marker used by the database ACID demonstration.'
FROM university.users
WHERE email = 'ahmed@university.edu'
  AND NOT EXISTS (
      SELECT 1
      FROM university.notifications AS n
      WHERE n.user_id = university.users.user_id
        AND n.title = 'ACID demo durable marker'
  );
COMMIT;

-- A committed row remains visible in a later transaction (durability).
SELECT notification_id, user_id, title, created_at
FROM university.notifications
WHERE title = 'ACID demo durable marker';

-- SAVEPOINT and ROLLBACK TO undo only work after the savepoint.
BEGIN;
UPDATE university.notifications
   SET is_read = TRUE
 WHERE title = 'ACID demo durable marker';
SAVEPOINT before_temporary_change;
UPDATE university.notifications
   SET message = 'This temporary update will be rolled back to the savepoint.'
 WHERE title = 'ACID demo durable marker';
ROLLBACK TO SAVEPOINT before_temporary_change;
COMMIT;

-- Full rollback: the temporary flag change does not persist.
BEGIN;
UPDATE university.notifications
   SET is_read = NOT is_read
 WHERE title = 'ACID demo durable marker';
ROLLBACK;

SELECT notification_id, is_read, message
FROM university.notifications
WHERE title = 'ACID demo durable marker';
