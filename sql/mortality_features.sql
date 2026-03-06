CREATE OR REPLACE TABLE `project.dataset.mimiciv_mortality_features_6h` AS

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
),

cohort AS (
  SELECT
    f.subject_id,
    f.hadm_id,
    f.stay_id,
    f.intime,
    f.outtime,

    p.anchor_age,
    p.gender,
    p.anchor_year,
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
),

/* -----------------------------
   VITALS: raw extraction
------------------------------ */
vitals_raw AS (
  SELECT
    c.stay_id,
    ce.itemid,
    ce.charttime,
    CASE
      -- Heart Rate
      WHEN ce.itemid = 220045 AND ce.valuenum BETWEEN 0 AND 300 THEN ce.valuenum

      -- Systolic BP
      WHEN ce.itemid = 220179 AND ce.valuenum BETWEEN 0 AND 400 THEN ce.valuenum

      -- Diastolic BP
      WHEN ce.itemid = 220180 AND ce.valuenum BETWEEN 0 AND 300 THEN ce.valuenum

      -- MAP
      WHEN ce.itemid = 220052 AND ce.valuenum BETWEEN 0 AND 300 THEN ce.valuenum

      -- Respiratory Rate
      WHEN ce.itemid = 220210 AND ce.valuenum BETWEEN 0 AND 80 THEN ce.valuenum

      -- Temperature C
      WHEN ce.itemid = 223761 AND ce.valuenum BETWEEN 25 AND 45 THEN ce.valuenum

      -- Temperature F -> convert to C
      WHEN ce.itemid = 223762 AND ce.valuenum BETWEEN 77 AND 113
        THEN (ce.valuenum - 32) * 5.0 / 9.0

      -- SpO2
      WHEN ce.itemid = 220277 AND ce.valuenum BETWEEN 0 AND 100 THEN ce.valuenum

      ELSE NULL
    END AS valuenum_clean
  FROM cohort c
  JOIN `physionet-data.mimiciv_3_1_icu.chartevents` ce
    ON c.stay_id = ce.stay_id
  WHERE ce.charttime BETWEEN c.intime AND TIMESTAMP_ADD(c.intime, INTERVAL 6 HOUR)
    AND ce.itemid IN (
      220045, -- Heart Rate
      220179, -- SBP
      220180, -- DBP
      220052, -- MAP
      220210, -- RR
      223761, -- Temp C
      223762, -- Temp F
      220277  -- SpO2
    )
    AND ce.valuenum IS NOT NULL
),

vitals_labeled AS (
  SELECT
    stay_id,
    charttime,
    CASE
      WHEN itemid = 220045 THEN 'heart_rate'
      WHEN itemid = 220179 THEN 'sbp'
      WHEN itemid = 220180 THEN 'dbp'
      WHEN itemid = 220052 THEN 'map'
      WHEN itemid = 220210 THEN 'resp_rate'
      WHEN itemid IN (223761, 223762) THEN 'temperature_c'
      WHEN itemid = 220277 THEN 'spo2'
    END AS feature_name,
    valuenum_clean AS valuenum
  FROM vitals_raw
  WHERE valuenum_clean IS NOT NULL
),

vitals_agg AS (
  SELECT
    stay_id,
    feature_name,
    AVG(valuenum) AS mean_value,
    MIN(valuenum) AS min_value,
    MAX(valuenum) AS max_value,
    ARRAY_AGG(valuenum ORDER BY charttime DESC LIMIT 1)[OFFSET(0)] AS last_value,
    1 AS present
  FROM vitals_labeled
  GROUP BY stay_id, feature_name
),

vitals_pivot AS (
  SELECT
    stay_id,

    MAX(CASE WHEN feature_name = 'heart_rate' THEN mean_value END) AS heart_rate_mean,
    MAX(CASE WHEN feature_name = 'heart_rate' THEN min_value END) AS heart_rate_min,
    MAX(CASE WHEN feature_name = 'heart_rate' THEN max_value END) AS heart_rate_max,
    MAX(CASE WHEN feature_name = 'heart_rate' THEN last_value END) AS heart_rate_last,
    MAX(CASE WHEN feature_name = 'heart_rate' THEN present END) AS heart_rate_present,

    MAX(CASE WHEN feature_name = 'sbp' THEN mean_value END) AS sbp_mean,
    MAX(CASE WHEN feature_name = 'sbp' THEN min_value END) AS sbp_min,
    MAX(CASE WHEN feature_name = 'sbp' THEN max_value END) AS sbp_max,
    MAX(CASE WHEN feature_name = 'sbp' THEN last_value END) AS sbp_last,
    MAX(CASE WHEN feature_name = 'sbp' THEN present END) AS sbp_present,

    MAX(CASE WHEN feature_name = 'dbp' THEN mean_value END) AS dbp_mean,
    MAX(CASE WHEN feature_name = 'dbp' THEN min_value END) AS dbp_min,
    MAX(CASE WHEN feature_name = 'dbp' THEN max_value END) AS dbp_max,
    MAX(CASE WHEN feature_name = 'dbp' THEN last_value END) AS dbp_last,
    MAX(CASE WHEN feature_name = 'dbp' THEN present END) AS dbp_present,

    MAX(CASE WHEN feature_name = 'map' THEN mean_value END) AS map_mean,
    MAX(CASE WHEN feature_name = 'map' THEN min_value END) AS map_min,
    MAX(CASE WHEN feature_name = 'map' THEN max_value END) AS map_max,
    MAX(CASE WHEN feature_name = 'map' THEN last_value END) AS map_last,
    MAX(CASE WHEN feature_name = 'map' THEN present END) AS map_present,

    MAX(CASE WHEN feature_name = 'resp_rate' THEN mean_value END) AS resp_rate_mean,
    MAX(CASE WHEN feature_name = 'resp_rate' THEN min_value END) AS resp_rate_min,
    MAX(CASE WHEN feature_name = 'resp_rate' THEN max_value END) AS resp_rate_max,
    MAX(CASE WHEN feature_name = 'resp_rate' THEN last_value END) AS resp_rate_last,
    MAX(CASE WHEN feature_name = 'resp_rate' THEN present END) AS resp_rate_present,

    MAX(CASE WHEN feature_name = 'temperature_c' THEN mean_value END) AS temperature_mean,
    MAX(CASE WHEN feature_name = 'temperature_c' THEN min_value END) AS temperature_min,
    MAX(CASE WHEN feature_name = 'temperature_c' THEN max_value END) AS temperature_max,
    MAX(CASE WHEN feature_name = 'temperature_c' THEN last_value END) AS temperature_last,
    MAX(CASE WHEN feature_name = 'temperature_c' THEN present END) AS temperature_present,

    MAX(CASE WHEN feature_name = 'spo2' THEN mean_value END) AS spo2_mean,
    MAX(CASE WHEN feature_name = 'spo2' THEN min_value END) AS spo2_min,
    MAX(CASE WHEN feature_name = 'spo2' THEN max_value END) AS spo2_max,
    MAX(CASE WHEN feature_name = 'spo2' THEN last_value END) AS spo2_last,
    MAX(CASE WHEN feature_name = 'spo2' THEN present END) AS spo2_present

  FROM vitals_agg
  GROUP BY stay_id
),

/* -----------------------------
   LABS: raw extraction
------------------------------ */
labs_raw AS (
  SELECT
    c.stay_id,
    le.itemid,
    le.charttime,
    CASE
      WHEN le.itemid = 50912 AND le.valuenum BETWEEN 0 AND 20 THEN le.valuenum      -- creatinine
      WHEN le.itemid = 51006 AND le.valuenum BETWEEN 0 AND 300 THEN le.valuenum     -- bun
      WHEN le.itemid = 50983 AND le.valuenum BETWEEN 100 AND 200 THEN le.valuenum    -- sodium
      WHEN le.itemid = 50971 AND le.valuenum BETWEEN 1 AND 10 THEN le.valuenum       -- potassium
      WHEN le.itemid = 50902 AND le.valuenum BETWEEN 50 AND 150 THEN le.valuenum     -- chloride
      WHEN le.itemid = 50882 AND le.valuenum BETWEEN 0 AND 60 THEN le.valuenum       -- bicarbonate
      WHEN le.itemid = 50931 AND le.valuenum BETWEEN 0 AND 1000 THEN le.valuenum     -- glucose
      WHEN le.itemid = 51301 AND le.valuenum BETWEEN 0 AND 500 THEN le.valuenum      -- wbc
      WHEN le.itemid = 51222 AND le.valuenum BETWEEN 0 AND 30 THEN le.valuenum       -- hemoglobin
      WHEN le.itemid = 51221 AND le.valuenum BETWEEN 0 AND 100 THEN le.valuenum      -- hematocrit
      WHEN le.itemid = 51265 AND le.valuenum BETWEEN 0 AND 2000 THEN le.valuenum     -- platelets
      WHEN le.itemid = 50813 AND le.valuenum BETWEEN 0 AND 30 THEN le.valuenum       -- lactate
      WHEN le.itemid = 50820 AND le.valuenum BETWEEN 6.5 AND 8.0 THEN le.valuenum    -- pH
      WHEN le.itemid = 50821 AND le.valuenum BETWEEN 0 AND 500 THEN le.valuenum      -- pao2
      WHEN le.itemid = 50818 AND le.valuenum BETWEEN 0 AND 200 THEN le.valuenum      -- paco2
      WHEN le.itemid = 50885 AND le.valuenum BETWEEN 0 AND 100 THEN le.valuenum      -- bilirubin
      ELSE NULL
    END AS valuenum_clean
  FROM cohort c
  JOIN `physionet-data.mimiciv_3_1_hosp.labevents` le
    ON c.hadm_id = le.hadm_id
  WHERE le.charttime BETWEEN c.intime AND TIMESTAMP_ADD(c.intime, INTERVAL 6 HOUR)
    AND le.itemid IN (
      50912, -- creatinine
      51006, -- bun
      50983, -- sodium
      50971, -- potassium
      50902, -- chloride
      50882, -- bicarbonate
      50931, -- glucose
      51301, -- wbc
      51222, -- hemoglobin
      51221, -- hematocrit
      51265, -- platelets
      50813, -- lactate
      50820, -- pH
      50821, -- pao2
      50818, -- paco2
      50885  -- bilirubin
    )
    AND le.valuenum IS NOT NULL
),

labs_labeled AS (
  SELECT
    stay_id,
    charttime,
    CASE
      WHEN itemid = 50912 THEN 'creatinine'
      WHEN itemid = 51006 THEN 'bun'
      WHEN itemid = 50983 THEN 'sodium'
      WHEN itemid = 50971 THEN 'potassium'
      WHEN itemid = 50902 THEN 'chloride'
      WHEN itemid = 50882 THEN 'bicarbonate'
      WHEN itemid = 50931 THEN 'glucose'
      WHEN itemid = 51301 THEN 'wbc'
      WHEN itemid = 51222 THEN 'hemoglobin'
      WHEN itemid = 51221 THEN 'hematocrit'
      WHEN itemid = 51265 THEN 'platelets'
      WHEN itemid = 50813 THEN 'lactate'
      WHEN itemid = 50820 THEN 'ph'
      WHEN itemid = 50821 THEN 'pao2'
      WHEN itemid = 50818 THEN 'paco2'
      WHEN itemid = 50885 THEN 'bilirubin'
    END AS feature_name,
    valuenum_clean AS valuenum
  FROM labs_raw
  WHERE valuenum_clean IS NOT NULL
),

labs_agg AS (
  SELECT
    stay_id,
    feature_name,
    AVG(valuenum) AS mean_value,
    MIN(valuenum) AS min_value,
    MAX(valuenum) AS max_value,
    ARRAY_AGG(valuenum ORDER BY charttime DESC LIMIT 1)[OFFSET(0)] AS last_value,
    1 AS present
  FROM labs_labeled
  GROUP BY stay_id, feature_name
),

labs_pivot AS (
  SELECT
    stay_id,

    MAX(CASE WHEN feature_name = 'creatinine' THEN mean_value END) AS creatinine_mean,
    MAX(CASE WHEN feature_name = 'creatinine' THEN min_value END) AS creatinine_min,
    MAX(CASE WHEN feature_name = 'creatinine' THEN max_value END) AS creatinine_max,
    MAX(CASE WHEN feature_name = 'creatinine' THEN last_value END) AS creatinine_last,
    MAX(CASE WHEN feature_name = 'creatinine' THEN present END) AS creatinine_present,

    MAX(CASE WHEN feature_name = 'bun' THEN mean_value END) AS bun_mean,
    MAX(CASE WHEN feature_name = 'bun' THEN min_value END) AS bun_min,
    MAX(CASE WHEN feature_name = 'bun' THEN max_value END) AS bun_max,
    MAX(CASE WHEN feature_name = 'bun' THEN last_value END) AS bun_last,
    MAX(CASE WHEN feature_name = 'bun' THEN present END) AS bun_present,

    MAX(CASE WHEN feature_name = 'sodium' THEN mean_value END) AS sodium_mean,
    MAX(CASE WHEN feature_name = 'sodium' THEN min_value END) AS sodium_min,
    MAX(CASE WHEN feature_name = 'sodium' THEN max_value END) AS sodium_max,
    MAX(CASE WHEN feature_name = 'sodium' THEN last_value END) AS sodium_last,
    MAX(CASE WHEN feature_name = 'sodium' THEN present END) AS sodium_present,

    MAX(CASE WHEN feature_name = 'potassium' THEN mean_value END) AS potassium_mean,
    MAX(CASE WHEN feature_name = 'potassium' THEN min_value END) AS potassium_min,
    MAX(CASE WHEN feature_name = 'potassium' THEN max_value END) AS potassium_max,
    MAX(CASE WHEN feature_name = 'potassium' THEN last_value END) AS potassium_last,
    MAX(CASE WHEN feature_name = 'potassium' THEN present END) AS potassium_present,

    MAX(CASE WHEN feature_name = 'chloride' THEN mean_value END) AS chloride_mean,
    MAX(CASE WHEN feature_name = 'chloride' THEN min_value END) AS chloride_min,
    MAX(CASE WHEN feature_name = 'chloride' THEN max_value END) AS chloride_max,
    MAX(CASE WHEN feature_name = 'chloride' THEN last_value END) AS chloride_last,
    MAX(CASE WHEN feature_name = 'chloride' THEN present END) AS chloride_present,

    MAX(CASE WHEN feature_name = 'bicarbonate' THEN mean_value END) AS bicarbonate_mean,
    MAX(CASE WHEN feature_name = 'bicarbonate' THEN min_value END) AS bicarbonate_min,
    MAX(CASE WHEN feature_name = 'bicarbonate' THEN max_value END) AS bicarbonate_max,
    MAX(CASE WHEN feature_name = 'bicarbonate' THEN last_value END) AS bicarbonate_last,
    MAX(CASE WHEN feature_name = 'bicarbonate' THEN present END) AS bicarbonate_present,

    MAX(CASE WHEN feature_name = 'glucose' THEN mean_value END) AS glucose_mean,
    MAX(CASE WHEN feature_name = 'glucose' THEN min_value END) AS glucose_min,
    MAX(CASE WHEN feature_name = 'glucose' THEN max_value END) AS glucose_max,
    MAX(CASE WHEN feature_name = 'glucose' THEN last_value END) AS glucose_last,
    MAX(CASE WHEN feature_name = 'glucose' THEN present END) AS glucose_present,

    MAX(CASE WHEN feature_name = 'wbc' THEN mean_value END) AS wbc_mean,
    MAX(CASE WHEN feature_name = 'wbc' THEN min_value END) AS wbc_min,
    MAX(CASE WHEN feature_name = 'wbc' THEN max_value END) AS wbc_max,
    MAX(CASE WHEN feature_name = 'wbc' THEN last_value END) AS wbc_last,
    MAX(CASE WHEN feature_name = 'wbc' THEN present END) AS wbc_present,

    MAX(CASE WHEN feature_name = 'hemoglobin' THEN mean_value END) AS hemoglobin_mean,
    MAX(CASE WHEN feature_name = 'hemoglobin' THEN min_value END) AS hemoglobin_min,
    MAX(CASE WHEN feature_name = 'hemoglobin' THEN max_value END) AS hemoglobin_max,
    MAX(CASE WHEN feature_name = 'hemoglobin' THEN last_value END) AS hemoglobin_last,
    MAX(CASE WHEN feature_name = 'hemoglobin' THEN present END) AS hemoglobin_present,

    MAX(CASE WHEN feature_name = 'hematocrit' THEN mean_value END) AS hematocrit_mean,
    MAX(CASE WHEN feature_name = 'hematocrit' THEN min_value END) AS hematocrit_min,
    MAX(CASE WHEN feature_name = 'hematocrit' THEN max_value END) AS hematocrit_max,
    MAX(CASE WHEN feature_name = 'hematocrit' THEN last_value END) AS hematocrit_last,
    MAX(CASE WHEN feature_name = 'hematocrit' THEN present END) AS hematocrit_present,

    MAX(CASE WHEN feature_name = 'platelets' THEN mean_value END) AS platelets_mean,
    MAX(CASE WHEN feature_name = 'platelets' THEN min_value END) AS platelets_min,
    MAX(CASE WHEN feature_name = 'platelets' THEN max_value END) AS platelets_max,
    MAX(CASE WHEN feature_name = 'platelets' THEN last_value END) AS platelets_last,
    MAX(CASE WHEN feature_name = 'platelets' THEN present END) AS platelets_present,

    MAX(CASE WHEN feature_name = 'lactate' THEN mean_value END) AS lactate_mean,
    MAX(CASE WHEN feature_name = 'lactate' THEN min_value END) AS lactate_min,
    MAX(CASE WHEN feature_name = 'lactate' THEN max_value END) AS lactate_max,
    MAX(CASE WHEN feature_name = 'lactate' THEN last_value END) AS lactate_last,
    MAX(CASE WHEN feature_name = 'lactate' THEN present END) AS lactate_present,

    MAX(CASE WHEN feature_name = 'ph' THEN mean_value END) AS ph_mean,
    MAX(CASE WHEN feature_name = 'ph' THEN min_value END) AS ph_min,
    MAX(CASE WHEN feature_name = 'ph' THEN max_value END) AS ph_max,
    MAX(CASE WHEN feature_name = 'ph' THEN last_value END) AS ph_last,
    MAX(CASE WHEN feature_name = 'ph' THEN present END) AS ph_present,

    MAX(CASE WHEN feature_name = 'pao2' THEN mean_value END) AS pao2_mean,
    MAX(CASE WHEN feature_name = 'pao2' THEN min_value END) AS pao2_min,
    MAX(CASE WHEN feature_name = 'pao2' THEN max_value END) AS pao2_max,
    MAX(CASE WHEN feature_name = 'pao2' THEN last_value END) AS pao2_last,
    MAX(CASE WHEN feature_name = 'pao2' THEN present END) AS pao2_present,

    MAX(CASE WHEN feature_name = 'paco2' THEN mean_value END) AS paco2_mean,
    MAX(CASE WHEN feature_name = 'paco2' THEN min_value END) AS paco2_min,
    MAX(CASE WHEN feature_name = 'paco2' THEN max_value END) AS paco2_max,
    MAX(CASE WHEN feature_name = 'paco2' THEN last_value END) AS paco2_last,
    MAX(CASE WHEN feature_name = 'paco2' THEN present END) AS paco2_present,

    MAX(CASE WHEN feature_name = 'bilirubin' THEN mean_value END) AS bilirubin_mean,
    MAX(CASE WHEN feature_name = 'bilirubin' THEN min_value END) AS bilirubin_min,
    MAX(CASE WHEN feature_name = 'bilirubin' THEN max_value END) AS bilirubin_max,
    MAX(CASE WHEN feature_name = 'bilirubin' THEN last_value END) AS bilirubin_last,
    MAX(CASE WHEN feature_name = 'bilirubin' THEN present END) AS bilirubin_present

  FROM labs_agg
  GROUP BY stay_id
)

SELECT
  c.subject_id,
  c.hadm_id,
  c.stay_id,
  c.intime,
  c.outtime,

  c.anchor_age,
  c.gender,
  c.anchor_year,
  c.anchor_year_group,

  c.admittime,
  c.dischtime,
  c.deathtime,
  c.admission_type,
  c.admission_location,
  c.insurance,
  c.race,
  c.marital_status,
  c.mortality,

  vp.* EXCEPT (stay_id),
  lp.* EXCEPT (stay_id)

FROM cohort c
LEFT JOIN vitals_pivot vp
  ON c.stay_id = vp.stay_id
LEFT JOIN labs_pivot lp
  ON c.stay_id = lp.stay_id;
