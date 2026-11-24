### Прикладные скрипты на Python: обработка данных, JSON/CSV-логов и дат

**Направление:** Основы Python и автоматизация рутинных задач аналитика  
**Стек:** Python 3.10+, стандартная библиотека (`json`, `datetime`, `collections`)  
**Контекст:** Набор практических скриптов для парсинга логов, расчёта продуктовых метрик (ROI, частотный анализ запросов), валидации дат и обработки исключений.

---

#### 1. Парсинг JSON-логов и объединение с CSV (ETL-скрипт)
**Задача:** Из текстового лога покупок (`purchase_log.txt` в формате построчного JSON) сформировать справочник `{user_id: category}`, затем построчно прочитать многомиллионный лог визитов (`visit_log.csv`) без загрузки всего файла в оперативную память, обогатить строки категорией покупки и сохранить результат в `funnel.csv`.

```python
import json

# 1. Формирование словаря покупок из построчного JSON-лога
purchases = {}

with open('purchase_log.txt', 'r', encoding='utf-8') as f_log:
    for line in f_log:
        record = json.loads(line.strip())
        user_id = record.get('user_id')
        if user_id and user_id != 'user_id':  # пропускаем заголовок, если есть
            purchases[user_id] = record.get('category')

# 2. Потоковая обработка CSV и запись обогащённой воронки в новый файл
with open('visit_log.csv', 'r', encoding='utf-8') as f_visits, \
     open('funnel.csv', 'w', encoding='utf-8') as f_funnel:
    
    for row in f_visits:
        columns = row.strip().split(',')
        user_id = columns[0]
        
        if user_id in purchases:
            columns.append(purchases[user_id])
            f_funnel.write(','.join(columns) + '\n')
```

> **Ключевой приём:** для `visit_log.csv` используется построчная итерация по файловому объекту (`for row in f_visits`), а не `.readlines()`. Это позволяет обрабатывать файлы любого объёма (гигабайты логов) с минимальным расходом ОЗУ.

---

#### 2. Расчёт продуктовых метрик (ROI) и агрегация данных

##### 2.1. Обогащение словаря рекламных кампаний показателем ROI
**Задача:** Дополнить словарь статистики рекламных источников расчётным показателем рентабельности инвестиций по формуле `ROI = ((revenue / cost) - 1) * 100`.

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

# Вывод отсортированного результата по названию источника
for source, data in sorted(results.items()):
    print(f"{source}: {data}")
```

##### 2.2. Поиск канала с максимальным объёмом продаж
```python
stats = {'facebook': 55, 'yandex': 115, 'vk': 120, 'google': 99, 'email': 42, 'ok': 98}

best_channel = max(stats, key=stats.get)
print(f"Максимальный объем продаж на рекламном канале: {best_channel}")  # vk
```

##### 2.3. Извлечение уникальных гео-меток пользователей (`set`)
```python
ids = {
    'user1':,
    'user2':,
    'user3':,
}

unique_geo = set()
for geo_list in ids.values():
    unique_geo.update(geo_list)

print(unique_geo)  # {98, 35, 15, 213, 54, 119}
```

---

#### 3. Частотный анализ поисковых запросов
**Задача:** Рассчитать процентное распределение количества слов в поисковых запросах пользователей для произвольного списка строк.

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

#### 4. Работа с датами (`datetime`) и обработка исключений (`try / except`)

##### 4.1. Парсинг строковых дат из разных форматов
```python
from datetime import datetime

the_moscow_times = datetime.strptime('Wednesday, October 2, 2002', '%A, %B %d, %Y')
the_guardian = datetime.strptime('Friday, 11.10.13', '%A, %d.%m.%y')
daily_news = datetime.strptime('Thursday, 18 August 1977', '%A, %d %B %Y')
```

##### 4.2. Валидация списка дат и генерация диапазона дат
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
    dates = []
    try:
        current_dt = datetime.strptime(start_date, '%Y-%m-%d')
        end_dt = datetime.strptime(end_date, '%Y-%m-%d')
        
        while current_dt <= end_dt:
            dates.append(current_dt.strftime('%Y-%m-%d'))
            current_dt += timedelta(days=1)
        return dates
    except ValueError:
        return []

check_dates(['2018-04-02', '2018-02-29', '2018-19-02'])
print(date_range('2025-05-01', '2025-05-04'))
```
