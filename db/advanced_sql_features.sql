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

    -- Удаление добавленной записи
    DELETE FROM hr.projects 
    WHERE project_id = (SELECT MAX(project_id) FROM hr.projects);

    -- Откат к точке сохранения s1 (восстановление удаленной записи без отмены INSERT)
    ROLLBACK TO SAVEPOINT s1;

    -- Проверка состояния данных перед финальной фиксацией
    SELECT * 
    FROM hr.projects p 
    ORDER BY p.project_id DESC 
    LIMIT 3;

COMMIT;


-- ============================================================================
-- БЛОК 4. Валидация ссылочной целостности через триггеры (PL/pgSQL)
-- Задача: блокировать добавление или изменение должности в hr.position, если 
--         указанный грейд (grade) отсутствует в справочнике hr.grade_salary
-- Инструменты: CREATE FUNCTION, RETURNS TRIGGER, RAISE EXCEPTION, CREATE TRIGGER
-- ============================================================================

-- 1. Создание триггерной функции проверки грейда
CREATE OR REPLACE FUNCTION hr.validate_position_grade() 
RETURNS TRIGGER AS $$
BEGIN 
    IF NEW.grade IS NULL OR NEW.grade NOT IN (SELECT grade FROM hr.grade_salary) THEN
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


-- ============================================================================
-- БЛОК 5. Тестирование триггера на граничных и валидных значениях
-- ============================================================================

-- Просмотр допустимых значений грейдов в справочнике
SELECT * FROM hr.grade_salary;

-- Тест 1 (Негативный): попытка вставки несуществующего грейда (0) и NULL
-- Ожидаемый результат: SQL Error [P0001], транзакция прерывается, запись не добавляется
/*
INSERT INTO hr."position" (pos_id, pos_title, pos_category, unit_id, grade, address_id, manager_pos_id)
VALUES ((SELECT MAX(pos_id) + 1 FROM hr."position"), 'QA-инженер', 'Производственный', 111, 0, 11, 1111);

INSERT INTO hr."position" (pos_id, pos_title, pos_category, unit_id, grade, address_id, manager_pos_id)
VALUES ((SELECT MAX(pos_id) + 1 FROM hr."position"), 'QA-инженер', 'Производственный', 111, NULL, 11, 1111);
*/

-- Тест 2 (Позитивный): вставка должности с валидным грейдом из справочника (grade = 5)
INSERT INTO hr."position" (pos_id, pos_title, pos_category, unit_id, grade, address_id, manager_pos_id)
VALUES ((SELECT MAX(pos_id) + 1 FROM hr."position"), 'QA-инженер', 'Производственный', 111, 5, 11, 1111);

-- Тест 3 (Позитивный): обновление грейда существующей должности на валидное значение
UPDATE hr."position"
SET grade = 5
WHERE pos_id = 4619;


-- ============================================================================
-- ВЫВОДЫ И ОСОБЕННОСТИ РЕАЛИЗАЦИИ:
-- 1. Триггеры BEFORE INSERT OR UPDATE: позволяют перехватывать невалидные данные 
--    до их физического попадания в таблицу и возвращать приложению понятную 
--    бизнес-ошибку через RAISE EXCEPTION (код состояния P0001).
-- 2. Работа SAVEPOINT в GUI-клиентах (DBeaver): при выполнении скрипта в режиме 
--    Auto-Commit клиент оборачивает каждый запрос в отдельную транзакцию, из-за 
--    чего SAVEPOINT сбрасывается. Для корректного отката к точке сохранения 
--    необходимо переводить сессию в режим Manual Commit или запускать блок целиком.
-- 3. Безопасность ролей: использование кавычек ("MyUser") сохраняет регистр 
--    идентификатора в PostgreSQL, а параметр VALID UNTIL автоматически 
--    ограничивает срок жизни временных учетных записей.
-- ============================================================================
