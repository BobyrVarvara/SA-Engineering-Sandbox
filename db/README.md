# SQL & Проектирование баз данных (PostgreSQL)

В разделе собраны практические кейсы по проектированию реляционных структур, написанию аналитических запросов и анализу производительности в **PostgreSQL**. 

Запросы выполнены на учебной базе данных проката фильмов (`dvd-rental`) и кастомных схемах.

---

## Матрица навыков и примеров запросов

| Направление | Инструменты и конструкции | Файл с реализацией |
| :--- | :--- | :--- |
| **Проектирование БД (DDL)** | `CREATE SCHEMA`, `PRIMARY KEY` (простые и составные), `FOREIGN KEY`, `UNIQUE`, `CHECK`, `DEFAULT`, `SERIAL` | [schema_languages.sql](./01_ddl_schema_design/schema_languages.sql) |
| **Управление данными (DML)** | `INSERT ... SELECT`, `UPDATE`, `DELETE`, разворачивание массивов `unnest()` | [crud_and_constraints.sql](./01_ddl_schema_design/crud_and_constraints.sql) |
| **Объединения и агрегация** | `LEFT JOIN`, `CROSS JOIN`, `GROUP BY`, `HAVING`, `CASE WHEN`, `COUNT`, `SUM`, `AVG` | [joins_and_aggregations.sql](./02_analytical_queries/joins_and_aggregations.sql) |
| **Оконные функции** | `ROW_NUMBER()`, `DENSE_RANK()`, `LAG()`, `LEAD()`, `FIRST_VALUE()`, `LAST_VALUE()`, нарастающий итог `SUM() OVER` | [window_functions.sql](./02_analytical_queries/window_functions.sql) |
| **CTE и массивы PostgreSQL** | `WITH (CTE)`, подзапросы, поиск по массивам (`@>`, `ANY`, `&&`) | [arrays_and_cte.sql](./02_analytical_queries/arrays_and_cte.sql) |
| **Оптимизация и представления** | `MATERIALIZED VIEW`, `REFRESH MATERIALIZED VIEW`, `EXPLAIN ANALYZE` | [materialized_views.sql](./03_performance_and_views/materialized_views.sql) |

---

## Ключевые кейсы из практики

### 1. Проектирование схемы «Языки — Народности — Страны»
* Спроектирована нормализованная схема БД со связями **многие-ко-многим** через промежуточные таблицы (`language_nationality`, `nationality_country`) с составными первичными ключами.
* Настроены ограничения целостности (`NOT NULL`, `UNIQUE`) и системные поля аудита (`created_at`, `created_user`, флаг мягкого удаления `deleted`).

### 2. Исследование производительности (`EXPLAIN ANALYZE`)
Проведено сравнение трех подходов для подсчета арендованных фильмов с атрибутом `Behind the Scenes` по каждому покупателю:

| Подход | Планируемая стоимость (`cost`) | Время выполнения (`actual time`) | Вывод |
| :--- | :--- | :--- | :--- |
| **CTE (`WITH`)** | 904.08 | ~8.5 мс | Удобно для чтения сложной логики, но выполняется при каждом вызове |
| **Подзапрос в `JOIN`** | 904.08 | ~7.7 мс | Аналогичный план выполнения, чуть быстрее на малом объеме |
| **Materialized View** | **9.99** | **~0.033 мс** | Снижение нагрузки в **90 раз** за счет предрасчета данных (требует `REFRESH`) |

### 3. Аналитика с помощью оконных функций
* Расчет нарастающего итога платежей по каждому клиенту и сотруднику.
* Вычисление разницы между текущим и следующим платежом клиента (`LEAD`), а также сравнение с предыдущим (`LAG`).
* Поиск первой и последней транзакции клиента без использования громоздких группировок.
