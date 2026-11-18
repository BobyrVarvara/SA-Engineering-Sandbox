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

