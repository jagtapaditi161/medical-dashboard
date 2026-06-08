use hospital_analytics;


##DATA CLEANING
DELETE FROM patient_records
WHERE facility_name IS NULL
   OR discharge_year IS NULL;
    
    UPDATE bed_availability
SET occupied_beds = 0
WHERE occupied_beds < 0;

UPDATE bed_availability
SET available_beds = total_beds - occupied_beds
WHERE available_beds < 0;
   
   UPDATE patient_records
SET length_of_stay = 0
WHERE length_of_stay < 0;

UPDATE patient_records
SET total_charges = 0
WHERE total_charges < 0;

UPDATE patient_records
SET total_costs = 0
WHERE total_costs < 0;


 ##JOIN PATIENT + BILLING + BED DATA
CREATE OR REPLACE VIEW vw_patient_billing_facility AS
SELECT
    p.id AS patient_id,
    p.facility_name,
    p.age_group,
    p.gender,
    p.admission_type,
    p.length_of_stay,
    p.payment_typology_1,
    p.total_charges,
    p.total_costs,
    p.discharge_year,
    STR_TO_DATE(p.created_at, '%Y-%m-%d %H:%i:%s') AS admission_datetime,
    b.total_beds,
    b.occupied_beds,
    b.available_beds,
    b.occupancy_rate,
    b.critical_alert
FROM patient_records p
LEFT JOIN bed_availability b
    ON p.facility_name = b.facility_name;


CREATE OR REPLACE VIEW vw_monthly_billing_summary AS
SELECT
    facility_name,
    YEAR(admission_datetime) AS year,
    MONTH(admission_datetime) AS month,
    SUM(total_charges) AS total_revenue,
    SUM(total_costs) AS total_cost,
    (SUM(total_charges) - SUM(total_costs)) AS profit
FROM vw_patient_billing_facility
GROUP BY
    facility_name,
     YEAR(admission_datetime),
    MONTH(admission_datetime);
##QUERIES
##Total admissions by facility
SELECT
    facility_name,
    COUNT(*) AS total_admissions
FROM patient_records
GROUP BY facility_name
ORDER BY total_admissions DESC;

##Admissions by age group
SELECT
    age_group,
    COUNT(*) AS admissions
FROM patient_records
GROUP BY age_group
ORDER BY admissions DESC;


##Gender-wise admissions
SELECT
    gender,
    COUNT(*) AS total_patients
FROM patient_records
GROUP BY gender;
 
 ##Average length of stay per facility
SELECT
    facility_name,
    ROUND(AVG(length_of_stay), 2) AS avg_los
FROM patient_records
GROUP BY facility_name;

##Long-stay patients (> 10 days)
SELECT
    facility_name,
    COUNT(*) AS long_stay_patients
FROM patient_records
WHERE length_of_stay > 10
GROUP BY facility_name;

SELECT *
FROM vw_monthly_admissions
ORDER BY year, month;


##Facility-wise monthly admissions
SELECT
    facility_name,
    year,
    month,
    total_admissions
FROM vw_monthly_admissions
ORDER BY facility_name, year, month;

##Total revenue per facility
SELECT
    facility_name,
    SUM(total_charges) AS total_revenue
FROM patient_records
GROUP BY facility_name
ORDER BY total_revenue DESC;

##Average cost per patient
SELECT
    facility_name,
    ROUND(AVG(total_costs), 2) AS avg_cost
FROM patient_records
GROUP BY facility_name;

##Monthly revenue & profit (from view)
SELECT *
FROM vw_monthly_billing_summary
ORDER BY year, month;

##Current occupancy status
SELECT
    facility_name,
    total_beds,
    occupied_beds,
    available_beds,
    ROUND(occupancy_rate * 100, 2) AS occupancy_percentage
FROM bed_availability;

##Facilities under critical alert
SELECT
    facility_name,
    occupancy_rate,
    critical_alert
FROM bed_availability
WHERE critical_alert = 1;

##Admissions vs bed availability
SELECT
    p.facility_name,
    COUNT(p.patient_id) AS admissions,
    AVG(b.occupancy_rate) AS avg_occupancy
FROM vw_patient_billing_facility p
JOIN bed_availability b
  ON p.facility_name = b.facility_name
GROUP BY p.facility_name;


##Top diagnoses by admission count
SELECT
    ccsr_diagnosis_description,
    COUNT(*) AS admissions
FROM patient_records
GROUP BY ccsr_diagnosis_description
ORDER BY admissions DESC
LIMIT 10;
##Payment type distribution
SELECT
    payment_typology_1,
    COUNT(*) AS patient_count
FROM patient_records
GROUP BY payment_typology_1;

##Cost per day of stay
SELECT
    facility_name,
    ROUND(SUM(total_costs) / SUM(length_of_stay), 2) AS cost_per_day
FROM patient_records
WHERE length_of_stay > 0
GROUP BY facility_name;


##High-risk patients (mortality = Extreme)
SELECT
    facility_name,
    COUNT(*) AS high_risk_cases
FROM patient_records
WHERE apr_risk_of_mortality = 'Extreme'
GROUP BY facility_name;

##profit by payment type
SELECT
    payment_typology_1,
    SUM(total_charges - total_costs) AS profit
FROM patient_records
GROUP BY payment_typology_1
ORDER BY profit DESC;

##Unusually long stays
SELECT
    facility_name,
    length_of_stay
FROM patient_records
WHERE length_of_stay > (
    SELECT AVG(length_of_stay) + 2 * STDDEV(length_of_stay)
    FROM patient_records
);


##Top 5 facilities by efficiency
SELECT
    facility_name,
    ROUND(SUM(total_charges - total_costs) / COUNT(*), 2) AS profit_per_patient
FROM patient_records
GROUP BY facility_name
ORDER BY profit_per_patient DESC
LIMIT 5;




