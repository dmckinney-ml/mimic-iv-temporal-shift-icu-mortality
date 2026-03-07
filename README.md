![Research Status](https://img.shields.io/badge/status-active_research-blue)
![Dataset](https://img.shields.io/badge/dataset-MIMIC--IV-green)
![Task](https://img.shields.io/badge/task-ICU%20mortality%20prediction-orange)
![Models](https://img.shields.io/badge/models-LR%20%7C%20XGBoost-purple)
![Results](https://img.shields.io/badge/baseline_AUROC-0.880-brightgreen)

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

## Modeling Approach

Baseline models:

- **Logistic Regression** — `class_weight="balanced"`, `C=1.0`, `solver="liblinear"`, `max_iter=2000`
- **XGBoost** — 400 estimators, `max_depth=4`, `learning_rate=0.05`, `subsample=0.8`, `colsample_bytree=0.8`, `reg_lambda=1.0`

Preprocessing:

- Numeric: median imputation; StandardScaler for LR only (trees are scale-invariant)
- Categorical: most-frequent imputation + OneHotEncoder (`handle_unknown="ignore"`)
- All transformers fit on training data only — no distributional leakage from future cohorts

Evaluation metrics:

- AUROC — discrimination across all decision thresholds
- AUPRC — precision–recall area; sensitive to class imbalance
- Brier Score — probabilistic accuracy (lower = better)
- ECE — Expected Calibration Error
- Calibration slope/intercept — logistic regression on logit predictions; slope = 1, intercept = 0 indicates perfect calibration

Decision threshold: fixed at 80% sensitivity on the 2011–2013 validation cohort and applied unchanged to all prospective test cohorts.

---

## Temporal Evaluation Protocol

Models are trained on the earliest cohort and evaluated on **three prospective test cohorts** to simulate fixed-threshold deployment with no retraining.

| Phase      | Cohort    | N      | Mortality Rate |
| ---------- | --------- | ------ | -------------- |
| Train      | 2008–2010 | —      | —              |
| Validation | 2011–2013 | —      | —              |
| Test 1     | 2014–2016 | 16,348 | 11.2%          |
| Test 2     | 2017–2019 | 14,434 | 10.9%          |
| Test 3     | 2020–2022 | 9,592  | 13.3%          |

This forward-only split ensures no future data leakage into model training and reflects realistic clinical deployment conditions.

This design enables measurement of:

- **discrimination decay** (AUROC/AUPRC trend across cohorts)
- **calibration drift** (ECE, calibration slope over time)
- **threshold instability** (sensitivity, specificity, PPV, alert rate at fixed threshold)

---

## Key Results

### Discrimination — Logistic Regression

| Cohort    | AUROC | AUPRC | Brier |
| --------- | ----- | ----- | ----- |
| 2014–2016 | 0.858 | 0.496 | 0.171 |
| 2017–2019 | 0.870 | 0.521 | 0.185 |
| 2020–2022 | 0.865 | 0.554 | 0.202 |

### Discrimination — XGBoost

| Cohort    | AUROC | AUPRC | Brier |
| --------- | ----- | ----- | ----- |
| 2014–2016 | 0.880 | 0.540 | 0.071 |
| 2017–2019 | 0.890 | 0.567 | 0.067 |
| 2020–2022 | 0.880 | 0.586 | 0.079 |

### Calibration — XGBoost

| Cohort    | ECE   | Calibration Slope |
| --------- | ----- | ----------------- |
| 2014–2016 | 0.012 | 0.993             |
| 2017–2019 | 0.011 | 1.057             |
| 2020–2022 | 0.010 | 0.994             |

### Threshold Stability — XGBoost (threshold = 0.0885 fixed from validation)

| Cohort    | Sensitivity | Specificity | PPV   | Alert Rate | Mortality Rate |
| --------- | ----------- | ----------- | ----- | ---------- | -------------- |
| 2014–2016 | 84.4%       | 75.6%       | 30.3% | 31.1%      | 11.2%          |
| 2017–2019 | 85.7%       | 74.4%       | 29.1% | 32.1%      | 10.9%          |
| 2020–2022 | 86.1%       | 71.3%       | 31.4% | 36.3%      | 13.3%          |

### Summary of Findings

**RQ1 — Discrimination decay:** Minimal. XGBoost AUROC is stable within ±0.01 across all three prospective cohorts (0.880–0.890). AUPRC increases over time, driven mechanically by the rising mortality prevalence in the 2020–2022 cohort rather than model improvement.

**RQ2 — Calibration drift vs. discrimination:** XGBoost shows near-perfect and stable calibration (ECE ≈ 0.01, slope ≈ 1.0) across all cohorts — calibration does **not** drift more than discrimination. Logistic Regression shows pre-existing miscalibration (ECE ≈ 0.27) that worsens incrementally; this reflects onset miscalibration from `class_weight="balanced"` rather than temporal drift.

**RQ3 — Threshold instability:** The dominant operational finding. Alert rate inflates from 31.1% to 36.3% between the 2014–2016 and 2020–2022 cohorts under a fixed threshold, driven by the rising mortality prevalence in the latter cohort. Sensitivity remains stable (84–86%), but the increased alert burden represents a clinically significant alert fatigue risk under fixed-threshold deployment.

> **Note:** RQ3 (retraining strategies) is addressed in planned follow-on experiments.

---

## Repository Structure

```
sql/
  cohort_extraction.sql
  vitals_features.sql
  labs_features.sql
  gcs_comorb_features.sql
  mortality_features.sql

notebooks/
  exploratory_analysis.ipynb     # EDA, missingness, feature distributions, XGBoost baseline
  temporal_model_training.ipynb  # Main pipeline: temporal splits, LR + XGBoost, calibration, threshold analysis

feature_dictionary.md
RESULTS_TEMPLATE.md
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

- **Retraining experiments** — rolling retrain (train on 2008–2013, then 2008–2016) to quantify whether periodic updates suppress alert burden inflation and whether discrimination gains are meaningful
- **Recalibration baseline** — Platt scaling / isotonic regression applied post-hoc to the frozen model to isolate calibration drift from discrimination decay
- **Explicit drift detection** — population-level covariate shift monitoring (e.g., MMD, PSI) to characterise _when_ and _which features_ shift across cohorts
- **COVID-era analysis** — the 2020–2022 cohort shows elevated mortality (13.3% vs ~11%) and inflated alert rate; explicit analysis of whether this represents a structural distributional break
- **External validation** — evaluation on an independent ICU dataset to assess generalisability beyond BIDMC

---

## Contact

If you are interested in collaboration or discussion regarding clinical ML deployment and monitoring, please reach out.
