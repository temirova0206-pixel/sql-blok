SELECT * FROM customers;
SELECT * FROM transactions;

# 1
WITH MonthlyStats AS (
SELECT 
ID_client,
DATE_FORMAT(date_new, '%Y-%m-01') AS month_date,
COUNT(DISTINCT Id_check) AS monthly_operation,
SUM(Sum_payment) AS monthly_sum
FROM transactions
WHERE date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY ID_client, month_date),
LoyalClients AS (
SELECT ID_client
FROM MonthlyStats
GROUP BY ID_client
HAVING COUNT(month_date) = 12
)
SELECT 
t.ID_client,
DATE_FORMAT (t.date_new, '%Y-%m') AS Month,
AVG(t.Sum_payment) AS avg_check_period,
SUM(t.Sum_payment) / 12 AS avg_monthly_sum,
COUNT(t.Id_check) AS total_operation
FROM transactions t
JOIN LoyalClients l
ON t.ID_client = l.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-06-01'
GROUP BY t.ID_client, Month;

# 2
WITH MonthlyMetrics AS(
SELECT
DATE_FORMAT (t.date_new, '%Y-%m-01') AS month_date,
COUNT(t.Id_check) AS operations_count,
SUM(t.Sum_payment) AS total_sum,
COUNT(DISTINCT t.ID_client) AS unique_clients
FROM transactions t
GROUP BY month_date),
YearlyTotal AS(
SELECT 
SUM(operations_count) as year_op, 
SUM(total_sum) as year_sum 
FROM MonthlyMetrics)
SELECT 
m.month_date,
(m.total_sum / m.operations_count) AS avg_check_monthly,
(m.operations_count / m.unique_clients) AS avg_ops_per_client,
m.unique_clients,
(m.operations_count / y.year_op) * 100 AS ops_share_of_year,
(m.total_sum / y.year_sum) * 100 sum_share_of_year
FROM MonthlyMetrics m, YearlyTotal y;

SELECT
DATE_FORMAT(t.date_new, '%Y-%m') AS Month,
COALESCE(c.Gender, 'NA') AS Gender,
COUNT(t.ID_client) * 100 / SUM(COUNT(t.ID_client)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) AS gender_percent,
SUM(t.Sum_payment) * 100 / SUM(SUM(t.Sum_payment)) OVER(PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) AS spend_share
FROM transactions t
LEFT JOIN customers c 
ON t.ID_client = c.Id_client
GROUP BY Month, Gender;

# 3
WITH AgeGroups AS(
SELECT
t.Sum_payment,
t.Id_check,
YEAR(t.date_new) AS year_val,
QUARTER(t.date_new) AS quarter_val,
CASE
WHEN c.Age IS NULL THEN 'Unknown'
WHEN c.Age BETWEEN 0 AND 9 THEN '0-9'
WHEN c.Age BETWEEN 10 AND 19 THEN '10-19'
WHEN c.Age BETWEEN 20 AND 29 THEN '20-29'
WHEN c.Age BETWEEN 30 AND 39 THEN '30-39'
WHEN c.Age BETWEEN 40 AND 49 THEN '40-49'
WHEN c.Age BETWEEN 50 AND 59 THEN '50-59'
WHEN c.Age BETWEEN 60 AND 69 THEN '60-69'
ELSE '70+'
END AS age_range
FROM transactions t
LEFT JOIN customers c
ON t.ID_client = c.Id_client)
SELECT 
age_range,
SUM(SUM(Sum_payment)) OVER(PARTITION BY age_range) AS total_sum,
SUM(COUNT(Id_check)) OVER(PARTITION BY age_range) AS total_operations,
CONCAT(year_val, '-Q', quarter_val) AS quarter,
AVG(Sum_payment) AS q_avg_check,
SUM(Sum_payment) AS q_sum_total,
SUM(Sum_payment)* 100 / SUM(SUM(Sum_payment)) OVER(PARTITION BY year_val, quarter_val) AS q_sum_percent
FROM AgeGroups
GROUP BY age_range, year_val, quarter_val
ORDER BY year_val, quarter_val, age_range;