# Шаблоны и шпаргалка по PlantUML

Собрала рабочие шаблоны PlantUML-кода и визуальные примеры для быстрого построения диаграмм вариантов использования (Use Case), активности (Activity) и последовательности (Sequence).

---

## Шаблон: Диаграмма вариантов использования (Use Case Diagram)

<details>
<summary><b>Посмотреть код PlantUML и пример диаграммы</b></summary>
<br>

```plantuml
@startuml
title "Шаблон: Диаграмма вариантов использования (Use Case Diagram)"

' Направление отрисовки слева направо (удобнее для больших схем)
left to right direction

' Действующие лица (Акторы)
actor "Гость (Неавторизованный)" as guest
actor "Пользователь" as user
actor "Администратор" as admin

' Наследование акторов (Пользователь умеет всё то же, что и Гость)
guest <|-- user

' Границы проектируемой системы
rectangle "Информационная система (Интернет-магазин)" {
  
  ' Базовые сценарии
  usecase "Просмотр каталога товаров" as UC_Catalog
  usecase "Регистрация в системе" as UC_Reg
  usecase "Авторизация" as UC_Auth
  
  ' Сценарии пользователя
  usecase "Оформление заказа" as UC_Order
  usecase "Онлайн-оплата" as UC_Pay
  usecase "Применение промокода" as UC_Promo
  
  ' Сценарии администратора
  usecase "Управление товарами" as UC_Manage
  
  ' Связи <<include>> (обязательное включение: без этого шаг невозможен)
  UC_Order ..> UC_Auth : <<include>>
  UC_Order ..> UC_Pay : <<include>>
  
  ' Связи <<extend>> (опциональное расширение при определенном условии)
  UC_Promo ..> UC_Order : <<extend>>
}

' Внешние системы (обычно располагаются справа)
actor "Платежный шлюз" as payment_sys <<System>>

' Ассоциации (связи акторов с прецедентами)
guest -- UC_Catalog
guest -- UC_Reg

user -- UC_Order

admin -- UC_Manage
admin -- UC_Auth

UC_Pay --> payment_sys

@enduml
```

<p align="left">
  <a href="./../img/puml-usecase-template.png" target="_blank">
    <img src="./../img/puml-usecase-template.png" alt="Шаблон Use Case диаграммы" width="80%">
  </a>
</p>

</details>

---

## Шаблон: Диаграмма активности (Activity Diagram)

<details>
<summary><b>Посмотреть код PlantUML и пример диаграммы</b></summary>
<br>

```plantuml
@startuml
title "Шаблон: Диаграмма активности (Activity Diagram)"

' Начало процесса
start

:Шаг 1: Получение входящих данных;

' Ветвление (выбор / развилка)
if (Условие проверки?) then (да / true)
  :Шаг 2а: Обработка успешного сценария;
  
  ' Подпроцесс (действие со значком вилки/трезубца или вызов другого процесса)
  :Подпроцесс: Валидация данных; <<procedure>>
else (нет / false)
  :Шаг 2б: Обработка исключения;
  :Отправка уведомления об ошибке;
  ' Окончание отдельного потока (круг с крестом)
  end
endif

' Распараллеливание процесса (fork / join)
fork
  :Параллельная ветка 1: Запись в БД;
fork again
  :Параллельная ветка 2: Отправка события в брокер;
end fork

' Цикл (повторение действий)
repeat
  :Проверка статуса выполнения;
repeat while (Статус не финальный?) is (да)
-> нет;

:Финальный шаг: Формирование ответа;

' Окончание всего процесса (мишень)
stop

@enduml
```

<p align="left">
  <a href="./../img/puml-activity-template.png" target="_blank">
    <img src="./../img/puml-activity-template.png" alt="Шаблон Activity диаграммы" width="80%">
  </a>
</p>

</details>

---

## Шаблон: Диаграмма последовательности (Sequence Diagram)

<details>
<summary><b>Шпаргалка по синтаксису и алгоритм построения</b></summary>
<br>

* **Начало и окончание процесса:**
  * `@startuml` ... `@enduml`
* **Элементы и алиасы:**
  * `actor "..." as ...`
  * `participant "..." as ...`
  * `database "..." as ...`
  * `queue "..." as ...`
* **Контур (группировка сервисов):**
  * `box "Название" #LightBlue` ... `end box`
* **Стрелки (запросы и ответы):**
  * `->` — синхронный запрос
  * `->>` — асинхронный запрос
  * `-->` — ответ
* **Линии активности (`activate` / `deactivate`):**
  Прописываются сразу после появления участника в сценарии (например, `user -> ui`), а закрываются в обратном порядке:
  ```plantuml
  activate user
  activate ui
  ...
  deactivate ui
  deactivate user
  ```
* **Цвета контуров и фреймов:** `#LightGreen`, `#Gold`, `#LightBlue`, `#LightCoral`, `#LightPink`, `#LightYellow`, `#LightGray`.
* **Фрейм ветвления (`alt` / `else`):**
  ```plantuml
  alt #LightBlue Авторизация успешна
    auth --> ui: данные прошли проверку
    ui --> user: авторизация пройдена
  else #LightPink Авторизация неуспешна
    auth --> ui: данные не прошли проверку
    deactivate auth
    ui --> user: авторизация не пройдена
    deactivate ui
    deactivate user
  end alt
  ```
* **Фрейм параллельных запросов (`par`):**
  ```plantuml
  par
    activate ctl
    ctl -> ctldb: select запрос на поиск товара
    activate ctldb
  else
    ctl -> ctldb: select запрос на поиск другого товара
  end par
  ```
* **Фрейм опционального действия (`opt`):**
  ```plantuml
  opt x = 5
    user -> ui: оформление заказа
    activate user
    activate ui
  end opt
  ```
* **Фрейм цикла (`loop`):**
  ```plantuml
  loop каждый день в 15:00
    ord -> orddb: insert запрос на создание объекта
    activate orddb
  end loop
  ```
* **Автонумерация шагов:** `autonumber 1` или `autonumber 1.1`

### Базовый алгоритм построения
1. Задать начало и окончание схемы (`@startuml` / `@enduml`).
2. Описать участников по слоям трёхзвенной архитектуры (UI → Сервер / API → БД) и задать им короткие алиасы.
3. При необходимости объединить участников в цветовые контуры (`box`).
4. Описать направление запросов и ответов между участниками.
5. Добавить линии активности (`activate` / `deactivate`).
6. Описать основной (успешный) и альтернативные сценарии (`alt` / `else`).
7. Включить автонумерацию (`autonumber 1.1`).

</details>

<details>
<summary><b>Посмотреть код PlantUML и пример диаграммы</b></summary>
<br>

```plantuml
@startuml
title "Название бизнес-процесса"
autonumber 1.1

' === УЧАСТНИКИ (Трехзвенная архитектура) ===
actor "Пользователь" as user

box "Internet" #LightBlue
  participant "User Interface" as ui
end box

box "Authorization Server" #LightYellow
  participant "authorization-api" as auth
end box

box "Server" #LightGreen
  participant "service-1-api" as api1
  participant "service-2-api" as api2
end box

box "Databases" #LightGray
  database "service_1_db" as db1
  database "service_2_db" as db2
end box

' === ОСНОВНОЙ СЦЕНАРИЙ ===
user -> ui : Инициация действия
activate user
activate ui

ui -> api1 : REST-запрос (GET/POST/PUT/DELETE)
activate api1

api1 -> db1 : SQL-запрос (SELECT/INSERT/UPDATE)
activate db1
db1 --> api1 : Результат запроса
deactivate db1

' --- Шпаргалка по фреймам ---

' 1. Ветвление (if / else)
alt Успешный сценарий
  api1 --> ui : 200 OK (JSON с данными)
  ui --> user : Отображение результата
else Ошибка валидации / бизнеса
  api1 --> ui : 400 Bad Request / 404 Not Found
  ui --> user : Сообщение об ошибке
end alt

' 2. Опциональное действие (if)
' opt Условие выполнения
'   api1 -> api2 : Внутренний вызов
'   activate api2
'   api2 --> api1 : Ответ
'   deactivate api2
' end opt

' 3. Параллельные запросы
' par
'   api1 -> api2 : Запрос 1
' else
'   api1 -> auth : Запрос 2
' end par

' 4. Цикл
' loop Условие повторения (например, каждые 5 минут)
'   api1 -> api2 : Запрос статуса
' end loop

deactivate api1
deactivate ui
deactivate user

@enduml
```

<p align="left">
  <a href="./../img/puml-sequence-template.png" target="_blank">
    <img src="./../img/puml-sequence-template.png" alt="Шаблон Sequence диаграммы" width="95%">
  </a>
</p>

</details>
