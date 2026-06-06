-- Who are these students? Baseline before digging into drivers.

use database education_analytics;
use schema raw;

-- Profile by gender x school type
select
    gender,
    school_type,
    count(*)                      as students,
    round(avg(attendance), 1)     as avg_attendance,
    round(avg(hours_studied), 1)  as avg_study_hours,
    round(avg(exam_score), 2)     as avg_score
from student_performance
group by gender, school_type
order by students desc;


-- Socio-economic mix
select
    family_income,
    parental_education_level,
    count(*) as students,
    round(count(*) * 100.0 / sum(count(*)) over (), 2) as pct,
    round(avg(exam_score), 2) as avg_score
from student_performance
where parental_education_level is not null
group by family_income, parental_education_level
order by family_income, parental_education_level;


-- Internet x resources — the tooling axis
select
    internet_access,
    access_to_resources,
    count(*) as students,
    round(avg(exam_score), 2) as avg_score
from student_performance
group by internet_access, access_to_resources
order by access_to_resources, internet_access;
