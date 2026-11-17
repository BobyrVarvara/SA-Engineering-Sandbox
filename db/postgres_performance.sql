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
    SELECT f.film_id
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
    SELECT f.film_id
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

