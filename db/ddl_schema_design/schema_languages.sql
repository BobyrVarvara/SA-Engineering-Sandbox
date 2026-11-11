-- ============================================================================
-- ТЕМА: Проектирование схемы БД (DDL) — Справочники и связи многие-ко-многим
-- ИНСТРУМЕНТЫ: CREATE SCHEMA, CREATE TABLE, PRIMARY KEY (простые и составные),
--              FOREIGN KEY, UNIQUE, NOT NULL, DEFAULT, SERIAL2
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS lecture_4;
SET search_path TO lecture_4;

-- 1. Справочник: Языки
CREATE TABLE language (
    language_id SERIAL2 PRIMARY KEY,
    language_name VARCHAR(50) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO language (language_name)
VALUES
    ('Русский'),
    ('Белорусский'),
    ('Французский'),
    ('Итальянский'),
    ('Японский'),
    ('Бирманский');

-- 2. Справочник: Народности
CREATE TABLE nationality (
    nationality_id SERIAL2 PRIMARY KEY,
    nationality_name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO nationality (nationality_name)
VALUES
    ('Русские'),
    ('Белорусы'),
    ('Французы'),
    ('Итальянцы'),
    ('Японцы'),
    ('Бирманцы');

-- 3. Справочник: Страны
CREATE TABLE country (
    country_id SERIAL2 PRIMARY KEY,
    country_name VARCHAR(100) NOT NULL UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO country (country_name)
VALUES
    ('Россия'),
    ('Беларусь'),
    ('Франция'),
    ('Италия'),
    ('Япония'),
    ('Мьянма');

-- 4. Таблица связей (Многие-ко-многим): Язык — Народность
CREATE TABLE language_nationality (
    language_id INT REFERENCES language(language_id),
    nationality_id INT REFERENCES nationality(nationality_id),
    PRIMARY KEY (language_id, nationality_id),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO language_nationality (language_id, nationality_id)
VALUES
    (1, 1),
    (1, 2),
    (2, 2),
    (3, 3),
    (4, 4),
    (5, 5),
    (6, 6);

-- 5. Таблица связей (Многие-ко-многим): Народность — Страна
CREATE TABLE nationality_country (
    nationality_id INT REFERENCES nationality(nationality_id),
    country_id INT REFERENCES country(country_id),
    PRIMARY KEY (nationality_id, country_id),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    created_user VARCHAR(64) NOT NULL DEFAULT CURRENT_USER,
    deleted BOOLEAN NOT NULL DEFAULT FALSE
);

INSERT INTO nationality_country (nationality_id, country_id)
VALUES
    (1, 1), (1, 2), (1, 3), (1, 4), (1, 5), (1, 6),
    (2, 1), (2, 2), (2, 3), (2, 4), (2, 5), (2, 6),
    (3, 1), (3, 2), (3, 3), (3, 4), (3, 5), (3, 6),
    (4, 1), (4, 2), (4, 3), (4, 4), (4, 5), (4, 6),
    (5, 3), (5, 4), (5, 5), (5, 6),
    (6, 6);
