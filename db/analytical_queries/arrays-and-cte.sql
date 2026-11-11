-- ============================================================================
-- ТЕМА: Работа с массивами (Arrays), CTE и подзапросами в PostgreSQL
-- БАЗА ДАННЫХ: dvd-rental (схема public)
-- ИНСТРУМЕНТЫ: Операторы массивов (@>, ANY, &&), WITH (CTE), Subqueries
-- ============================================================================

SET search_path TO public;

-- 1. Поиск фильмов со специальным атрибутом "Behind the Scenes" (3 способа работы с массивом)
-- Способ 1: Оператор вхождения массива (@>) — поддерживает GIN-индексы
SELECT
    f.film_id,
    f.title,
    f.special_features
FROM film f
WHERE f.special_features @> ARRAY['Behind the Scenes']
ORDER BY f.film_id;

-- Способ 2: Оператор ANY для проверки наличия элемента в массиве
SELECT
    f.film_id,
    f.title,
    f.special_features
FROM film f
WHERE 'Behind the Scenes' = ANY(f.special_features)
ORDER BY f.film_id;

-- Способ 3: Оператор пересечения массивов (&&)
SELECT
    f.film_id,
    f.title,
    f.special_features
FROM film f
WHERE f.special_features && ARRAY['Behind the Scenes']
ORDER BY f.film_id;

-- 2. Подсчет количества арендованных фильмов "Behind the Scenes" по каждому покупателю (через CTE)
WITH bts_films AS (
    SELECT
        f.film_id,
        f.title,
        f.special_features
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

-- 3. Аналогичный расчет с использованием подзапроса в LEFT JOIN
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
