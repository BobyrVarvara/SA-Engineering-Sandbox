# Базы данных и SQL-аналитика (PostgreSQL)

Собрала здесь практические SQL-скрипты (проектирование реляционных схем, сложные `JOIN`, оконные функции, рекурсивные `CTE`, оптимизация через `EXPLAIN ANALYZE` и `MATERIALIZED VIEW`, триггеры и функции на `PL/pgSQL`) и рабочие шпаргалки по **PostgreSQL**.

---

## Практические SQL-скрипты

<!-- START_DB_SCRIPTS_SPOILERS -->
<details>
<summary><b>🏗️ Проектирование реляционной схемы M:N и ограничения (DDL/DML)</b></summary><br>

```sql
/*
===============================================================================
ЧТО СДЕЛАНО В ЭТОМ ФАЙЛЕ
===============================================================================
1. Проектирование базы с нуля (Блок 1):
   - Создала отдельную схему и 3 справочника (языки, народности, страны).
   - Так как в жизни один народ говорит на разных языках и живет в разных 
     странах, реализовала связи «многие-ко-многим» (M:N) через две 
     промежуточные таблицы-связки с составными первичными ключами.
   - Добавила стандартные поля для аудита и мягкого удаления (created_at, 
     created_user, deleted — чтобы не удалять данные физически).

2. Ограничения и наполнение данными (Блок 2):
   - Настроила защиту от некорректных данных через CHECK (год и длительность 
     фильма строго больше 0) и значение по умолчанию DEFAULT.
   - Использовала UNNEST, чтобы красиво и быстро залить сразу несколько 
     строк из массивов одним запросом INSERT, а также потренировала массовое 
     обновление (UPDATE), удаление (DELETE) и перенос данных из другой таблицы.
===============================================================================
*/

-- ============================================================================
-- БЛОК 1. Проектирование реляционной схемы со связями многие-ко-многим (M:N)
-- Включает справочники (языки, народности, страны), таблицы-связки и аудит-поля
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS geo_ethno_schema;
SET search_path TO geo_ethno_schema;

-- 1. Справочник языков
CREATE TABLE language (
    language_id   SERIAL2 PRIMARY KEY,
    language_name VARCHAR(50) NOT NULL UNIQUE,
    created_at    TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user  VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted       BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO language (language_name)
VALUES 
    ('Русский'),
    ('Белорусский'),
    ('Французский'),
    ('Итальянский'),
    ('Японский'),
    ('Бирманский');

-- 2. Справочник народностей
CREATE TABLE nationality (
    nationality_id   SERIAL2 PRIMARY KEY,
    nationality_name VARCHAR(100) NOT NULL UNIQUE,
    created_at       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user     VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted          BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO nationality (nationality_name)
VALUES 
    ('Русские'),
    ('Белорусы'),
    ('Французы'),
    ('Итальянцы'),
    ('Японцы'),
    ('Бирманцы');

-- 3. Справочник стран
CREATE TABLE country (
    country_id   SERIAL2 PRIMARY KEY,
    country_name VARCHAR(100) NOT NULL UNIQUE,
    created_at   TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted      BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO country (country_name)
VALUES 
    ('Россия'),
    ('Беларусь'),
    ('Франция'),
    ('Италия'),
    ('Япония'),
    ('Мьянма');

-- 4. Таблица-связка: Язык <-> Народность (M:N)
CREATE TABLE language_nationality (
    language_id    INT REFERENCES language(language_id),
    nationality_id INT REFERENCES nationality(nationality_id),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user   VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted        BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (language_id, nationality_id)
);

INSERT INTO language_nationality (language_id, nationality_id)
VALUES 
    (1, 1), (1, 2), (2, 2), (3, 3), (4, 4), (5, 5), (6, 6);

-- 5. Таблица-связка: Народность <-> Страна (M:N)
CREATE TABLE nationality_country (
    nationality_id INT REFERENCES nationality(nationality_id),
    country_id     INT REFERENCES country(country_id),
    created_at     TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user   VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted        BOOLEAN NOT NULL DEFAULT FALSE,
    PRIMARY KEY (nationality_id, country_id)
);

INSERT INTO nationality_country (nationality_id, country_id)
VALUES 
    (1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (1, 6),
    (2, 1), (2, 2), (2, 3), (2, 4), (2, 5), (2, 6),
    (3, 1), (3, 2), (3, 3), (3, 4), (3, 5), (3, 6),
    (4, 1), (4, 2), (4, 3), (4, 4), (4, 5), (4, 6),
    (5, 3), (5, 4), (5, 5), (5, 6),
    (6, 6);


-- ============================================================================
-- БЛОК 2. Ограничения целостности (CHECK, DEFAULT) и базовые DML-операции
-- ============================================================================

CREATE TABLE film_new (
    film_id          SERIAL PRIMARY KEY,
    film_name        VARCHAR(255) NOT NULL,
    film_year        INTEGER CHECK (film_year > 0),
    film_rental_rate NUMERIC(4,2) DEFAULT 0.99,
    film_duration    INTEGER NOT NULL CHECK (film_duration > 0)
);

-- Пакетная вставка данных из массивов через UNNEST
INSERT INTO film_new (film_name, film_year, film_rental_rate, film_duration)
SELECT *
FROM UNNEST(
    ARRAY['The Shawshank Redemption', 'The Green Mile', 'Back to the Future', 'Forrest Gump', 'Schindlers List'],
    ARRAY[1994, 1999, 1985, 1994, 1993],
    ARRAY[2.99, 0.99, 1.99, 2.99, 3.99],
    ARRAY[142, 189, 116, 142, 195]
);

-- Массовое обновление стоимости аренды
UPDATE film_new 
SET film_rental_rate = film_rental_rate + 1.41;

-- Удаление записи по условию
DELETE FROM film_new
WHERE film_name = 'Back to the Future';

-- Вставка записи на основе выборки из другой схемы
INSERT INTO film_new (film_name, film_year, film_rental_rate, film_duration)
SELECT 
    INITCAP(f.title),
    f.release_year,
    f.rental_rate,
    f.length
FROM public.film f
WHERE f.film_id = 17;

-- Расчет длительности фильма в часах с округлением до десятых
SELECT 
    film_id,
    film_name,
    film_year,
    film_rental_rate,
    film_duration,
    ROUND(film_duration / 60.0, 1) AS "Длительность в часах"
FROM film_new;
```

📄 [Открыть исходный файл](./ddl_schema_design.sql)
</details>

<details>
<summary><b>🔗 Сложные JOIN, группировки и бизнес-метрики (DML)</b></summary><br>

```sql
/*
===============================================================================
ЧТО СДЕЛАНО В ЭТОМ ФАЙЛЕ
===============================================================================
1. Сборка данных из разных таблиц (Задачи 1, 2, 3, 4):
   - Через цепочки LEFT JOIN объединяла данные из 3–4 таблиц (клиенты, 
     адреса, города, страны, аренды и платежи).
   - Использовала LEFT JOIN вместо INNER JOIN, чтобы не потерять клиентов, 
     у которых еще не было покупок или аренд.

2. Группировка и фильтрация итогов (Задачи 2, 3, 4, 5):
   - Считала бизнес-метрики по каждому клиенту (количество фильмов, общую 
     сумму, средний чек, минимальный и максимальный платеж) через GROUP BY.
   - Использовала HAVING для отбора крупных магазинов (> 300 клиентов), 
     потому что WHERE не умеет фильтровать уже посчитанные агрегаты (COUNT).
   - Вычитала даты возврата и выдачи (приведя их к типу DATE), чтобы узнать 
     средний срок аренды в днях.

3. Декартово произведение и сложные фильтры (Задачи 6, 7):
   - Через CROSS JOIN составила все возможные пары уникальных городов, 
     отсеяв дубли и пары города с самим собой.
   - Комбинировала AND и OR со скобками для точной фильтрации каталога.
===============================================================================
*/

SET search_path TO public;

-- ============================================================================
-- Задача 1: Выгрузка контактных и географических данных покупателей
-- Инструменты: каскадный LEFT JOIN по 4 таблицам, конкатенация строк
-- ============================================================================
SELECT 
    CONCAT(c.last_name, ' ', c.first_name) AS "Customer name",
    a.address,
    c2.city,
    c3.country
FROM customer c
LEFT JOIN address a ON c.address_id = a.address_id
LEFT JOIN city c2 ON c2.city_id = a.city_id
LEFT JOIN country c3 ON c3.country_id = c2.country_id
ORDER BY c.customer_id;


-- ============================================================================
-- Задача 2: Поиск крупных магазинов (> 300 клиентов) с данными о городе и сотруднике
-- Инструменты: GROUP BY, фильтрация агрегатов через HAVING, множественный JOIN
-- ============================================================================
SELECT 
    s.store_id AS "ID магазина",
    COUNT(c.customer_id) AS "Количество покупателей",
    c2.city AS "Город",
    CONCAT_WS(' ', s2.last_name, s2.first_name) AS "Имя сотрудника"
FROM store s
LEFT JOIN customer c ON s.store_id = c.store_id
LEFT JOIN address a ON a.address_id = s.address_id
LEFT JOIN city c2 ON c2.city_id = a.city_id
LEFT JOIN staff s2 ON s2.store_id = s.store_id
GROUP BY s.store_id, c2.city_id, s2.staff_id
HAVING COUNT(c.customer_id) > 300;


-- ============================================================================
-- Задача 3: ТОП-5 самых активных покупателей по количеству арендованных фильмов
-- Инструменты: агрегация COUNT, многоуровневая сортировка, LIMIT
-- ============================================================================
SELECT 
    CONCAT_WS(' ', c.last_name, c.first_name) AS "Фамилия и имя покупателя",
    COUNT(f.film_id) AS "Количество фильмов"
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
LEFT JOIN film f ON f.film_id = i.film_id
GROUP BY c.customer_id, c.last_name, c.first_name
ORDER BY COUNT(f.film_id) DESC, c.customer_id
LIMIT 5;


-- ============================================================================
-- Задача 4: Сводный аналитический профиль по каждому покупателю (4 метрики)
-- Инструменты: COUNT, SUM, ROUND, MIN, MAX
-- ============================================================================
SELECT 
    CONCAT(c.last_name, ' ', c.first_name) AS "Фамилия и имя покупателя",
    COUNT(i.film_id) AS "Количество фильмов",
    ROUND(SUM(p.amount), 0) AS "Общая стоимость платежей",
    MIN(p.amount) AS "Минимальный платеж",
    MAX(p.amount) AS "Максимальный платеж"
FROM customer c
LEFT JOIN payment p ON c.customer_id = p.customer_id
LEFT JOIN rental r ON r.rental_id = p.rental_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
GROUP BY c.customer_id;


-- ============================================================================
-- Задача 5: Расчет среднего времени возврата фильмов (в днях) по покупателям
-- Инструменты: приведение типов TIMESTAMP -> DATE, вычитание дат, AVG
-- ============================================================================
SELECT 
    c.customer_id AS "ID покупателя",
    ROUND(AVG(r.return_date::DATE - r.rental_date::DATE), 2) AS "Среднее количество дней на возврат"
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
GROUP BY c.customer_id
ORDER BY c.customer_id;


-- ============================================================================
-- Задача 6: Формирование пар уникальных городов для расчета маршрутов
-- Инструменты: CROSS JOIN с исключением дублирующих пар
-- ============================================================================
SELECT 
    c.city AS "Город 1",
    c2.city AS "Город 2"
FROM city c
CROSS JOIN city c2
WHERE c2.city_id != c.city_id AND c2.city != c.city;


-- ============================================================================
-- Задача 7: Выборка фильмов по комбинированным условиям рейтинга и цены
-- Инструменты: сложные логические операторы (AND / OR), BETWEEN
-- ============================================================================
SELECT 
    film_id,
    title,
    description,
    rating,
    rental_rate
FROM film
WHERE (rating = 'R' AND rental_rate BETWEEN 0.00 AND 3.00)
   OR (rating = 'PG-13' AND rental_rate >= 4.00)
ORDER BY title;
```

📄 [Открыть исходный файл](./joins_aggregations.sql)
</details>

<details>
<summary><b>📊 Оконные функции, CTE и рекурсивный обход иерархий (WITH RECURSIVE)</b></summary><br>

```sql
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
```

📄 [Открыть исходный файл](./window_functions_cte.sql)
</details>

<details>
<summary><b>⚡ Оптимизация запросов: EXPLAIN ANALYZE и MATERIALIZED VIEW</b></summary><br>

```sql
/*
===============================================================================
ЧТО СДЕЛАНО В ЭТОМ ФАЙЛЕ
===============================================================================
1. Поиск по массивам и чтение планов запросов (Блок 1):
   - Проверила 3 способа поиска внутри массива special_features (@>, ANY, &&) 
     и сравнила их скорость через EXPLAIN ANALYZE.
   - Убедилась, что без специального GIN-индекса база всё равно читает всю 
     таблицу целиком (Seq Scan), поэтому стоимость (cost) у всех трех 
     вариантов одинаковая.

2. Сравнение CTE и подзапросов (Блок 2):
   - На практике проверила, что в современных версиях PostgreSQL запрос через 
     CTE и через обычный подзапрос в JOIN оптимизируются одинаково. Выбор 
     между ними — вопрос читаемости кода (CTE читать гораздо проще).

3. Ускорение отчетов через Materialized View (Блок 3):
   - Тяжелый аналитический запрос с кучей JOIN сохранила в материализованное 
     представление. В отличие от обычного VIEW, оно хранит готовый результат 
     на диске как таблицу.
   - Итог: запрос стал выполняться в 230 раз быстрее (0.03 ms вместо 8 ms). 
     Главный нюанс — данные там не обновляются сами, нужно запускать REFRESH.
===============================================================================
*/

SET search_path TO public;

-- ============================================================================
-- БЛОК 1. Поиск значений в массивах PostgreSQL (3 способа)
-- ============================================================================

-- Способ 1: Оператор вхождения массива (@>)
EXPLAIN ANALYZE
SELECT f.film_id, f.title, f.special_features
FROM film f
WHERE f.special_features @> ARRAY['Behind the Scenes']
ORDER BY f.film_id;

-- Способ 2: Конструкция = ANY()
EXPLAIN ANALYZE
SELECT f.film_id, f.title, f.special_features
FROM film f
WHERE 'Behind the Scenes' = ANY(f.special_features)
ORDER BY f.film_id;

-- Способ 3: Оператор пересечения массивов (&&)
EXPLAIN ANALYZE
SELECT f.film_id, f.title, f.special_features
FROM film f
WHERE f.special_features && ARRAY['Behind the Scenes']
ORDER BY f.film_id;


-- ============================================================================
-- БЛОК 2. Сравнение производительности CTE и подзапроса
-- Задача: посчитать для каждого покупателя число арендованных фильмов с доп. материалами
-- ============================================================================

-- Вариант А: Реализация через CTE
EXPLAIN ANALYZE
WITH bts_films AS (
    SELECT f.film_id
    FROM film f
    WHERE f.special_features @> ARRAY['Behind the Scenes']
)
SELECT 
    c.customer_id,
    COUNT(bf.film_id) AS film_count
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
LEFT JOIN bts_films bf ON bf.film_id = i.film_id
GROUP BY c.customer_id
ORDER BY c.customer_id;

-- Вариант Б: Реализация через подзапрос в LEFT JOIN
EXPLAIN ANALYZE
SELECT 
    c.customer_id,
    COUNT(ft.film_id) AS film_count
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
LEFT JOIN (
    SELECT f.film_id, f.title, f.special_features 
    FROM film f
    WHERE f.special_features @> ARRAY['Behind the Scenes']
) ft ON ft.film_id = i.film_id
GROUP BY c.customer_id
ORDER BY c.customer_id;


-- ============================================================================
-- БЛОК 3. Оптимизация тяжелых аналитических выборок через MATERIALIZED VIEW
-- ============================================================================

CREATE MATERIALIZED VIEW IF NOT EXISTS mv_customer_bts_films AS
SELECT 
    c.customer_id,
    COUNT(ft.film_id) AS film_count
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
LEFT JOIN (
    SELECT f.film_id, f.title, f.special_features
    FROM film f
    WHERE f.special_features @> ARRAY['Behind the Scenes']
) ft ON ft.film_id = i.film_id
GROUP BY c.customer_id
ORDER BY c.customer_id;

-- Обновление данных в материализованном представлении
REFRESH MATERIALIZED VIEW mv_customer_bts_films;

-- Замер скорости чтения из материализованного представления
EXPLAIN ANALYZE
SELECT * FROM mv_customer_bts_films;


-- ============================================================================
-- ВЫВОДЫ ПО РЕЗУЛЬТАТАМ ИССЛЕДОВАНИЯ (EXPLAIN ANALYZE):
-- 1. Поиск по массиву: для всех трех операторов (@>, ANY, &&) планировщик 
--    оценил стоимость одинаково (cost = 80.81, rows = 538), так как на поле 
--    отсутствует GIN-индекс и выполняется Seq Scan. Фактическое время 
--    выполнения минимально у конструкции = ANY() (0.28 ms против 0.32–0.33 ms).
-- 2. CTE vs Подзапрос: стоимость выполнения идентична (cost = 904.08, rows = 599). 
--    Подзапрос отработал немного быстрее по actual time (7.7 ms против 8.5 ms).
-- 3. Materialized View: предрасчет данных снизил стоимость запроса в 90 раз 
--    (cost = 9.99 вместо 904.08), а время выполнения сократилось с ~8 ms 
--    до 0.033 ms (ускорение более чем в 230 раз).
-- ============================================================================
```

📄 [Открыть исходный файл](./postgres_performance.sql)
</details>

<details>
<summary><b>⚙️ Транзакции (SAVEPOINT), права доступа (DCL) и PL/pgSQL (триггеры, функции)</b></summary><br>

```sql
/*
===============================================================================
ЧТО СДЕЛАНО В ЭТОМ ФАЙЛЕ
===============================================================================
1. Администрирование и права доступа (Блоки 1, 2):
   - Разворачивала базу данных из файла-бэкапа через консоль (psql).
   - Настраивала права доступа по принципу «ничего лишнего»: создала роль, 
     задала срок действия пароля и выдала право только на чтение (SELECT) 
     конкретных двух таблиц, а затем отозвала права.

2. Транзакции и точки сохранения (Блок 3):
   - Проверила работу SAVEPOINT внутри транзакции: это закладка, к которой 
     можно откатить ошибочное удаление, не отменяя всю транзакцию целиком.

3. Логика на стороне базы: функции, процедуры и триггеры (Блоки 4–7):
   - Написала функцию для подсчета вакансий за период (вызывается в SELECT) 
     и процедуру для добавления оклада (вызывается через CALL).
   - Сделала два триггера:
     * BEFORE — срабатывает ДО записи и блокирует сохранение должности, если 
       указан несуществующий грейд (но пропускает NULL, если грейд не задан).
     * AFTER — срабатывает ПОСЛЕ изменения оклада и автоматически записывает 
       старую сумму, новую сумму и разницу в историческую таблицу аудита.
===============================================================================
*/
   
-- ============================================================================
-- БЛОК 1. Администрирование БД через утилиты командной строки (CLI)
-- Задача: развертывание новой базы данных и восстановление схемы из дампа
-- Инструменты: утилиты createdb и psql
-- ============================================================================

/*
-- Создание целевой базы данных на локальном сервере PostgreSQL
createdb -h localhost -p 5432 -U postgres hr_analytics

-- Восстановление структуры таблиц и данных из SQL-дампа
psql -h localhost -p 5432 -U postgres hr_analytics < "C:\hr.sql"

-- Базовая проверка развернутой схемы в интерактивной консоли psql:
-- \c hr_analytics
-- SET search_path TO hr;
-- \d
*/


-- ============================================================================
-- БЛОК 2. Управление ролями и разграничение прав доступа (DCL)
-- Задача: создание учетной записи для аналитика с ограниченным доступом 
--         только на чтение конкретных таблиц и последующий отзыв прав
-- Инструменты: CREATE ROLE, ALTER ROLE (VALID UNTIL), GRANT, REVOKE, DROP ROLE
-- ============================================================================

-- Проверка существующих ролей в кластере БД
SELECT * FROM pg_catalog.pg_roles;

-- 1. Создание роли и настройка параметров входа со сроком действия пароля
CREATE ROLE "MyUser";
ALTER ROLE "MyUser" WITH PASSWORD '123' VALID UNTIL '2026-03-31 23:59:59';
ALTER ROLE "MyUser" WITH LOGIN;

-- 2. Выдача минимально необходимых прав (принцип Least Privilege):
-- доступ к БД -> доступ к схеме hr -> чтение только справочников адресов и кандидатов
GRANT CONNECT ON DATABASE hr_analytics TO "MyUser";
GRANT USAGE ON SCHEMA hr TO "MyUser";
GRANT SELECT ON TABLE hr.address, hr.candidate TO "MyUser";

-- 3. Отзыв прав доступа и удаление учетной записи после завершения работ
REVOKE SELECT ON TABLE hr.address, hr.candidate FROM "MyUser";
REVOKE USAGE ON SCHEMA hr FROM "MyUser";
REVOKE CONNECT ON DATABASE hr_analytics FROM "MyUser";
DROP ROLE "MyUser";


-- ============================================================================
-- БЛОК 3. Управление транзакциями и точки сохранения (TCL)
-- Задача: безопасное добавление и удаление проектных записей с возможностью 
--         частичного отката изменений внутри транзакции
-- Инструменты: BEGIN, SAVEPOINT, ROLLBACK TO, COMMIT
-- ============================================================================

SET search_path TO hr;

-- Проверка текущих максимальных ID перед началом транзакции
SELECT * 
FROM hr.projects p 
ORDER BY p.project_id DESC 
LIMIT 3;

BEGIN;

    -- Добавление нового проекта (генерация ID как MAX + 1)
    INSERT INTO hr.projects (project_id, name, employees_id, amount, assigned_id, created_at)
    VALUES (
        (SELECT MAX(project_id) + 1 FROM hr.projects)::INT,
        'noname',
        '{12, 1758, 783}',
        50976690.01,
        1568,
        NOW()
    );

    -- Фиксация промежуточного состояния транзакции
    SAVEPOINT s1;

    -- Удаление добавленной записи (ориентируемся на значение id)
    DELETE FROM hr.projects 
    WHERE project_id = 129;

    -- Откат к точке сохранения s1 (восстановление удаленной записи без отмены INSERT)
    ROLLBACK TO s1;

    -- Проверка состояния данных перед финальной фиксацией
    SELECT * 
    FROM hr.projects p 
    ORDER BY p.project_id DESC 
    LIMIT 3;

    --откат к точке сохранения выполнен успешно, по результатам выборки видно, что dbeaver не откатился к точке сохранения, а отменил всю транзакцию целиком 

COMMIT;


-- ============================================================================
-- БЛОК 4. Пользовательские функции (PL/pgSQL Functions)
-- Задача: подсчет количества опубликованных вакансий по названию должности 
--         за заданный временной интервал
-- Инструменты: CREATE OR REPLACE FUNCTION, RETURNS BIGINT, приведение дат
-- ============================================================================

CREATE OR REPLACE FUNCTION hr.get_vacancy_count(
    p_start_date DATE, 
    p_end_date DATE, 
    p_title TEXT
) 
RETURNS BIGINT AS $$
BEGIN 
    RETURN (
        SELECT COUNT(vac_id)
        FROM hr.vacancy
        WHERE create_date::DATE BETWEEN p_start_date AND p_end_date 
          AND vac_title = p_title
    );
END;
$$ LANGUAGE plpgsql;

-- Пример вызова функции:
SELECT hr.get_vacancy_count('2020-01-01', '2025-12-31', 'Стажер') AS vacancies_found;


-- ============================================================================
-- БЛОК 5. Валидация ссылочной целостности через триггеры (BEFORE INSERT/UPDATE)
-- Задача: блокировать добавление или изменение должности в hr.position, если 
--         указанный грейд (grade) отсутствует в справочнике hr.grade_salary
-- Инструменты: CREATE FUNCTION, RETURNS TRIGGER, RAISE EXCEPTION, CREATE TRIGGER
-- ============================================================================

-- 1. Создание триггерной функции проверки грейда
-- Примечание: при отсутствии ограничения NOT NULL на колонке grade 
-- значение NULL считается допустимым (грейд не назначен), как в стандартном FOREIGN KEY
CREATE OR REPLACE FUNCTION hr.validate_position_grade() 
RETURNS TRIGGER AS $$
BEGIN 
    IF NEW.grade IS NOT NULL AND NEW.grade NOT IN (
        SELECT grade 
        FROM hr.grade_salary 
        WHERE grade IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'Ошибка целостности: значение grade (%) отсутствует в справочнике hr.grade_salary', NEW.grade;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


-- 2. Привязка триггера к таблице должностей (срабатывает до INSERT и UPDATE)
DROP TRIGGER IF EXISTS trg_check_position_grade ON hr."position";

CREATE TRIGGER trg_check_position_grade
BEFORE INSERT OR UPDATE ON hr."position"
FOR EACH ROW 
EXECUTE FUNCTION hr.validate_position_grade();

-- Тестирование валидации:
-- Позитивный сценарий (грейд существует в справочнике):
INSERT INTO hr."position" (pos_id, pos_title, pos_category, unit_id, grade, address_id, manager_pos_id)
VALUES ((SELECT MAX(pos_id) + 1 FROM hr."position"), 'QA-инженер', 'Производственный', 111, 5, 11, 1111);

-- Негативный сценарий (вызовет SQL Error [P0001] и прервет вставку):
/*
INSERT INTO hr."position" (pos_id, pos_title, pos_category, unit_id, grade, address_id, manager_pos_id)
VALUES ((SELECT MAX(pos_id) + 1 FROM hr."position"), 'QA-инженер', 'Производственный', 111, 0, 11, 1111);
*/


-- ============================================================================
-- БЛОК 6. Аудит изменений окладов через триггер (AFTER INSERT OR UPDATE)
-- Задача: автоматическое ведение исторической таблицы employee_salary_history 
--         с расчетом дельты при назначении или пересмотре оклада сотрудника
-- Инструменты: TG_OP, COALESCE, OFFSET 1, AFTER INSERT OR UPDATE TRIGGER
-- ============================================================================

-- 1. Создание таблицы аудита изменений
CREATE TABLE IF NOT EXISTS hr.employee_salary_history (
    emp_id      INT4 NOT NULL,
    salary_old  NUMERIC(12,2),
    salary_new  NUMERIC(12,2),
    difference  NUMERIC(12,2),
    last_update TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Создание триггерной функции логирования
CREATE OR REPLACE FUNCTION hr.log_employee_salary_change() 
RETURNS TRIGGER AS $$
DECLARE 
    -- Поиск предыдущего оклада сотрудника (предпоследняя запись по дате вступления в силу)
    v_old_salary NUMERIC(12,2) = (
        SELECT salary 
        FROM hr.employee_salary 
        WHERE emp_id = NEW.emp_id 
        ORDER BY effective_from DESC, order_id DESC 
        LIMIT 1 OFFSET 1
    );
BEGIN 
    IF TG_OP = 'INSERT' THEN
        INSERT INTO hr.employee_salary_history (emp_id, salary_old, salary_new, difference)
        VALUES (
            NEW.emp_id, 
            (SELECT(COALESCE(v_old_salary, 0))), 
            NEW.salary, 
            NEW.salary -  (SELECT(COALESCE(v_old_salary, 0)))
        );
    ELSIF TG_OP = 'UPDATE' AND NEW.salary <> OLD.salary THEN
        INSERT INTO hr.employee_salary_history (emp_id, salary_old, salary_new, difference)
        VALUES (
            NEW.emp_id, 
            OLD.salary, 
            NEW.salary, 
            (NEW.salary - OLD.salary)
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 3. Привязка триггера к таблице окладов
DROP TRIGGER IF EXISTS trg_audit_employee_salary ON hr.employee_salary;

CREATE TRIGGER trg_audit_employee_salary
AFTER INSERT OR UPDATE ON hr.employee_salary
FOR EACH ROW 
EXECUTE FUNCTION hr.log_employee_salary_change();


-- ============================================================================
-- БЛОК 7. Хранимые процедуры (PL/pgSQL Procedures)
-- Задача: инкапсуляция операции добавления нового приказа об окладе сотрудника
-- Инструменты: CREATE OR REPLACE PROCEDURE, CALL
-- ============================================================================

CREATE OR REPLACE PROCEDURE hr.add_employee_salary(
    p_order_id       INT4, 
    p_emp_id         INT4, 
    p_salary         NUMERIC, 
    p_effective_from DATE
) AS $$
BEGIN
    INSERT INTO hr.employee_salary (order_id, emp_id, salary, effective_from)
    VALUES (p_order_id, p_emp_id, p_salary, p_effective_from);
END;
$$ LANGUAGE plpgsql;

-- Пример вызова процедуры (автоматически активирует триггер из Блока 6):
-- CALL hr.add_employee_salary(99999, 101, 120000.00, CURRENT_DATE);


-- ============================================================================
-- ВЫВОДЫ И ОСОБЕННОСТИ РЕАЛИЗАЦИИ:
-- 1. Разделение BEFORE и AFTER триггеров: триггеры BEFORE оптимальны для 
--    валидации данных до их записи на диск (экономия ресурсов при откате), 
--    а AFTER — для сквозного аудита и записи в смежные исторические таблицы.
-- 2. Контекст выполнения триггера (TG_OP): единая триггерная функция способна 
--    обрабатывать как первичную вставку (с подстановкой 0 через COALESCE), 
--    так и обновление оклада (сравнение OLD.salary и NEW.salary).
-- 3. Работа SAVEPOINT в GUI-клиентах (DBeaver): в режиме Auto-Commit каждый 
--    запрос выполняется в отдельной транзакции, поэтому для работы точек 
--    сохранения сессию необходимо переводить в режим Manual Commit.
-- 4. Безопасность ролей: кавычки ("MyUser") сохраняют регистр идентификатора 
--    в PostgreSQL, а параметр VALID UNTIL ограничивает срок жизни учетной записи.
-- ============================================================================
```

📄 [Открыть исходный файл](./advanced_sql_features.sql)
</details>
<!-- END_DB_SCRIPTS_SPOILERS -->

---

## Рабочие шпаргалки

<!-- START_DB_GUIDES_SPOILERS -->
<details>
<summary><b>📚 SQL и PostgreSQL: порядок выполнения запросов, JOIN и оконные функции</b></summary><br>

---

#### 1. Группы команд SQL

* **DDL (Data Definition Language)** — управление структурой БД и таблиц: `CREATE`, `ALTER`, `DROP`, `TRUNCATE`.
* **DML (Data Manipulation Language)** — работа с данными внутри таблиц: `SELECT`, `INSERT`, `UPDATE`, `DELETE`.
* **DCL (Data Control Language)** — управление правами доступа: `GRANT`, `REVOKE`.
* **TCL (Transaction Control Language)** — управление транзакциями: `BEGIN`, `COMMIT`, `ROLLBACK`, `SAVEPOINT`.

---

#### 2. Порядок написания и выполнения запроса `SELECT`

Самый частый вопрос на собеседованиях. База данных выполняет запрос **не в том порядке**, в котором мы его пишем:

| Порядок написания (Синтаксический) | Порядок выполнения (Логический) | Что происходит на этом этапе |
| :--- | :--- | :--- |
| 1. `SELECT` (столбцы, алиасы) | **1. `FROM` и `JOIN`** | Определяются таблицы и объединяются данные по условию `ON`. |
| 2. `FROM` (таблица) | **2. `WHERE`** | Фильтруются исходные строки (алиасы из `SELECT` здесь еще не видны!). |
| 3. `JOIN ... ON` | **3. `GROUP BY`** | Строки сворачиваются в группы. |
| 4. `WHERE` | **4. `HAVING`** | Фильтруются уже сгруппированные данные и результаты агрегаций (`COUNT`, `SUM`). |
| 5. `GROUP BY` | **5. `SELECT`** | Выбираются нужные столбцы, вычисляются выражения и присваиваются псевдонимы (`AS`). |
| 6. `HAVING` | **6. `DISTINCT`** | Удаляются дубликаты строк. |
| 7. `ORDER BY` | **7. `ORDER BY`** | Сортировка результата (здесь уже можно использовать алиасы из `SELECT`). |
| 8. `OFFSET` / `LIMIT` | **8. `OFFSET` / `LIMIT`** | Пропуск строк и ограничение количества выводимых записей. |

---

#### 3. Важные правила и ловушки PostgreSQL

##### Кавычки
* **Одинарные `' '`** — для текстовых значений и дат: `WHERE first_name = 'Николай'`, `WHERE dob = '2000-05-15'`.
* **Двойные `" "`** — для названий таблиц, столбцов и схем, если в них есть пробелы, заглавные буквы или они совпадают с зарезервированными словами: `SELECT "select" FROM "from"`, `AS "Имя клиента"`.

##### Работа с `NULL`
* `NULL` — это не ноль и не пустая строка, а «неизвестное значение».
* Сравнивать через `= NULL` или `!= NULL` **нельзя** — результат всегда будет пустым (`UNKNOWN`).
* Правильно: `WHERE address_id IS NULL` или `WHERE address_id IS NOT NULL`.
* При конкатенации через `||` любое значение + `NULL` дает `NULL` (`'Иван' || NULL` -> `NULL`). Функция `concat_ws(' ', 'Иван', NULL)` безопасно игнорирует `NULL`.

##### Поиск по строкам
* `LIKE` — регистрозависимый поиск (`'A%'`).
* `ILIKE` — регистронезависимый поиск в PostgreSQL (`'a%'` найдет и `'Anna'`, и `'anna'`).
* `%` — любое количество символов (от 0 и выше), `_` — ровно один любой символ.

##### Ловушка с датами (`timestamp`) и `BETWEEN`
* Если поле имеет тип `timestamp` (дата + время), запрос `WHERE rental_date BETWEEN '2005-05-27' AND '2005-05-28'` отсечет все записи за 28 мая после `00:00:00`.
* **Как правильно:** приводить поле к типу `date` -> `WHERE rental_date::date BETWEEN '2005-05-27' AND '2005-05-28'` или указывать верхнюю границу `< '2005-05-29'`.

##### Типы данных для денег
* Для финансовых расчетов используется `NUMERIC(10, 2)` (точное хранение), а **не** `FLOAT / REAL` (числа с плавающей точкой дают погрешность при округлении).

##### Часовые пояса (`timestamptz`) и расчет возраста (`AGE`)
* **`timestamp` (without time zone)** — хранит дату и время «как есть», без привязки к часовому поясу.
* **`timestamptz` (timestamp with time zone)** — золотой стандарт для продакшена. Внутри БД всегда хранит время в **UTC**, а при выводе автоматически переводит его в часовой пояс текущей сессии (`TimeZone`).
* **`AGE(timestamp1, timestamp2)`** — точно вычисляет разницу между датами в человекочитаемом виде (годы, месяцы, дни), учитывая високосные годы и разную длину месяцев.
* **`pg_typeof(выражение)`** — системная функция для быстрой проверки реального типа данных столбца или результата вычисления (например, `SELECT pg_typeof(release_year) FROM film;`).

##### Группировка по первичному ключу и многомерные отчеты
* **Функциональная зависимость в `GROUP BY`:** в PostgreSQL, если вы группируете по первичному ключу таблицы (например, `GROUP BY f.film_id`), перечислять остальные столбцы этой же таблицы (`f.title`, `f.release_year`) в `GROUP BY` не требуется — СУБД гарантирует их уникальность для каждого ключа.
* **Подитоги в одном запросе:**
  * `GROUP BY GROUPING SETS ((a), (b), ())` — считает независимые группировки по каждому набору полей и общий итог.
  * `GROUP BY ROLLUP (year, month, day)` — строит иерархические подитоги сверху вниз (год+месяц+день → год+месяц → год → общий итог).
  * `GROUP BY CUBE (a, b)` — строит все возможные комбинации подитогов по указанным полям.
* **Склейка строк в группе:** `STRING_AGG(title, ', ' ORDER BY title)` — объединяет текстовые значения из нескольких строк группы в одну строку через разделитель.


---

#### 4. Виды объединений (`JOIN`) и оконные функции

##### Краткая шпаргалка по `JOIN`
* **`INNER JOIN` (или просто `JOIN`)** — возвращает только те строки, для которых нашлось совпадение в обеих таблицах.
* **`LEFT JOIN`** — возвращает **все** строки из левой таблицы и совпадения из правой. Если в правой таблице пары нет, подставляется `NULL`.
* **`RIGHT JOIN`** — зеркально `LEFT JOIN` (все из правой + совпадения из левой).
* **`FULL OUTER JOIN`** — возвращает все строки из обеих таблиц, заполняя пропуски `NULL`.
* **`CROSS JOIN`** — декартово произведение (каждая строка первой таблицы соединяется с каждой строкой второй).
* **`USING (column_name)`** — сокращенная запись условия объединения, если в обеих таблицах ключ называется одинаково: `JOIN film_actor USING (film_id)` вместо `ON f.film_id = fa.film_id`.


##### Оконные функции (`OVER`)
Оконные функции выполняют расчеты по группе строк (окну), **не схлопывая** исходные строки таблицы (в отличие от `GROUP BY`).

* `ROW_NUMBER() OVER (PARTITION BY user_id ORDER BY date)` — сквозная нумерация строк (1, 2, 3, 4).
* `RANK()` — ранг с пропуском мест при совпадении (1, 2, 2, 4).
* `DENSE_RANK()` — ранг без пропуска мест при совпадении (1, 2, 2, 3).
* `LAG(amount, 1, 0)` — значение из **предыдущей** строки (по умолчанию `0`).
* `LEAD(amount, 1, 0)` — значение из **следующей** строки.
* `SUM(amount) OVER (PARTITION BY user_id ORDER BY date)` — нарастающий итог по пользователю.

##### Важное правило оконных функций
* **Нельзя фильтровать окно в `WHERE`:** оконные функции вычисляются *после* блоков `WHERE`, `GROUP BY` и `HAVING`. Чтобы отфильтровать строки по результату оконной функции (например, оставить только `rn = 1`), запрос нужно обернуть в `CTE` или подзапрос.

📄 [Открыть исходный файл](./guide-sql.md)
</details>

<details>
<summary><b>📚 PostgreSQL: проектирование, нормализация (1НФ–5НФ), транзакции и триггеры</b></summary><br>

---

#### 1. Проектирование баз данных и выбор типа СУБД

Выбор хранилища зависит от характера нагрузки (соотношение операций чтения и записи) и структуры данных:

| Тип БД | Назначение и нагрузка | Примеры СУБД |
| :--- | :--- | :--- |
| **Реляционные (OLTP)** | Частые точечные изменения, строгая целостность (ACID), сложные связи между сущностями. | PostgreSQL, MySQL, Oracle |
| **Аналитические (OLAP)** | Редкая загрузка большими батчами, тяжелые агрегации по миллионам строк. | ClickHouse, Vertica |
| **Кэш (Key-Value)** | Мгновенное чтение по ключу из оперативной памяти за $O(1)$. | Redis, Memcached |
| **Документные (NoSQL)** | Хранение неструктурированных данных (JSON) без жесткой схемы и связей. | MongoDB, CouchDB |

##### Этапы проектирования реляционной БД
1. **Концептуальная модель:** выделение бизнес-сущностей и связей между ними без привязки к техническим типам.
2. **Логическая модель (ER-диаграмма):** разрешение связей «многие-ко-многим» ($M:N$) через таблицы-связки, определение первичных (`PK`) и внешних (`FK`) ключей, формализация атрибутов.
3. **Физическая модель:** генерация DDL-скриптов под конкретную СУБД, настройка индексов, ограничений (`NOT NULL`, `CHECK`, `UNIQUE`) и триггеров.

##### Правила определения связей (ER-диаграмма)
* **Один-ко-многим (`1:N` / `N:1`):** самый частый тип связи (например, один клиент — много заказов). Реализуется добавлением внешнего ключа (`FK`) на стороне «многих».
* **Один-к-одному (`1:1`):** встречается редко; часто сигнализирует о том, что выделена лишняя сущность, которую проще сделать атрибутом основной таблицы (либо наоборот — требуется вынести чувствительные/редко запрашиваемые данные отдельно).
* **Многие-ко-многим (`M:N`):** напрямую в реляционной БД не реализуется — разбивается на две связи `1:N` через промежуточную таблицу-связку (например, `clients_devices` или `drivers_cars`).

##### Контуры жизненного цикла БД
1. **Dev (Разработка):** изолированный контур для создания физической модели, проверки типов данных и ограничений целостности без риска для продакшена.
2. **Test / Stage (Тестирование):** контур с репликами смежных сервисов для нагрузочного и функционального тестирования по ТЗ.
3. **Prod (Эксплуатация):** боевой контур с настроенной ролевой моделью доступа, мониторингом нагрузки, резервным копированием и накатом миграций.


---

#### 2. Нормализация и денормализация

**Нормализация** — поэтапное разделение одной большой «неудобной» таблицы на несколько логичных таблиц. Главная цель — убрать дублирование данных и избежать аномалий при вставке, обновлении и удалении (когда при изменении одного факта приходится править десятки строк или случайно теряются записи).

> **Золотое правило (1НФ–3НФ):** *«Каждый неключевой столбец должен зависеть от ключа (1НФ), от всего ключа целиком (2НФ) и ни от чего, кроме ключа (3НФ)».*

На практике 95% реляционных баз проектируют до **3НФ**. Разберем все нормальные формы на сквозном примере базы онлайн-школы.

##### Исходная ненормализованная таблица (0НФ)
Методист ведет учет студентов в одной плоской таблице со списками в ячейках:

| ID студента | Студент | Телефоны | Курсы и цены | Преподаватель | Кафедра преподавателя |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | Анна | +7900111, +7900222 | SQL (5000), API (7000) | Иванов | ИТ |
| 2 | Борис | +7900333 | SQL (5000) | Иванов | ИТ |

**Проблема:** невозможно быстро найти студента по второму телефону или посчитать, сколько раз купили курс `SQL`, а при изменении цены курса придется править десятки строк.

---

##### 1. Первая нормальная форма (1НФ): «Одна ячейка — одно значение»
* **Правило:** в каждой ячейке хранится только одно неделимое (**атомарное**) значение, нет списков и повторяющихся столбцов, у каждой строки есть уникальный первичный ключ (`PK`).
* **Как приводим к 1НФ:** разбиваем списки телефонов и курсов построчно. Составной первичный ключ: **`(ID студента + Телефон + Курс)`**.

| ID студента (PK) | Телефон (PK) | Курс (PK) | Студент | Цена курса | Преподаватель | Кафедра |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | +7900111 | SQL | Анна | 5000 | Иванов | ИТ |
| 1 | +7900111 | API | Анна | 7000 | Петров | ИТ |
| 1 | +7900222 | SQL | Анна | 5000 | Иванов | ИТ |
| 1 | +7900222 | API | Анна | 7000 | Петров | ИТ |
| 2 | +7900333 | SQL | Борис | 5000 | Иванов | ИТ |

**Что осталось плохого:** телефоны и курсы перемножились (2 телефона × 2 курса = 4 строки); `Студент` зависит только от `ID студента`, а `Цена курса` — только от `Курса` (части составного ключа).

---

##### 2. Вторая нормальная форма (2НФ): «Зависимость от всего ключа целиком»
* **Правило:** таблица в 1НФ, и каждый неключевой столбец зависит от **всего составного ключа**, а не от его части. *(Если первичный ключ состоит из одного поля `id`, таблица в 1НФ автоматически находится в 2НФ).*
* **Как приводим к 2НФ:** выносим атрибуты, зависящие от частей ключа, в отдельные таблицы:

1. **`Students` (ключ — `ID студента`):** `1 — Анна`, `2 — Борис`.
2. **`Student_Phones` (ключ — `ID студента + Телефон`):** хранит пары `(1, +7900111)`, `(1, +7900222)`, `(2, +7900333)`.
3. **`Enrollments` (ключ — `ID студента + Курс`):** связывает студентов и курсы `(1, SQL)`, `(1, API)`, `(2, SQL)`.
4. **`Courses` (ключ — `Курс`):**

| Курс (PK) | Цена курса | Преподаватель | Кафедра |
| :--- | :--- | :--- | :--- |
| SQL | 5000 | Иванов | ИТ |
| API | 7000 | Петров | ИТ |

**Что осталось плохого:** в таблице `Courses` столбец `Кафедра` («ИТ») зависит не от названия курса (`SQL`), а от `Преподавателя` («Иванов»). При переводе преподавателя на другую кафедру придется обновлять все его курсы.

---

##### 3. Третья нормальная форма (3НФ): «Никаких цепочек между обычными столбцами»
* **Правило:** таблица во 2НФ, и неключевые столбцы не зависят друг от друга — убираем **транзитивную зависимость** (`Курс → Преподаватель → Кафедра`).
* **Как приводим к 3НФ:** выносим преподавателей в отдельный справочник `Teachers`, оставляя в `Courses` только внешний ключ (`FK`):

**`Courses` (итоговая 3НФ):**

| Курс (PK) | Цена курса | ID преподавателя (FK) |
| :--- | :--- | :--- |
| SQL | 5000 | 10 |
| API | 7000 | 20 |

**`Teachers` (справочник в 3НФ):**

| ID преподавателя (PK) | Преподаватель | Кафедра |
| :--- | :--- | :--- |
| 10 | Иванов | ИТ |
| 20 | Петров | ИТ |

---

##### Продвинутые нормальные формы (НФБК, 4НФ, 5НФ)
Встречаются реже, в основном при сложной архитектуре или на технических собеседованиях:

* **НФБК (Нормальная форма Бойса-Кодда):** усиленная 3НФ, где даже часть составного ключа не может зависеть от неключевого столбца.
  * *Пример:* в таблице `(Студент [PK], Предмет [PK], Преподаватель)` каждый преподаватель ведет строго один предмет (`Преподаватель → Предмет`). Чтобы не было аномалий при добавлении нового преподавателя без студентов, таблицу делят на `Teacher_Subjects (Преподаватель, Предмет)` и `Student_Teachers (Студент, Преподаватель)`.
* **4НФ (Четвертая нормальная форма):** запрещает хранить в одной таблице две независимые связи `1:N` / `M:N`.
  * *Пример:* у курса `SQL` есть независимый список тем и независимый список книг. Вместо одной таблицы `(Курс, Тема, Книга)`, где строки перемножаются, делают две: `Course_Topics` и `Course_Books`.
* **5НФ (Пятая нормальная форма):** устраняет зависимости соединения, чтобы при обратном `JOIN` не возникали ложные («фантомные») строки.
  * *Пример:* если связь `(Преподаватель — Курс — Филиал)` имеет исключения (Иванов читает `API` в Москве, но в Казани читает только `SQL`), ее разбивают на 3 парные таблицы вместо 2.

---

##### Денормализация и практический подход

* **Денормализация** — намеренное добавление избыточности в БД (дублирование полей, хранение предрасчитанных сумм в родительской таблице), чтобы ускорить тяжелые запросы на чтение и избавиться от лишних `JOIN`.
* **Таблицы событий + Справочники:** в OLTP-системах транзакции (события) связывают по `id` со справочниками. Важно помнить два нюанса:
  1. Уникальные атрибуты самой записи (например, `birth_date` у клиента или `comment` у заказа) в справочники не выносят — они и так в 3НФ.
  2. Вынос товаров в справочник не спасет от нарушения **1НФ**, если в таблице заказов в одной ячейке лежит список `"1, 5, 12"`.
  3. В аналитических хранилищах (**DWH**) связка «таблица фактов в центре + справочники измерений вокруг» называется **«Схема звезды» (Star Schema)**.

---

##### Математическая основа: Аксиомы Армстронга
На этих трех правилах строится поиск ключей и проверка функциональных зависимостей (`A → B` — *«зная A, мы однозначно знаем B»*):

1. **Рефлексивность (целое и часть):** если `B` — часть набора `A`, то `A → B` *(зная полную дату рождения, мы знаем месяц рождения)*.
2. **Дополнение (приписывание):** если `A → B`, то `(A + C) → (B + C)` *(если `ID_товара → Цена`, то `ID_товара + Дата → Цена + Дата`)*.
3. **Транзитивность (цепочка):** если `A → B` и `B → C`, то `A → C` *(если `Заказ → ID_клиента` и `ID_клиента → Город`, то `Заказ → Город` — эту связь разрываем в 3НФ)*.

*(Из них выводятся правила **объединения**, **декомпозиции** и **псевдотранзитивности**, с помощью которых находят **минимальное покрытие** — очищенный набор зависимостей без дублей).*



---

#### 3. Транзакции (TCL) и управление доступом (DCL)

* **Транзакция** — неделимая группа операций: либо выполняются все, либо не выполняется ни одна (`BEGIN` -> `COMMIT` / `ROLLBACK`)
* **SAVEPOINT (точка сохранения):** позволяет откатить часть ошибочных действий внутри длинной транзакции (`ROLLBACK TO s1`), не отменяя всю транзакцию целиком.
* **DCL (Data Control Language):** управление правами по принципу минимальных привилегий через роли (`CREATE ROLE`, `GRANT`, `REVOKE`). В ТЗ аналитик описывает ролевую матрицу (кто имеет права `SELECT`, `INSERT`, `UPDATE`, `DELETE` на уровне схем и таблиц).
    * В PostgreSQL `CREATE USER` и `CREATE ROLE` создают одну и ту же сущность, но `CREATE USER` по умолчанию включает право входа в систему (`LOGIN`), а `CREATE ROLE` создает групповую роль без права входа (`NOLOGIN`).
  * **Безопасное удаление роли:** если на роль завязаны объекты или права в БД, `DROP ROLE` выдаст ошибку — предварительно нужно передать владение через `REASSIGN OWNED BY old_role TO new_role` и отозвать права через `DROP OWNED BY old_role`.
  * **Базовые команды CLI (`psql`):** `\l` (список БД), `\c db_name` (переключение на БД), `\dt` (список таблиц), `\d+ table_name` (структура и индексы таблицы), `\du` (список ролей и прав), `\i script.sql` (запуск SQL-файла).
* **Резервное копирование (CLI):** логический дамп через `pg_dump` / `psql` (удобен для переноса структуры и небольших объемов) и физический бэкап кластера через `pg_basebackup` (для восстановления больших нагруженных БД).
* **Три подхода к резервному копированию в PostgreSQL:**
  1. **Логический дамп (`pg_dump` / `pg_dumpall` / `pg_restore`):** выгружает структуру и данные в SQL-скрипт или бинарный архив (`-Fc`). Удобен для переноса отдельных схем (`-n public`), только структуры (`-s`) или миграции между версиями PostgreSQL. `pg_dumpall` выгружает весь кластер целиком вместе с ролями.
  2. **Копирование на уровне файлов (папка `data`):** требует полной остановки сервера БД и обязательного копирования журналов транзакций (`pg_xact`), иначе файлы таблиц будут неконсистентны.
  3. **Непрерывное архивирование (`pg_basebackup`):** снимает бинарную копию работающего кластера без остановки сервисов (использует протокол репликации, требует `wal_level = replica`); позволяет восстанавливать БД на конкретный момент времени в прошлом (PITR).




* **Метаданные БД (`pg_catalog` и `information_schema`):**
  * **`pg_catalog`** — системная схема PostgreSQL, где хранятся внутренние таблицы со сведениями обо всех объектах БД (таблицах, столбцах, индексах, типах, правах). Пользовательские таблицы нельзя начинать с префикса `pg_`, чтобы избежать конфликта имен.
  * **`information_schema`** — стандартизированный набор представлений (`VIEW`) поверх `pg_catalog`, безопасный интерфейс «только для чтения», через который аналитики и инструменты (например, DBeaver) получают список таблиц, колонок и ограничений (`PRIMARY KEY`, `FOREIGN KEY`).
* **Регулярное обновление отчетов по расписанию (`Cron` + `MATERIALIZED VIEW`):**
  * Тяжелые аналитические выборки, которые считаются десятки минут, выносят в `MATERIALIZED VIEW ... WITH NO DATA`, а обновление (`REFRESH MATERIALIZED VIEW`) ставят в системный планировщик **Cron** (формат расписания: `минута час день месяц день_недели команда`, например `0 5 * * 1` — каждый понедельник в 05:00).
  * Для контроля актуальности витрины заводят отдельную таблицу аудита обновлений (`view_name`, `updated_at`), куда записывается время успешного завершения транзакции обновления.

---

#### 4. Процедуры, функции и триггеры (PL/pgSQL)

##### Отличия функций от процедур

| Критерий | Функция (`FUNCTION`) | Процедура (`PROCEDURE`) |
| :--- | :--- | :--- |
| **Возврат результата** | Обязана вернуть значение, таблицу (`RETURNS TABLE`) или `VOID`. | Ничего не возвращает напрямую. |
| **Вызов** | Внутри обычного `SELECT`. | Отдельной командой `CALL`. |
| **Управление транзакциями** | Работает строго внутри внешней транзакции (не может делать `COMMIT`). | Может сама управлять транзакциями (`COMMIT` / `ROLLBACK` внутри цикла). |

##### Триггеры (Triggers)
Механизм автоматической реакции БД на события изменения данных (`INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`) или структуры (`DDL` — событийные триггеры):

* **`BEFORE` триггер:** срабатывает *до* записи на диск. Используется для валидации сложных бизнес-правил (через `RAISE EXCEPTION`) и автозаполнения служебных полей (например, `NEW.updated_at = NOW()`).
* **`AFTER` триггер:** срабатывает *после* фиксации изменений. Используется для ведения таблиц аудита/историчности (`employee_salary_history`) и пересчета остатков в смежных таблицах.
* **`INSTEAD OF` триггер:** срабатывает *вместо* операции; применяется для записи данных через представления (`VIEW`).
* **Специальные переменные:** `NEW` (новая строка при `INSERT`/`UPDATE`), `OLD` (старая строка при `UPDATE`/`DELETE`), `TG_OP` (тип операции).
  
* **Правила выполнения и видимости в триггерах:**
  * **Порядок срабатывания:** если на одну таблицу и одно событие навешано несколько триггеров, PostgreSQL выполняет их строго в **алфавитном порядке** их имен.
  * **Цепочка и прерывание:** в `BEFORE`-триггерах уровня строки (`FOR EACH ROW`) измененная строка `NEW` передается следующему триггеру по цепочке; если любой из триггеров вернет `NULL`, операция для этой строки тихо отменяется.
  * **Защита динамического SQL (PL/pgSQL):** при сборке запросов через `EXECUTE ... USING` имена таблиц и столбцов экранируются функцией `quote_ident()`, а значения — через `quote_literal()` / `quote_nullable()` для защиты от SQL-инъекций.

📄 [Открыть исходный файл](./guide-sql-advanced.md)
</details>
<!-- END_DB_GUIDES_SPOILERS -->
