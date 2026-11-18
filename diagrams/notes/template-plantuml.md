### Шаблон: Диаграмма вариантов использования (Use Case Diagram)

<details>
<summary><b>plantuml</b></summary>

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
    <a href="https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/25d1d35b932acd87ab570c2bc6c3454cbb29771c/diagrams/img/puml-usecase-template.png" target="_blank">
      <img src="https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/25d1d35b932acd87ab570c2bc6c3454cbb29771c/diagrams/img/puml-usecase-template.png"  width="80%">
    </a>
    <br>
  </p>
  
</details>

### Шаблон: Диаграмма активности (Activity Diagram) 

<details>
<summary><b>plantuml</b></summary>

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
    <a href="https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/88426d4a89b71c2e7ffd49e354ac984654b01c20/diagrams/img/puml-activity-template.png" target="_blank">
      <img src="https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/88426d4a89b71c2e7ffd49e354ac984654b01c20/diagrams/img/puml-activity-template.png"  width="80%">
    </a>
    <br>
  </p>
  
</details>

### Шаблон: Диаграмма последовательности (Sequence Diagram) 

<details>
<summary><b>Шпаргалки по базовому синтаксису и упрощенный алгоритм </b></summary>

* Начало и окончание процесса
  - @startuml
  - ...
  - @enduml
* Элементы  и алиасы
  - actor  "..." as ...
  - participant "..." as ...
  - database "..." as ...
  - queue "..." as ...
* Контур
  - box
  - ...
  - end box
* Движение
  - -> синхронный запрос
  - ->> асинхронный запрос
  - --> ответ
* Линии активности
  > прописывается после появление в скрипте участника, например user->ui. следующие строки будут:  <br>
  > activate **user**  <br>
  > activate **ui**  <br>
  > закроется линия активности, соответственно, в обратном порядке  <br>
  > deactivate **ui**  <br>
  > deactivate **user**  <br>
  - activate ...
  - ...
  - deactivate ...
* Цвета
  - #LightGreen
  - #Gold
  - #LightBlue
  - #LightCoral
  - и т.д.
* Фрейм  ветвление (alt/else)
  - alt *ветка1*
  - ....
  - else *ветка2*
  - ...
  - end alt
    
  > Напр., <br>
  > alt #LightBlue Авторизация успешна <br>
  > auth-->ui: данные прошли проверку <br>
  > ui --> user: авторизация пройдена <br>
  > else #LightPink Авторизация неуспешна <br>
  > auth-->ui: данные не прошли проверку <br>
  > deactivate auth <br>
  > ui --> user: авторизация не пройдена <br>
  > deactivate ui <br>
  > deactivate user <br>
  > end alt <br>
* Фрейм параллельные запросы (par)
  > когда 2а запроса идут параллельно 
  - par
  - ...
  - end par
    
  > Напр.? <br>
  > par <br>
  > activate ctl <br>
  > ctl -> ctldb: select запрос на поиск товара <br>
  > activate ctldb <br>
  > ctl -> ctldb: select запрос на поиск другого товара <br>
  > end par <br>
* Фрейм опциональный (opt)
  > выполняется опционально при выполнении условия (указывать условие)
  - opt ...
  - ...
  - end opt
  > Напр., <br>
  > opt x=5 <br>
  > user -> ui: оформение заказа <br>
  > activate user <br>
  > activate ui <br>
  > end opt  <br>
* Фрейм цикл (loop) повторение какого-либо запроса согласно требованиям (например, ежедневно в 15:00 мск)
  - loop ...
  - ...
  - end loop
  > Напр., <br>
  > loop каждый день в 15.00 <br>
  > ord -> orddb: insert запрос на создание объекта <br>
  > activate orddb <br>
  > end loop <br>
* Автонумерация 
  - autonumber 1
  - или
  - autonumber 1.1
  

Стандартно трехзвенная архитектура:
* UI
* Сервер
* БД

  
Алгоритм:
1. Задать начало и окончание процесса
2. Завести участников и алиасы
3. Создать контур (необязательно), можно назначить цвета
4. Внести направление запросов и ответов
5. Внести линии активности
6. Описать как удачный сценарий так и альтернативный
7. Задать автонумерацию (если на каждый блок, то 1.1., 2.1 и т.д.)
   

</details>

<details>
<summary><b>plantuml</b></summary>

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

' --- Шпаргалка по фреймам  ---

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
    <a href="https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/88426d4a89b71c2e7ffd49e354ac984654b01c20/diagrams/img/puml-sequence-template.png" target="_blank">
      <img src="https://github.com/BobyrVarvara/SA-Engineering-Sandbox/blob/88426d4a89b71c2e7ffd49e354ac984654b01c20/diagrams/img/puml-sequence-template.png"  width="95%">
    </a>
    <br>
  </p>
  
</details>

