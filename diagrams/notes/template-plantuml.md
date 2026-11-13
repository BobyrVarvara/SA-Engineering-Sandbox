### Шаблон: Диаграмма вариантов использования 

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
guest --> UC_Catalog
guest --> UC_Reg

user --> UC_Order

admin --> UC_Manage
admin --> UC_Auth

UC_Pay --> payment_sys

@enduml
```
</details>


