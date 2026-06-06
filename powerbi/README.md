# Power BI Dashboard — Spec

Three pages. Snowflake import mode.

## Connection

Get Data > Snowflake. Server: `<account>.snowflakecomputing.com`. Warehouse `ANALYTICS_WH`, database `EDUCATION_ANALYTICS`, schema `RAW`, table `STUDENT_PERFORMANCE`.

---

## Page layout

**Overview** — 4 KPI cards (Total Students, At Risk Students, % At Risk, Avg Exam Score) + filterable student detail table.

**Drivers** — 4 segment cards (Engaged / Moderate / At Risk / Critical), Segment Distribution donut, Segment × Family Income matrix with red-to-green gradient, Intervention Plan table, At-Risk drill-through.

**(Optional) Drivers Deep-dive** — Study × Attendance heatmap, factor ranking bar, scatter, small multiples.

---

## DAX — Engagement Score

Calculated column (row-level, can't be a measure):

```dax
Engagement Points =
VAR study_pts =
    SWITCH(TRUE(),
        'student_performance'[Hours_Studied] >= 25, 3,
        'student_performance'[Hours_Studied] >= 15, 2,
        'student_performance'[Hours_Studied] >= 8, 1, 0)
VAR attendance_pts =
    SWITCH(TRUE(),
        'student_performance'[Attendance] >= 85, 3,
        'student_performance'[Attendance] >= 75, 2,
        'student_performance'[Attendance] >= 60, 1, 0)
VAR involvement_pts =
    SWITCH('student_performance'[Parental_Involvement],
        "High", 2, "Medium", 1, 0)
VAR motivation_pts =
    SWITCH('student_performance'[Motivation_Level],
        "High", 2, "Medium", 1, 0)
RETURN study_pts + attendance_pts + involvement_pts + motivation_pts
```

```dax
Engagement Segment =
SWITCH(TRUE(),
    'student_performance'[Engagement Points] >= 8, "A - Engaged",
    'student_performance'[Engagement Points] >= 5, "B - Moderate",
    'student_performance'[Engagement Points] >= 3, "C - At Risk",
    "D - Critical")
```

## DAX — Measures

```dax
Total Students = COUNTROWS('student_performance')

Avg Exam Score = ROUND(AVERAGE('student_performance'[Exam_Score]), 1)

At Risk Students =
CALCULATE(
    COUNTROWS('student_performance'),
    'student_performance'[Engagement Segment] IN {"C - At Risk", "D - Critical"}
)

% At Risk = DIVIDE([At Risk Students], [Total Students], 0)

Engaged Students =
CALCULATE(COUNTROWS('student_performance'),
    'student_performance'[Engagement Segment] = "A - Engaged")

Moderate Students =
CALCULATE(COUNTROWS('student_performance'),
    'student_performance'[Engagement Segment] = "B - Moderate")

Critical Students =
CALCULATE(COUNTROWS('student_performance'),
    'student_performance'[Engagement Segment] = "D - Critical")
```

## DAX — Bucket columns

```dax
Study Bucket =
SWITCH(TRUE(),
    'student_performance'[Hours_Studied] < 10, "01 - Under 10h",
    'student_performance'[Hours_Studied] < 20, "02 - 10 to 20h",
    'student_performance'[Hours_Studied] < 30, "03 - 20 to 30h",
    "04 - Over 30h")

Attendance Bucket =
SWITCH(TRUE(),
    'student_performance'[Attendance] < 60, "01 - Under 60%",
    'student_performance'[Attendance] < 75, "02 - 60 to 75%",
    'student_performance'[Attendance] < 85, "03 - 75 to 85%",
    "04 - 85%+")

Score Tier =
SWITCH(TRUE(),
    'student_performance'[Exam_Score] < 60, "Critical",
    'student_performance'[Exam_Score] < 65, "At Risk",
    'student_performance'[Exam_Score] < 75, "Average",
    'student_performance'[Exam_Score] < 85, "Good",
    "Excellent")
```

---

## Theme

Background white, header band `#2C2C2C`.

Segment colors (font / pastel background):
- A_engaged: `#27AE60` / `#E8F5E9`
- B_moderate: `#F39C12` / `#FFF9E6`
- C_at_risk: `#E74C3C` / `#FEF3E6`
- D_critical: `#C0392B` / `#FEE`

Matrix gradient on `Avg Exam Score`: `#F8696B` → `#FFEB84` → `#63BE7B` with custom bounds (min `59` / center `66` / max `72`) to spread the gradient across the actual range.
