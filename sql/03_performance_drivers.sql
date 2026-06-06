-- Rank what moves the exam score.

use database education_analytics;
use schema raw;

-- Study hours, bucketed
with study_b as (
    select
        case
            when hours_studied < 10 then '01_under_10h'
            when hours_studied < 20 then '02_10_to_20h'
            when hours_studied < 30 then '03_20_to_30h'
            else '04_over_30h'
        end as bucket,
        exam_score
    from student_performance
)
select bucket, count(*) as n, round(avg(exam_score), 2) as avg_score
from study_b
group by bucket
order by bucket;


-- Attendance, bucketed
with att_b as (
    select
        case
            when attendance < 60 then '01_under_60'
            when attendance < 75 then '02_60_to_75'
            when attendance < 85 then '03_75_to_85'
            else '04_85_plus'
        end as bucket,
        exam_score
    from student_performance
)
select bucket, count(*) as n, round(avg(exam_score), 2) as avg_score
from att_b
group by bucket
order by bucket;


-- Rank all categorical factors by gap between best and worst category
with unpivoted as (
    select 'Parental_Involvement' as factor, parental_involvement as cat, exam_score from student_performance
    union all select 'Access_to_Resources', access_to_resources, exam_score from student_performance
    union all select 'Motivation_Level', motivation_level, exam_score from student_performance
    union all select 'Teacher_Quality', teacher_quality, exam_score from student_performance
    union all select 'Family_Income', family_income, exam_score from student_performance
    union all select 'Peer_Influence', peer_influence, exam_score from student_performance
),
per_cat as (
    select factor, cat, avg(exam_score) as avg_score
    from unpivoted
    where cat is not null
    group by factor, cat
)
select
    factor,
    round(max(avg_score) - min(avg_score), 2) as score_gap,
    round(max(avg_score), 2) as best,
    round(min(avg_score), 2) as worst
from per_cat
group by factor
order by score_gap desc;


-- The combined effect: study x attendance
select
    case when hours_studied < 20 then 'Low study' else 'High study' end as study_level,
    case when attendance < 75 then 'Low attendance' else 'High attendance' end as att_level,
    count(*) as students,
    round(avg(exam_score), 2) as avg_score
from student_performance
group by 1, 2
order by 1, 2;
