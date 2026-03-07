# Results

---

## Cohort Summary

| Anchor Year Group | ICU Stays | Mortality Rate | Role       |
| ----------------- | --------- | -------------- | ---------- |
| 2008–2010         | 27,195    | 10.5%          | Train      |
| 2011–2013         | 17,673    | 11.0%          | Validation |
| 2014–2016         | 16,348    | 11.2%          | Test 1     |
| 2017–2019         | 14,434    | 10.9%          | Test 2     |
| 2020–2022         | 9,592     | 13.3%          | Test 3     |

---

## Baseline Model Performance (static — no retraining)

### Logistic Regression

_95% CIs: 1,000 stratified bootstrap resamples, percentile method._

| Cohort    | AUROC | AUROC 95% CI   | AUPRC | Brier | Brier 95% CI   | ECE   | ECE 95% CI     | Cal. Slope | Cal. Intercept |
| --------- | ----- | -------------- | ----- | ----- | -------------- | ----- | -------------- | ---------- | -------------- |
| 2014–2016 | 0.858 | (0.849, 0.867) | 0.496 | 0.171 | (0.167, 0.174) | 0.267 | (0.264, 0.272) | 0.848      | −2.222         |
| 2017–2019 | 0.870 | (0.862, 0.879) | 0.521 | 0.185 | (0.181, 0.189) | 0.292 | (0.288, 0.296) | 0.864      | −2.437         |
| 2020–2022 | 0.865 | (0.855, 0.874) | 0.554 | 0.202 | (0.197, 0.207) | 0.303 | (0.298, 0.308) | 0.830      | −2.343         |

### XGBoost

_95% CIs: 1,000 stratified bootstrap resamples, percentile method._

| Cohort    | AUROC | AUROC 95% CI   | AUPRC | Brier | Brier 95% CI   | ECE   | ECE 95% CI     | Cal. Slope | Cal. Intercept |
| --------- | ----- | -------------- | ----- | ----- | -------------- | ----- | -------------- | ---------- | -------------- |
| 2014–2016 | 0.880 | (0.871, 0.888) | 0.540 | 0.071 | (0.069, 0.073) | 0.012 | (0.009, 0.017) | 0.993      | −0.015         |
| 2017–2019 | 0.890 | (0.882, 0.897) | 0.567 | 0.067 | (0.065, 0.069) | 0.011 | (0.009, 0.015) | 1.057      | −0.006         |
| 2020–2022 | 0.880 | (0.871, 0.888) | 0.586 | 0.079 | (0.077, 0.082) | 0.010 | (0.007, 0.017) | 0.994      | −0.039         |

---

## Threshold Stability (XGBoost, threshold = 0.0885 fixed from 2011–2013 validation)

| Cohort    | Sensitivity | Specificity | PPV   | FPR   | Alert Rate |
| --------- | ----------- | ----------- | ----- | ----- | ---------- |
| 2014–2016 | 84.4%       | 75.6%       | 30.3% | 24.4% | 31.1%      |
| 2017–2019 | 85.7%       | 74.4%       | 29.1% | 25.6% | 32.1%      |
| 2020–2022 | 86.1%       | 71.3%       | 31.4% | 28.7% | 36.3%      |

---

## Retraining Strategy Comparison

### XGBoost — Mean across 3 prospective test cohorts

| Policy              | Mean AUROC | Mean AUPRC | Mean Brier | Mean ECE | Worst AUROC | Worst Brier |
| ------------------- | ---------- | ---------- | ---------- | -------- | ----------- | ----------- |
| Static (no retrain) | 0.883      | 0.564      | 0.0726     | 0.0108   | 0.880       | 0.0793      |
| Expanding window    | 0.889      | 0.584      | 0.0708     | 0.0094   | 0.885       | 0.0772      |
| Rolling window (2)  | 0.888      | 0.578      | 0.0714     | 0.0099   | 0.885       | 0.0781      |

### Logistic Regression — Mean across 3 prospective test cohorts

| Policy              | Mean AUROC | Mean AUPRC | Mean Brier | Mean ECE | Worst Brier | Worst ECE |
| ------------------- | ---------- | ---------- | ---------- | -------- | ----------- | --------- |
| Static (no retrain) | 0.864      | 0.524      | 0.186      | 0.287    | 0.202       | 0.303     |
| Expanding window    | 0.868      | 0.531      | 0.169      | 0.262    | 0.169       | 0.269     |
| Rolling window (2)  | 0.868      | 0.528      | 0.163      | 0.252    | 0.168       | 0.263     |

---

## Key Observations

- **Discrimination is stable without retraining.** XGBoost AUROC varies by ≤0.01 across all cohorts and policies, with 95% CI bands [0.871, 0.897] confirming reliable discrimination throughout. XGBoost AUROC gains from retraining (+0.005 to +0.006) are **not statistically significant** — CIs overlap between all policies at every cohort.
- **XGBoost calibration is near-perfect and does not drift.** ECE ≈ 0.01 and slope ≈ 1.0 under all policies; calibration differences between policies are also non-significant.
- **LR has pre-existing miscalibration, not temporal drift.** ECE ≈ 0.27 at first test cohort; retraining reduces it to ~0.25 (rolling) but fundamental miscalibration persists. Post-hoc recalibration required.
- **Rolling window provides statistically significant LR calibration improvements.** Bootstrap CIs confirm non-overlapping bands at 2017–2019 and 2020–2022: Brier drops from 0.202 (0.197, 0.207) to 0.158 (0.154, 0.162), ECE from 0.303 (0.298, 0.308) to 0.234 (0.229, 0.239). Rolling window is also significantly better than expanding window for LR Brier and ECE at 2020–2022.
- **The dominant operational finding is alert burden inflation.** Under a fixed threshold, alert rate rises from 31% to 36% in the COVID-era cohort as mortality prevalence increases. Sensitivity is stable; the problem is specificity decay.
- **Retraining does not fix alert burden drift.** Alert rate inflation is driven by prevalence shift, not model deterioration — dynamic threshold recalibration is needed.

---

## Figures

- [x] AUROC by policy and cohort (temporal_retraining_experiments.ipynb)
- [x] ECE by policy and cohort
- [x] Brier by policy and cohort
- [x] Calibration reliability diagrams by cohort (temporal_model_training.ipynb)
- [x] Threshold stability table

---

## Next Experiments

- Post-hoc recalibration of LR (Platt scaling, isotonic regression)
- Dynamic threshold recalibration to control alert rate under prevalence shift
- Covariate drift detection (PSI / MMD per feature)
- COVID-era structural break analysis (2020–2022 vs. prior cohorts)
