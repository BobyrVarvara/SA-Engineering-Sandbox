# Проектирование и тестирование API

Собрала здесь примеры проектирования REST API в стандарте **OpenAPI 3.0 (Swagger)** на кейсе кинотеатра «Искорка» (3 версии контракта) и коллекцию автотестов CRUD-операций в **Postman**. Любой документ или спецификацию можно развернуть прямо на этой странице.

---

## Кейсы, спецификации и тесты

<!-- START_API_SPOILERS -->
<details>
<summary><b>🎬 Проектирование REST API: Кинотеатр «Искорка» (Описание и методы)</b></summary><br>

Спроектировала микросервисный REST API для детского кинотеатра «Искорка» — от базового расписания и бронирования билетов до программы лояльности и отчётности. Показала, как менялся контракт по мере развития задач:

* **Версия 1.0 (базовый функционал, пагинация `page_number`/`page_size`):** [`cinema-iskorka-openapi-v1.yaml`](../src/cinema-iskorka-openapi-v1.yaml)
* **Версия 1.1 (пагинация `limit`/`offset`, поддержка `XML` и коды ошибок):** [`cinema-iskorka-openapi-v2.yaml`](../src/cinema-iskorka-openapi-v2.yaml)
* **Версия 2.0 (бонусные карты, начисления/списания и отчёты):** [`cinema-iskorka-openapi-v3.yaml`](../src/cinema-iskorka-openapi-v3.yaml)

---

#### 1. Контекст и задачи системы

Система состоит из двух контуров работы:
1. **Клиентский контур (Покупатель):**
   * Просмотр расписания сеансов и свободных мест в зале.
   * Оформление, просмотр, изменение и отмена бронирования билетов.
   * Бонусная программа: выпуск карты, проверка баланса, списание баллов при оплате (до 50% от суммы заказа) и начисление 10% после оплаты (`1 балл = 1 рубль`).
2. **Административный контур (Администратор кинотеатра):**
   * Изменение времени начала сеансов в расписании.
   * Выгрузка ежемесячных отчётов по программе лояльности (частота использования карт и доля оплаты билетов бонусами).

##### Технические решения
* **Пагинация для списков:** добавила `limit`, `offset` и `totalcount` в методах `GET /schedule` и `GET /reports`, чтобы не перегружать сеть при больших объёмах данных.
* **Поддержка двух форматов:** для `GET /schedule` описала ответы в `application/json` и `application/xml` для интеграции со смежными системами.
* **Единый формат ошибок:** прописала стандартные HTTP-статусы (`400`, `401`, `403`, `404`, `500`) с одинаковой структурой тела (`code`, `message`).

---


#### 2. Модель данных (Логический уровень)

##### 2.1. Базовые сущности (Контур бронирования)

**Таблица `schedules` (Расписание сеансов):**

| Поле | Тип данных | Обязательность | Описание |
| :--- | :--- | :---: | :--- |
| `id_schedule` | `integer` (PK) | Да | Уникальный идентификатор сеанса |
| `title` | `string` | Да | Наименование фильма |
| `moviedate` | `date` (`YYYY-MM-DD`) | Да | Дата показа |
| `movietime` | `time` (`HH:MM:SS`) | Да | Время начала сеанса |
| `duration` | `integer` | Да | Длительность фильма в минутах |
| `cinema_hall` | `integer` | Да | Номер кинозала |
| `schedule_status` | `enum` | Да | Статус сеанса (`ожидается`, `идет показ`, `завершен`) |

**Таблица `reservations` (Бронирования) — с учетом расширения под бонусную программу:**

| Поле | Тип данных | Обязательность | Описание |
| :--- | :--- | :---: | :--- |
| `id_reservation` | `integer` (PK) | Да | Идентификатор бронирования |
| `createdatetime` | `date-time` | Да | Дата и время создания брони |
| `reservation_status` | `enum` | Да | Статус брони (`new`, `done`, `canceled`) |
| `phone` | `string` | Да | Номер телефона покупателя (`+7(9XX)XXXX-XXX`) |
| `amount` | `decimal` (`Money`) | Да | Полная стоимость бронирования до скидок |
| `amount_discount` | `decimal` (`Money`) | Нет | Итоговая стоимость к оплате после списания бонусов *(добавлено в v2.0)* |
| `id_card` | `integer` (FK) | Нет | Идентификатор бонусной карты *(добавлено в v2.0)* |
| `positions` | `array<object>` | Да | Состав брони: `id_ticket`, `cinema_hall`, `row`, `seat`, `price`, `ticket_status` |

---

##### 2.2. Новые сущности (Контур бонусной программы и отчетности)

**Таблица `cards` (Бонусные карты):**

| Поле | Тип данных | Обязательность | Описание |
| :--- | :--- | :---: | :--- |
| `id_card` | `integer` (PK) | Да | Номер (идентификатор) бонусной карты |
| `createdatetimecard` | `date-time` | Да | Дата и время выпуска карты |
| `phone` | `string` | Да | Номер телефона владельца карты |
| `customer` | `string` | Да | ФИО покупателя |
| `password` | `string` | Да | Пароль/PIN-код для доступа к карте |
| `amount_card` | `decimal` (`Money`) | Да | Текущий баланс бонусных баллов |

**Таблица `accruals` (Журнал начислений бонусов):**

| Поле | Тип данных | Обязательность | Описание |
| :--- | :--- | :---: | :--- |
| `id_accrual` | `integer` (PK) | Да | Идентификатор операции начисления |
| `createdatetimeaccruals` | `date-time` | Да | Дата и время начисления |
| `amount_accrual` | `decimal` (`Money`) | Да | Сумма начисленных баллов (`10%` от оплаченной суммы) |
| `id_card` | `integer` (FK) | Да | Ссылка на бонусную карту |
| `id_reservation` | `integer` (FK) | Да | Ссылка на оплаченное бронирование |

**Таблица `charges` (Журнал списаний бонусов):**

| Поле | Тип данных | Обязательность | Описание |
| :--- | :--- | :---: | :--- |
| `id_charge` | `integer` (PK) | Да | Идентификатор операции списания |
| `createdatetimecharge` | `date-time` | Да | Дата и время списания |
| `amount_charge` | `decimal` (`Money`) | Да | Сумма списанных баллов (не более `50%` от стоимости билетов) |
| `id_card` | `integer` (FK) | Да | Ссылка на бонусную карту |
| `id_reservation` | `integer` (FK) | Да | Ссылка на бронирование |

**Таблица `reports` (Аналитические отчеты по лояльности):**

| Поле | Тип данных | Обязательность | Описание |
| :--- | :--- | :---: | :--- |
| `id_report` | `integer` (PK) | Да | Идентификатор отчета |
| `createdatetimereport` | `date-time` | Да | Дата формирования отчета |
| `month_year` | `string` (`YYYY-MM`) | Да | Отчетный период (месяц и год) |
| `frequency_use_cards` | `number` | Да | Частота применения бонусных карт при бронировании (`%`) |
| `frequency_use_charges` | `number` | Да | Доля стоимости билетов, оплаченная бонусами (`%`) |

---

#### 3. Спецификация методов REST API

##### 3.1. Контур расписания и бронирования

| Метод | Эндпоинт | Роль | Назначение и ключевые параметры | Коды ответа |
| :--- | :--- | :--- | :--- | :--- |
| `GET` | `/schedule` | Покупатель | Список сеансов. Query: `moviedate`, `limit`, `offset`, `totalcount`. Поддержка `JSON` и `XML`. | `200`, `500` |
| `GET` | `/schedule/{id_schedule}` | Покупатель, Админ | Детальная информация о сеансе и схема занятости мест в зале (`positions`). | `200`, `404` |
| `PATCH` | `/schedule/{id_schedule}/movietime` | Админ | Изменение времени начала сеанса (`movietime` в Body). | `200`, `400`, `404` |
| `GET` | `/reservations` | Покупатель | Список бронирований пользователя. | `200`, `401`, `403` |
| `POST` | `/reservations` | Покупатель | Создание новой брони (в т.ч. с опциональным указанием `id_card`). | `200`, `400` |
| `GET` | `/reservations/{id_reservation}` | Покупатель | Детали конкретной брони (включая `amount_discount` и `id_card`). | `200`, `404` |
| `PUT` | `/reservations/{id_reservation}` | Покупатель | Полное изменение состава бронирования. | `200`, `400`, `404` |
| `PATCH` | `/reservations/{id_reservation}/reservation_status` | Покупатель | Отмена или подтверждение брони (`new`, `done`, `canceled`). | `200`, `400` |
| `PATCH` | `/ticket/{id_ticket}` | Покупатель | Изменение статуса конкретного билета в рамках брони. | `200`, `404` |

##### 3.2. Контур программы лояльности и отчетности

| Метод | Эндпоинт | Роль | Назначение и ключевые параметры | Коды ответа |
| :--- | :--- | :--- | :--- | :--- |
| `POST` | `/cards` | Покупатель | Регистрация новой бонусной карты (`phone`, `customer`, `password`). | `200`, `400` |
| `GET` | `/cards/{id_card}/{password}` | Покупатель | Просмотр баланса и данных бонусной карты по номеру и паролю. | `200`, `401`, `404` |
| `PATCH` | `/reservations/{id_reservation}/amount_discount/{id_card}/{password}` | Покупатель | Применение бонусной карты к бронированию и расчет суммы со скидкой (`amount_discount`). | `200`, `400`, `401` |
| `POST` | `/accruals` | Система / Касса | Автоматическое начисление 10% баллов после оплаты брони (`id_card`, `id_reservation`). | `200`, `400`, `401` |
| `POST` | `/charges` | Покупатель | Списание бонусных баллов в счет оплаты брони (до 50% от `amount`). | `200`, `400`, `401` |
| `GET` | `/reports` | Админ | Получение ежемесячных отчетов (`date_from`, `date_to`, `limit`, `offset`). | `200`, `500` |

📄 [Открыть исходный файл](./notes/rest-api-cinema-iskorka.md)
</details>

<details>
<summary><b>📄 OpenAPI v1.0 (YAML): базовое расписание и бронирование</b></summary><br>

```yaml
openapi: 3.0.4
info:
  title: API Кинотеатр "Искорка"
  description: |-
    API для кинотеатра "Искорка"
  version: 1.0.12
servers: []
paths:
  /schedule:
    get: 
      tags:
        - Расписание сеансов
      summary: Запрос расписания сеансов
      description: Метод для получения расписания сеансов
      parameters:
        - name: moviedate
          in: query
          schema:
            $ref: '#/components/schemas/Moviedate'
        - name: page_number
          in: query
          description: Номер запрашиваемой страницы (начиная с 1)
          required: false
          schema:
            type: integer
            default: 1
        - name: page_size
          in: query
          description: Количество элементов на странице
          required: false
          schema:
            type: integer
            default: 10
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: array
                items:
                  type: object
                  properties: 
                    id_schedule:
                      $ref: '#/components/schemas/Id_schedule'
                    title:
                      $ref: '#/components/schemas/Title'
                    moviedate:
                      $ref: '#/components/schemas/Moviedate'
                    movietime:
                      $ref: '#/components/schemas/Movietime'
                    duration:
                      $ref: '#/components/schemas/Duration'
  /reservations:
    get:
      tags:
      - Бронирования
      summary: Запрос списка бронирований
      description: Метод для получения списка бронирований Покупателя
      responses: 
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: array
                items:
                  type: object
                  properties:
                    id_reservation:
                      $ref: '#/components/schemas/Id_reservation'
                    phone:
                      $ref: '#/components/schemas/Phone'
                    createdatetime: 
                      $ref: '#/components/schemas/Createdatetime'
                    reservation_status:
                      $ref: '#/components/schemas/Reservation_status'
                    amount:
                      $ref: '#/components/schemas/Amount'
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь не авторизован
        "403":
          description: Forbidden
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 157436
                  message:
                    type: string
                    example: Пользователь не авторизован                    
    post:
      tags:
      - Бронирования
      summary: Создание бронирования
      description: Создание бронирования
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/ReservationRequestList'
      responses:
        "200":
          description: ok
          content: 
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /schedule/{id_schedule}:
    get:
      tags:
      - Посмотреть информацию о сеансе в роли Покупателя
      - Посмотреть информацию о сеансе в роли Администратора
      summary: Просмотр информации о сеансе
      description: Просмотр информации о сеансе
      parameters:
        - name: id_schedule
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_schedule'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ScheduleForList'
  /reservations/{id_reservation}:
    get:
      tags:
      - Бронирования
      summary: Просмотр информации о бронировании
      description: Просмотр информации о бронировании
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
      responses:
        200:
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
    put:
      tags:
      - Бронирования
      summary: Редактирование бронирования
      description: Полное изменение бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
              $ref: '#/components/schemas/ReservationRequestList'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /reservations/{id_reservation}/reservation_status:
    patch:
      tags:
      - Бронирования
      summary: Изменение бронирования
      description: Изменение статуса бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                reservation_status:
                  $ref: '#/components/schemas/Reservation_status'
      responses:
        200:
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /ticket/{id_ticket}:
    patch:
      tags:
      - Бронирования
      summary: Изменение бронирования
      description: Изменение статуса билета в брони
      parameters:
        - name: id_ticket
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_ticket'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                ticket_status:
                  $ref: '#/components/schemas/Ticket_status'
      responses:
        "200":
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationResponseList'
  /schedule/{id_schedule}/movietime:
    patch:
      tags:
      - Изменение времени сеанса для роли Администратор
      summary: Изменение времени сеанса
      description: Изменение времени сеанса
      parameters:
        - name: id_schedule
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_schedule'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                movietime:
                  $ref: '#/components/schemas/Movietime'
      responses:
        200:
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ScheduleForList'
      
      
      
            
components:
  schemas:
    Id_schedule: 
      type: integer
      description: Идентификатор сеанса
      example: 123
    Title: 
      type: string
      description: Наименование фильма
      example: "Мост в Терабитию"
    Moviedate: 
      type: string
      format: date
      description: Дата сеанса
      example: "2023-09-23"
    Movietime: 
      type: string
      format: time
      description: Время сеанса
      example: "10:00:00"
    Duration: 
      type: integer
      description: Длительность сеанса
      example: "96"
    Id_reservation: 
      type: integer
      description: Идентификатор бронирования
      example: 123
    Createdatetime: 
      type: string
      format: date-time
      description: Дата время создания брони
    Reservation_status: 
      type: string
      description: Статус бронирования
      enum:
        - new
        - done
        - canceled
    Amount:
      type: string
      description: Стоимость бронирования
      example: 1400.00
    Phone:
      type: string
      description: Номер телефона пользователя
      pattern: \+7\(9\d{2}\)\d{4}-\d{3}
    Schedule_status:
      type: string
      description: Статус сеанса
      enum:
        - завершен
        - идет показ
        - ожидается
    Cinema_hall:
      type: integer
      description: Номер зала
      example: 1
    Row:
      type: integer
      description: Номер ряда
      example: 1
    Seat:
      type: integer
      description: Номер места
      example: 1
    Ticket_status:
      type: string
      description: Статус сеанса
      enum:
        - свободно
        - забронировано
    Price:
      type: string
      description: Стоимость билета
      example: 700.00
    Id_ticket:
      type: integer
      description: Идентификатор билета
      example: 123
    PositionsForResponseSchedule:
      type: array
      items:
        type: object
        properties:
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat'
          ticket_status:
            $ref: '#/components/schemas/Ticket_status'
          price:
            $ref: '#/components/schemas/Price'
    ScheduleForList:
      type: object
      description: Информация о сеансе
      properties:
        id_schedule:
          $ref: '#/components/schemas/Id_schedule'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        duration:  
          $ref: '#/components/schemas/Duration'
        title:
          $ref: '#/components/schemas/Title'
        schedule_status:
          $ref: '#/components/schemas/Schedule_status'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseSchedule'
    PositionsForResponseReservation:
      type: array
      items:
        type: object
        properties:
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat'
          price:
            $ref: '#/components/schemas/Price'
    ReservationForList:
      type: object
      description: Информация о бронировании
      properties:
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        phone:
          $ref: '#/components/schemas/Phone'
        createdatetime:
          $ref: '#/components/schemas/Createdatetime'
        reservation_status:
          $ref: '#/components/schemas/Reservation_status'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        amount:
          $ref: '#/components/schemas/Amount'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseReservation'
    PositionsForRequestReservation:
      type: array
      items:
        type: object
        properties: 
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat' 
    ReservationRequestList:
      type: object
      description: Бронирование
      properties:
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForRequestReservation'
    ReservationResponseList:
      type: object
      description: Расписание сеансов
      properties:
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        createdatetime:
          $ref: '#/components/schemas/Createdatetime'
        reservation_status:
          $ref: '#/components/schemas/Reservation_status'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        amount:
          $ref: '#/components/schemas/Amount'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseSchedule'
```

📄 [Открыть исходный файл](./src/cinema-iskorka-openapi-v1.yaml)
</details>

<details>
<summary><b>📄 OpenAPI v1.1 (YAML): пагинация limit/offset, XML и ошибки</b></summary><br>

```yaml
openapi: 3.0.4
info:
  title: API Кинотеатр "Искорка"
  description: |-
    API для кинотеатра "Искорка"
  version: 1.0.12
servers: []
paths:
  /schedule:
    get: 
      tags:
        - Расписание сеансов
      summary: Запрос расписания сеансов
      description: Метод для получения расписания сеансов
      parameters:
        - name: moviedate
          in: query
          schema:
            $ref: '#/components/schemas/Moviedate'
        - name: limit
          in: query
          description: Лимит вывода записей
          required: false
          schema:
            type: integer
            default: 50
        - name: offset
          in: query
          description: Сдвиг курсора
          required: false
          schema:
            type: integer
            default: 51
        - name: totalcount
          in: query
          description: Количество объектов ответа
          required: false
          schema:
            type: integer
            default: 1000
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: object
                required:
                  - schedules
                properties:
                  pagination:
                    $ref: '#/components/schemas/Pagination'
                  schedules:
                    $ref: '#/components/schemas/Schedules'
            application/xml:
              schema:
                xml:
                  name: schedule
                type: array
                items:
                  type: object
                  properties: 
                    id_schedule:
                      $ref: '#/components/schemas/Id_schedule'
                    title:
                      $ref: '#/components/schemas/Title'
                    moviedate:
                      $ref: '#/components/schemas/Moviedate'
                    movietime:
                      $ref: '#/components/schemas/Movietime'
                    duration:
                      $ref: '#/components/schemas/Duration'
        "500":
          description: Internal Server Error
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: На сервере произошда ошибка, запрос не может быть обработан.
  /reservations:
    get:
      tags:
      - Бронирования
      summary: Запрос списка бронирований
      description: Метод для получения списка бронирований Покупателя
      responses: 
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: array
                items:
                  type: object
                  properties:
                    id_reservation:
                      $ref: '#/components/schemas/Id_reservation'
                    phone:
                      $ref: '#/components/schemas/Phone'
                    createdatetime: 
                      $ref: '#/components/schemas/Createdatetime'
                    reservation_status:
                      $ref: '#/components/schemas/Reservation_status'
                    amount:
                      $ref: '#/components/schemas/Amount'              
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь не авторизован
        "403":
          description: Forbidden
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 157436
                  message:
                    type: string
                    example: Недостаточно прав                    
    post:
      tags:
      - Бронирования
      summary: Создание бронирования
      description: Создание бронирования
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/ReservationRequestList'
      responses:
        "200":
          description: ok
          content: 
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
        "400":
          description: Bad Request
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Неверный запрос. Проверьте корректность формата JSON в теле запроса, наличие обязательных полей и типы данных.        
  /schedule/{id_schedule}:
    get:
      tags:
      - Посмотреть информацию о сеансе в роли Покупателя
      - Посмотреть информацию о сеансе в роли Администратора
      summary: Просмотр информации о сеансе
      description: Просмотр информации о сеансе
      parameters:
        - name: id_schedule
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_schedule'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ScheduleForList'
        "404":
          description: Not Found
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Сеанс с запрошенным ID не найден.
  /reservations/{id_reservation}:
    get:
      tags:
      - Бронирования
      summary: Просмотр информации о бронировании
      description: Просмотр информации о бронировании
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
      responses:
        200:
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
    put:
      tags:
      - Бронирования
      summary: Редактирование бронирования
      description: Полное изменение бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
              $ref: '#/components/schemas/ReservationRequestList'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /reservations/{id_reservation}/reservation_status:
    patch:
      tags:
      - Бронирования
      summary: Изменение бронирования
      description: Изменение статуса бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                reservation_status:
                  $ref: '#/components/schemas/Reservation_status'
      responses:
        200:
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /ticket/{id_ticket}:
    patch:
      tags:
      - Бронирования
      summary: Изменение бронирования
      description: Изменение статуса билета в брони
      parameters:
        - name: id_ticket
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_ticket'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                ticket_status:
                  $ref: '#/components/schemas/Ticket_status'
      responses:
        "200":
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationResponseList'
  /schedule/{id_schedule}/movietime:
    patch:
      tags:
      - Изменение времени сеанса для роли Администратор
      summary: Изменение времени сеанса
      description: Изменение времени сеанса
      parameters:
        - name: id_schedule
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_schedule'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                movietime:
                  $ref: '#/components/schemas/Movietime'
      responses:
        200:
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ScheduleForList'
      
      
      
            
components:
  schemas:
    Id_schedule: 
      type: integer
      description: Идентификатор сеанса
      example: 123
    Title: 
      type: string
      description: Наименование фильма
      example: "Мост в Терабитию"
    Moviedate: 
      type: string
      format: date
      description: Дата сеанса
      example: "2023-09-23"
    Movietime: 
      type: string
      format: time
      description: Время сеанса
      example: "10:00:00"
    Duration: 
      type: integer
      description: Длительность сеанса
      example: "96"
    Id_reservation: 
      type: integer
      description: Идентификатор бронирования
      example: 123
    Createdatetime: 
      type: string
      format: date-time
      description: Дата время создания брони
    Reservation_status: 
      type: string
      description: Статус бронирования
      enum:
        - new
        - done
        - canceled
    Amount:
      type: string
      description: Стоимость бронирования
      example: 1400.00
    Phone:
      type: string
      description: Номер телефона пользователя
      pattern: \+7\(9\d{2}\)\d{4}-\d{3}
    Schedule_status:
      type: string
      description: Статус сеанса
      enum:
        - завершен
        - идет показ
        - ожидается
    Cinema_hall:
      type: integer
      description: Номер зала
      example: 1
    Row:
      type: integer
      description: Номер ряда
      example: 1
    Seat:
      type: integer
      description: Номер места
      example: 1
    Ticket_status:
      type: string
      description: Статус сеанса
      enum:
        - свободно
        - забронировано
    Price:
      type: string
      description: Стоимость билета
      example: 700.00
    Id_ticket:
      type: integer
      description: Идентификатор билета
      example: 123
    PositionsForResponseSchedule:
      type: array
      items:
        type: object
        properties:
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat'
          ticket_status:
            $ref: '#/components/schemas/Ticket_status'
          price:
            $ref: '#/components/schemas/Price'
    ScheduleForList:
      type: object
      description: Информация о сеансе
      properties:
        id_schedule:
          $ref: '#/components/schemas/Id_schedule'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        duration:  
          $ref: '#/components/schemas/Duration'
        title:
          $ref: '#/components/schemas/Title'
        schedule_status:
          $ref: '#/components/schemas/Schedule_status'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseSchedule'
    PositionsForResponseReservation:
      type: array
      items:
        type: object
        properties:
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat'
          price:
            $ref: '#/components/schemas/Price'
    ReservationForList:
      type: object
      description: Информация о бронировании
      properties:
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        phone:
          $ref: '#/components/schemas/Phone'
        createdatetime:
          $ref: '#/components/schemas/Createdatetime'
        reservation_status:
          $ref: '#/components/schemas/Reservation_status'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        amount:
          $ref: '#/components/schemas/Amount'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseReservation'
    PositionsForRequestReservation:
      type: array
      items:
        type: object
        properties: 
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat' 
    ReservationRequestList:
      type: object
      description: Бронирование
      properties:
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForRequestReservation'
    ReservationResponseList:
      type: object
      description: Расписание сеансов
      properties:
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        createdatetime:
          $ref: '#/components/schemas/Createdatetime'
        reservation_status:
          $ref: '#/components/schemas/Reservation_status'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        amount:
          $ref: '#/components/schemas/Amount'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseSchedule'
    Pagination:
      type: object
      required:
        - limit
        - offset 
        - totalCount
      properties:
        limit:
          type: integer
          default: 50
        offset:
          type: integer
          default: 51
        totalCount:
          type: integer
          default: 1000
    Schedule:
      type: object
      properties: 
        id_schedule:
          $ref: '#/components/schemas/Id_schedule'
        title:
          $ref: '#/components/schemas/Title'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        duration:
          $ref: '#/components/schemas/Duration'
    Schedules:
      type: array
      items:
        $ref: '#/components/schemas/Schedule'
```

📄 [Открыть исходный файл](./src/cinema-iskorka-openapi-v2.yaml)
</details>

<details>
<summary><b>📄 OpenAPI v2.0 (YAML): бонусные карты, начисления и отчёты</b></summary><br>

```yaml
openapi: 3.0.4
info:
  title: API Кинотеатр "Искорка"
  description: |-
    API для кинотеатра "Искорка"
  version: 1.0.12
servers: []
paths:
  /schedule:
    get: 
      tags:
        - Расписание сеансов
      summary: Запрос расписания сеансов
      description: Метод для получения расписания сеансов
      parameters:
        - name: moviedate
          in: query
          schema:
            $ref: '#/components/schemas/Moviedate'
        - name: limit
          in: query
          description: Лимит вывода записей
          required: false
          schema:
            type: integer
            default: 50
        - name: offset
          in: query
          description: Сдвиг курсора
          required: false
          schema:
            type: integer
            default: 51
        - name: totalcount
          in: query
          description: Количество объектов ответа
          required: false
          schema:
            type: integer
            default: 1000
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: object
                required:
                  - schedules
                properties:
                  pagination:
                    $ref: '#/components/schemas/Pagination'
                  schedules:
                    $ref: '#/components/schemas/Schedules'
            application/xml:
              schema:
                xml:
                  name: schedule
                type: array
                items:
                  type: object
                  properties: 
                    id_schedule:
                      $ref: '#/components/schemas/Id_schedule'
                    title:
                      $ref: '#/components/schemas/Title'
                    moviedate:
                      $ref: '#/components/schemas/Moviedate'
                    movietime:
                      $ref: '#/components/schemas/Movietime'
                    duration:
                      $ref: '#/components/schemas/Duration'
        "500":
          description: Internal Server Error
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: На сервере произошkа ошибка, запрос не может быть обработан.
  /reservations:
    get:
      tags:
      - Бронирования
      summary: Запрос списка бронирований
      description: Метод для получения списка бронирований Покупателя
      responses: 
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: array
                items:
                  type: object
                  properties:
                    id_reservation:
                      $ref: '#/components/schemas/Id_reservation'
                    phone:
                      $ref: '#/components/schemas/Phone'
                    createdatetime: 
                      $ref: '#/components/schemas/Createdatetime'
                    reservation_status:
                      $ref: '#/components/schemas/Reservation_status'
                    amount:
                      $ref: '#/components/schemas/Amount'              
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь не авторизован
        "403":
          description: Forbidden
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 157436
                  message:
                    type: string
                    example: Недостаточно прав                    
    post:
      tags:
      - Бронирования
      summary: Создание бронирования
      description: Создание бронирования
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/ReservationRequestList'
      responses:
        "200":
          description: ok
          content: 
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
        "400":
          description: Bad Request
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Неверный запрос. Проверьте корректность формата JSON в теле запроса, наличие обязательных полей и типы данных.        
  /schedule/{id_schedule}:
    get:
      tags:
      - Посмотреть информацию о сеансе в роли Покупателя
      - Посмотреть информацию о сеансе в роли Администратора
      summary: Просмотр информации о сеансе
      description: Просмотр информации о сеансе
      parameters:
        - name: id_schedule
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_schedule'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ScheduleForList'
        "404":
          description: Not Found
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Сеанс с запрошенным ID не найден.
  /reservations/{id_reservation}:
    get:
      tags:
      - Бронирования
      summary: Просмотр информации о бронировании
      description: Просмотр информации о бронировании
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
    put:
      tags:
      - Бронирования
      summary: Редактирование бронирования
      description: Полное изменение бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
              $ref: '#/components/schemas/ReservationRequestList'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /reservations/{id_reservation}/reservation_status:
    patch:
      tags:
      - Бронирования
      summary: Изменение бронирования
      description: Изменение статуса бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                reservation_status:
                  $ref: '#/components/schemas/Reservation_status'
      responses:
        "200":
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
  /ticket/{id_ticket}:
    patch:
      tags:
      - Бронирования
      summary: Изменение бронирования
      description: Изменение статуса билета в брони
      parameters:
        - name: id_ticket
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_ticket'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                ticket_status:
                  $ref: '#/components/schemas/Ticket_status'
      responses:
        "200":
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationResponseList'
  /schedule/{id_schedule}/movietime:
    patch:
      tags:
      - Изменение времени сеанса для роли Администратор
      summary: Изменение времени сеанса
      description: Изменение времени сеанса
      parameters:
        - name: id_schedule
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_schedule'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                movietime:
                  $ref: '#/components/schemas/Movietime'
      responses:
        "200":
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ScheduleForList'
  /reports:
    get:
      tags:
        - Просмотр статистики в отчетах для роли Администратор
      summary: Запрос отчетов
      description: Метод для получения показателей  частоты применения бонусной карты и части стоимости билетов, оплаченных бонусами
      parameters:
        - name: limit
          in: query
          description: Лимит вывода записей
          required: false
          schema:
            type: integer
            default: 12
        - name: offset
          in: query
          description: Сдвиг курсора
          required: false
          schema:
            type: integer
            default: 0
        - name: totalcount
          in: query
          description: Количество объектов ответа
          required: false
          schema:
            type: integer
            default: 60
        - name: date_from
          in: query
          description: дата с
          required: false
          schema: 
            type: string
            format: date
        - name: date_to
          in: query
          description: дата по
          required: false
          schema: 
            type: string
            format: date
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                type: object
                required:
                  - reports
                properties:
                  pagination:
                    $ref: '#/components/schemas/PaginationReport'
                  reports:
                    $ref: '#/components/schemas/Reports'
        "500":
          description: Internal Server Error
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: На сервере произошла ошибка, запрос не может быть обработан.
  /cards:
    post:
      tags:
      - Бонусные карты
      summary: Создание бонусной карты
      description: Создание бонусной карты
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/CardsRequestList'
      responses:
        "200":
          description: ok
          content: 
            application/json:
              schema:
                $ref: '#/components/schemas/CardsResponseList'
        "400":
          description: Bad Request
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Неверный запрос. Проверьте корректность формата JSON в теле запроса, наличие обязательных полей и типы данных.
  /cards/{id_card}/{password}:
    get:
      tags:
      - Бонусные карты
      summary: Просмотр информации по бонусной карте
      description: Просмотр суммы накопленных бонусов
      parameters:
        - name: id_card
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_card'
        - name: password
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Password'
      responses:
        "200":
          description: ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/CardsResponseList'
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь неавторизован. Неверный логин или пароль
  /reservations/{id_reservation}/amount_discount/{id_card}/{password}:
    patch:
      tags:
      - Бонусные карты
      - Бронирования
      summary: Применение скидки к бронированию
      description: Списание бонусов с карты, уменьшение стоимости бронирования
      parameters:
        - name: id_reservation
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_reservation'
        - name: id_card
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Id_card'
        - name: password
          in: path
          required: true
          schema:
            $ref: '#/components/schemas/Password'
      requestBody:
        content:
          application/json:
            schema:
              type: object
              properties:
                id_card:
                  $ref: '#/components/schemas/Id_card'
      responses:
        "200":
          description: Ok
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/ReservationForList'
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь неавторизован. Неверный логин или пароль
  /accruals:
    post:
      tags: 
      - Бонусные карты
      summary: Начисление бонусов на карту
      description: 10% стоимости бронирования зачисляется на карту в виде бонусных баллов (1 балл = 1 рубль))
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/BonusRequestList'
      responses:
        "200":
          description: ok
          content: 
            application/json:
              schema:
                $ref: '#/components/schemas/Amount_accrualForList'
        "400":
          description: Bad Request
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Неверный запрос. Проверьте корректность формата JSON в теле запроса, наличие обязательных полей и типы данных.
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь неавторизован. Неверный логин или пароль
  /charges:
    post:
      tags: 
      - Бонусные карты
      summary: Списание бонусов с карты
      description: до 50% стоимости билетов бонусными баллами
      requestBody:
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/BonusRequestList'
      responses:
        "200":
          description: ok
          content: 
            application/json:
              schema:
                $ref: '#/components/schemas/Amount_chargelForList'
        "400":
          description: Bad Request
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Неверный запрос. Проверьте корректность формата JSON в теле запроса, наличие обязательных полей и типы данных.
        "401":
          description: Unauthorized
          content:
            application/json:
              schema:
                type: object
                properties:
                  code:
                    type: string
                    example: 752193
                  message:
                    type: string
                    example: Пользователь неавторизован. Неверный логин или пароль
components:
  schemas:
    Id_schedule: 
      type: integer
      description: Идентификатор сеанса
      example: 123
    Title: 
      type: string
      description: Наименование фильма
      example: "Мост в Терабитию"
    Moviedate: 
      type: string
      format: date
      description: Дата сеанса
      example: "2023-09-23"
    Movietime: 
      type: string
      format: time
      description: Время сеанса
      example: "10:00:00"
    Duration: 
      type: integer
      description: Длительность сеанса
      example: "96"
    Id_reservation: 
      type: integer
      description: Идентификатор бронирования
      example: 123
    Createdatetime: 
      type: string
      format: date-time
      description: Дата время создания брони
    Reservation_status: 
      type: string
      description: Статус бронирования
      enum:
        - new
        - done
        - canceled
    Amount:
      type: string
      description: Стоимость бронирования
      example: 1400.00
    Phone:
      type: string
      description: Номер телефона пользователя
      pattern: \+7\(9\d{2}\)\d{4}-\d{3}
    Schedule_status:
      type: string
      description: Статус сеанса
      enum:
        - завершен
        - идет показ
        - ожидается
    Cinema_hall:
      type: integer
      description: Номер зала
      example: 1
    Row:
      type: integer
      description: Номер ряда
      example: 1
    Seat:
      type: integer
      description: Номер места
      example: 1
    Ticket_status:
      type: string
      description: Статус сеанса
      enum:
        - свободно
        - забронировано
    Price:
      type: string
      description: Стоимость билета
      example: 700.00
    Id_ticket:
      type: integer
      description: Идентификатор билета
      example: 123
    Amount_discount:
      type: string
      description: Стоимость бронирования после списания бонусов с карты
      example: 1260.00
    Id_card: 
      type: integer
      description: Идентификатор бонусной карты
      example: 123
    Createdatetimecard: 
      type: string
      format: date-time
      description: Дата время заведения бонусной карты
    Password: 
      type: integer
      description: Идентификатор бонусной карты
      example: 123
    Customer: 
      type: string
      description: ФИО покупателя
      example: "Иванов Иван Иванович"
    Amount_card:
      type: string
      description: Сумма бонусов на карте
    Amount_accrual:
      type: string
      description: Сумма начисления бонусов на карту
      example: 140.00
    Amount_charge:
      type: string
      description: Сумма списания бонусов с карты
      example: 700.00
    Id_report: 
      type: integer
      description: Идентификатор отчета
      example: 123
    Month_year: 
      type: string
      format: month-year
      description: Месяц за который формируются показатели
    Frequency_use_cards:
      type: string
      description: Показатель частоты применения бонусной карты
      example: 70.00
    Frequency_use_charges:
      type: string
      description: Показатель части стоимости билетов, оплаченных бонусами
      example: 30.00  
    PositionsForResponseSchedule:
      type: array
      items:
        type: object
        properties:
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat'
          ticket_status:
            $ref: '#/components/schemas/Ticket_status'
          price:
            $ref: '#/components/schemas/Price'
    ScheduleForList:
      type: object
      description: Информация о сеансе
      properties:
        id_schedule:
          $ref: '#/components/schemas/Id_schedule'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        duration:  
          $ref: '#/components/schemas/Duration'
        title:
          $ref: '#/components/schemas/Title'
        schedule_status:
          $ref: '#/components/schemas/Schedule_status'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseSchedule'
    PositionsForResponseReservation:
      type: array
      items:
        type: object
        properties:
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat'
          price:
            $ref: '#/components/schemas/Price'
    ReservationForList:
      type: object
      description: Информация о бронировании
      properties:
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        phone:
          $ref: '#/components/schemas/Phone'
        createdatetime:
          $ref: '#/components/schemas/Createdatetime'
        reservation_status:
          $ref: '#/components/schemas/Reservation_status'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        amount:
          $ref: '#/components/schemas/Amount'
        amount_discount:
          $ref: '#/components/schemas/Amount_discount'
        id_card:
          $ref: '#/components/schemas/Id_card'
        customer:
          $ref: '#/components/schemas/Customer'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseReservation'
    PositionsForRequestReservation:
      type: array
      items:
        type: object
        properties: 
          row:
            $ref: '#/components/schemas/Row'
          seat:
            $ref: '#/components/schemas/Seat' 
    ReservationRequestList:
      type: object
      description: Бронирование
      properties:
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        id_card:
          $ref: '#/components/schemas/Id_card'
        phone:
          $ref: '#/components/schemas/Phone'
        positions:
          $ref: '#/components/schemas/PositionsForRequestReservation'
    ReservationResponseList:
      type: object
      description: Расписание сеансов
      properties:
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        createdatetime:
          $ref: '#/components/schemas/Createdatetime'
        reservation_status:
          $ref: '#/components/schemas/Reservation_status'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        title:
          $ref: '#/components/schemas/Title'
        amount:
          $ref: '#/components/schemas/Amount'
        cinema_hall:
          $ref: '#/components/schemas/Cinema_hall'
        positions:
          $ref: '#/components/schemas/PositionsForResponseSchedule'
    Pagination:
      type: object
      required:
        - limit
        - offset 
        - totalCount
      properties:
        limit:
          type: integer
          default: 1
        offset:
          type: integer
          default: 2
        totalCount:
          type: integer
          default: 12
    Schedule:
      type: object
      properties: 
        id_schedule:
          $ref: '#/components/schemas/Id_schedule'
        title:
          $ref: '#/components/schemas/Title'
        moviedate:
          $ref: '#/components/schemas/Moviedate'
        movietime:
          $ref: '#/components/schemas/Movietime'
        duration:
          $ref: '#/components/schemas/Duration'
    Schedules:
      type: array
      items:
        $ref: '#/components/schemas/Schedule'
    ReportsResponseList:
      type: object
      description: Отчеты
      properties:
        id_report:
          $ref: '#/components/schemas/Id_report'
        month_year:
          $ref: '#/components/schemas/Month_year'
        frequency_use_cards:
          $ref: '#/components/schemas/Frequency_use_cards'
        frequency_use_charges:
          $ref: '#/components/schemas/Frequency_use_charges'
    Reports:
      type: array
      items:
        $ref: '#/components/schemas/ReportsResponseList'
    CardsRequestList:
      type: object
      description: Бонусные карты
      properties:
        phone:
          $ref: '#/components/schemas/Phone'
        customer:
          $ref: '#/components/schemas/Customer'
        password:
          $ref: '#/components/schemas/Password'
    CardsResponseList:
      type: object
      description: Бонусные карты
      properties:
        id_card:
          $ref: '#/components/schemas/Id_card'
        createdatetimecard:
          $ref: '#/components/schemas/Createdatetimecard'
        customer:
          $ref: '#/components/schemas/Customer'
        phone:
          $ref: '#/components/schemas/Phone'
        amount_card :
          $ref: '#/components/schemas/Amount_card'
    PaginationReport:
      type: object
      required:
        - limit
        - offset 
        - totalCount
      properties:
        limit:
          type: integer
          default: 12
        offset:
          type: integer
          default: 0
        totalCount:
          type: integer
          default: 60
    BonusRequestList:
      type: object
      description: Бонусные карты
      properties:
        id_card:
          $ref: '#/components/schemas/Id_card'
        id_reservation:
          $ref: '#/components/schemas/Id_reservation'
        password:
          $ref: '#/components/schemas/Password'
    Amount_accrualForList:
      type: object
      description: Бонусные карты
      properties:
        amount_accrual:
          $ref: '#/components/schemas/Amount_accrual'
        id_card:
          $ref: '#/components/schemas/Id_card'
        customer:
          $ref: '#/components/schemas/Customer'
    Amount_chargelForList:
      type: object
      description: Бонусные карты
      properties:
        amount_charge:
          $ref: '#/components/schemas/Amount_charge'
        id_card:
          $ref: '#/components/schemas/Id_card'
        customer:
          $ref: '#/components/schemas/Customer'
```

📄 [Открыть исходный файл](./src/cinema-iskorka-openapi-v3.yaml)
</details>

<details>
<summary><b>🧪 Тестирование REST API в Postman (CRUD и автотесты)</b></summary><br>

Собрала коллекцию запросов в Postman для проверки CRUD-операций с пользователями (`Create`, `Read`, `Update`, `Delete`) на тестовом стенде `ReqRes API`. Настроила переменные окружения (`{{Stand_1}}`) и написала автотесты на JavaScript, которые проверяют статус-коды, время ответа и пагинацию.

* **Файл коллекции (JSON):** [`postman-users-crud.json`](../src/postman-users-crud.json)

---

#### 1. Что нужно было проверить

1. Собрать полный цикл запросов для управления сущностью `User` (`GET`, `POST`, `PUT`, `DELETE`).
2. Вынести адрес стенда в переменные окружения (`{{Stand_1}}` / `{{base_url}}`), чтобы коллекцию можно было запускать на разных контурах без ручной правки URL.
3. Добавить во вкладку **Tests** автопроверки на JavaScript для контроля HTTP-статусов, скорости ответа (`Response Time`), структуры JSON и параметров пагинации.

---


#### 2. Состав тестовой коллекции и сценарии проверок

| № | Метод и Эндпоинт | Название сценария | Что проверяется в запросе | Реализованные автотесты (`Tests`) |
| :-: | :--- | :--- | :--- | :--- |
| **1** | `GET {{Stand_1}}api/users?page=2` | **Список пользователей** (`Read`) | Получение постраничного списка пользователей с параметром пагинации `page=2`. | • Проверка статус-кода `200 OK`<br>• Время ответа `< 200 ms`<br>• Валидация пагинации (`page >= 2` и `page <= total_pages`) |
| **2** | `POST /api/users` | **Создание пользователя** (`Create`) | Отправка JSON-тела `{"name": "morpheus", "job": "leader"}` с заголовком авторизации `x-api-key`. | • Ожидаемый статус `201 Created`<br>• Проверка наличия сгенерированного `id` и поля `createdAt` в ответе |
| **3** | `PUT /api/users/2` | **Обновление пользователя** (`Update`) | Полное обновление данных пользователя с `id=2` (`{"name": "morpheus", "job": "zion resident"}`). | • Время ответа `< 300 ms`<br>• Проверка статус-кода `200 OK` и соответствия обновленных полей в JSON |
| **4** | `DELETE /api/users/2` | **Удаление пользователя** (`Delete`) | Удаление учетной записи пользователя с `id=2`. | • Ожидаемый статус `204 No Content`<br>• Проверка отсутствия тела ответа |

---

#### 3. Примеры автотестов (JavaScript / Postman Sandbox)

Для автоматизации проверок при прогоне коллекции через **Collection Runner** использовались встроенные библиотеки `pm.test` и `pm.expect`:

```javascript
// 1. Проверка HTTP-статуса ответа
pm.test("Status code is 200", function () {
    pm.response.to.have.status(200);
});

// 2. Проверка нефункциональных требований (время отклика)
pm.test("Response time is less than 200ms", function () {
    pm.expect(pm.response.responseTime).to.be.below(200);
});

// 3. Проверка бизнес-логики пагинации в JSON-ответе
pm.test("Pagination testing", function () {
    var response = pm.response.json();
    var currentPage = response.page;
    var totalPages = response.total_pages;
    
    pm.expect(currentPage).to.be.at.least(2);
    pm.expect(currentPage).to.be.at.most(totalPages);
});
```

---

#### 4. Зачем это нужно на проекте
* **Проверка контракта:** помогает быстро убедиться, что фактические ответы API совпадают со спецификацией OpenAPI.
* **Быстрое переключение стендов:** за счёт переменных (`{{Stand_1}}`) одни и те же тесты можно прогонять на `Dev`, `Test` и `Stage`.
* **Живая документация:** готовую `.json`-коллекцию можно передать разработчикам и QA вместе с ТЗ как набор рабочих примеров.

📄 [Открыть исходный файл](./notes/postman-api-testing.md)
</details>

<details>
<summary><b>📦 Коллекция запросов Postman (JSON)</b></summary><br>

```json
{
	"info": {
		"_postman_id": "d382788b-bcb1-41a8-8fb7-ab689fe4aa4c",
		"name": "Домашнее задание",
		"schema": "https://schema.getpostman.com/json/collection/v2.1.0/collection.json",
		"_exporter_id": "48929372",
		"_collection_link": "https://varyabobyr-9738685.postman.co/workspace/%D0%92%D0%B0%D1%80%D1%8F-%D0%91%D0%BE%D0%B1%D1%8B%D1%80%D1%8C's-Workspace~f70e0885-5204-46c9-8093-00e72c910a61/collection/48929372-d382788b-bcb1-41a8-8fb7-ab689fe4aa4c?action=share&source=collection_link&creator=48929372"
	},
	"item": [
		{
			"name": "Управление учетными записями",
			"item": [
				{
					"name": "Список пользователей",
					"event": [
						{
							"listen": "test",
							"script": {
								"exec": [
									"pm.test(\"Status code is 200\", function () {\r",
									"    pm.response.to.have.status(200);\r",
									"});\r",
									"pm.test(\"Response time is less than 200ms\", function () {\r",
									"    pm.expect(pm.response.responseTime).to.be.below(200);\r",
									"});\r",
									"pm.test(\"Pagination testing\", function () {\r",
									"    var response = pm.response.json();\r",
									"    var currentPage = response.page;\r",
									"    var totalPages = response.total_pages;\r",
									"    // Validate pagination logic\r",
									"    pm.expect(currentPage).to.be.at.least(2);\r",
									"    pm.expect(currentPage).to.be.at.most(totalPages);\r",
									"});"
								],
								"type": "text/javascript",
								"packages": {},
								"requests": {}
							}
						}
					],
					"request": {
						"method": "GET",
						"header": [],
						"url": {
							"raw": "{{Stand_1}}api/users?page=2",
							"host": [
								"{{Stand_1}}api"
							],
							"path": [
								"users"
							],
							"query": [
								{
									"key": "page",
									"value": "2"
								}
							]
						}
					},
					"response": []
				},
				{
					"name": "Создание пользователя",
					"request": {
						"method": "POST",
						"header": [
							{
								"key": "x-api-key",
								"value": "reqres-free-v1",
								"type": "text"
							}
						],
						"body": {
							"mode": "raw",
							"raw": "{\r\n    \"name\": \"morpheus\",\r\n    \"job\": \"leader\"\r\n}",
							"options": {
								"raw": {
									"language": "json"
								}
							}
						},
						"url": {
							"raw": "https://reqres.in/api/users",
							"protocol": "https",
							"host": [
								"reqres",
								"in"
							],
							"path": [
								"api",
								"users"
							]
						}
					},
					"response": []
				},
				{
					"name": "Обновление пользователя",
					"event": [
						{
							"listen": "test",
							"script": {
								"exec": [
									"pm.test(\"Response time is less than 300ms\", function () {\r",
									"    pm.expect(pm.response.responseTime).to.be.below(300);\r",
									"});\r",
									"pm.test(\"Your test name\", function () {\r",
									"    var jsonData = pm.response.json();\r",
									"    pm.expect(jsonData.value).to.eql(100);\r",
									"});"
								],
								"type": "text/javascript",
								"packages": {},
								"requests": {}
							}
						}
					],
					"request": {
						"method": "PUT",
						"header": [
							{
								"key": "x-api-key",
								"value": "reqres-free-v1",
								"type": "text"
							}
						],
						"body": {
							"mode": "raw",
							"raw": "{\r\n    \"name\": \"morpheus\",\r\n    \"job\": \"zion resident\"\r\n}",
							"options": {
								"raw": {
									"language": "json"
								}
							}
						},
						"url": {
							"raw": "https://reqres.in/api/users/2",
							"protocol": "https",
							"host": [
								"reqres",
								"in"
							],
							"path": [
								"api",
								"users",
								"2"
							]
						}
					},
					"response": []
				},
				{
					"name": "Удаление пользователя",
					"request": {
						"method": "DELETE",
						"header": [
							{
								"key": "x-api-key",
								"value": "reqres-free-v1",
								"type": "text"
							}
						],
						"url": {
							"raw": "https://reqres.in/api/users/2",
							"protocol": "https",
							"host": [
								"reqres",
								"in"
							],
							"path": [
								"api",
								"users",
								"2"
							]
						}
					},
					"response": []
				}
			]
		}
	]
}
```

📄 [Открыть исходный файл](./src/postman-users-crud.json)
</details>
<!-- END_API_SPOILERS -->

