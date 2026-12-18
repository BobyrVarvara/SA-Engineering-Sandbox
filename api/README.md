# Проектирование и тестирование API

Здесь собрала примеры проектирования REST API в стандарте **OpenAPI 3.0 (Swagger)** на кейсе кинотеатра «Искорка» и автотесты в **Postman**.

* **Спецификации:** OpenAPI 3.0 (YAML), форматы `JSON` и `XML`, пагинация списков (`page_number/page_size` и `limit/offset`), единая схема HTTP-ошибок (`400`, `401`, `403`, `404`, `500`).
* **Развитие контракта:** поэтапное расширение API от базового расписания и бронирования до бонусных карт и отчётности.
* **Тестирование:** коллекция CRUD-запросов в Postman с переменными окружения и проверками на JavaScript.

---

## Состав раздела

| Папка / Файл | Что внутри |
| :--- | :--- |
| [`notes/rest-api-cinema-iskorka.md`](./notes/rest-api-cinema-iskorka.md) | Описание кейса кинотеатра «Искорка», таблицы данных и сводный список методов API. |
| [`src/cinema-iskorka-openapi-v1.yaml`](./src/cinema-iskorka-openapi-v1.yaml) | **OpenAPI v1.0:** базовое расписание сеансов, бронирование билетов и пагинация `page_number`/`page_size`. |
| [`src/cinema-iskorka-openapi-v2.yaml`](./src/cinema-iskorka-openapi-v2.yaml) | **OpenAPI v1.1:** переход на `limit`/`offset`, добавление `XML` и унифицированных ошибок. |
| [`src/cinema-iskorka-openapi-v3.yaml`](./src/cinema-iskorka-openapi-v3.yaml) | **OpenAPI v2.0:** финальная версия с бонусными картами, начислениями (10%), списаниями (до 50%) и отчётами. |
| [`notes/postman-api-testing.md`](./notes/postman-api-testing.md) | Разбор коллекции CRUD-запросов в Postman, настройка переменных и примеры JS-тестов. |
| [`src/postman-users-crud.json`](./src/postman-users-crud.json) | Экспортированная коллекция Postman (`GET`, `POST`, `PUT`, `DELETE`) с автотестами. |
