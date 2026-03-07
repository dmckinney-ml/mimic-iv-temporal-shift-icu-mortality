# Feature Dictionary

This document describes all features used in the ICU mortality prediction dataset.

Each row corresponds to a derived feature used for modeling. All physiological features are computed from the **first 6 hours of ICU admission**. For each continuous signal, four aggregates are produced: `mean`, `min`, `max`, `last` (final observed value). A binary `_present` flag indicates whether at least one measurement was recorded in the window.

---

## Outcome

| Feature   | Description                                                                      | Source Table |
| --------- | -------------------------------------------------------------------------------- | ------------ |
| mortality | In-hospital death (1 = died, 0 = survived); derived from `deathtime IS NOT NULL` | admissions   |

---

## Demographics

| Feature    | Description                | Source Table |
| ---------- | -------------------------- | ------------ |
| anchor_age | Patient age at anchor year | patients     |
| gender     | Patient sex (M/F)          | patients     |

---

## Admission Context

| Feature            | Description                 | Source Table |
| ------------------ | --------------------------- | ------------ |
| admission_type     | Hospital admission category | admissions   |
| admission_location | Source of admission         | admissions   |
| insurance          | Insurance type              | admissions   |
| race               | Patient race/ethnicity      | admissions   |
| marital_status     | Marital status              | admissions   |

---

## Vital Signs

Extracted from `icu.chartevents`. All values calculated within **6 hours of ICU admission**.

### Heart Rate (bpm)

| Feature            | Description              |
| ------------------ | ------------------------ |
| heart_rate_mean    | Mean heart rate          |
| heart_rate_min     | Minimum heart rate       |
| heart_rate_max     | Maximum heart rate       |
| heart_rate_last    | Last recorded heart rate |
| heart_rate_present | ≥1 measurement present   |

### Systolic Blood Pressure (mmHg)

| Feature     | Description                  |
| ----------- | ---------------------------- |
| sbp_mean    | Mean systolic BP             |
| sbp_min     | Minimum systolic BP          |
| sbp_max     | Maximum systolic BP          |
| sbp_last    | Last systolic BP measurement |
| sbp_present | ≥1 measurement present       |

### Diastolic Blood Pressure (mmHg)

| Feature     | Description                   |
| ----------- | ----------------------------- |
| dbp_mean    | Mean diastolic BP             |
| dbp_min     | Minimum diastolic BP          |
| dbp_max     | Maximum diastolic BP          |
| dbp_last    | Last diastolic BP measurement |
| dbp_present | ≥1 measurement present        |

### Mean Arterial Pressure (mmHg)

| Feature     | Description            |
| ----------- | ---------------------- |
| map_mean    | Mean MAP               |
| map_min     | Minimum MAP            |
| map_max     | Maximum MAP            |
| map_last    | Last MAP measurement   |
| map_present | ≥1 measurement present |

### Respiratory Rate (breaths/min)

| Feature           | Description              |
| ----------------- | ------------------------ |
| resp_rate_mean    | Mean respiratory rate    |
| resp_rate_min     | Minimum respiratory rate |
| resp_rate_max     | Maximum respiratory rate |
| resp_rate_last    | Last respiratory rate    |
| resp_rate_present | ≥1 measurement present   |

### Temperature (°C)

| Feature             | Description            |
| ------------------- | ---------------------- |
| temperature_mean    | Mean temperature       |
| temperature_min     | Minimum temperature    |
| temperature_max     | Maximum temperature    |
| temperature_last    | Last temperature       |
| temperature_present | ≥1 measurement present |

### Oxygen Saturation / SpO₂ (%)

| Feature      | Description            |
| ------------ | ---------------------- |
| spo2_mean    | Mean SpO₂              |
| spo2_min     | Minimum SpO₂           |
| spo2_max     | Maximum SpO₂           |
| spo2_last    | Last SpO₂ measurement  |
| spo2_present | ≥1 measurement present |

---

## Glasgow Coma Scale (GCS)

Extracted from `icu.chartevents`.

| Feature                   | Description                             |
| ------------------------- | --------------------------------------- |
| gcs_eye_mean              | Mean eye response score                 |
| gcs_eye_min               | Minimum eye response score              |
| gcs_eye_max               | Maximum eye response score              |
| gcs_eye_last              | Last eye response score                 |
| gcs_eye_present           | ≥1 measurement present                  |
| gcs_verbal_mean           | Mean verbal response score              |
| gcs_verbal_min            | Minimum verbal response score           |
| gcs_verbal_max            | Maximum verbal response score           |
| gcs_verbal_last           | Last verbal response score              |
| gcs_verbal_present        | ≥1 measurement present                  |
| gcs_motor_mean            | Mean motor response score               |
| gcs_motor_min             | Minimum motor response score            |
| gcs_motor_max             | Maximum motor response score            |
| gcs_motor_last            | Last motor response score               |
| gcs_motor_present         | ≥1 measurement present                  |
| gcs_total_last            | Total GCS score (last)                  |
| gcs_complete_last_present | Complete GCS recorded at last timepoint |

---

## Laboratory Features

Extracted from `hosp.labevents`. All values calculated within **6 hours of ICU admission**.

### Metabolic / Renal

| Feature             | Description                      |
| ------------------- | -------------------------------- |
| creatinine_mean     | Mean creatinine (mg/dL)          |
| creatinine_min      | Minimum creatinine               |
| creatinine_max      | Maximum creatinine               |
| creatinine_last     | Last creatinine                  |
| creatinine_present  | ≥1 measurement present           |
| bun_mean            | Mean blood urea nitrogen (mg/dL) |
| bun_min             | Minimum BUN                      |
| bun_max             | Maximum BUN                      |
| bun_last            | Last BUN                         |
| bun_present         | ≥1 measurement present           |
| sodium_mean         | Mean sodium (mEq/L)              |
| sodium_min          | Minimum sodium                   |
| sodium_max          | Maximum sodium                   |
| sodium_last         | Last sodium                      |
| sodium_present      | ≥1 measurement present           |
| potassium_mean      | Mean potassium (mEq/L)           |
| potassium_min       | Minimum potassium                |
| potassium_max       | Maximum potassium                |
| potassium_last      | Last potassium                   |
| potassium_present   | ≥1 measurement present           |
| chloride_mean       | Mean chloride (mEq/L)            |
| chloride_min        | Minimum chloride                 |
| chloride_max        | Maximum chloride                 |
| chloride_last       | Last chloride                    |
| chloride_present    | ≥1 measurement present           |
| bicarbonate_mean    | Mean bicarbonate (mEq/L)         |
| bicarbonate_min     | Minimum bicarbonate              |
| bicarbonate_max     | Maximum bicarbonate              |
| bicarbonate_last    | Last bicarbonate                 |
| bicarbonate_present | ≥1 measurement present           |
| glucose_mean        | Mean blood glucose (mg/dL)       |
| glucose_min         | Minimum glucose                  |
| glucose_max         | Maximum glucose                  |
| glucose_last        | Last glucose                     |
| glucose_present     | ≥1 measurement present           |

### Hematology

| Feature            | Description                   |
| ------------------ | ----------------------------- |
| wbc_mean           | Mean white blood cells (K/µL) |
| wbc_min            | Minimum WBC                   |
| wbc_max            | Maximum WBC                   |
| wbc_last           | Last WBC                      |
| wbc_present        | ≥1 measurement present        |
| hemoglobin_mean    | Mean hemoglobin (g/dL)        |
| hemoglobin_min     | Minimum hemoglobin            |
| hemoglobin_max     | Maximum hemoglobin            |
| hemoglobin_last    | Last hemoglobin               |
| hemoglobin_present | ≥1 measurement present        |
| hematocrit_mean    | Mean hematocrit (%)           |
| hematocrit_min     | Minimum hematocrit            |
| hematocrit_max     | Maximum hematocrit            |
| hematocrit_last    | Last hematocrit               |
| hematocrit_present | ≥1 measurement present        |
| platelets_mean     | Mean platelet count (K/µL)    |
| platelets_min      | Minimum platelets             |
| platelets_max      | Maximum platelets             |
| platelets_last     | Last platelets                |
| platelets_present  | ≥1 measurement present        |

### Perfusion / Blood Gas

| Feature         | Description                      |
| --------------- | -------------------------------- |
| lactate_mean    | Mean lactate (mmol/L)            |
| lactate_min     | Minimum lactate                  |
| lactate_max     | Maximum lactate                  |
| lactate_last    | Last lactate                     |
| lactate_present | ≥1 measurement present           |
| ph_mean         | Mean blood pH                    |
| ph_min          | Minimum pH                       |
| ph_max          | Maximum pH                       |
| ph_last         | Last pH                          |
| ph_present      | ≥1 measurement present           |
| pao2_mean       | Mean partial pressure O₂ (mmHg)  |
| pao2_min        | Minimum PaO₂                     |
| pao2_max        | Maximum PaO₂                     |
| pao2_last       | Last PaO₂                        |
| pao2_present    | ≥1 measurement present           |
| paco2_mean      | Mean partial pressure CO₂ (mmHg) |
| paco2_min       | Minimum PaCO₂                    |
| paco2_max       | Maximum PaCO₂                    |
| paco2_last      | Last PaCO₂                       |
| paco2_present   | ≥1 measurement present           |

### Liver Function

| Feature           | Description                  |
| ----------------- | ---------------------------- |
| bilirubin_mean    | Mean total bilirubin (mg/dL) |
| bilirubin_min     | Minimum bilirubin            |
| bilirubin_max     | Maximum bilirubin            |
| bilirubin_last    | Last bilirubin               |
| bilirubin_present | ≥1 measurement present       |

---

## Comorbidity Flags

Derived from ICD codes on **prior hospital admissions only** (excluding the current stay) to prevent label leakage.

| Feature                    | Description                 |
| -------------------------- | --------------------------- |
| prior_mi_flag              | Prior myocardial infarction |
| prior_chf_flag             | Congestive heart failure    |
| prior_pvd_flag             | Peripheral vascular disease |
| prior_cerebrovascular_flag | Cerebrovascular disease     |
| prior_dementia_flag        | Dementia                    |
| prior_copd_flag            | Chronic pulmonary disease   |
| prior_diabetes_flag        | Diabetes mellitus           |
| prior_renal_flag           | Chronic kidney disease      |
| prior_liver_flag           | Liver disease               |
| prior_malignancy_flag      | History of malignancy       |
| prior_metastatic_flag      | Metastatic cancer           |

---

## Comorbidity Score

| Feature          | Description                                                       |
| ---------------- | ----------------------------------------------------------------- |
| prior_cci_simple | Simplified Charlson-style comorbidity index (sum of flag weights) |
