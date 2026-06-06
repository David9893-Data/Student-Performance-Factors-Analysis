-- Setup: warehouse, db, schemas, raw table.
-- Run once. Load the CSV after, via Snowsight UI.

use role sysadmin;

create warehouse if not exists analytics_wh
    warehouse_size = 'xsmall'
    auto_suspend = 60
    auto_resume = true;

create database if not exists education_analytics;
create schema if not exists education_analytics.raw;

use database education_analytics;
use schema raw;
use warehouse analytics_wh;

create or replace table raw.student_performance (
    hours_studied                int,
    attendance                   int,
    parental_involvement         varchar(20),
    access_to_resources          varchar(20),
    extracurricular_activities   varchar(5),
    sleep_hours                  int,
    previous_scores              int,
    motivation_level             varchar(10),
    internet_access              varchar(5),
    tutoring_sessions            int,
    family_income                varchar(10),
    teacher_quality              varchar(10),
    school_type                  varchar(10),
    peer_influence               varchar(15),
    physical_activity            int,
    learning_disabilities        varchar(5),
    parental_education_level     varchar(20),
    distance_from_home           varchar(10),
    gender                       varchar(10),
    exam_score                   int
);

-- Load: Data > Databases > EDUCATION_ANALYTICS > RAW > STUDENT_PERFORMANCE
-- > Load Data > drag-and-drop the CSV, skip 1 header.

select count(*) from raw.student_performance;
