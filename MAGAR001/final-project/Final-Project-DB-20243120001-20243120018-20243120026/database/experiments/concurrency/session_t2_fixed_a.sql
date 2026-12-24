-- T2 - quota race, FIXED allocation (stored procedure), SESSION A.
-- sp_allocate_scholarships locks the cycle row with SELECT ... FOR UPDATE,
-- so session B waits at that line until this transaction commits.
USE scholarship_db;

CALL sp_allocate_scholarships(9, @awards_created);
SELECT @awards_created AS awards_created_by_session_a;
