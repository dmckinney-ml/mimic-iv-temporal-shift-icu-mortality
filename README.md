![Research Status](https://img.shields.io/badge/status-complete-brightgreen)
![Dataset](https://img.shields.io/badge/dataset-MIMIC--IV-green)
![Task](https://img.shields.io/badge/task-ICU%20mortality%20prediction-orange)
![Models](https://img.shields.io/badge/models-LR%20%7C%20XGBoost-purple)
![Preprint](https://img.shields.io/badge/preprint-not%20peer%20reviewed-yellow)

# Temporal Dataset Shift and Model Maintenance in ICU Mortality Prediction (MIMIC-IV v3.1)

**Preprint. Not yet peer reviewed.** &nbsp;|&nbsp; [Read the paper (PDF)](paper/main-ieee.pdf)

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
- 85,242 ICU stays (study cohort; adult, first stay per admission)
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

The final dataset contains approximately **161 features per ICU stay**.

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
| Train      | 2008–2010 | 27,195 | 10.5%          |
| Validation | 2011–2013 | 17,673 | 11.0%          |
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

_95% CIs from 1,000 stratified bootstrap resamples (percentile method)._

| Cohort    | AUROC | AUROC 95% CI   | AUPRC | Brier | Brier 95% CI   |
| --------- | ----- | -------------- | ----- | ----- | -------------- |
| 2014–2016 | 0.858 | (0.849, 0.867) | 0.496 | 0.171 | (0.167, 0.174) |
| 2017–2019 | 0.870 | (0.862, 0.879) | 0.521 | 0.185 | (0.181, 0.189) |
| 2020–2022 | 0.865 | (0.855, 0.874) | 0.554 | 0.202 | (0.197, 0.207) |

### Discrimination — XGBoost

_95% CIs from 1,000 stratified bootstrap resamples (percentile method)._

| Cohort    | AUROC | AUROC 95% CI   | AUPRC | Brier | Brier 95% CI   |
| --------- | ----- | -------------- | ----- | ----- | -------------- |
| 2014–2016 | 0.880 | (0.871, 0.888) | 0.540 | 0.071 | (0.069, 0.073) |
| 2017–2019 | 0.890 | (0.882, 0.897) | 0.567 | 0.067 | (0.065, 0.069) |
| 2020–2022 | 0.880 | (0.871, 0.888) | 0.586 | 0.079 | (0.077, 0.082) |

![Temporal AUROC](figures/temporal_auroc.png)
![Temporal Brier Score](figures/temporal_brier.png)

### Calibration — XGBoost

| Cohort    | ECE   | Calibration Slope |
| --------- | ----- | ----------------- |
| 2014–2016 | 0.012 | 0.993             |
| 2017–2019 | 0.011 | 1.057             |
| 2020–2022 | 0.010 | 0.994             |

![Temporal ECE](figures/temporal_ece.png)

| 2014–2016                                                            | 2017–2019                                                            | 2020–2022                                                            |
| -------------------------------------------------------------------- | -------------------------------------------------------------------- | -------------------------------------------------------------------- |
| ![Calibration 2014–2016](figures/calibration_xgboost_2014__2016.png) | ![Calibration 2017–2019](figures/calibration_xgboost_2017__2019.png) | ![Calibration 2020–2022](figures/calibration_xgboost_2020__2022.png) |

### Threshold Stability — XGBoost (threshold = 0.0885 fixed from validation)

| Cohort    | Sensitivity | Specificity | PPV   | Alert Rate | Mortality Rate |
| --------- | ----------- | ----------- | ----- | ---------- | -------------- |
| 2014–2016 | 84.4%       | 75.6%       | 30.3% | 31.1%      | 11.2%          |
| 2017–2019 | 85.7%       | 74.4%       | 29.1% | 32.1%      | 10.9%          |
| 2020–2022 | 86.1%       | 71.3%       | 31.4% | 36.3%      | 13.3%          |

### Retraining Strategy Comparison — XGBoost (mean across 3 test cohorts)

| Policy              | Mean AUROC | Mean AUPRC | Mean Brier | Mean ECE |
| ------------------- | ---------- | ---------- | ---------- | -------- |
| Static (no retrain) | 0.883      | 0.564      | 0.0726     | 0.0108   |
| Expanding window    | 0.889      | 0.584      | 0.0708     | 0.0094   |
| Rolling window (2)  | 0.888      | 0.578      | 0.0714     | 0.0099   |

![XGBoost AUROC Policy Comparison](figures/xgboost_auroc_policy_comparison.png)
![XGBoost ECE Policy Comparison](figures/xgboost_ece_policy_comparison.png)

### Retraining Strategy Comparison — Logistic Regression (mean across 3 test cohorts)

| Policy              | Mean AUROC | Mean AUPRC | Mean Brier | Mean ECE | Worst Brier |
| ------------------- | ---------- | ---------- | ---------- | -------- | ----------- |
| Static (no retrain) | 0.864      | 0.524      | 0.186      | 0.287    | 0.202       |
| Expanding window    | 0.868      | 0.531      | 0.169      | 0.262    | 0.169       |
| Rolling window (2)  | 0.868      | 0.528      | 0.163      | 0.252    | 0.168       |

### Per-Cohort AUROC with 95% Bootstrap CI — XGBoost

| Cohort    | Static               | Expanding Window     | Rolling Window       |
| --------- | -------------------- | -------------------- | -------------------- |
| 2014–2016 | 0.880 (0.871, 0.888) | 0.885 (0.878, 0.893) | 0.885 (0.878, 0.893) |
| 2017–2019 | 0.890 (0.882, 0.897) | 0.894 (0.887, 0.902) | 0.891 (0.883, 0.898) |
| 2020–2022 | 0.880 (0.871, 0.888) | 0.887 (0.878, 0.896) | 0.887 (0.879, 0.896) |

CI bands overlap between all policies at all cohorts — AUROC gains from retraining are **not statistically significant** for XGBoost.

### Per-Cohort Brier Score with 95% Bootstrap CI — Logistic Regression

| Cohort    | Static               | Expanding Window     | Rolling Window       |
| --------- | -------------------- | -------------------- | -------------------- |
| 2014–2016 | 0.171 (0.167, 0.174) | 0.168 (0.165, 0.172) | 0.168 (0.165, 0.172) |
| 2017–2019 | 0.185 (0.181, 0.189) | 0.169 (0.166, 0.173) | 0.164 (0.160, 0.167) |
| 2020–2022 | 0.202 (0.197, 0.207) | 0.169 (0.165, 0.173) | 0.158 (0.154, 0.162) |

CI bands do not overlap between static and retraining policies at 2017–2019 and 2020–2022 — Brier score improvements from retraining are **statistically significant** for Logistic Regression.

### Per-Cohort ECE with 95% Bootstrap CI — Logistic Regression

| Cohort    | Static               | Expanding Window     | Rolling Window       |
| --------- | -------------------- | -------------------- | -------------------- |
| 2014–2016 | 0.267 (0.264, 0.272) | 0.263 (0.259, 0.267) | 0.263 (0.259, 0.267) |
| 2017–2019 | 0.292 (0.288, 0.296) | 0.269 (0.265, 0.274) | 0.258 (0.254, 0.262) |
| 2020–2022 | 0.303 (0.298, 0.308) | 0.255 (0.250, 0.260) | 0.234 (0.229, 0.239) |

ECE CI bands do not overlap between static and either retraining policy at 2017–2019 and 2020–2022, nor between expanding and rolling window at 2020–2022 — ECE improvements from retraining are **statistically significant**, with rolling window providing the best calibration.

### Summary of Findings

**RQ1 — Discrimination decay:** Minimal. XGBoost AUROC is stable within ±0.01 across all three prospective cohorts (0.880–0.890), with 95% bootstrap CIs spanning [0.871, 0.897] and confirming reliable discrimination throughout. AUPRC increases over time, driven mechanically by the rising mortality prevalence in the 2020–2022 cohort rather than model improvement.

**RQ2 — Calibration drift vs. discrimination:** XGBoost shows near-perfect and stable calibration (ECE ≈ 0.01, slope ≈ 1.0) across all cohorts — calibration does **not** drift more than discrimination. Logistic Regression shows pre-existing miscalibration (ECE ≈ 0.27) that worsens incrementally; this reflects onset miscalibration from `class_weight="balanced"` rather than temporal drift.

**RQ3 — Retraining strategies:** For XGBoost, retraining produces consistent AUROC improvements of +0.005 to +0.006 over the static baseline, but 95% bootstrap CI bands overlap between all policies at every cohort — these gains are **not statistically significant**. XGBoost calibration differences between policies are similarly non-significant. For Logistic Regression, rolling window retraining produces **statistically significant** calibration improvements: Brier score falls from 0.202 (95% CI: 0.197–0.207) to 0.158 (0.154–0.162) at the 2020–2022 cohort, with non-overlapping CI bands confirming significance. ECE drops correspondingly from 0.303 (0.298–0.308) to 0.234 (0.229–0.239). Rolling window is also statistically significantly better than expanding window for LR Brier and ECE at 2020–2022. Neither strategy rescues LR's fundamental onset miscalibration; post-hoc recalibration (Platt scaling / isotonic regression) remains necessary for LR to be clinically useful.

**Threshold instability:** Alert rate inflates from 31.1% to 36.3% between the 2014–2016 and 2020–2022 cohorts under a fixed XGBoost threshold, driven by rising mortality prevalence. Sensitivity remains stable (84–86%), but the increased alert burden represents a clinically significant alert fatigue risk under fixed-threshold deployment.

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
  exploratory_analysis.ipynb            # EDA, missingness, feature distributions, XGBoost baseline
  temporal_model_training.ipynb         # Main pipeline: temporal splits, LR + XGBoost, calibration, threshold analysis
  temporal_retraining_experiments.ipynb # Retraining policy comparison: static vs. expanding vs. rolling window

figures/
  README.md                             # Catalogue and description of every generated figure
  temporal_auroc.png                    # AUROC trend across prospective cohorts (LR + XGBoost)
  temporal_auprc.png                    # AUPRC trend across prospective cohorts
  temporal_brier.png                    # Brier score trend across prospective cohorts
  temporal_ece.png                      # ECE trend across prospective cohorts
  calibration_xgboost_2014__2016.png    # XGBoost reliability diagram — 2014–2016
  calibration_xgboost_2017__2019.png    # XGBoost reliability diagram — 2017–2019
  calibration_xgboost_2020__2022.png    # XGBoost reliability diagram — 2020–2022
  xgboost_auroc_policy_comparison.png   # Retraining policy AUROC comparison
  xgboost_brier_policy_comparison.png   # Retraining policy Brier score comparison
  xgboost_ece_policy_comparison.png     # Retraining policy ECE comparison
  temporal_shift_lactate.png            # Lactate distribution by temporal group (EDA)
  temporal_shift_map.png                # MAP distribution by temporal group (EDA)
  temporal_shift_creatinine.png         # Creatinine distribution by temporal group (EDA)
  temporal_shift_age.png                # Age distribution by temporal group (EDA)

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

This project uses the MIMIC-IV v3.1 dataset. Please cite the following when referencing this work:

**Dataset:**
Johnson, A., Bulgarelli, L., Pollard, T., Gow, B., Moody, B., Horng, S., Celi, L. A., & Mark, R. (2024). MIMIC-IV (version 3.1). PhysioNet. https://doi.org/10.13026/kpb9-mt58

**Original publication:**
Johnson, A.E.W., Bulgarelli, L., Shen, L. et al. MIMIC-IV, a freely accessible electronic health record dataset. _Sci Data_ 10, 1 (2023). https://doi.org/10.1038/s41597-022-01899-x

**PhysioNet:**
Goldberger, A., Amaral, L., Glass, L., Hausdorff, J., Ivanov, P. C., Mark, R., ... & Stanley, H. E. (2000). PhysioBank, PhysioToolkit, and PhysioNet: Components of a new research resource for complex physiologic signals. _Circulation_ 101(23), pp. e215–e220. https://doi.org/10.1161/01.CIR.101.23.e215

---

## Future Work

- **Post-hoc recalibration** — Platt scaling / isotonic regression applied to the frozen LR model to separate onset miscalibration from temporal drift; necessary before LR can be considered clinically deployable
- **Threshold recalibration under prevalence shift** — dynamic threshold adjustment policies to control alert burden as mortality prevalence changes across cohorts (e.g., maintaining a fixed alert rate rather than fixed sensitivity)
- **Explicit drift detection** — population-level covariate shift monitoring (e.g., MMD, PSI) to characterise _when_ and _which features_ shift across cohorts and trigger retraining decisions
- **COVID-era analysis** — the 2020–2022 cohort shows elevated mortality (13.3% vs ~11%) and inflated alert rate; explicit analysis of whether this represents a structural distributional break or a transient shock
- **External validation** — evaluation on an independent ICU dataset to assess generalisability beyond BIDMC

---

## Contact

If you are interested in collaboration or discussion regarding clinical ML deployment and monitoring, please reach out.
