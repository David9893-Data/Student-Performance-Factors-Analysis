# Student Performance Factors — SQL + Power BI

Analysis of 6,607 students × 20 attributes from the Kaggle Student Performance dataset.
Snowflake for the analytical layer, Power BI for the consumption layer.

The objective: identify which factors actually drive exam scores, segment students into actionable engagement profiles, and surface a prioritized intervention list — the kind of output a school principal can act on without needing to read SQL.

---

## Approach

Five-step pipeline, each step a separate SQL script. The downstream layers depend only on the upstream output, no horizontal coupling.

```
raw.student_performance
    │
    ├── 01 — Data quality audit (gate: go / no-go)
    │
    ├── 02 — Demographics overview (population baseline)
    │
    ├── 03 — Performance drivers (factor ranking, CTE-bucketed)
    │
    ├── 04 — Segmentation (composite engagement scoring → A/B/C/D)
    │
    └── 05 — Risk segments (NTILE quartiles on peer comparison)
```

Both `03` and `04` are consumed by Power BI as direct query / import sources.
`05` produces the intervention list rendered in the dashboard's drill-through table.

---

## Data quality

Audit covers four dimensions before any aggregation runs:

| Dimension | Check |
|---|---|
| Completeness | 235 nulls across `teacher_quality`, `parental_education_level`, `distance_from_home` |
| Validity | Exam scores expected in [0, 100] — flagged in the audit query |
| Distribution | No rare class with < 1% representation that would skew downstream stats |
| Consistency | Daily hours estimate (`sleep + study/7 + physical`) flags implausible schedules |

Nulls are kept rather than imputed — they cluster on optional self-reported fields and treating them as a category preserves signal.

---

## Driver ranking

Driver impact is measured as the spread between the best and worst category for each factor, averaged on `exam_score`. Implemented with a single CTE that `UNION ALL`s every categorical column into a long-format table, then aggregates per `(factor, category)` and computes the max-min gap.

| Factor | Score gap |
|---|---|
| Access to Resources | 1.89 |
| Parental Involvement | 1.73 |
| Peer Influence | 1.06 |
| Family Income | 0.99 |
| Motivation Level | 0.95 |
| Teacher Quality | 0.92 |

These gaps stay narrow because no single categorical lever moves the score by more than 2 points on average. The compounding effect is what matters: a student with high study hours **and** high attendance scores 6.6 points above a low/low student, despite each axis taken in isolation moving the needle by less than half that.

The Power BI heatmap on the Drivers page makes this combinatorial effect visible — see `powerbi/README.md`.

---

## Segmentation logic

A composite score, deliberately rule-based to keep the segmentation interpretable for non-technical stakeholders. No ML, no opaque coefficients.

| Signal | Source | Max points |
|---|---|---|
| Hours studied (weekly) | tiered: <8 / 8-14 / 15-24 / 25+ | 3 |
| Attendance | tiered: <60 / 60-74 / 75-84 / 85+ | 3 |
| Parental involvement | Low / Med / High | 2 |
| Motivation level | Low / Med / High | 2 |

Segment mapping: 8+ = `A_engaged`, 5-7 = `B_moderate`, 3-4 = `C_at_risk`, 0-2 = `D_critical`.

| Segment | Students | Share | Avg score | Below 65 |
|---|---|---|---|---|
| A_engaged | 1,018 | 15% | 71.0 | 5 |
| B_moderate | 4,621 | 70% | 67.2 | 752 |
| C_at_risk | 936 | 14% | 63.4 | 663 |
| D_critical | 32 | 0.5% | 59.7 | 32 |

The score-gap multiplier between `A_engaged` and `D_critical` is 11.3 points — wide enough to validate the segmentation. The skew toward `B_moderate` (70%) is expected on a population with weak demographic dispersion; the value is in cleanly isolating the 968 students in C/D who account for nearly all the "below 65" cases.

---

## Risk targeting (window functions)

Beyond the static segments, `05_risk_segments.sql` uses window functions to isolate two intervention-ready populations:

1. **Peer-relative underperformers** — `NTILE(4) OVER (PARTITION BY family_income ORDER BY exam_score)` ranks each student against peers in the same income bracket. Bottom quartile + score gap < -5 to group average = priority list.

2. **Drop-offs from previously strong students** — comparing `previous_scores` vs `exam_score` per decile of `previous_scores`. Top 3 deciles with a delta < -5 are flagged.

This shifts the analysis from "who has a low score" to "who has a low score relative to what they could be doing" — far more actionable.

---

## Power BI layer

Three pages. Dataset connected via Import (small footprint, no benefit from DirectQuery).

- **Overview** — KPIs (Total, At Risk, % At Risk, Avg Score) + student-level filterable table
- **Drivers** — Study × Attendance heatmap, factor ranking bar, segment cards
- **Segmentation** — A/B/C/D distribution donut, segment × family_income matrix with red/green gradient on `Avg Exam Score`, intervention plan, drill-through to the at-risk list

All DAX measures, calculated columns, and theme tokens are documented in `powerbi/README.md`.

Key DAX patterns:
- `Engagement Points` as a calculated column (not a measure) — needed for row-level segmentation
- `Engagement Segment` derived as a downstream calculated column
- Conditional formatting on segment columns uses **rules** (not gradient) to map each segment to its semantic color
- The matrix uses a custom gradient (min/center/max forced to `59` / `66` / `72`) instead of automatic bounds — automatic compresses the visual range across a tight score distribution

---

## Project structure

```
.
├── README.md
├── data/student_performance.csv
├── sql/
│   ├── 00_setup.sql
│   ├── 01_data_quality_audit.sql
│   ├── 02_demographics_overview.sql
│   ├── 03_performance_drivers.sql
│   ├── 04_segmentation_analysis.sql
│   └── 05_risk_segments.sql
├── powerbi/
│   ├── Student_Performance_Dashboard.pbix
│   ├── README.md
│   └── screenshots/
└── docs/images/project_card.png
```

---

## Recommendations

Three interventions, ordered by target population × expected score lift:

1. **Resource access program** — distribute learning kits and internet vouchers to the ~1,300 students in `C_at_risk` + `D_critical`. Targets the strongest categorical driver (Access to Resources, +1.89 pts).
2. **Attendance + study habit coaching** — peer mentoring on the 936 `C_at_risk` students. Goal: lift them into the high-study / high-attendance quadrant (+6.6 pts versus the opposite quadrant).
3. **Family engagement workshops** — schools where Low parental involvement exceeds 25% of households. Addresses the second-strongest driver (+1.73 pts).

The expected lift on global average score, if all three interventions were fully effective, is on the order of 1.5-2 points — significant on a distribution with a standard deviation of ~4.

---

## Methodology notes

This is **descriptive analysis**. The recommended next step is to A/B test one intervention (the attendance coaching program is the most actionable candidate) against a control set of schools over a full academic year. Without that, the score gaps remain associations, not causal effects.

The segmentation weights are calibrated on observed score gaps. In a production context they'd be refit periodically, ideally cross-validated against held-out cohorts.

---

## Stack

Snowflake (CTE, `UNION ALL` unpivoting, `NTILE`, `AVG OVER PARTITION BY`) · Power BI Desktop (calculated columns, measures, conditional formatting, drill-through) · Kaggle dataset.

---

## Run it

```sql
-- Snowsight, in order:
sql/00_setup.sql                    -- creates DB, schema, table
-- Load the CSV via Snowsight UI > Load Data
sql/01_data_quality_audit.sql       -- validate before going further
sql/02_demographics_overview.sql
sql/03_performance_drivers.sql
sql/04_segmentation_analysis.sql
sql/05_risk_segments.sql
```

Then open the `.pbix` in Power BI Desktop and point the Snowflake connector at your account via *Transform Data > Data source settings*.

---

**David Merilus** — Data Analyst / Analytics Engineer
[LinkedIn](https://www.linkedin.com/in/david-merilus) · merilusdavid@gmail.com
