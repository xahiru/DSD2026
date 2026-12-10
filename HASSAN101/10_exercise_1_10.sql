-- Exercise 1.10 | Performance: Single vs Bulk Insert
-- Run this tab from the top to restore its starting data.
create database if not exists mh_practice_6aee87d5_10 character set utf8mb4 collate utf8mb4_unicode_ci;
use mh_practice_6aee87d5_10;
drop procedure if exists sp_single_inserts;
drop procedure if exists sp_demo_fk_error;
drop table if exists Staff;
drop table if exists HighEarners;
drop table if exists Department;
drop table if exists Product;
drop table if exists SalaryAudit;
drop table if exists PerformanceTest;

-- Starting data
create table Staff (
    staff_id       varchar(5)    not null,
    first_name     varchar(50)   not null,
    last_name      varchar(50)   not null,
    position       varchar(30)   not null,
    salary         decimal(10,2) null,
    dob            date          null,
    department_id  varchar(5)    null,
    is_active      tinyint       not null default 1,
    created_at     timestamp     not null default current_timestamp,
    constraint pk_staff primary key (staff_id)
);
insert into Staff (staff_id, first_name, last_name, position, salary, dob)
values ('S001', 'John', 'Smith', 'Manager', 45000.00, '1980-05-15');
insert into Staff (staff_id, first_name, last_name, position, salary, dob) values
('S002', 'Sarah',    'Johnson',  'Analyst',    32000.00, '1985-03-22'),
('S003', 'Michael',  'Brown',    'Developer',  40000.00, '1990-07-10'),
('S004', 'Emily',    'Davis',    'Analyst',    29000.00, '1992-11-05'),
('S005', 'David',    'Wilson',   'Developer',  42000.00, '1988-01-30'),
('S006', 'Lisa',     'Anderson', 'Supervisor', 36000.00, '1987-09-14');
insert into Staff (staff_id, first_name, last_name, position, salary, dob)
values ('S007', 'Peter', 'Miller', 'Trainee', null, '1995-04-18');
insert into Staff (last_name, staff_id, first_name, position, salary, dob)
values ('Thompson', 'S008', 'Jessica', 'Supervisor', 38000.00, '1991-06-20');
create table HighEarners like Staff;
insert into HighEarners
select * from Staff where salary >= 35000;
create table Product (
    product_id    int           not null auto_increment,
    product_name  varchar(100)  not null,
    category      varchar(50)   not null default 'General',
    unit_price    decimal(10,2) not null default 9.99,
    stock_qty     int           not null default 0,
    is_available  tinyint       not null default 1,
    created_at    timestamp     not null default current_timestamp,
    constraint pk_product primary key (product_id)
);
insert into Product (product_name) values ('Notebook');
insert into Product (product_name, category, unit_price)
values ('Wireless Mouse', 'Electronics', 24.50);
insert into Product (product_name, category, unit_price, stock_qty, is_available)
values ('Desk Lamp', 'Office', 35.00, 12, 0);
insert ignore into Staff (staff_id, first_name, last_name, position, salary, dob)
values ('S002', 'Duplicate', 'Sarah', 'Analyst', 99999.00, '2000-01-01');
insert into Staff (staff_id, first_name, last_name, position, salary, dob)
select 'S009', 'Robert', 'Taylor', 'Analyst', 28000.00, '1993-12-02'
where not exists (select 1 from Staff where staff_id = 'S009');
insert into Staff (staff_id, first_name, last_name, position, salary, dob)
select 'S009', 'Robert', 'Taylor', 'Analyst', 28000.00, '1993-12-02'
where not exists (select 1 from Staff where staff_id = 'S009');
insert ignore into Staff (staff_id, first_name, last_name, position, salary, dob)
values ('S011', 'Nancy', 'Clark', 'Trainee', 23000.00, '1996-10-08');
set @previous_safe_updates = @@session.sql_safe_updates;
set session sql_safe_updates = 0;
create table Department (
    dept_id    varchar(5)  not null,
    dept_name  varchar(50) not null,
    location   varchar(50) null,
    constraint pk_department primary key (dept_id),
    constraint uq_department_name unique (dept_name)
);
insert into Department (dept_id, dept_name, location) values
('D01', 'Information Technology', 'Floor 3'),
('D02', 'Sales',                  'Floor 1'),
('D03', 'Human Resources',        'Floor 2');
update Staff
set department_id = 'D01' where staff_id in ('S001', 'S002', 'S003', 'S005');
update Staff
set department_id = 'D02' where staff_id in ('S004', 'S008', 'S009');
update Staff
set department_id = 'D03' where staff_id in ('S006', 'S007', 'S011');
alter table Staff
add constraint fk_staff_department
foreign key (department_id) references Department(dept_id);
insert into Staff (staff_id, first_name, last_name, position, salary, dob, department_id)
values ('S012', 'Daniel', 'Lewis', 'Analyst', 22000.00, '1994-03-17', 'D02');
DELIMITER $$
create procedure sp_demo_fk_error()
begin
    declare v_msg varchar(255);
    declare exit handler for sqlexception
    begin
        get diagnostics condition 1 v_msg = message_text;
        select 'FOREIGN KEY ERROR (expected)' as result, v_msg as message;
    end;
    insert into Staff (staff_id, first_name, last_name, position, salary, department_id)
    values ('S099', 'Bad', 'Department', 'Analyst', 30000.00, 'D99');
end$$
DELIMITER ;
set session sql_safe_updates = @previous_safe_updates;
insert into Staff (staff_id, first_name, last_name, position, salary, dob, department_id)
select 'S010', 'Jennifer', 'Martinez', 'Developer', 39000.00, '1989-08-25', 'D01'
where 39000 between 20000 and 60000
  and not exists (select 1 from Staff where staff_id = 'S010');
insert into Staff (staff_id, first_name, last_name, position, salary, dob, department_id)
select 'S098', 'Too', 'Expensive', 'Developer', 90000.00, '1990-01-01', 'D01'
where 90000 between 20000 and 60000
  and not exists (select 1 from Staff where staff_id = 'S098');

-- Performance: Single vs Bulk Insert
create table PerformanceTest (
    id    int          not null auto_increment,
    name  varchar(100) not null,
    constraint pk_performance_test primary key (id)
);

DELIMITER $$
create procedure sp_single_inserts(in p_count int)
begin
    declare i int default 1;
    while i <= p_count do
        insert into PerformanceTest (name) values (concat('Single-', i));
        set i = i + 1;
    end while;
end$$
DELIMITER ;

set @single_start = now(6);
call sp_single_inserts(500);
set @single_microseconds = timestampdiff(microsecond, @single_start, now(6));

truncate table PerformanceTest;

set @bulk_start = now(6);
insert into PerformanceTest (name)
with recursive seq as (
    select 1 as n
    union all
    select n + 1 from seq where n < 500
)
select concat('Bulk-', n) from seq;
set @bulk_microseconds = timestampdiff(microsecond, @bulk_start, now(6));

select @single_microseconds as single_insert_microseconds,
       @bulk_microseconds   as bulk_insert_microseconds,
       round(@single_microseconds / nullif(@bulk_microseconds, 0), 2) as speedup_factor;

select count(*) as rows_in_performance_test from PerformanceTest;

create table SalaryAudit (
    audit_id    int           not null auto_increment,
    staff_id    varchar(5)    not null,
    old_salary  decimal(10,2) null,
    new_salary  decimal(10,2) null,
    changed_at  timestamp     not null default current_timestamp,
    changed_by  varchar(100)  not null,
    constraint pk_salary_audit primary key (audit_id)
);

DELIMITER $$
create trigger trg_salary_audit
after update on Staff
for each row
begin
    if not (old.salary <=> new.salary) then
        insert into SalaryAudit (staff_id, old_salary, new_salary, changed_by)
        values (old.staff_id, old.salary, new.salary, current_user());
    end if;
end$$
DELIMITER ;

DELIMITER $$
create trigger trg_staff_balance_before_delete
before delete on Staff
for each row
begin
    declare v_managers   int;
    declare v_analysts   int;
    declare v_developers int;

    select count(*) into v_managers
    from Staff
    where position = 'Manager' and staff_id <> old.staff_id;

    select count(*) into v_analysts
    from Staff
    where position like '%Analyst%' and staff_id <> old.staff_id;

    select count(*) into v_developers
    from Staff
    where position like '%Developer%' and staff_id <> old.staff_id;

    if v_managers < 1 then
        signal sqlstate '45000'
        set message_text = 'Delete blocked: at least 1 Manager must remain';
    elseif v_analysts < 2 then
        signal sqlstate '45000'
        set message_text = 'Delete blocked: at least 2 Analysts must remain';
    elseif v_developers < 2 then
        signal sqlstate '45000'
        set message_text = 'Delete blocked: at least 2 Developers must remain';
    end if;
end$$
DELIMITER ;
