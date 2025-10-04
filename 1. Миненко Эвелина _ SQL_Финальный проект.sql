CREATE DATABASE Customers_transactions;
DROP DATABASE Customers_transactions;

UPDATE customers SET Gender = NULL WHERE Gender = '';
UPDATE customers SET Age = NULL WHERE Age = '';
ALTER TABLE customers MODIFY Age INT NULL;

SELECT * FROM customers; 

CREATE TABLE transactions(
    date_new DATE,
    Id_check INT,
    ID_client INT,
    Count_products DECIMAL(10,3),
    Sum_payment DECIMAL(10,2)
);

Drop table transactions;

select * from customers; 
select * from transactions; 

LOAD DATA INFILE "C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\transactions.csv"
INTO TABLE Transactions
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SHOW variables like'secure_file_priv';

## 1.список клиентов с непрерывной историей за год, то есть каждый месяц на регулярной основе без пропусков за указанный годовой период, средний чек за период с 01.06.2015 по 01.06.2016, средняя сумма покупок за месяц, количество всех операций по клиенту за период;
WITH monthly_ops AS (
    SELECT 
        ID_client,
        DATE_FORMAT(date_new, '%Y-%m') AS ym,
        COUNT(*) AS ops_per_month,
        SUM(Sum_payment) AS sum_per_month
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-05-31'
    GROUP BY ID_client, DATE_FORMAT(date_new, '%Y-%m')
),
clients_12m AS (
    SELECT ID_client
    FROM monthly_ops
    GROUP BY ID_client
    HAVING COUNT(DISTINCT ym) = 12   -- только те, кто покупал все 12 мес
)
SELECT 
    t.ID_client,
    ROUND(SUM(t.Sum_payment) / COUNT(t.Id_check), 2) AS avg_check, -- средний чек
    ROUND(SUM(t.Sum_payment) / 12, 2) AS avg_monthly_sum,          -- средняя сумма в месяц
    COUNT(t.Id_check) AS total_ops
FROM transactions t
JOIN clients_12m c ON t.ID_client = c.ID_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-05-31'
GROUP BY t.ID_client;

# 2.информацию в разрезе месяцев:
# a. средняя сумма чека в месяц;
# b. среднее количество операций в месяц;
# c. среднее количество клиентов, которые совершали операции;
# d. долю от общего количества операций за год и долю в месяц от общей суммы операций;
# e. вывести % соотношение M/F/NA в каждом месяце с их долей затрат;

WITH month_stats AS (
    SELECT 
        DATE_FORMAT(t.date_new, '%Y-%m') AS ym,
        COUNT(t.Id_check) AS total_ops,
        SUM(t.Sum_payment) AS total_sum,
        AVG(t.Sum_payment) AS avg_check,
        COUNT(DISTINCT t.ID_client) AS clients_count
    FROM transactions t
    WHERE t.date_new BETWEEN '2015-06-01' AND '2016-05-31'
    GROUP BY ym
),
year_totals AS (
    SELECT 
        COUNT(Id_check) AS total_ops_year,
        SUM(Sum_payment) AS total_sum_year
    FROM transactions
    WHERE date_new BETWEEN '2015-06-01' AND '2016-05-31'
)
SELECT 
    m.ym,
    m.avg_check,
    m.total_ops AS ops_in_month,
    m.clients_count,
    ROUND(m.total_ops / y.total_ops_year * 100, 2) AS ops_share_pct,
    ROUND(m.total_sum / y.total_sum_year * 100, 2) AS sum_share_pct
FROM month_stats m
CROSS JOIN year_totals y
ORDER BY m.ym;

## 3. возрастные группы клиентов с шагом 10 лет и отдельно клиентов, у которых нет данной информации, с параметрами сумма и количество операций за весь период, и поквартально - средние показатели и %.
SELECT 
    DATE_FORMAT(t.date_new, '%Y-%m') AS ym,
    COALESCE(c.Gender, 'NA') AS Gender,
    COUNT(*) AS ops,
    SUM(t.Sum_payment) AS sum_spent,
    ROUND(SUM(t.Sum_payment) / SUM(SUM(t.Sum_payment)) OVER (PARTITION BY DATE_FORMAT(t.date_new, '%Y-%m')) * 100, 2) AS pct_spent
FROM transactions t
JOIN customers c ON t.ID_client = c.Id_client
WHERE t.date_new BETWEEN '2015-06-01' AND '2016-05-31'
GROUP BY ym, c.Gender
ORDER BY ym, c.Gender;
