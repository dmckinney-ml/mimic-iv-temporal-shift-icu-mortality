CREATE OR REPLACE TABLE `project.dataset.mimiciv_mortality_features_6h_gcs_comorb` AS

WITH base AS (
  SELECT *
  FROM `project.dataset.mimiciv_mortality_features_6h`
),

/* -----------------------------------
   GCS from first 6h of ICU stay
------------------------------------ */
gcs_raw AS (
  SELECT
    b.stay_id,
    ce.charttime,
    CASE
      WHEN ce.itemid = 220739 AND ce.valuenum BETWEEN 1 AND 4 THEN 'gcs_eye'
      WHEN ce.itemid = 223900 AND ce.valuenum BETWEEN 1 AND 5 THEN 'gcs_verbal'
      WHEN ce.itemid = 223901 AND ce.valuenum BETWEEN 1 AND 6 THEN 'gcs_motor'
      ELSE NULL
    END AS component,
    ce.valuenum AS valuenum
  FROM base b
  JOIN `physionet-data.mimiciv_3_1_icu.chartevents` ce
    ON b.stay_id = ce.stay_id
  WHERE ce.charttime BETWEEN b.intime AND TIMESTAMP_ADD(b.intime, INTERVAL 6 HOUR)
    AND ce.itemid IN (220739, 223900, 223901)
    AND ce.valuenum IS NOT NULL
),

gcs_stats AS (
  SELECT
    stay_id,
    component,
    AVG(valuenum) AS mean_value,
    MIN(valuenum) AS min_value,
    MAX(valuenum) AS max_value,
    ARRAY_AGG(valuenum ORDER BY charttime DESC LIMIT 1)[OFFSET(0)] AS last_value,
    1 AS present
  FROM gcs_raw
  WHERE component IS NOT NULL
  GROUP BY stay_id, component
),

gcs_pivot AS (
  SELECT
    stay_id,

    MAX(CASE WHEN component = 'gcs_eye' THEN mean_value END) AS gcs_eye_mean,
    MAX(CASE WHEN component = 'gcs_eye' THEN min_value END) AS gcs_eye_min,
    MAX(CASE WHEN component = 'gcs_eye' THEN max_value END) AS gcs_eye_max,
    MAX(CASE WHEN component = 'gcs_eye' THEN last_value END) AS gcs_eye_last,
    MAX(CASE WHEN component = 'gcs_eye' THEN present END) AS gcs_eye_present,

    MAX(CASE WHEN component = 'gcs_verbal' THEN mean_value END) AS gcs_verbal_mean,
    MAX(CASE WHEN component = 'gcs_verbal' THEN min_value END) AS gcs_verbal_min,
    MAX(CASE WHEN component = 'gcs_verbal' THEN max_value END) AS gcs_verbal_max,
    MAX(CASE WHEN component = 'gcs_verbal' THEN last_value END) AS gcs_verbal_last,
    MAX(CASE WHEN component = 'gcs_verbal' THEN present END) AS gcs_verbal_present,

    MAX(CASE WHEN component = 'gcs_motor' THEN mean_value END) AS gcs_motor_mean,
    MAX(CASE WHEN component = 'gcs_motor' THEN min_value END) AS gcs_motor_min,
    MAX(CASE WHEN component = 'gcs_motor' THEN max_value END) AS gcs_motor_max,
    MAX(CASE WHEN component = 'gcs_motor' THEN last_value END) AS gcs_motor_last,
    MAX(CASE WHEN component = 'gcs_motor' THEN present END) AS gcs_motor_present

  FROM gcs_stats
  GROUP BY stay_id
),

gcs_final AS (
  SELECT
    stay_id,
    gcs_eye_mean,
    gcs_eye_min,
    gcs_eye_max,
    gcs_eye_last,
    COALESCE(gcs_eye_present, 0) AS gcs_eye_present,

    gcs_verbal_mean,
    gcs_verbal_min,
    gcs_verbal_max,
    gcs_verbal_last,
    COALESCE(gcs_verbal_present, 0) AS gcs_verbal_present,

    gcs_motor_mean,
    gcs_motor_min,
    gcs_motor_max,
    gcs_motor_last,
    COALESCE(gcs_motor_present, 0) AS gcs_motor_present,

    CASE
      WHEN gcs_eye_last IS NOT NULL
       AND gcs_verbal_last IS NOT NULL
       AND gcs_motor_last IS NOT NULL
      THEN gcs_eye_last + gcs_verbal_last + gcs_motor_last
      ELSE NULL
    END AS gcs_total_last,

    CASE
      WHEN gcs_eye_last IS NOT NULL
       AND gcs_verbal_last IS NOT NULL
       AND gcs_motor_last IS NOT NULL
      THEN 1 ELSE 0
    END AS gcs_complete_last_present
  FROM gcs_pivot
),

/* -----------------------------------
   PRIOR-ONLY diagnosis history
   (leakage-safe comorbidity flags)
------------------------------------ */
prior_dx AS (
  SELECT
    b.stay_id,
    UPPER(REPLACE(dx.icd_code, '.', '')) AS icd_code_clean,
    dx.icd_version
  FROM base b
  JOIN `physionet-data.mimiciv_3_1_hosp.admissions` a_prev
    ON b.subject_id = a_prev.subject_id
   AND a_prev.admittime < b.admittime
   AND a_prev.hadm_id != b.hadm_id
  JOIN `physionet-data.mimiciv_3_1_hosp.diagnoses_icd` dx
    ON a_prev.hadm_id = dx.hadm_id
),

comorb_flags AS (
  SELECT
    stay_id,

    /* Myocardial infarction */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(410|412)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(I21|I22|I252)'))
      THEN 1 ELSE 0 END) AS prior_mi_flag,

    /* Congestive heart failure */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(428)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(I50)'))
      THEN 1 ELSE 0 END) AS prior_chf_flag,

    /* Peripheral vascular disease */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(440|441|4439|7854|V434)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(I70|I71|I731|I738|I739|I771|K551|K558|K559|Z958|Z959)'))
      THEN 1 ELSE 0 END) AS prior_pvd_flag,

    /* Cerebrovascular disease / stroke history */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(430|431|432|433|434|435|436|437|438)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(I60|I61|I62|I63|I64|I65|I66|I67|I68|I69|G45|G46)'))
      THEN 1 ELSE 0 END) AS prior_cerebrovascular_flag,

    /* Dementia */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(290|2941|3312)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(F00|F01|F02|F03|F051|G30|G311)'))
      THEN 1 ELSE 0 END) AS prior_dementia_flag,

    /* COPD / chronic pulmonary disease */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(490|491|492|493|494|495|496|500|501|502|503|504|505|5064)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(J40|J41|J42|J43|J44|J45|J46|J47|J60|J61|J62|J63|J64|J65|J66|J67|I278|I279|J684|J701|J703)'))
      THEN 1 ELSE 0 END) AS prior_copd_flag,

    /* Diabetes mellitus */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(250)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(E08|E09|E10|E11|E13)'))
      THEN 1 ELSE 0 END) AS prior_diabetes_flag,

    /* Renal disease / CKD */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(582|5830|5831|5832|5834|5836|5837|585|586|5880|V420|V451)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(I12|I13|N03|N05|N18|N19|N25|Z490|Z491|Z492|Z940|Z992)'))
      THEN 1 ELSE 0 END) AS prior_renal_flag,

    /* Liver disease */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(570|5712|5714|5715|5716|5733|5734|5738|5739|V427|4560|4561|4562|5722|5723|5724|5728)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(B18|K700|K701|K702|K703|K709|K713|K714|K717|K73|K740|K741|K742|K743|K744|K745|K746|K760|K762|K763|K764|K768|K769|Z944|I850|I859|I864|I982|K704|K711|K721|K729|K765|K766|K767)'))
      THEN 1 ELSE 0 END) AS prior_liver_flag,

    /* Any malignancy */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(14|15|16|17|18|19|20)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(C0|C1|C2|C3|C4|C5|C6|C7|C8|C9)'))
      THEN 1 ELSE 0 END) AS prior_malignancy_flag,

    /* Metastatic solid tumor */
    MAX(CASE
      WHEN (icd_version = 9  AND REGEXP_CONTAINS(icd_code_clean, r'^(196|197|198|199)'))
        OR (icd_version = 10 AND REGEXP_CONTAINS(icd_code_clean, r'^(C77|C78|C79|C80)'))
      THEN 1 ELSE 0 END) AS prior_metastatic_flag

  FROM prior_dx
  GROUP BY stay_id
),

comorb_final AS (
  SELECT
    b.stay_id,

    COALESCE(cf.prior_mi_flag, 0) AS prior_mi_flag,
    COALESCE(cf.prior_chf_flag, 0) AS prior_chf_flag,
    COALESCE(cf.prior_pvd_flag, 0) AS prior_pvd_flag,
    COALESCE(cf.prior_cerebrovascular_flag, 0) AS prior_cerebrovascular_flag,
    COALESCE(cf.prior_dementia_flag, 0) AS prior_dementia_flag,
    COALESCE(cf.prior_copd_flag, 0) AS prior_copd_flag,
    COALESCE(cf.prior_diabetes_flag, 0) AS prior_diabetes_flag,
    COALESCE(cf.prior_renal_flag, 0) AS prior_renal_flag,
    COALESCE(cf.prior_liver_flag, 0) AS prior_liver_flag,
    COALESCE(cf.prior_malignancy_flag, 0) AS prior_malignancy_flag,
    COALESCE(cf.prior_metastatic_flag, 0) AS prior_metastatic_flag,

    /* simplified Charlson-style score */
    (
      COALESCE(cf.prior_mi_flag, 0) * 1 +
      COALESCE(cf.prior_chf_flag, 0) * 1 +
      COALESCE(cf.prior_pvd_flag, 0) * 1 +
      COALESCE(cf.prior_cerebrovascular_flag, 0) * 1 +
      COALESCE(cf.prior_dementia_flag, 0) * 1 +
      COALESCE(cf.prior_copd_flag, 0) * 1 +
      COALESCE(cf.prior_diabetes_flag, 0) * 1 +
      COALESCE(cf.prior_renal_flag, 0) * 2 +
      COALESCE(cf.prior_liver_flag, 0) * 2 +
      COALESCE(cf.prior_malignancy_flag, 0) * 2 +
      COALESCE(cf.prior_metastatic_flag, 0) * 6
    ) AS prior_cci_simple

  FROM base b
  LEFT JOIN comorb_flags cf
    ON b.stay_id = cf.stay_id
)

SELECT
  b.*,
  g.* EXCEPT (stay_id),
  c.* EXCEPT (stay_id)
FROM base b
LEFT JOIN gcs_final g
  ON b.stay_id = g.stay_id
LEFT JOIN comorb_final c
  ON b.stay_id = c.stay_id;
