-- ============================================================================
-- ТЕМА: Объединения таблиц, группировки и агрегатные функции
-- БАЗА ДАННЫХ: dvd-rental (схема public)
-- ИНСТРУМЕНТЫ: LEFT JOIN, CROSS JOIN, GROUP BY, HAVING, CASE WHEN,
--              COUNT, SUM, AVG, MIN, MAX, ROUND
-- ============================================================================

SET search_path TO public;

-- 1. Адрес проживания, город и страна каждого покупателя
SELECT
    CONCAT(c.last_name, ' ', c.first_name) AS "Customer name",
    a.address,
    ci.city,
    co.country
FROM customer c
LEFT JOIN address a ON c.address_id = a.address_id
LEFT JOIN city ci ON ci.city_id = a.city_id
LEFT JOIN country co ON co.country_id = ci.country_id
ORDER BY c.customer_id;

-- 2. Магазины с количеством покупателей более 300, их город и сотрудник
SELECT
    s.store_id AS "ID магазина",
    COUNT(c.customer_id) AS "Количество покупателей",
    ci.city AS "Город",
    CONCAT_WS(' ', st.last_name, st.first_name) AS "Имя сотрудника"
FROM store s
LEFT JOIN customer c ON s.store_id = c.store_id
LEFT JOIN address a ON a.address_id = s.address_id
LEFT JOIN city ci ON ci.city_id = a.city_id
LEFT JOIN staff st ON st.store_id = s.store_id
GROUP BY s.store_id, ci.city_id, st.staff_id
HAVING COUNT(c.customer_id) > 300;

-- 3. ТОП-5 покупателей, взявших в аренду наибольшее количество фильмов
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

-- 4. Четыре аналитических показателя по платежам каждого покупателя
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

-- 5. Все возможные пары разных городов (Декартово произведение)
SELECT
    c1.city AS "Город 1",
    c2.city AS "Город 2"
FROM city c1
CROSS JOIN city c2
WHERE c2.city_id != c1.city_id AND c2.city != c1.city;

-- 6. Среднее количество дней возврата фильмов для каждого покупателя
SELECT
    c.customer_id AS "ID покупателя",
    ROUND(AVG(r.return_date::date - r.rental_date::date), 2) AS "Среднее количество дней на возврат"
FROM customer c
LEFT JOIN rental r ON r.customer_id = c.customer_id
GROUP BY c.customer_id
ORDER BY c.customer_id;

-- 7. Фильмы, которые отсутствуют на DVD-дисках (нет записей в inventory)
SELECT
    f.title AS "Название фильма",
    f.rating AS "Рейтинг",
    c.name AS "Жанр",
    f.release_year AS "Год выпуска",
    l.name AS "Язык",
    COUNT(r.rental_id) AS "Количество аренд",
    SUM(p.amount) AS "Общая стоимость аренды",
    COUNT(i.inventory_id) AS "Количество дисков с фильмами"
FROM film f
LEFT JOIN film_category fc ON fc.film_id = f.film_id
LEFT JOIN category c ON c.category_id = fc.category_id
LEFT JOIN language l ON l.language_id = f.language_id
LEFT JOIN inventory i ON i.film_id = f.film_id
LEFT JOIN rental r ON r.inventory_id = i.inventory_id
LEFT JOIN payment p ON p.rental_id = r.rental_id
GROUP BY f.film_id, l.language_id, c.category_id
HAVING COUNT(i.inventory_id) = 0
ORDER BY f.film_id;

-- 8. Расчет премии продавцам на основе количества продаж (CASE WHEN)
SELECT
    s.staff_id AS "ID продавца",
    COUNT(p.payment_id) AS "Количество продаж",
    CASE
        WHEN COUNT(p.payment_id) > 7300 THEN 'Да'
        ELSE 'Нет'
    END AS "Премия"
FROM staff s
LEFT JOIN payment p ON p.staff_id = s.staff_id
GROUP BY s.staff_id;
