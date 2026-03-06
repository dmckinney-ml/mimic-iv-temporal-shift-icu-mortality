![Research Status](https://img.shields.io/badge/status-active_research-blue)
![Dataset](https://img.shields.io/badge/dataset-MIMIC--IV-green)
![Task](https://img.shields.io/badge/task-ICU%20mortality%20prediction-orange)

# Temporal Dataset Shift and Model Maintenance in ICU Mortality Prediction (MIMIC-IV v3.1)

## Overview

Machine learning models developed in healthcare are often evaluated using static train/test splits that assume the underlying data distribution remains stable over time. In real clinical environments, however, medical practice, patient populations, and documentation behaviors evolve. These changes introduce **temporal dataset shift**, which can cause predictive models to degrade after deployment.

This project investigates **temporal performance decay and model maintenance strategies for ICU mortality prediction** using the **MIMIC-IV v3.1 dataset**.

Our goal is not simply to build a high-performing model, but to study:

- How predictive performance changes across time
- Whether calibration drift occurs
- How model maintenance strategies (e.g., retraining) affect performance

The study simulates **real-world model deployment and monitoring in ICU environments**.

```mermaid
flowchart LR

A[MIMIC-IV BigQuery Dataset] --> B[Cohort Construction]

B --> C[Feature Extraction]
C --> D[Vital Signs Features]
C --> E[Laboratory Features]
C --> F[GCS Features]
C --> G[Comorbidity Features]

D --> H[Unified Feature Table]
E --> H
F --> H
G --> H

H --> I[Temporal Dataset Split]

I --> J[Model Training]

J --> K[Logistic Regression]
J --> L[XGBoost]

K --> M[Temporal Evaluation]
L --> M

M --> N[Performance Decay Analysis]
M --> O[Calibration Drift Analysis]
M --> P[Model Maintenance Strategies]

```

---

## Research Objective

This project aims to answer the following research questions:

1. **How does predictive performance degrade over time due to temporal dataset shift?**
2. **Does model calibration drift more than discrimination metrics such as AUROC?**
3. **What retraining strategies best maintain model performance under evolving clinical conditions?**

We simulate a deployment scenario where a model trained on earlier cohorts is evaluated on **future ICU admissions**.

---

## Dataset

This study uses the **Medical Information Mart for Intensive Care (MIMIC-IV) v3.1 dataset**.

MIMIC-IV contains deidentified electronic health record data from patients admitted to the intensive care units at Beth Israel Deaconess Medical Center between approximately **2008–2022**.

Key characteristics:

- ~65,000 ICU patients
- ~94,000 ICU stays
- Detailed physiological monitoring
- Laboratory results
- Admission metadata
- Diagnosis codes

MIMIC-IV data are organized into two primary modules:

### hosp module

Hospital-wide electronic health record data:

- `patients`
- `admissions`
- `labevents`
- `diagnoses_icd`

### icu module

High-resolution ICU monitoring data:

- `icustays`
- `chartevents`

---

## Cohort Definition

The study cohort is defined as:

- Adult ICU stays (**age ≥ 18**)
- **First ICU stay per hospital admission**
- Valid ICU timestamps
- Hospital admission data available

Each observation in the final dataset represents **one ICU stay**.

---

## Prediction Task

The prediction target is:

**In-hospital mortality**

A patient is labeled as deceased if:

```
admissions.deathtime IS NOT NULL
```

This represents mortality **during the hospital admission**.

---

## Feature Window

Predictor variables are extracted from the **first 6 hours after ICU admission**.

This design ensures:

- Predictions occur early enough to support clinical decision-making
- Leakage from later clinical interventions is minimized

---

## Temporal Analysis

Because MIMIC-IV shifts dates independently for each patient, raw timestamps cannot be used to align patients chronologically.

Instead we use:

```
patients.anchor_year_group
```

This variable maps admissions to approximate time periods:

| Anchor Year Group | Approximate Real Years |
| ----------------- | ---------------------- |
| 2008–2010         | earliest cohort        |
| 2011–2013         | early follow-up        |
| 2014–2016         | mid cohort             |
| 2017–2019         | later cohort           |
| 2020–2022         | most recent cohort     |

These groups enable **temporal model evaluation**.

---

## Feature Engineering

All physiological features are computed from the **first 6 hours of ICU data**.

For continuous physiological signals we compute:

- **mean**
- **min**
- **max**
- **last observed value**

This provides robust summary representations while avoiding high-dimensional time series models.

---

## Demographic Features

| Feature | Source                |
| ------- | --------------------- |
| age     | `patients.anchor_age` |
| sex     | `patients.gender`     |

---

## Admission Context Features

| Feature            | Source                          |
| ------------------ | ------------------------------- |
| admission_type     | `admissions.admission_type`     |
| admission_location | `admissions.admission_location` |
| insurance          | `admissions.insurance`          |
| race               | `admissions.race`               |
| marital_status     | `admissions.marital_status`     |

These variables capture baseline patient context and health system factors.

---

## Vital Sign Features

Extracted from `icu.chartevents`.

Vitals include:

- Heart Rate
- Systolic Blood Pressure
- Diastolic Blood Pressure
- Mean Arterial Pressure
- Respiratory Rate
- Temperature
- Oxygen Saturation (SpO₂)

Each vital produces the following features:

```
mean
min
max
last
```

Example:

```
heart_rate_mean
heart_rate_min
heart_rate_max
heart_rate_last
```

---

## Neurological Status (GCS)

Glasgow Coma Scale components:

- Eye response
- Verbal response
- Motor response

Features:

```
gcs_eye_mean
gcs_verbal_mean
gcs_motor_mean
gcs_total_last
```

GCS is one of the strongest predictors of ICU mortality.

---

## Laboratory Features

Extracted from `hosp.labevents`.

Key laboratory measurements include:

### Metabolic / Renal

- Creatinine
- Blood Urea Nitrogen (BUN)
- Sodium
- Potassium
- Chloride
- Bicarbonate
- Glucose

### Hematology

- White Blood Cell Count
- Hemoglobin
- Hematocrit
- Platelets

### Perfusion and Blood Gas

- Lactate
- pH
- PaO₂
- PaCO₂

### Liver Function

- Bilirubin

For each lab:

```
mean
min
max
last
```

are computed within the 6-hour feature window.

---

## Comorbidity Features

Comorbidities are derived from **prior hospital admissions only** using `diagnoses_icd`.

This prevents label leakage from diagnoses recorded during the current hospitalization.

Binary indicators include:

- Prior myocardial infarction
- Congestive heart failure
- Peripheral vascular disease
- Cerebrovascular disease
- Dementia
- COPD
- Diabetes
- Chronic kidney disease
- Liver disease
- Malignancy
- Metastatic cancer

A simplified **Charlson-style comorbidity score** is also computed.

---

## Missingness Indicators

Clinical data are not uniformly measured. Missingness often reflects clinical decision-making.

Binary indicators are included to capture this signal:

Example:

```
creatinine_present
lactate_present
gcs_eye_present
```

These features allow models to leverage **informative missingness**.

---

## Final Feature Table

The final dataset contains approximately **100–120 features per ICU stay**.

Each row represents:

```
1 ICU stay
```

Columns include:

- demographic features
- admission context
- vitals summary statistics
- lab summary statistics
- GCS features
- comorbidity flags
- mortality outcome

---

## Modeling Approach (Planned)

Baseline models:

- Logistic Regression
- Gradient Boosted Trees (XGBoost)

Evaluation metrics:

- AUROC
- AUPRC
- Brier Score
- Calibration slope/intercept
- Expected Calibration Error (ECE)

---

## Temporal Evaluation Protocol

Models will be trained on earlier anchor year groups and evaluated on future cohorts to simulate real-world deployment.

Example:

| Phase      | Cohort    |
| ---------- | --------- |
| Train      | 2008–2010 |
| Validation | 2011–2013 |
| Test       | 2014–2016 |
| Test       | 2017–2019 |
| Test       | 2020–2022 |

This enables measurement of:

- **performance decay**
- **calibration drift**
- **threshold instability**

---

## Repository Structure

```
sql/
cohort_extraction.sql
vitals_feature_engineering.sql
lab_feature_engineering.sql
gcs_features.sql
comorbidity_features.sql

notebooks/
exploratory_analysis.ipynb
model_training.ipynb
temporal_evaluation.ipynb

data/
feature_dictionary.md
```

---

## Reproducibility

All feature extraction is performed using **BigQuery SQL** against the publicly available MIMIC-IV v3.1 dataset.

The SQL scripts in this repository reproduce the full feature engineering pipeline.

---

## License

This project uses data from MIMIC-IV v3.1 under the PhysioNet credentialed access license.

Users must obtain access via:

https://physionet.org/content/mimiciv/3.1/

---

## Acknowledgements

This project uses the MIMIC-IV v3.1 dataset developed by the MIT Laboratory for Computational Physiology.

---

## Future Work

Planned extensions include:

- explicit calibration monitoring
- retraining policy evaluation
- drift detection experiments
- external validation on additional ICU datasets

---

## Contact

If you are interested in collaboration or discussion regarding clinical ML deployment and monitoring, please reach out.
