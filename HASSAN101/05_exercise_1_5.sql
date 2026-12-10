-- Exercise 1.5 | Bulk Insert with INSERT ... SELECT
-- Run this tab from the top to restore its starting data.
create database if not exists mh_practice_6aee87d5_05 character set utf8mb4 collate utf8mb4_unicode_ci;
use mh_practice_6aee87d5_05;
drop table if exists Staff;
drop table if exists HighEarners;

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

-- Bulk Insert with INSERT ... SELECT
create table HighEarners like Staff;

insert into HighEarners
select * from Staff where salary >= 35000;

select staff_id, concat_ws(' ', first_name, last_name) as full_name,
       position, salary
from HighEarners
order by salary desc;

select count(*) as high_earner_count from HighEarners;
