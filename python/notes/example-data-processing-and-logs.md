### Прикладные скрипты на Python: обработка данных, JSON/CSV-логов и дат

**Направление:** Основы Python и автоматизация рутинных задач аналитика  
**Стек:** Python 3.10+, стандартная библиотека (`json`, `datetime`)  
**Контекст:** Набор практических скриптов для потокового парсинга логов, расчёта продуктовых метрик (ROI, частотный анализ запросов), валидации дат и обработки исключений.

---

#### 1. Потоковый парсинг JSON-логов и обогащение CSV (ETL-скрипт)

* **Задача:** Даны два файла:
  1. `purchase_log.txt` — лог покупок в формате построчного JSON (`{"user_id": "1840e0b9d4", "category": "Продукты"}`).
  2. `visit_log.csv` — многомиллионный лог визитов (`user_id,source`), который нельзя целиком загружать в оперативную память.
  Необходимо собрать справочник покупок `{user_id: category}`, построчно прочитать `visit_log.csv`, для пользователей с покупками добавить категорию и записать результат в новый файл `funnel.csv`.
* **Ожидаемый результат (строки в `funnel.csv`):** `1840e0b9d4,other,Продукты`

```python
import json

# 1. Потоковое чтение JSON-лога без загрузки всего файла в ОЗУ через .readlines()
purchases = {}

with open('purchase_log.txt', 'r', encoding='utf-8') as f_log:
    f_log.readline()  # пропускаем заголовок
    for line in f_log:
        record = json.loads(line.strip())
        purchases[record['user_id']] = record['category']

# 2. Построчная обработка CSV и запись обогащённой воронки в новый файл
with open('visit_log.csv', 'r', encoding='utf-8') as f_visits, \
     open('funnel.csv', 'w', encoding='utf-8') as f_funnel:
    
    for row in f_visits:
        columns = row.strip().split(',')
        user_id = columns[0]
        
        if user_id in purchases:
            columns.append(purchases[user_id])
            f_funnel.write(','.join(columns) + '\n')
```

> **Best practice:** Итерация по файловому объекту (`for line in f`) вместо `f.readlines()` позволяет обрабатывать многогигабайтные логи с минимальным расходом оперативной памяти.

---

#### 2. Расчёт продуктовых метрик и агрегация данных

##### 2.1. Расчёт ROI для рекламных кампаний
* **Задача:** Дан словарь со статистикой затрат (`cost`) и доходов (`revenue`) по рекламным источникам. Необходимо дополнить каждый источник расчётным показателем рентабельности инвестиций по формуле: `ROI = ((revenue / cost) - 1) * 100` (с округлением до 2 знаков) и вывести отсортированный по каналам результат.
* **Ожидаемый результат:** `'vk': {'revenue': 103, 'cost': 98, 'ROI': 5.1}`

```python
results = {
    'vk': {'revenue': 103, 'cost': 98},
    'yandex': {'revenue': 179, 'cost': 153},
    'facebook': {'revenue': 103, 'cost': 110},
    'adwords': {'revenue': 35, 'cost': 34},
    'twitter': {'revenue': 11, 'cost': 24},
}

for metrics in results.values():
    roi = ((metrics['revenue'] / metrics['cost']) - 1) * 100
    metrics['ROI'] = round(roi, 2)

for source, data in sorted(results.items()):
    print(f"{source}: {data}")
```

##### 2.2. Поиск канала с максимальными продажами и сбор уникальных гео-меток
* **Задача 1:** По словарю объёмов продаж найти название рекламного канала с максимальным показателем.
* **Задача 2:** Дан словарь с массивами гео-меток по каждому пользователю. Вывести множество (`set`) всех уникальных гео-меток без дублей.

```python
# Задача 1: поиск ключа по максимальному значению
stats = {'facebook': 55, 'yandex': 115, 'vk': 120, 'google': 99, 'email': 42, 'ok': 98}
best_channel = max(stats, key=stats.get)
print(f"Максимальный объем продаж на рекламном канале: {best_channel}")  # vk

# Задача 2: объединение вложенных списков в множество уникальных значений
ids = {
    'user1':,
    'user2':,
    'user3':,
}
unique_geo = set(sum(ids.values(), []))
print(unique_geo)  # {98, 35, 15, 213, 54, 119}
```

---

#### 3. Частотный анализ поисковых запросов

* **Задача:** Дан произвольный список поисковых запросов пользователей. Необходимо рассчитать и вывести процентное распределение количества слов в запросах.
* **Ожидаемый результат:**
  ```text
  Поисковых запросов, содержащих 2 слов(а): 42.86%
  Поисковых запросов, содержащих 3 слов(а): 57.14%
  ```

```python
queries = [
    'смотреть сериалы онлайн',
    'новости спорта',
    'афиша кино',
    'курс доллара',
    'сериалы этим летом',
    'курс по питону',
    'сериалы про спорт',
]

words_counts = [len(query.split()) for query in queries]
total_queries = len(words_counts)

for count in sorted(set(words_counts)):
    share = (words_counts.count(count) / total_queries) * 100
    print(f"Поисковых запросов, содержащих {count} слов(а): {share:.2f}%")
```

---

#### 4. Работа с датами (`datetime`) и обработка исключений

##### 4.1. Парсинг строковых дат из разных форматов
* **Задача:** Преобразовать строковые представления дат из трёх разных форматов печатной прессы в стандартные объекты `datetime`.

```python
from datetime import datetime

the_moscow_times = datetime.strptime('Wednesday, October 2, 2002', '%A, %B %d, %Y')
the_guardian = datetime.strptime('Friday, 11.10.13', '%A, %d.%m.%y')
daily_news = datetime.strptime('Thursday, 18 August 1977', '%A, %d %B %Y')
```

##### 4.2. Валидация списка дат и генерация диапазона дат
* **Задача 1 (`check_dates`):** Проверить список строковых дат формата `ГГГГ-ММ-ДД` на корректность (включая несуществующие даты вроде `2018-02-29`), не падая с ошибкой.
* **Задача 2 (`date_range`):** Написать функцию, которая принимает `start_date` и `end_date` (`ГГГГ-ММ-ДД`) и возвращает список всех дат в этом диапазоне. Если формат неверен или `start_date > end_date`, вернуть пустой список `[]`.

```python
from datetime import datetime, timedelta

def check_dates(date_list: list[str]) -> None:
    """Проверяет корректность дат в формате ГГГГ-ММ-ДД."""
    for date_str in date_list:
        try:
            datetime.strptime(date_str, '%Y-%m-%d')
            print(f"{date_str} -> True (дата корректна)")
        except ValueError:
            print(f"{date_str} -> False (некорректная дата)")

def date_range(start_date: str, end_date: str) -> list[str]:
    """Возвращает список дат в диапазоне [start_date, end_date] или пустой список при ошибке."""
    try:
        current_dt = datetime.strptime(start_date, '%Y-%m-%d')
        end_dt = datetime.strptime(end_date, '%Y-%m-%d')
    except ValueError:
        return []

    dates = []
    while current_dt <= end_dt:
        dates.append(current_dt.strftime('%Y-%m-%d'))
        current_dt += timedelta(days=1)
    return dates

check_dates(['2018-04-02', '2018-02-29', '2018-19-02'])
print(date_range('2025-05-01', '2025-05-04'))
```

> **Best practice:** В блок `try / except` оборачивается только операция парсинга (`strptime`), которая потенциально вызывает `ValueError`. Основной цикл вынесен наружу, чтобы не маскировать случайные ошибки в логике.

---

#### 5. Алгоритмические приёмы: срезы, арифметика и оптимизация

* **Задача 1 (Срезы):** Вывести среднюю букву слова, если длина нечётная, и две средних — если чётная.
* **Задача 2 (Арифметика):** Проверить, является ли 6-значный номер билета «счастливым» (сумма первых трёх цифр равна сумме последних трёх), используя только целочисленное деление `//` и остаток `%` без перевода в строку.
* **Задача 3 (Матчинг пар):** Отсортировать списки имён по алфавиту и объединить в пары (`zip`), но только при условии, что никто не останется без пары (длины списков равны).

```python
# 1. Получение средней буквы (или двух средних) в одну строку через срезы
word = 'testing'
print(word[(len(word) - 1) // 2 : (len(word) + 2) // 2])  # 't'

# 2. Проверка «счастливого билета» математически
number = 369741
part_1 = (number // 100000) + (number // 10000 % 10) + (number // 1000 % 10)
part_2 = (number // 100 % 10) + (number // 10 % 10) + (number % 10)
print('Счастливый билет' if part_1 == part_2 else 'Несчастливый билет')

# 3. Сортировка и zip только после проверки базового условия
boys = ['Peter', 'Alex', 'John', 'Arthur', 'Richard']
girls = ['Kate', 'Liza', 'Kira', 'Emma', 'Trisha']

if len(boys) == len(girls):
    for boy, girl in zip(sorted(boys), sorted(girls)):
        print(f"{boy} и {girl}")
else:
    print("Внимание, кто-то может остаться без пары!")
```
