-- ============================================================================
-- ТЕМА: Материализованные представления и анализ планов выполнения
-- БАЗА ДАННЫХ: dvd-rental (схема public)
-- ИНСТРУМЕНТЫ: CREATE MATERIALIZED VIEW, REFRESH MATERIALIZED VIEW, EXPLAIN ANALYZE
-- ============================================================================

SET search_path TO public;

-- 1. Создание материализованного представления для предрасчета аналитики по клиентам
CREATE MATERIALIZED VIEW mv_customer_bts_rentals AS
SELECT
    c.customer_id,
    COUNT(ft.film_id) AS film_count
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
LEFT JOIN inventory i ON i.inventory_id = r.inventory_id
LEFT JOIN (
    SELECT
        f.film_id,
        f.title,
        f.special_features
    FROM film f
    WHERE f.special_features @> ARRAY['Behind the Scenes']
) ft ON ft.film_id = i.film_id
GROUP BY c.customer_id
ORDER BY c.customer_id;

-- 2. Чтение данных из материализованного представления
SELECT *
FROM mv_customer_bts_rentals;

-- 3. Обновление данных в материализованном представлении при изменении исходных таблиц
REFRESH MATERIALIZED VIEW mv_customer_bts_rentals;

-- 4. Замер стоимости и времени выполнения запроса (EXPLAIN ANALYZE)
EXPLAIN ANALYZE
SELECT *
FROM mv_customer_bts_rentals;
