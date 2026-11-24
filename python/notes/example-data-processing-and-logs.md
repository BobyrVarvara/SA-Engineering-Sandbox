### Прикладные скрипты на Python: обработка данных, JSON/CSV-логов и дат

**Направление:** Основы Python и автоматизация рутинных задач аналитика  
**Стек:** Python 3.10+, стандартная библиотека (`json`, `datetime`)  
**Контекст:** Отрефакторенные практические скрипты для потокового парсинга логов, расчёта продуктовых метрик (ROI, частотный анализ запросов), валидации дат и обработки исключений.

---

#### 1. Потоковый парсинг JSON-логов и обогащение CSV (ETL-скрипт)
**Задача:** Из лога покупок (`purchase_log.txt` в формате построчного JSON) сформировать справочник `{user_id: category}`, затем построчно прочитать лог визитов (`visit_log.csv`), добавить категорию покупки для совпавших пользователей и сохранить результат в `funnel.csv`.

```python
import json

# 1. Потоковое чтение JSON-лога без загрузки всего файла в ОЗУ через .readlines()
purchases = {}

with open('purchase_log.txt', 'r', encoding='utf-8') as f_log:
    f_log.readline()  # пропускаем первую строку (заголовок)
    for line in f_log:
        record = json.loads(line.strip())
        purchases[record['user_id']] = record['category']

# 2. Построчная обработка CSV и запись обогащённой воронки в новый файл
with open('visit_log.csv', 'r', encoding='utf-8') as f_visits, \
     open('funnel.csv', 'w', encoding='utf-8') as f_funnel:
    
    for row in f_visits:
        columns = row.strip().split(',')
        user_id = columns
        
        if user_id in purchases:
            columns.append(purchases[user_id])
            f_funnel.write(','.join(columns) + '\n')
```

> **Best practice:** Итерация по файловому объекту (`for line in f`) вместо `f.readlines()` позволяет обрабатывать многогигабайтные логи с минимальным потреблением оперативной памяти.

---

#### 2. Расчёт продуктовых метрик (ROI) и агрегация данных

##### 2.1. Расчёт ROI для рекламных источников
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

##### 2.2. Поиск канала с максимальным объёмом продаж и сбор уникальных гео-меток
```python
stats = {'facebook': 55, 'yandex': 115, 'vk': 120, 'google': 99, 'email': 42, 'ok': 98}
best_channel = max(stats, key=stats.get)
print(f"Максимальный объем продаж на рекламном канале: {best_channel}")  # vk

ids = {
    'user1':,
    'user2':,
    'user3':,
}
# Лаконичное объединение вложенных списков в множество уникальных значений
unique_geo = set(sum(ids.values(), []))
print(unique_geo)  # {98, 35, 15, 213, 54, 119}
```

---

#### 3. Частотный анализ поисковых запросов
**Задача:** Рассчитать процентное распределение количества слов в поисковых запросах пользователей.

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

#### 4. Работа с датами (`datetime`) и точечная обработка исключений

##### 4.1. Парсинг строковых дат из разных форматов
```python
from datetime import datetime

the_moscow_times = datetime.strptime('Wednesday, October 2, 2002', '%A, %B %d, %Y')
the_guardian = datetime.strptime('Friday, 11.10.13', '%A, %d.%m.%y')
daily_news = datetime.strptime('Thursday, 18 August 1977', '%A, %d %B %Y')
```

##### 4.2. Валидация дат и генерация диапазона (узкий блок `try / except`)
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

> **Best practice:** В блок `try / except` оборачивается только операция парсинга (`strptime`), которая потенциально вызывает `ValueError`. Основной цикл вынесен наружу, чтобы не маскировать случайные ошибки внутри логики.

---

#### 5. Полезные алгоритмические приёмы (срезы и арифметика)
```python
# 1. Получение средней буквы (или двух средних) в одну строку через срезы
word = 'testing'
print(word[(len(word) - 1) // 2 : (len(word) + 2) // 2])  # 't'

# 2. Проверка «счастливого билета» математически (без перевода в строку)
number = 369741
part_1 = (number // 100000) + (number // 10000 % 10) + (number // 1000 % 10)
part_2 = (number // 100 % 10) + (number // 10 % 10) + (number % 10)
print('Счастливый билет' if part_1 == part_2 else 'Несчастливый билет')

# 3. Оптимизация вычислений: сортировка и zip только после проверки условия
boys = ['Peter', 'Alex', 'John', 'Arthur', 'Richard']
girls = ['Kate', 'Liza', 'Kira', 'Emma', 'Trisha']

if len(boys) == len(girls):
    for boy, girl in zip(sorted(boys), sorted(girls)):
        print(f"{boy} и {girl}")
else:
    print("Внимание, кто-то может остаться без пары!")
```
