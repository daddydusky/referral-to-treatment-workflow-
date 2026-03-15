--#####table creation & data importation

CREATE TABLE rtt_dec_2025_raw (
    provider_code text,
    provider_name text,
    treatment_function text,
    incomplete_pathways text,
    pct_within_18_weeks text,
    median_wait_weeks text,
    total_52_plus_weeks text
);

SELECT * FROM rtt_dec_2025_raw
LIMIT 20;

---###data cleaning


CREATE TABLE rtt_dec_2025_clean AS
SELECT
    provider_code,
    provider_name,
    treatment_function,

    NULLIF(REPLACE(incomplete_pathways, ',', ''), '-')::integer 
        AS incomplete_pathways,

    NULLIF(REPLACE(total_52_plus_weeks, ',', ''), '-')::integer 
        AS total_52_plus_weeks,

    NULLIF(REPLACE(pct_within_18_weeks, '%', ''), '-')::numeric 
        AS pct_within_18_weeks,

    NULLIF(median_wait_weeks, '-')::numeric 
        AS median_wait_weeks

FROM rtt_dec_2025_raw
WHERE provider_code != 'Provider Code';
---------------------------------------
SELECT *
FROM rtt_dec_2025_clean
LIMIT 10;

---###how many provider specialist combinations(total existing records)

SELECT COUNT(*)
FROM rtt_dec_2025_clean;

---###see unique trusts (how many hospitals are in the data set)

SELECT COUNT(DISTINCT provider_name)
FROM rtt_dec_2025_clean;

---###see unique specialists(how many clinical services are represented)

SELECT DISTINCT treatment_function
FROM rtt_dec_2025_clean
ORDER BY treatment_function;

---###notice there is a "total" column so we divide our analysis into PROVIDER LEVEL analysis
---### and SPECIALIST LEVEL analysis

--###PROVIDER LEVEL ANALYSIS
---### which trust has the biggest waiting list

SELECT provider_name,
       SUM(incomplete_pathways) AS waiting_list
FROM rtt_dec_2025_clean
WHERE treatment_function = 'Total'
GROUP BY provider_name
ORDER BY waiting_list DESC;

---###NHS target is that 92% of patients should be treated within 18 weeks
---### TRUSTS failing to meet this target

SELECT provider_name,
       AVG(pct_within_18_weeks) AS performance_18_weeks
FROM rtt_dec_2025_clean
WHERE treatment_function = 'Total'
GROUP BY provider_name
ORDER BY performance_18_weeks ASC;

---###trusts with the most severe delays

SELECT provider_name,
       COALESCE(SUM(total_52_plus_weeks),0) AS long_waiters
FROM rtt_dec_2025_clean
WHERE treatment_function = 'Total'
GROUP BY provider_name
ORDER BY long_waiters DESC;

---###SPECILAIST LEVEL ANALYSIS
---###which clinical service drives the national backlog

SELECT treatment_function,
       SUM(incomplete_pathways) AS total_waiting
FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY treatment_function
ORDER BY total_waiting DESC;

--###Speciaists with the worst within 18 weeks performance

SELECT treatment_function,
       AVG(pct_within_18_weeks) AS avg_performance
FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY treatment_function
ORDER BY avg_performance ASC;

---###specialists with the most 52+ weeks waits(often requiring expansion)

SELECT treatment_function,
       SUM(total_52_plus_weeks) AS long_waiters
FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY treatment_function
ORDER BY long_waiters DESC;


----###Now lets create summary for visualisation
----###PROVIDER SUMMARY VIEW

CREATE VIEW provider_summary AS
SELECT provider_name,
       SUM(incomplete_pathways) AS waiting_list,
       AVG(pct_within_18_weeks) AS performance_18_weeks,
       SUM(total_52_plus_weeks) AS long_waiters
FROM rtt_dec_2025_clean
WHERE treatment_function = 'Total'
GROUP BY provider_name;

SELECT *
FROM provider_summary
ORDER BY waiting_list DESC;

---###SPECIALIST SUMMARY VIEW

CREATE VIEW specialty_summary AS
SELECT treatment_function,
       SUM(incomplete_pathways) AS waiting_list,
       AVG(pct_within_18_weeks) AS performance_18_weeks,
       SUM(total_52_plus_weeks) AS long_waiters
FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY treatment_function;

SELECT *
FROM specialty_summary
ORDER BY waiting_list DESC;

---###which providers are under the most operational pressure (TRUST PRESSURE INDEX)

SELECT 
    provider_name,
    SUM(incomplete_pathways) AS waiting_list,
    SUM(total_52_plus_weeks) AS long_waiters,
    AVG(pct_within_18_weeks) AS performance_18_weeks,

    COALESCE(
        SUM(total_52_plus_weeks)::float /
        NULLIF(SUM(incomplete_pathways),0),
        0
    ) AS long_wait_ratio

FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY provider_name
ORDER BY long_wait_ratio DESC;

----------###which specialties are driving national waiting pressures(largest backlog specialties nationally)
SELECT 
    treatment_function,
    SUM(incomplete_pathways) AS waiting_list,
    SUM(total_52_plus_weeks) AS long_waiters,
    AVG(pct_within_18_weeks) AS performance_18_weeks
FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY treatment_function
ORDER BY waiting_list DESC;

-----###top 100 worst performing providers

SELECT 
    provider_name,
    pct_within_18_weeks
FROM rtt_dec_2025_clean
WHERE treatment_function = 'Total'
ORDER BY pct_within_18_weeks ASC
LIMIT 100;


---###HOW WELL DO TRUSTS MANAGE THEIR BACKLOGS

SELECT
    provider_name,
    SUM(incomplete_pathways) AS waiting_list,
    AVG(pct_within_18_weeks) AS performance,

    AVG(pct_within_18_weeks) /
    NULLIF(SUM(incomplete_pathways),0) AS efficiency_score

FROM rtt_dec_2025_clean
WHERE treatment_function != 'Total'
GROUP BY provider_name
ORDER BY efficiency_score DESC;

---###OVERALL PERFORMANCE IN ENGLAND

SELECT
    SUM(incomplete_pathways) AS england_waiting_list,
    SUM(total_52_plus_weeks) AS england_long_waiters,
    AVG(pct_within_18_weeks) AS england_performance
FROM rtt_dec_2025_clean
WHERE treatment_function = 'Total';

-----####exporting files 


