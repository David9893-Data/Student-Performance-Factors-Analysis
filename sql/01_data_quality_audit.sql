-- Data quality check before analysis.
-- Looking for: nulls, broken ranges, duplicates, weird schedules.

use database education_analytics;
use schema raw;

-- Headline counts
select
    count(*)                    as rows,
    min(exam_score)             as min_score,
    max(exam_score)             as max_score,
    round(avg(exam_score), 2)   as avg_score
from student_performance;


-- Nulls
select
    sum(case when teacher_quality is null then 1 else 0 end)          as null_teacher_quality,
    sum(case when parental_education_level is null then 1 else 0 end) as null_parental_edu,
    sum(case when distance_from_home is null then 1 else 0 end)       as null_distance
from student_performance;


-- Exam score should be 0-100. Flag anything outside.
select
    sum(case when exam_score < 0 then 1 else 0 end)   as below_zero,
    sum(case when exam_score > 100 then 1 else 0 end) as above_hundred
from student_performance;


-- Categorical balance — make sure no rare class will skew downstream stats
select
    parental_involvement,
    count(*) as n,
    round(count(*) * 100.0 / sum(count(*)) over (), 2) as pct
from student_performance
group by parental_involvement
order by n desc;


-- Cross-column sanity: a student with > 18h of daily commitments is suspicious
with daily as (
    select
        hours_studied / 7.0 + sleep_hours + physical_activity as daily_hours
    from student_performance
)
select
    sum(case when daily_hours > 18 then 1 else 0 end) as implausible,
    round(avg(daily_hours), 2)                        as avg_daily_hours
from daily;
