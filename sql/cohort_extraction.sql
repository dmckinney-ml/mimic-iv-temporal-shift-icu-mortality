WITH first_icu AS (
    SELECT
        icu.subject_id,
        icu.hadm_id,
        icu.stay_id,
        icu.intime,
        icu.outtime,
        ROW_NUMBER() OVER (
            PARTITION BY icu.hadm_id
            ORDER BY icu.intime
        ) AS rn
    FROM `physionet-data.mimiciv_3_1_icu.icustays` icu
)

SELECT
    f.subject_id,
    f.hadm_id,
    f.stay_id,
    f.intime,
    f.outtime,

    p.anchor_age,
    p.gender,
    p.anchor_year_group,

    a.admittime,
    a.dischtime,
    a.deathtime,
    a.admission_type,
    a.admission_location,
    a.insurance,
    a.race,
    a.marital_status,

    CASE 
        WHEN a.deathtime IS NOT NULL THEN 1 
        ELSE 0 
    END AS mortality

FROM first_icu f
JOIN `physionet-data.mimiciv_3_1_hosp.patients` p
    ON f.subject_id = p.subject_id
JOIN `physionet-data.mimiciv_3_1_hosp.admissions` a
    ON f.hadm_id = a.hadm_id

WHERE f.rn = 1
  AND p.anchor_age >= 18
  AND f.intime IS NOT NULL
  AND a.admittime IS NOT NULL