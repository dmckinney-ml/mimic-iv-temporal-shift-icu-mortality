# Feature Dictionary

This document describes all features used in the ICU mortality prediction dataset.

Each row corresponds to a derived feature used for modeling.

---

## Demographics

| Feature | Description                | Source Table |
| ------- | -------------------------- | ------------ |
| age     | Patient age at anchor year | patients     |
| gender  | Patient sex                | patients     |

---

## Admission Context

| Feature            | Description                 | Source Table |
| ------------------ | --------------------------- | ------------ |
| admission_type     | Hospital admission category | admissions   |
| admission_location | Source of admission         | admissions   |
| insurance          | Insurance type              | admissions   |
| race               | Patient race                | admissions   |
| marital_status     | Marital status              | admissions   |

---

## Vital Signs

Extracted from `icu.chartevents`.

All values calculated within **6 hours of ICU admission**.

| Feature         | Description                 |
| --------------- | --------------------------- |
| heart_rate_mean | Mean heart rate             |
| heart_rate_min  | Minimum heart rate          |
| heart_rate_max  | Maximum heart rate          |
| heart_rate_last | Last heart rate measurement |

| Feature  | Description            |
| -------- | ---------------------- |
| map_mean | Mean arterial pressure |
| map_min  | Minimum MAP            |
| map_max  | Maximum MAP            |
| map_last | Last MAP measurement   |

| Feature        | Description              |
| -------------- | ------------------------ |
| resp_rate_mean | Mean respiratory rate    |
| resp_rate_min  | Minimum respiratory rate |
| resp_rate_max  | Maximum respiratory rate |
| resp_rate_last | Last respiratory rate    |

| Feature          | Description         |
| ---------------- | ------------------- |
| temperature_mean | Mean temperature    |
| temperature_min  | Minimum temperature |
| temperature_max  | Maximum temperature |
| temperature_last | Last temperature    |

| Feature   | Description               |
| --------- | ------------------------- |
| spo2_mean | Mean oxygen saturation    |
| spo2_min  | Minimum oxygen saturation |
| spo2_max  | Maximum oxygen saturation |
| spo2_last | Last oxygen saturation    |

---

## Glasgow Coma Scale

| Feature         | Description                |
| --------------- | -------------------------- |
| gcs_eye_last    | Last eye response score    |
| gcs_verbal_last | Last verbal response score |
| gcs_motor_last  | Last motor response score  |
| gcs_total_last  | Total GCS score            |

---

## Laboratory Features

Extracted from `hosp.labevents`.

| Feature          | Description               |
| ---------------- | ------------------------- |
| creatinine_last  | Kidney function indicator |
| bun_last         | Blood urea nitrogen       |
| sodium_last      | Sodium concentration      |
| potassium_last   | Potassium concentration   |
| chloride_last    | Chloride concentration    |
| bicarbonate_last | Serum bicarbonate         |
| glucose_last     | Blood glucose             |

Hematology:

| Feature         | Description            |
| --------------- | ---------------------- |
| wbc_last        | White blood cell count |
| hemoglobin_last | Hemoglobin             |
| hematocrit_last | Hematocrit             |
| platelets_last  | Platelet count         |

Perfusion / blood gas:

| Feature      | Description                     |
| ------------ | ------------------------------- |
| lactate_last | Lactate concentration           |
| ph_last      | Blood pH                        |
| pao2_last    | Oxygen partial pressure         |
| paco2_last   | Carbon dioxide partial pressure |

Liver function:

| Feature        | Description     |
| -------------- | --------------- |
| bilirubin_last | Total bilirubin |

---

## Comorbidity Flags

Derived from prior hospitalizations.

| Feature               | Description               |
| --------------------- | ------------------------- |
| prior_chf_flag        | Congestive heart failure  |
| prior_copd_flag       | Chronic pulmonary disease |
| prior_diabetes_flag   | Diabetes mellitus         |
| prior_renal_flag      | Chronic kidney disease    |
| prior_liver_flag      | Liver disease             |
| prior_malignancy_flag | History of malignancy     |
| prior_metastatic_flag | Metastatic cancer         |

---

## Comorbidity Score

| Feature          | Description                                 |
| ---------------- | ------------------------------------------- |
| prior_cci_simple | Simplified Charlson-style comorbidity index |
