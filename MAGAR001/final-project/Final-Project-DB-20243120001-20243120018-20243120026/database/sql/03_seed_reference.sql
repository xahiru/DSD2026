-- =====================================================================
-- File    : 03_seed_reference.sql
-- Purpose : Reference / master data: faculties, departments, terms,
--           scholarship categories, scholarships, reviewers,
--           scholarship cycles and the scoring rubric per cycle.
-- =====================================================================

USE scholarship_db;

-- Faculties -----------------------------------------------------------
INSERT INTO faculty (faculty_id, faculty_name) VALUES
  (1, 'Faculty of Computing and Information'),
  (2, 'Faculty of Business and Economics');

-- Departments ---------------------------------------------------------
INSERT INTO department (dept_id, dept_code, dept_name, faculty_id) VALUES
  (1, 'CS',   'Computer Science',            1),
  (2, 'SE',   'Software Engineering',        1),
  (3, 'DS',   'Data Science',                1),
  (4, 'ACCT', 'Accounting',                  2),
  (5, 'FIN',  'Finance',                     2),
  (6, 'IB',   'International Business',      2);

-- Academic terms ------------------------------------------------------
INSERT INTO academic_term (term_id, term_name, start_date, end_date, is_current) VALUES
  (1, '2024-2025 Fall',   '2024-09-01', '2025-01-15', FALSE),
  (2, '2024-2025 Spring', '2025-02-20', '2025-07-10', FALSE),
  (3, '2025-2026 Fall',   '2025-09-01', '2026-01-15', FALSE),
  (4, '2025-2026 Spring', '2026-02-20', '2026-07-10', FALSE),
  (5, '2026-2027 Fall',   '2026-09-01', '2027-01-15', TRUE);

-- Scholarship categories ---------------------------------------------
INSERT INTO scholarship_category (category_id, category_name, default_amount) VALUES
  (1, 'Merit-based',  3000.00),
  (2, 'Need-based',   5000.00),
  (3, 'Research',     4000.00),
  (4, 'Service',      2000.00),
  (5, 'Special Talent', 2500.00);

-- Scholarships --------------------------------------------------------
INSERT INTO scholarship (scholarship_id, scholarship_code, scholarship_name, category_id, sponsor, description) VALUES
  (1, 'NES', 'National Encouragement Scholarship', 2, 'Ministry of Education',
       'Awarded to high-achieving students with demonstrated financial need.'),
  (2, 'AES', 'Academic Excellence Scholarship', 1, 'Yunnan University',
       'Awarded to students with outstanding academic performance.'),
  (3, 'RIG', 'Research Innovation Grant', 3, 'Research Office',
       'Supports undergraduate research projects and innovation work.'),
  (4, 'VSA', 'Volunteer Service Award', 4, 'Student Affairs Office',
       'Recognises outstanding community and volunteer service.'),
  (5, 'STA', 'Special Talent Scholarship', 5, 'Alumni Association',
       'For students with exceptional talent in arts, sports or innovation.'),
  (6, 'EHG', 'Emergency Hardship Grant', 2, 'Student Aid Centre',
       'One-off support for students facing sudden hardship.');

-- Reviewers (two per department) --------------------------------------
INSERT INTO reviewer (reviewer_id, staff_no, full_name, email, phone, dept_id, title, max_load) VALUES
  (1,  'R001', 'Dr. Li Ming',    'li.ming@ynu.edu.cn',    '13900010001', 1, 'Associate Professor', 10),
  (2,  'R002', 'Dr. Wang Hong',  'wang.hong@ynu.edu.cn',  '13900010002', 1, 'Professor',           10),
  (3,  'R003', 'Dr. Chen Hao',   'chen.hao@ynu.edu.cn',   '13900010003', 2, 'Associate Professor', 10),
  (4,  'R004', 'Dr. Zhang Yan',  'zhang.yan@ynu.edu.cn',  '13900010004', 2, 'Professor',           10),
  (5,  'R005', 'Dr. Liu Wei',    'liu.wei@ynu.edu.cn',    '13900010005', 3, 'Associate Professor', 10),
  (6,  'R006', 'Dr. Sun Mei',    'sun.mei@ynu.edu.cn',    '13900010006', 3, 'Lecturer',            10),
  (7,  'R007', 'Dr. Zhao Qiang', 'zhao.qiang@ynu.edu.cn', '13900010007', 4, 'Professor',           10),
  (8,  'R008', 'Dr. Wu Lina',    'wu.lina@ynu.edu.cn',    '13900010008', 4, 'Associate Professor', 10),
  (9,  'R009', 'Dr. Zhou Jun',   'zhou.jun@ynu.edu.cn',   '13900010009', 5, 'Associate Professor', 10),
  (10, 'R010', 'Dr. Zheng Xue',  'zheng.xue@ynu.edu.cn',  '13900010010', 5, 'Lecturer',            10),
  (11, 'R011', 'Dr. Xu Tao',     'xu.tao@ynu.edu.cn',     '13900010011', 6, 'Associate Professor', 10),
  (12, 'R012', 'Dr. Hu Min',     'hu.min@ynu.edu.cn',     '13900010012', 6, 'Professor',           10);

-- Scholarship cycles --------------------------------------------------
-- Cycles 1-8  : past cycles, already completed with awards.
-- Cycle  9    : reviewing, quota 3, 6 reviewed candidates
--               -> used by the quota-race concurrency experiment.
-- Cycle 10    : closed (evaluating), reviews partly submitted.
-- Cycle 11    : OPEN now (window relative to NOW) -> submission demo.
-- Cycle 12    : draft (not yet open).
INSERT INTO scholarship_cycle
  (cycle_id, scholarship_id, term_id, quota, award_amount, min_gpa, min_credits,
   max_family_income, open_date, deadline, status) VALUES
  (1,  1, 1, 4, 5000.00, 3.00, 40, 20000.00, '2024-09-10 00:00:00', '2024-10-10 23:59:59', 'completed'),
  (2,  2, 1, 3, 3000.00, 3.50, 40,     NULL, '2024-09-10 00:00:00', '2024-10-10 23:59:59', 'completed'),
  (3,  1, 2, 4, 5000.00, 3.00, 50, 20000.00, '2025-03-01 00:00:00', '2025-03-31 23:59:59', 'completed'),
  (4,  2, 2, 3, 3000.00, 3.50, 50,     NULL, '2025-03-01 00:00:00', '2025-03-31 23:59:59', 'completed'),
  (5,  3, 2, 2, 4000.00, 3.20, 50,     NULL, '2025-03-01 00:00:00', '2025-03-31 23:59:59', 'completed'),
  (6,  1, 3, 4, 5000.00, 3.00, 60, 20000.00, '2025-09-10 00:00:00', '2025-10-10 23:59:59', 'completed'),
  (7,  2, 3, 3, 3000.00, 3.50, 60,     NULL, '2025-09-10 00:00:00', '2025-10-10 23:59:59', 'completed'),
  (8,  4, 3, 2, 2000.00, 2.80, 60,     NULL, '2025-09-10 00:00:00', '2025-10-10 23:59:59', 'completed'),
  (9,  1, 4, 3, 5000.00, 3.00, 60, 25000.00, '2026-03-01 00:00:00', '2026-03-31 23:59:59', 'reviewing'),
  (10, 2, 4, 2, 3000.00, 3.40, 60,     NULL, '2026-03-01 00:00:00', '2026-03-31 23:59:59', 'closed'),
  (11, 3, 5, 2, 4000.00, 3.20, 60,     NULL, DATE_SUB(NOW(), INTERVAL 10 DAY), DATE_ADD(NOW(), INTERVAL 20 DAY), 'open'),
  (12, 4, 5, 3, 2000.00, 2.80, 60,     NULL, DATE_ADD(NOW(), INTERVAL 5 DAY),  DATE_ADD(NOW(), INTERVAL 30 DAY), 'draft');

-- Scoring rubric: 2 criteria per cycle, weights always add up to 100 ----
INSERT INTO cycle_criterion (criterion_id, cycle_id, criterion_name, weight, max_score) VALUES
  (1,  1,  'Academic Performance', 60, 100), (2,  1,  'Financial Need',       40, 100),
  (3,  2,  'Academic Performance', 70, 100), (4,  2,  'Extracurricular',      30, 100),
  (5,  3,  'Academic Performance', 60, 100), (6,  3,  'Financial Need',       40, 100),
  (7,  4,  'Academic Performance', 70, 100), (8,  4,  'Extracurricular',      30, 100),
  (9,  5,  'Research Potential',   60, 100), (10, 5,  'Academic Performance', 40, 100),
  (11, 6,  'Academic Performance', 60, 100), (12, 6,  'Financial Need',       40, 100),
  (13, 7,  'Academic Performance', 70, 100), (14, 7,  'Extracurricular',      30, 100),
  (15, 8,  'Service Impact',       60, 100), (16, 8,  'Academic Performance', 40, 100),
  (17, 9,  'Academic Performance', 60, 100), (18, 9,  'Financial Need',       40, 100),
  (19, 10, 'Academic Performance', 70, 100), (20, 10, 'Extracurricular',      30, 100),
  (21, 11, 'Research Potential',   60, 100), (22, 11, 'Academic Performance', 40, 100),
  (23, 12, 'Service Impact',       60, 100), (24, 12, 'Academic Performance', 40, 100);
