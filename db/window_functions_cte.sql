/*
===============================================================================
ЧТО СДЕЛАНО В ЭТОМ ФАЙЛЕ
===============================================================================
1. Оконные функции для аналитики (Задачи 1–5):
   - Главное отличие оконных функций от GROUP BY: они не схлопывают строки, 
     а позволяют видеть одновременно и конкретный платеж, и общую статистику.
   - Считала накопительный итог (SUM() OVER), нумеровала платежи клиентов 
     (ROW_NUMBER), искала самый первый/последний платеж (FIRST_VALUE) и 
     сравнивала текущий чек с соседними (LAG — прошлый, LEAD — следующий).

2. Пошаговые запросы CTE (Задачи 5, 6):
   - Использовала конструкцию WITH (CTE), чтобы разбить сложную логику на 
     понятные шаги: сначала посчитать накопительную сумму авансов за месяц, 
     а следующим шагом найти день, когда сумма перевалила за 30 млн.

3. Рекурсия для деревьев и иерархий (Задача 7):
   - С помощью WITH RECURSIVE обошла дерево оргструктуры компании сверху вниз 
     (от головного департамента ко всем вложенным отделам), чтобы собрать 
     всех сотрудников ветки и посчитать общий фонд оплаты труда (ФОТ).
===============================================================================
*/

SET search_path TO public;

-- ============================================================================
-- Задача 1: Комплексная аналитика платежей с помощью оконных функций
-- Инструменты: ROW_NUMBER, накопительный SUM() OVER, DENSE_RANK
-- ============================================================================
SELECT 
    p.customer_id,
    p.payment_id,
    p.payment_date,
    p.amount,
    -- Сквозная нумерация всех платежей по дате
    ROW_NUMBER() OVER (ORDER BY p.payment_date) AS global_payment_num,
    -- Нумерация платежей в разрезе каждого покупателя
    ROW_NUMBER() OVER (PARTITION BY p.customer_id ORDER BY p.payment_date) AS customer_payment_num,
    -- Накопительный итог суммы платежей покупателя
    SUM(p.amount) OVER (PARTITION BY p.customer_id ORDER BY p.payment_date, p.amount) AS running_total,
    -- Ранжирование платежей покупателя от максимального к минимальному без пропусков
    DENSE_RANK() OVER (PARTITION BY p.customer_id ORDER BY p.amount DESC) AS amount_rank
FROM payment p
ORDER BY p.customer_id, p.payment_date;


-- ============================================================================
-- Задача 2: Сравнение текущего платежа с предыдущим и последующим
-- Инструменты: функции смещения LAG и LEAD с дефолтными значениями
-- ============================================================================
SELECT 
    p.customer_id,
    p.payment_id,
    p.payment_date,
    p.amount AS current_amount,
    LAG(p.amount, 1, 0.00) OVER (PARTITION BY p.customer_id ORDER BY p.payment_date) AS prev_amount,
    p.amount - LEAD(p.amount, 1, 0.00) OVER (PARTITION BY p.customer_id ORDER BY p.payment_date) AS diff_with_next
FROM payment p
ORDER BY p.customer_id, p.payment_date;


-- ============================================================================
-- Задача 3: Получение данных о последней оплате аренды для каждого покупателя
-- Инструменты: FIRST_VALUE с обратной сортировкой внутри окна
-- ============================================================================
SELECT 
    sub.staff_id, 
    sub.payment_day, 
    sub.sum_amount, 
    SUM(sub.sum_amount) OVER (PARTITION BY sub.staff_id ORDER BY sub.payment_day) AS running_sum
FROM (
    SELECT 
        staff_id, 
        DATE_TRUNC('day', payment_date)::DATE AS payment_day, 
        SUM(amount) AS sum_amount
    FROM payment 
    WHERE payment_date >= '2005-08-01' AND payment_date < '2005-09-01'
    GROUP BY DATE_TRUNC('day', payment_date)::DATE, staff_id
) sub
ORDER BY sub.staff_id, sub.payment_day;



-- ============================================================================
-- Задача 4: Накопительный итог ежедневных продаж по сотрудникам за август 2005
-- Инструменты: DATE_TRUNC, агрегация в подзапросе + оконная сумма
-- ============================================================================

SELECT 
  staff_id, 
  date_trunc:: date, 
  sum_amount, 
	sum (sum_amount) over (partition BY staff_id ORDER BY date_trunc) AS sum
FROM 
	(SELECT 
  staff_id , 
  date_trunc('day', payment_date), 
  SUM(amount) AS sum_amount  -- сумма продаж за кажд. день авг 2005 по каждому стафу
	FROM payment 
	WHERE date_trunc('month', payment_date) < '01.09.2005' and date_trunc('month', payment_date) > '31.07.2005'
	GROUP BY date_trunc('day', payment_date), staff_id
	ORDER BY staff_id, date_trunc('day', payment_date)) 

-- ============================================================================
-- Задача 5: Поиск покупателей, совершивших каждый 100-й платеж в день акции
-- Инструменты: ROW_NUMBER + фильтрация по остатку от деления (MOD)
-- ============================================================================
WITH promo_payments AS (
    SELECT 
        customer_id,
        payment_date,
        ROW_NUMBER() OVER (ORDER BY payment_date) AS payment_number
    FROM payment
    WHERE DATE_TRUNC('day', payment_date) = '2005-08-20'
)
SELECT 
    customer_id,
    payment_date,
    payment_number
FROM promo_payments
WHERE payment_number % 100 = 0;


-- ============================================================================
-- Задача 6: Определение даты преодоления порога в 30 000 000 по авансам в месяц
-- (Схема проектного учета: project_payment)
-- Инструменты: каскадные CTE, накопительный SUM() OVER, ROW_NUMBER()
-- ============================================================================
WITH monthly_accumulation AS (
    SELECT 
        pp.plan_payment_date,
        pp.amount,
        SUM(pp.amount) OVER (
            PARTITION BY DATE_TRUNC('month', pp.plan_payment_date) 
            ORDER BY pp.plan_payment_date
        ) AS accum_amount
    FROM project_payment pp
    WHERE pp.payment_type = 'Авансовый'
),
threshold_exceeded AS (
    SELECT 
        plan_payment_date,
        accum_amount,
        ROW_NUMBER() OVER (
            PARTITION BY DATE_TRUNC('month', plan_payment_date) 
            ORDER BY plan_payment_date
        ) AS rn
    FROM monthly_accumulation
    WHERE accum_amount > 30000000
)
SELECT 
    plan_payment_date,
    accum_amount
FROM threshold_exceeded
WHERE rn = 1;


-- ============================================================================
-- Задача 7: Иерархический расчет ФОТ подразделения и всех его дочерних отделов
-- (Схема оргструктуры: company_structure, position, employee_position)
-- Инструменты: рекурсивный запрос WITH RECURSIVE
-- ============================================================================
WITH RECURSIVE org_tree AS (
    -- cтартовая часть: корневое подразделение (ID = 17)
    SELECT 
        *,
        0 AS level
    FROM company_structure cs
    WHERE unit_id = 17
    
    UNION 
    
    -- Рекурсивная часть: спуск по дочерним подразделениям
    SELECT 
        cs1.*,
        level + 1 as level
    FROM org_tree ot
    JOIN company_structure cs1 ON ot.unit_id = cs1.parent_id
)
SELECT 
    SUM(ep.salary * ep.rate) AS total_department_payroll
FROM org_tree ot
JOIN position p ON p.unit_id = ot.unit_id
JOIN employee_position ep ON p.position_id = ep.position_id;

