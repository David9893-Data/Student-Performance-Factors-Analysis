-- Find the priority list: who needs intervention first.
-- Window functions to compare each student to peers in same context.

use database education_analytics;
use schema raw;

-- Rank within family income bucket. Bottom quartile + below group avg by >5 = priority.
with q as (
    select
        *,
        ntile(4)            over (partition by family_income order by exam_score) as quartile,
        avg(exam_score)     over (partition by family_income) as group_avg,
        exam_score - avg(exam_score) over (partition by family_income) as gap
    from student_performance
)
select
    family_income,
    count(*) as priority_students,
    round(avg(exam_score), 2) as avg_score,
    round(avg(gap), 2)        as avg_gap_to_peers,
    round(avg(attendance), 1) as avg_attendance,
    round(avg(hours_studied), 1) as avg_study_hours
from q
where quartile = 1 and gap < -5
group by family_income
order by family_income;


-- Drop-offs: students with strong previous_scores now underperforming.
with prog as (
    select
        *,
        ntile(10) over (order by previous_scores desc) as prev_decile,
        exam_score - previous_scores as delta
    from student_performance
)
select
    prev_decile,
    count(*) as students,
    round(avg(previous_scores), 1) as prev_avg,
    round(avg(exam_score), 1)      as current_avg,
    round(avg(delta), 2)           as avg_delta,
    sum(case when delta < -5 then 1 else 0 end) as dropoffs
from prog
where prev_decile <= 3
group by prev_decile
order by prev_decile;


-- High effort, low tooling: kids who show up but lack resources/internet.
select
    count(*) as students,
    round(avg(exam_score), 2) as avg_score,
    round(avg(attendance), 1) as avg_attendance,
    round(avg(hours_studied), 1) as avg_study_hours
from student_performance
where internet_access = 'No'
  and access_to_resources = 'Low'
  and attendance >= 80;
