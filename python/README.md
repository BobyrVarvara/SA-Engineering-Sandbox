### Python и анализ данных (`python/notes/`)

* **Практические кейсы (код и разбор задач):**
  * [Обработка данных, JSON/CSV-логов и работа с датами](python/notes/example-data-processing-and-logs.md) — потоковый парсинг логов без перегрузки ОЗУ, расчёт продуктовых метрик (ROI, частотный анализ запросов), валидация дат (`datetime`) и обработка исключений.
  * [Система учёта библиотечного фонда](python/notes/example-library-system.md) — консольное приложение на Python: проектирование связанных структур данных (`list[dict]` + `dict`), декомпозиция на функции, поиск за $O(1)$ и `match / case`.
  * [Анализ и трансформация табличных данных в Pandas](python/notes/example-pandas-data-analysis.md) — фильтрация, векторизованная сегментация трафика (`.loc`), регулярные выражения, расчёт LTV (`pivot_table`) и объединение витрин (`pd.merge`).

* **Инженерные шпаргалки и best practices:**
  * [Гайд по основам Python для системного аналитика](python/notes/guide-python-basics.md) — модели памяти (mutable vs immutable), сложность коллекций, потоковое чтение файлов, работа с JSON и `datetime`.
  * [Гайд по Pandas для системного аналитика](python/notes/guide-python-pandas.md) — сопоставление операций SQL ↔ Pandas, индексация `.loc` / `.iloc`, векторизация, `merge` / `concat` и очистка данных.
