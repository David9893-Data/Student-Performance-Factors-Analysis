-- Build a composite engagement score, segment students A/B/C/D.

use database education_analytics;
use schema raw;

with scored as (
    select
        *,
        -- 4 signals, max 10 points
          case when hours_studied >= 25 then 3
               when hours_studied >= 15 then 2
               when hours_studied >= 8  then 1
               else 0 end
        + case when attendance >= 85 then 3
               when attendance >= 75 then 2
               when attendance >= 60 then 1
               else 0 end
        + case parental_involvement when 'High' then 2 when 'Medium' then 1 else 0 end
        + case motivation_level     when 'High' then 2 when 'Medium' then 1 else 0 end
        as points
    from student_performance
),
segmented as (
    select *,
        case
            when points >= 8 then 'A_engaged'
            when points >= 5 then 'B_moderate'
            when points >= 3 then 'C_at_risk'
            else 'D_critical'
        end as segment
    from scored
)
select
    segment,
    count(*)                      as students,
    round(count(*) * 100.0 / sum(count(*)) over (), 1) as share_pct,
    round(avg(exam_score), 2)     as avg_score,
    round(avg(attendance), 1)     as avg_attendance,
    round(avg(hours_studied), 1)  as avg_study_hours,
    sum(case when exam_score < 65 then 1 else 0 end) as below_65
from segmented
group by segment
order by segment;


-- Segment crossed with family income: are the C/D segments concentrated in low-income?
with scored as (
    select
        *,
          case when hours_studied >= 25 then 3 when hours_studied >= 15 then 2 when hours_studied >= 8 then 1 else 0 end
        + case when attendance >= 85 then 3 when attendance >= 75 then 2 when attendance >= 60 then 1 else 0 end
        + case parental_involvement when 'High' then 2 when 'Medium' then 1 else 0 end
        + case motivation_level     when 'High' then 2 when 'Medium' then 1 else 0 end
        as points
    from student_performance
),
segmented as (
    select *,
        case when points >= 8 then 'A_engaged'
             when points >= 5 then 'B_moderate'
             when points >= 3 then 'C_at_risk'
             else 'D_critical' end as segment
    from scored
)
select
    family_income,
    segment,
    count(*) as students,
    round(avg(exam_score), 2) as avg_score
from segmented
group by family_income, segment
order by family_income, segment;
