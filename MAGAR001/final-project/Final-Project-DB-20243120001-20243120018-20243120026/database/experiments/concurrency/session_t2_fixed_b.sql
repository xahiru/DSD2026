-- T2 - quota race, FIXED allocation (stored procedure), SESSION B.
-- Blocks on the cycle row lock until session A commits, then re-counts
-- the awards (3 already exist for quota 3) and creates 0 awards.
USE scholarship_db;

CALL sp_allocate_scholarships(9, @awards_created);
SELECT @awards_created AS awards_created_by_session_b;
