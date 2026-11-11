-- ============================================================================
-- ТЕМА: Оконные функции (Window Functions) в PostgreSQL
-- БАЗА ДАННЫХ: dvd-rental (схема public)
-- ИНСТРУМЕНТЫ: ROW_NUMBER(), DENSE_RANK(), LAG(), LEAD(), FIRST_VALUE(),
--              LAST_VALUE(), SUM() OVER (PARTITION BY ... ORDER BY ...)
-- ============================================================================

SET search_path TO public;

-- 1. Нумерация платежей и расчет нарастающего итога по каждому покупателю
-- Пункт 1.1: Сквозная нумерация всех платежей по дате
SELECT
    p.customer_id,
    p.payment_id,
    p.payment_date,
    ROW_NUMBER() OVER (ORDER BY p.payment_date) AS "Общий номер платежа"
FROM payment p;

-- Пункт 1.2: Нумерация платежей внутри каждого покупателя по дате
SELECT
    p.customer_id,
    p.payment_id,
    p.payment_date,
    ROW_NUMBER() OVER (PARTITION BY p.customer_id ORDER BY p.payment_date) AS "Номер платежа клиента"
FROM payment p;

-- Пункт 1.3: Нарастающий итог суммы платежей для каждого покупателя
SELECT
    p.customer_id,
    p.payment_id,
    p.payment_date,
    p.amount,
    SUM(p.amount) OVER (PARTITION BY p.customer_id ORDER BY p.payment_date, p.amount) AS "Нарастающий итог"
FROM payment p
ORDER BY p.customer_id, p.payment_date, p.amount;

-- Пункт 1.4: Ранжирование платежей каждого покупателя по убыванию суммы (без пропусков рангов)
SELECT
    p.customer_id,
    p.payment_id,
    p.payment_date,
    p.amount,
    DENSE_RANK() OVER (PARTITION BY p.customer_id ORDER BY p.amount DESC) AS "Ранг суммы"
FROM payment p
ORDER BY p.customer_id, p.amount DESC;

-- 2. Сравнение текущего платежа с предыдущим (LAG) со значением по умолчанию 0.00
SELECT
    p.customer_id,
    p.payment_id,
    p.payment_date,
    p.amount,
    LAG(p.amount, 1, 0.00) OVER (PARTITION BY p.customer_id ORDER BY p.payment_date) AS "Предыдущий платеж"
FROM payment p
ORDER BY p.customer_id, p.payment_date;

-- 3. Разница между текущим и следующим платежом покупателя (LEAD)
SELECT
    p.customer_id,
    p.payment_id,
    p.payment_date,
    p.amount,
    ROUND(p.amount - LEAD(p.amount, 1, 0.00) OVER (PARTITION BY p.customer_id ORDER BY p.payment_date), 2) AS "Разница со следующим"
FROM payment p
ORDER BY p.customer_id, p.payment_date;

-- 4. Данные о последней оплате аренды каждого покупателя (два варианта решения)
-- Вариант А: Через LAST_VALUE с расширением границ окна до конца партиции
SELECT
    customer_id,
    payment_id,
    payment_date,
    amount
FROM (
    SELECT
        *,
        LAST_VALUE(p.payment_id) OVER (
            PARTITION BY p.customer_id
            ORDER BY p.payment_date
            ROWS BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS last_payment_id
    FROM payment p
) t
WHERE payment_id = last_payment_id;

-- Вариант Б: Через FIRST_VALUE с обратной сортировкой по дате (работает быстрее)
SELECT
    customer_id,
    payment_id,
    payment_date,
    amount
FROM (
    SELECT
        *,
        FIRST_VALUE(p.payment_id) OVER (
            PARTITION BY p.customer_id
            ORDER BY p.payment_date DESC
        ) AS first_payment_id
    FROM payment p
) t
WHERE payment_id = first_payment_id;

-- 5. Ежедневная сумма продаж сотрудников за август 2005 года с нарастающим итогом
SELECT
    staff_id,
    sale_date,
    daily_amount,
    SUM(daily_amount) OVER (PARTITION BY staff_id ORDER BY sale_date) AS "Нарастающий итог за месяц"
FROM (
    SELECT
        staff_id,
        date_trunc('day', payment_date)::date AS sale_date,
        SUM(amount) AS daily_amount
    FROM payment
    WHERE payment_date >= '2005-08-01' AND payment_date < '2005-09-01'
    GROUP BY staff_id, date_trunc('day', payment_date)::date
) daily_sales
ORDER BY staff_id, sale_date;

-- 6. Поиск покупателей, совершивших каждый 100-й платеж в день акции (20 августа 2005 года)
SELECT
    customer_id,
    payment_date,
    payment_number
FROM (
    SELECT
        customer_id,
        payment_date,
        ROW_NUMBER() OVER (ORDER BY payment_date) AS payment_number
    FROM payment
    WHERE payment_date::date = '2005-08-20'
) numbered_payments
WHERE payment_number % 100 = 0;
