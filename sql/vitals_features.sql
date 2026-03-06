SELECT
    ce.stay_id,
    ce.itemid,
    ce.valuenum,
    ce.charttime

FROM `physionet-data.mimiciv_3_1_icu.chartevents` ce

JOIN project.dataset.cohort c
ON ce.stay_id = c.stay_id

WHERE ce.charttime BETWEEN c.intime
AND TIMESTAMP_ADD(c.intime, INTERVAL 6 HOUR)
AND ce.valuenum IS NOT NULL