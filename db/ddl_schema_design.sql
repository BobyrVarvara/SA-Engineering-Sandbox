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

