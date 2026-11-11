-- ============================================================================
-- ТЕМА: Управление структурой и данными (DDL & DML)
-- ИНСТРУМЕНТЫ: CHECK, DEFAULT, INSERT ... SELECT, unnest(), UPDATE, DELETE, DROP
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS lecture_4_dop;
SET search_path TO lecture_4_dop;

-- 1. Создание таблицы с проверочными ограничениями (CHECK) и значением по умолчанию
CREATE TABLE film_new (
    film_id SERIAL PRIMARY KEY,
    film_name VARCHAR(255) NOT NULL,
    film_year INTEGER CHECK (film_year > 0),
    film_rental_rate NUMERIC(4, 2) DEFAULT 0.99,
    film_duration INTEGER NOT NULL CHECK (film_duration > 0)
);

-- 2. Массовая вставка данных из массивов с помощью функции unnest()
INSERT INTO film_new (film_name, film_year, film_rental_rate, film_duration)
SELECT *
FROM unnest(
    ARRAY['The Shawshank Redemption', 'The Green Mile', 'Back to the Future', 'Forrest Gump', 'Schindlers List'],
    ARRAY[1994, 1999, 1985, 1994, 1993],
    ARRAY[2.99, 0.99, 1.99, 2.99, 3.99],
    ARRAY[142, 189, 116, 142, 195]
);

-- 3. Обновление стоимости аренды всех фильмов (+1.41)
UPDATE film_new
SET film_rental_rate = film_rental_rate + 1.41;

-- 4. Удаление записи о фильме, снятом с проката
DELETE FROM film_new
WHERE film_name = 'Back to the Future';

-- 5. Добавление новой записи на основе выборки из другой схемы (public.film)
INSERT INTO film_new (film_name, film_year, film_rental_rate, film_duration)
SELECT
    initcap(lower(f.title)),
    f.release_year,
    f.rental_rate,
    f.length
FROM public.film f
WHERE f.film_id = 17;

-- 6. Выборка всех полей с расчетом длительности фильма в часах (округление до десятых)
SELECT
    *,
    ROUND(film_duration / 60.0, 1) AS "Длительность фильма в часах"
FROM film_new;

-- 7. Удаление таблицы
DROP TABLE film_new;
