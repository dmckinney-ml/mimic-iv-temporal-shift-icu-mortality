SELECT
    le.hadm_id,
    le.itemid,
    le.valuenum,
    le.charttime

FROM `physionet-data.mimiciv_3_1_hosp.labevents` le

JOIN project.dataset.cohort c
ON le.hadm_id = c.hadm_id

WHERE le.charttime BETWEEN c.intime
AND TIMESTAMP_ADD(c.intime, INTERVAL 6 HOUR)
AND le.valuenum IS NOT NULL