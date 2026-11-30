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
