# Базы данных и SQL-аналитика (PostgreSQL)

В этом разделе собраны практические кейсы по проектированию реляционных схем, написанию сложных аналитических запросов, оптимизации производительности и администрированию в **PostgreSQL**.

## Используемые предметные области (Контекст данных)

Запросы в репозитории построены на трех моделях данных:

1. **Прокат фильмов (`DVD Rental`)** — классическая транзакционная база данных сети видеопроката (15 таблиц).
   * *Ключевые сущности:* `customer` (клиенты), `rental` (факты аренды), `payment` (платежи), `film` (каталог фильмов с массивом `special_features`), `inventory` (складской учет дисков), `store` / `staff` (магазины и сотрудники), `address` / `city` / `country` (география).
2. **Проектный учет и HR (`Project & Org Structure / HR`)** — корпоративная база данных для учета проектов, договоров, вакансий и оргструктуры.
   * *Ключевые сущности:* `projects` (проекты и бюджеты), `project_payment` (график авансовых и закрывающих платежей), `company_structure` (иерархическое дерево подразделений со ссылкой `parent_id` на саму себя), `position` (штатное расписание), `grade_salary` (тарифная сетка грейдов), `employee_position` (оклады и ставки сотрудников), `vacancy` / `candidate` (рекрутинг).
3. **Гео-этнографический справочник (`Geo-Ethno Schema`)** — спроектированная с нуля реляционная схема со связями «многие-ко-многим» (`M:N`), ограничениями целостности и полями аудита (`created_at`, `created_user`, `deleted`).

---

## Навигация по скриптам

| Файл | Навыки и инструменты | Решаемые задачи |
| :--- | :--- | :--- |
| **[ddl_schema_design.sql](https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/main/db/ddl_schema_design.sql)** | `DDL`, `DML`, `M:N`, `CHECK`, `UNNEST` | Проектирование нормализованной схемы с нуля (3 справочника + 2 таблицы-связки), настройка внешних ключей (`ON DELETE RESTRICT`), пакетная загрузка данных из массивов. |
| **[joins_aggregations.sql](https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/main/db/joins_aggregations.sql)** | `LEFT JOIN`, `CROSS JOIN`, `GROUP BY`, `HAVING` | Построение профилей клиентов, поиск высоконагруженных точек продаж (> 300 клиентов), расчет среднего цикла возврата товара в днях. |
| **[window_functions_cte.sql](https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/main/db/window_functions_cte.sql)** | `CTE`, `WITH RECURSIVE`, `ROW_NUMBER`, `LAG/LEAD`, `DENSE_RANK` | Расчет накопительного итога продаж, поиск транзакций по порогу суммы (> 30 млн руб.), **рекурсивный обход дерева подразделений** для подсчета ФОТ. |
| **[postgres_performance.sql](https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/main/db/postgres_performance.sql)** | `EXPLAIN ANALYZE`, `MATERIALIZED VIEW`, `ARRAY (@>, &&, ANY)` | Сравнение планов выполнения запросов (`cost` и `actual time`), оценка эффективности CTE против подзапросов, ускорение тяжелых выборок через материализованные представления. |
| **[advanced_sql_features.sql](https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/main/db/advanced_sql_features.sql)** | `PL/pgSQL Triggers`, `TCL (SAVEPOINT)`, `DCL (GRANT/REVOKE)`, `CLI` | `PL/pgSQL (Triggers, Functions, Procedures)`, `TCL`, `DCL`, `CLI` | Развертывание БД из дампа (`createdb`, `psql`), управление ролями и правами доступа, транзакции с `SAVEPOINT`, пользовательские функции/процедуры и триггеры для валидации справочников и аудита изменения окладов.|
