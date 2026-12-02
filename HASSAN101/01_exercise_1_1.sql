-- Exercise 1.1 | Insert a Single Record
-- Run this tab from the top to restore its starting data.
create database if not exists mh_practice_6aee87d5_01 character set utf8mb4 collate utf8mb4_unicode_ci;
use mh_practice_6aee87d5_01;
drop table if exists Staff;

-- Insert a Single Record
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

select staff_id, first_name, last_name, position, salary, dob
from Staff
where staff_id = 'S001';
