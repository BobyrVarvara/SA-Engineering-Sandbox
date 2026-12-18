# Python и анализ данных

Собрала здесь скрипты на Python для потоковой обработки JSON/CSV-логов без перегрузки памяти, консольное приложение, задачи по анализу табличных данных в **Pandas** и рабочие конспекты.

---

## Практические кейсы

<!-- START_PYTHON_CASES_SPOILERS -->
<details>
<summary><b>📂 Обработка JSON/CSV-логов без перегрузки памяти, метрики и даты</b></summary><br>

**Направление:** Основы Python и автоматизация рутинных задач аналитика  
**Стек:** Python 3.10+, стандартная библиотека (`json`, `datetime`, `math`)  

**Контекст и задача:** Написала серию скриптов для разбора JSON/CSV-логов без перегрузки оперативной памяти, расчёта продуктовых метрик (ROI каналов, распределение поисковых запросов) и проверки календарных дат с обработкой ошибок.

---



#### 1. Построчный парсинг JSON-логов и обогащение CSV (ДЗ №5)

##### 1.1. Чтение JSON-лога покупок и формирование словаря (`purchase_log.txt`)
Построчно прочитала файл purchase_log.txt с записями покупок в формате JSON (не загружая весь файл в память через .readlines()) и собрала словарь соответствия {user_id: category}.

```python
import json

purchase = {}
with open('purchase_log.txt', 'r', encoding='utf-8') as f:
    f.readline()  # пропускаем первую строку заголовка без чтения всего файла в ОЗУ
    for lines in f:
        lines = lines.strip()  # убираем разрывы строк и лишние пробелы
        dict_ = json.loads(lines)  # преобразуем в словарь
        purchase.setdefault(dict_['user_id'], dict_['category'])  # наполняем словарь purchase
```

##### 1.2. Обогащение лога визитов категорией покупки (`visit_log.csv` -> `funnel.csv`)
Построчно прошла по многомиллионному логу визитов visit_log.csv, нашла визиты с совершённой покупкой по словарю purchase, добавила категорию товара и сохранила итоговую воронку в funnel.csv.

```python
with open('visit_log.csv', 'r', encoding='utf-8') as f2:  # откроем для чтения файл с логами посещений, присвоим имя f2
    with open('funnel.csv', 'w', encoding='utf-8') as f3:  # откроем для записи файл funnel, присвоим имя f3
        for rows in f2:  # переберем построчно файл с логами
            rows = rows.strip().split(',')  # обработаем строки: убираем разрывы строк и лишние пробелы, добавляем разделитель
            if rows[0] in purchase.keys():  # если значение 0 индекса есть в словаре, составленном из первого файла purchase
                rows.append(purchase[rows[0]])  # то добавляем эти значения
                res = ','.join(rows) + '\n'  # добавляем разделитель и разрыв строки
                f3.write(res)  # сохраняем файл
```

---

#### 2. Работа с датами (`datetime`) и обработка исключений (ДЗ №6)

##### 2.1. Парсинг строковых дат печатной прессы в объект `datetime`
Перевела строковые даты разных форматов из архивов печатных изданий (The Moscow Times, The Guardian, Daily News) в стандартные объекты datetime.

```python
from datetime import datetime

### Перевод в объект datetime The Moscow Times — Wednesday, October 2, 2002
the_moscow_times = datetime.strptime('Wednesday, October 2, 2002', '%A, %B %d, %Y')

### Перевод в объект datetime The Guardian — Friday, 11.10.13 (формат Великобритании дд.мм.гг)
the_guardian = datetime.strptime('Friday, 11.10.13', '%A, %d.%m.%y')

### Перевод в объект datetime Daily News — Thursday, 18 August 1977
daily_news = datetime.strptime('Thursday, 18 August 1977', '%A, %d %B %Y')
```

##### 2.2. Валидация списка дат (`check_dates`)
Написала функцию проверки списка дат в формате ГГГГ-ММ-ДД: некорректные календарные даты (например, 29 февраля 2018 года или 19-й месяц) перехватываются через try / except ValueError, не прерывая работу скрипта.

```python
stream = ['2018-04-02', '2018-02-29', '2018-19-02']

def check_dates():
    for st in stream:  # пройдемся в цикле по каждому элементу списка из условия задания
        try:  # выполняется по записям, которые отрабатывают без ошибки
            datetime.strptime(st, '%Y-%m-%d')  # переведем в формат дат python
            print(f'{st} True — дата корректна')  # выведем на экран значение элемента списка с комментарием о корректности даты
        except ValueError:  # обработка кривых дат
            print(f'{st} False — некорректная')  # по некорректным датам выведем на экран значение элемента списка с комментарием о некорректности даты

check_dates()  # выполним функцию
```

##### 2.3. Генерация списка дат в диапазоне (`date_range`)
Реализовала генератор списка всех дат в заданном диапазоне [start_date, end_date] с шагом в 1 день. Если формат даты неверный или начальная дата больше конечной, функция возвращает пустой список [].

```python
from datetime import timedelta

def date_range():
    start_date = input('Введите стартовую дату в формате ГГГГ-ММ-ДД: ')  # введем стартовую дату с помощью пользовательского ввода
    end_date = input('Введите конечную дату в формате ГГГГ-ММ-ДД: ')  # введем конечную дату с помощью пользовательского ввода

    try:  # в блоке try оставляем только расшифровку дат
        current_dt = datetime.strptime(start_date, '%Y-%m-%d')
        end_dt = datetime.strptime(end_date, '%Y-%m-%d')
    except ValueError:
        return []

    dates_list = []  # создадим переменную с пустым списком для последующего наполнения
    while current_dt <= end_dt:  # в цикле while обрабатываем до тех пор, пока стартовая дата <= конечной дате
        dates_list.append(datetime.strftime(current_dt, '%Y-%m-%d'))  # наполняем список dates_list
        current_dt += timedelta(days=1)  # дополняем список dates_list датами с шагом +1 день
    return dates_list

print(date_range())
```

---

#### 3. Словари, множества и продуктовые метрики (ДЗ №3)

##### 3.1. Извлечение уникальных гео-меток пользователей (`set`)
Собрала множество (set) всех уникальных гео-меток пользователей из вложенных списков словаря без дубликатов.

```python
ids = {
    'user1':,
    'user2':,
    'user3':,
}

### Исходное решение через update()
res = set()
for item in ids.values():
    res.update(item)
print(res)

### Лаконичный вариант в одну строку (по рекомендации преподавателя)
print(set(sum(ids.values(), [])))
```

##### 3.2. Частотный анализ поисковых запросов
Посчитала процентное распределение количества слов в поисковых запросах пользователей.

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

words_in_query = []
res = set()

for item in queries:
    words_in_query.append(len(item.split()))
    res.update(words_in_query)

for elements in res:
    print(
        'Поисковых запросов, содержащих',
        elements,
        'слов(а):',
        round((words_in_query.count(elements) / len(words_in_query)) * 100, 2),
        '%',
    )
```

##### 3.3. Расчёт ROI рекламных кампаний и поиск лучшего канала
Рассчитала показатель ROI для каждого рекламного канала по формуле ((revenue / cost) - 1) * 100 и нашла канал с максимальным объёмом продаж.

```python
results = {
    'vk': {'revenue': 103, 'cost': 98},
    'yandex': {'revenue': 179, 'cost': 153},
    'facebook': {'revenue': 103, 'cost': 110},
    'adwords': {'revenue': 35, 'cost': 34},
    'twitter': {'revenue': 11, 'cost': 24},
}

for elements in results.values():
    elements.setdefault('ROI', round(((elements['revenue'] / elements['cost']) - 1) * 100, 2))

print(sorted(results.items()))

### Поиск рекламного канала с максимальным объёмом продаж
stats = {'facebook': 55, 'yandex': 115, 'vk': 120, 'google': 99, 'email': 42, 'ok': 98}
print('Максимальный объем продаж на рекламном канале:', max(stats, key=stats.get))
```

---

#### 4. Базовые алгоритмы, циклы и оптимизация условий (ДЗ №1 и ДЗ №2)

##### 4.1. Матчинг пар по отсортированным спискам и срезы строк (ДЗ №2)
Решила две задачи со строками и списками: получила среднюю букву слова (или две средних для чётной длины) в одну строку через срезы, а также отсортировала списки имён и объединила их в пары через zip() при условии равенства длины списков.

```python
### 1. Получение средней буквы (или двух средних) в одну строку
word = input('Введите слово: ')
print(word[(len(word) - 1) // 2 : (len(word) + 2) // 2])

### 2. Матчинг пар только при равном количестве участников
boys = ['Peter', 'Alex', 'John', 'Arthur', 'Richard', 'Michael']
girls = ['Kate', 'Liza', 'Kira', 'Emma', 'Trisha']

if len(boys) == len(girls):
    boys_girls = zip(sorted(boys), sorted(girls))
    print('Идеальные пары:')
    for b, g in boys_girls:
        print(f'{b} и {g}')
else:
    print('Внимание, кто-то может остаться без пары!')
```

##### 4.2. Конвертация температур из Фаренгейтов в Цельсии (ДЗ №2)
Перевела среднедневные показатели температуры по странам из градусов Фаренгейта в градусы Цельсия и посчитала среднее значение за период.

```python
countries_temperature = [
    ['Таиланд', [75.2, 77, 78.8, 73.4, 68, 75.2, 77]],
    ['Германия', [57.2, 55.4, 59, 59, 53.6]],
    ['Россия', [35.6, 37.4, 39.2, 41, 42.8, 39.2, 35.6]],
    ['Польша', [50, 50, 53.6, 57.2, 55.4, 55.4]],
]

print('Средняя температура в странах:')
for temp in countries_temperature:
    print(temp, '-', round((5 / 9) * (sum(temp) / len(temp) - 32), 1), 'C')
```

##### 4.3. Проверка «счастливого билета» математически и подбор упаковки (ДЗ №1)
Проверила шестизначный номер билета на равенство сумм первых трёх и последних трёх цифр с помощью целочисленного деления (// и %) и написала алгоритм подбора коробки по габаритам товара.

```python
### 1. Проверка «счастливого билета» через // и %
number = 369741
num_1 = number // 100000
num_2 = number // 10000 % 10
num_3 = number // 1000 % 10
num_4 = number // 100 % 10
num_5 = number // 10 % 10
num_6 = number // 1 % 10

part_1 = num_1 + num_2 + num_3
part_2 = num_4 + num_5 + num_6

if part_1 == part_2:
    result_7 = 'Счастливый билет'
else:
    result_7 = 'Несчастливый билет'
print(result_7)

### 2. Подбор упаковки по размерам товара
width = 51
length = 17
height = 51

if width <= 15 and length <= 15 and height <= 15:
    result_5 = 'Коробка №1'
elif width > 200 or length > 200 or height > 200:
    result_5 = 'Упаковка для лыж'
elif (15 < width < 50 or 15 < length < 50 or 15 < height < 50) and (width < 200 or length < 200 or height < 200):
    result_5 = 'Коробка №2'
else:
    result_5 = 'Коробка №3'
print(result_5)
```

📄 [Открыть исходный файл](./notes/example-data-processing-and-logs.md)
</details>

<details>
<summary><b>📖 Консольное приложение учёта библиотечного фонда (match / case)</b></summary><br>

**Направление:** Основы Python: функции, словари, вложенные структуры и `match / case`  
**Стек:** Python 3.10+ (стандартная библиотека)  

**Контекст и задача:** Написала консольное приложение для учёта книг (`books`) и управления полками хранения (`directories`). В коде учла замечания с код-ревью: убрала лишние `return` перед `print()` и заменила перебор ключей словаря в цикле на быструю проверку через оператор `in`.

---

#### Что умеет программа

Приложение в цикле запрашивает команду у пользователя и выполняет нужный сценарий:
1. **`book_info`** — по номеру книги находит и выводит её название и автора.
2. **`shelf`** — по названию книги (или его части) определяет номер полки, на которой она лежит.
3. **`all`** — выводит сводный список всех книг с указанием номера, жанра, названия, автора и полки.
4. **`add_shelf`** — добавляет новую пустую полку (если номер уже занят, дубль не создаётся).
5. **`del_shelf`** — удаляет полку по номеру только если на ней нет книг.
6. **`q`** — завершает работу программы.

---

#### Исходные данные и код программы


```python
books = [
    {'genre': 'поэзия', 'number': '978-5-1000-1234-7', 'title': 'Евгений Онегин', 'author': 'Александр Пушкин'},
    {'genre': 'фэнтези', 'number': '88006', 'title': 'Властелин колец', 'author': 'Джон Р. Р. Толкин'},
    {'genre': 'детектив', 'number': 'D-1122', 'title': 'Безмолвный свидетель', 'author': 'Агата Кристи'}
]

directories = {
    '1': ['978-5-1000-1234-7', '88006'],
    '2': ['D-1122'],
    '3': []
}


def book_info():
    """
    Функция помогает найти название книги и её автора по номеру.
    Логика:
    Пользователь вводит номер книги,
    если книга есть в базе, то выводится ее название и автор,
    если книги нет в базе, то пользователю выводится сообщение о том, что книга не найдена в базе.
    """
    num_book = input('Введите номер книги: \n')
    for book in books:
        if book['number'] == num_book:
            print(f"Название книги: {book['title']} \nАвтор: {book['author']}")
            return
    print("Книга не найдена в базе")


def get_shelf():
    """
    Функция помогает найти номер полки, на которой расположена книга по ее названию.
    Логика:
    Пользователь вводит название книги,
    если книга есть в базе, то выводится номер полки, на которой она расположена,
    если книги нет в базе, то пользователю выводится сообщение о том, что книга не найдена в базе.
    """
    book_id = []
    name_book = input('Введите название книги: \n')
    for book in books:
        if name_book in book['title']:
            book_id = book['number']
            break
    for shelf, book_on_shelf in directories.items():
        if book_id in book_on_shelf:
            print(f"Книга хранится на полке: {shelf}")
            return
    print("Книга не найдена в базе")


def get_info():
    """
    Функция помогает посмотреть информацию о книгах и местах хранения.
    Логика: После запуска функции выводится следующая информация:
    номер книги, жанр, название, автор, полка хранения.
    """
    for book in books:
        for shelf, book_on_shelf in directories.items():
            if book['number'] in book_on_shelf:
                print(
                    f"№: {book['number']}, жанр: {book['genre']}, "
                    f"название: {book['title']}, автор: {book['author']}, полка хранения: {shelf}"
                )


def add_shelf():
    """
    Функция позволяет добавить новую полку.
    Логика:
    Пользователь вводит номер полки.
    Если полка с таким номером существует, полка не создается и не перезаписывается.
    Если полка с таким номером не существует, полка создается.
    """
    new_shelf = input('Введите номер полки: \n')
    if new_shelf in directories.keys():
        print(f"Такая полка уже существует. Текущий перечень полок: {(', '.join(list(directories.keys())))}.")
    else:
        directories.setdefault(new_shelf, [])
        print(f"Полка добавлена. Текущий перечень полок: {(', '.join(list(directories.keys())))}.")


def delet_shelf():
    """
    Функция удаляет полку.
    Логика:
    Пользователь вводит номер полки.
    Если полка с таким номером существует и на полке отсутствуют книги, полка удаляется.
    Если полка с таким номером существует и на полке есть книги, полка не удаляется.
    Если полки с таким номером не существует, выводится предупреждение.
    """
    del_shelf = input('Введите номер полки: \n')
    if del_shelf in directories.keys() and directories[del_shelf] != []:
        print(f"На полке есть книги, удалите их перед удалением полки. Текущий перечень полок: {(', '.join(list(directories.keys())))}.")
    elif del_shelf in directories.keys() and directories[del_shelf] == []:
        del directories[del_shelf]
        print(f"Полка удалена. Текущий перечень полок: {(', '.join(list(directories.keys())))}.")
    else:
        print(f"Такой полки не существует. Текущий перечень полок: {(', '.join(list(directories.keys())))}.")


prompt = """
! внимание!

команды вводить в латинице
названия книг вводить в кириллице

введите команду 'book_info' чтобы найти название книги и её автора
введите команду 'shelf' чтобы по названию книги узнать, на какой полке она хранится
введите команду 'all' чтобы увидеть полную информацию по всем книгам
введите команду 'add_shelf' чтобы добавить новую полку
введите команду 'del_shelf' чтобы удалить существующую полку из данных (только если она пустая)
или введите 'q' для выхода

"""

while True:
    user_command = input(prompt).lower()
    match user_command:
        case 'q':
            print(f"Вы ввели: {user_command} - программа завершает работу.")
            break
        case 'book_info':
            book_info()
        case 'shelf':
            get_shelf()
        case 'all':
            get_info()
        case 'add_shelf':
            add_shelf()
        case 'del_shelf':
            delet_shelf()
        case _:
            print(f"Вы ввели: {user_command} - это некорректная команда")
```

📄 [Открыть исходный файл](./notes/example-library-system.md)
</details>

<details>
<summary><b>📊 Анализ и трансформация табличных данных в Pandas</b></summary><br>

**Направление:** Библиотеки Python для анализа данных (`Pandas`)  
**Стек:** Python 3.10+, `pandas`, регулярные выражения (`re`)  

**Контекст и задача:** Собрала практические задачи по очистке, фильтрации, категоризации и объединению табличных данных в Pandas (`merge`, `pivot_table`, `.loc`, регулярные выражения) на датасетах оценок фильмов, энергопотребления и веб-логов.

---


#### 1. Фильтрация, агрегация и подсчёт рейтингов

##### 1.1. Поиск фильма с наибольшим количеством оценок `5.0`
Объединила таблицы оценок и справочник фильмов по movieId, отфильтровала максимальные оценки (5.0) и нашла фильм-лидер по их количеству (Shawshank Redemption, The (1994)).

```python
import pandas as pd

data_movies = pd.read_csv('movies.csv')   # загрузили файл movies.csv
data_ratings = pd.read_csv('ratings.csv') # загрузили файл ratings.csv

movies_with_ratings = pd.merge(data_ratings, data_movies, on='movieId', how='left') # к файлу ratings.csv присоединили данные из файла movies.csv по полю movieId

### Исходное решение через группировку
five_star_ratings_max = (
    movies_with_ratings[movies_with_ratings['rating'] == 5]
    .groupby(['movieId', 'title'])['movieId']
    .count()
    .sort_values(ascending=False)
    .head(1)
) # отфильтровали фильмы с рейтингом 5, сгруппировали по полям movieId и title, посчитали количество и отсортировали по убыванию, выбрали 1 строку для результата
five_star_ratings_max.head() # результат: Shawshank Redemption, The (1994)

### Более короткий вариант с методом value_counts() (по рекомендации преподавателя)
movies_with_ratings[movies_with_ratings['rating'] == 5]['title'].value_counts().head(1)
```

##### 1.2. Многоуровневая фильтрация и суммирование показателей (`power.csv`)
Посчитала суммарное потребление энергии для стран Прибалтики (Латвия, Литва, Эстония) по категориям 4, 12 и 21 за 2005–2010 годы, предварительно отбросив корректировочные отрицательные значения.

```python
data_power = pd.read_csv('power.csv') # загрузили файл power.csv

filtred_category = data_power[
    (
        (data_power['country'] == 'Latvia') | # отфильтровали страны Прибалтики: Латвия, Литва и Эстония
        (data_power['country'] == 'Lithuania') |
        (data_power['country'] == 'Estonia')
    ) &
    (
        (data_power['category'] == 4) | # отфильтровали категории 4, 12, 21
        (data_power['category'] == 12) |
        (data_power['category'] == 21)
    ) &
    (
        (data_power['quantity'] > 0) # отфильтровали положительные значения quantity
    ) &
    (
        (data_power['year'] >= 2005) # отфильтровали год больше либо равный 2005
    ) &
    (
        (data_power['year'] <= 2010) # отфильтровали год меньший либо равный 2010
    )
]

result = filtred_category['quantity'].sum() # просуммировали в отфильтрованном массиве значения по полю quantity
print(f'Суммарное потребление для стран Прибалтики (Латвия, Литва и Эстония) категорий 4, 12 и 21 за период с 2005 по 2010 года равно {result}')

filtred_category[['country', 'quantity']].groupby('country').sum('quantity') # результат в виде таблицы с суммарными данными quantity в разрезе стран Прибалтики
```

---

#### 2. Классификация данных: векторизация (`.loc`) и функции (`.apply`)

##### 2.1. Сегментация источников трафика (`visit_log.csv`)
Сегментировала источники трафика в новый столбец source_type через быстрое векторизованное присваивание .loc: разделила органический поиск (yandex, google), рекламу для России (paid, email) и прочие каналы.

```python
visit_log = pd.read_csv('visit_log.csv', sep=';') # загрузили файл с логами

visit_log['source_type'] = visit_log['traffic_source']
visit_log.loc[visit_log.traffic_source.isin(['yandex', 'google']), 'source_type'] = 'organic'
visit_log.loc[visit_log.traffic_source.isin(['paid', 'email']) & (visit_log.region == 'Russia'), 'source_type'] = 'ad'
visit_log.loc[visit_log.traffic_source.isin(['paid', 'email']) & (visit_log.region != 'Russia'), 'source_type'] = 'other'

visit_log.head(25)
```

##### 2.2. Классификация рейтингов и гео-разметка поисковых запросов (`.apply`)
Написала две функции категоризации для применения через .apply(): разнесла фильмы по группам рейтинга (низкий, средний, высокий) и разметила поисковые запросы по макрорегионам на основе упоминания городов.

```python
### 1. Классификация фильмов по оценкам
data_movies = pd.read_csv('movies.csv')   # загрузили файл movies.csv
data_ratings = pd.read_csv('ratings.csv') # загрузили файл ratings.csv

movies_with_ratings = pd.merge(data_ratings, data_movies, on='movieId', how='left')

def movies_rate(row):
    if row <= 2:
        return 'низкий рейтинг'
    elif row <= 4:
        return 'средний рейтинг'
    elif (row == 4.5) | (row == 5):
        return 'высокий рейтинг'

data_ratings['class'] = data_ratings['rating'].apply(movies_rate) # применили функцию к дф data_ratings
movies_with_ratings['class'] = movies_with_ratings['rating'].apply(movies_rate) # применили функцию к объединённому дф
movies_with_ratings.head()

### 2. Гео-классификатор поисковых запросов
data_keywords = pd.read_csv('keywords.csv') # загрузили файл keywords.csv
geo_data = {
    'Центр': ['москва', 'тула', 'ярославль'],
    'Северо-Запад': ['петербург', 'псков', 'мурманск'],
    'Дальний Восток': ['владивосток', 'сахалин', 'хабаровск']
} # правила распределения по регионам

def geo(row):
    for region, cities in geo_data.items(): # "раскрываем" словарь на ключи и значения
        for city in cities: # проходимся циклом по значениям (городам)
            if city in row: # если поисковый запрос содержит название города региона, возвращаем этот регион
                return region
    return 'undefined' # если поисковый запрос не содержит названия города, ставим 'undefined'

data_keywords['region'] = data_keywords['keyword'].apply(geo) # применяем функцию: в столбец 'region' пропишется наименование региона
check_filtered = data_keywords[data_keywords['region'] != 'undefined']
check_filtered.head(50)
```

---

#### 3. Работа с регулярными выражениями и сводными таблицами (`pivot_table`)

##### 3.1. Фильтрация новостных URL по регулярному выражению
Отфильтровала страницы с новостными статьями из общего списка ссылок портала с помощью регулярного выражения /\d{8}-

```python
import re

URLs = pd.read_csv('URLs.txt') # загрузили файл с адресами
regex_pattern = r'/\d{8}-' # создали переменную с паттерном согласно задания
URLs[URLs['url'].str.contains(regex_pattern, regex=True)].head(25) # отфильтровали строки, содержащие паттерн
```

##### 3.2. Расчёт среднего времени жизни (Lifetime) активных пользователей
С помощью сводной таблицы pivot_table выделила активных пользователей (более 100 оценок) и посчитала их среднее время жизни в днях как разницу между последней и первой оценкой.

```python
ratings_file_ = pd.read_csv('ml-latest-small/ratings.csv') # загрузили файл с рейтингами

ratings_file_pivot_ = ratings_file_.pivot_table( # с помощью сводной таблицы в разрезе userId вывели количество оценок по полю рейтинг и время жизни пользователей
    index='userId',
    values=['rating', 'timestamp'],
    aggfunc={
        'rating': 'count',
        'timestamp': lambda x: x.max() - x.min()
    }
)
filtered_pivot_ = ratings_file_pivot_.loc[ratings_file_pivot_['rating'] > 100].reset_index() # отфильтровали пользователей, у которых более 100 оценок
filtered_pivot_['days'] = filtered_pivot_['timestamp'] / 86400 # добавили вычисляемый столбец с переводом в дни

result = filtered_pivot_['days'].mean().astype(int) # посчитали среднее значение, перевели в целое
print(f'Среднее время жизни пользователей, которые выставили более 100 оценок, {result} дня')
```

##### 3.3. Проверка продуктовой гипотезы о среднем рейтинге фильмов по годам выпуска
Проверила гипотезу о том, меняется ли средний рейтинг фильмов в зависимости от года выпуска: извлекла год (1950–2010) из строкового названия фильма, сгруппировала оценки и отсортировала результат по убыванию.

```python
df_movies = pd.read_csv('movies.csv')   # загрузили файл movies.csv
df_ratings = pd.read_csv('ratings.csv') # загрузили файл ratings.csv

df_movies_ratings = pd.merge(df_ratings, df_movies, on='movieId', how='left') # к файлу ratings.csv присоединили данные из файла movies.csv по полю movieId
years = list(range(1950, 2011)) # в переменную years записали список из всех годов с 1950 по 2010 года

def production_year(title):
    for year in years: # в цикле прошлись по списку годов от 1950 до 2010
        if str(year) in title: # если год из списка присутствует в названии фильма, возвращать год
            return year
    return 1900 # если ни один из номеров года списка years не встретился в названии фильма, то возвращается 1900 год

df_movies_ratings['year'] = df_movies_ratings['title'].apply(production_year) # применили функцию: в столбец 'year' записывается год, если он присутствует в названии фильма в столбце 'title'

ratings_years = (
    df_movies_ratings[['rating', 'year']]
    .groupby(by='year')
    .mean()
    .reset_index()
    .sort_values('rating', ascending=False)
) # сгруппировали по году, вывели среднее значение рейтинга, с помощью .reset_index() вывели заголовки таблицы одной строкой, отсортировали по убыванию рейтинга
ratings_years.head(50) # смотрим 50 записей того, что получилось
```

---

#### 4. Объединение таблиц (`pd.merge`) и парсинг HTML-таблиц

##### 4.1. Сборка витрины выручки по видам перевозок (`outer` и `left` join)
Собрала общую витрину выручки по трём видам перевозок через outer join (чтобы не потерять клиентов, пользовавшихся только одним видом транспорта), а затем обогатила её адресами клиентов через left join.

```python
rzd = pd.DataFrame(
    {
        'client_id':,
        'rzd_revenue': [1093, 2810, 10283, 5774, 981]
    }
)

auto = pd.DataFrame(
    {
        'client_id':,
        'auto_revenue': [57483, 83, 912, 4834, 98]
    }
)

air = pd.DataFrame(
    {
        'client_id':,
        'air_revenue': [81, 4, 13, 173]
    }
)

client_base = pd.DataFrame(
    {
        'client_id':,
        'address': ['Комсомольская 4', 'Энтузиастов 8а', 'Левобережная 1а', 'Мира 14', 'ЗЖБИиДК 1',
                    'Строителей 18', 'Панфиловская 33', 'Мастеркова 4']
    }
)

result = pd.merge(rzd, auto, on='client_id', how='outer') # присоединили к таблице rzd таблицу auto, используя outer, чтобы не потерять данные, если был доход от auto, но не было от rzd
result_revenue = pd.merge(result, air, on='client_id', how='outer') # присоединили к полученной таблице данные по air, используя outer, чтобы не потерять данные
result_revenue.head(25)

result_revenue_adress = pd.merge(result_revenue, client_base, on='client_id', how='left') # к таблице с выручкой (по типам: rzd, auto, air) через left присоединяем адреса, используем left, т.к. нам первична информация по выручке
result_revenue_adress.head(25)
```

##### 4.2. Импорт табличных данных с веб-страницы (`pd.read_html`)
Извлекла первую HTML-таблицу напрямую с веб-страницы документации Microsoft в DataFrame с помощью pd.read_html().

```python
tables = pd.read_html('https://microsoft.com', encoding='utf-8')
tables[0]
```

📄 [Открыть исходный файл](./notes/example-pandas-data-analysis.md)
</details>
<!-- END_PYTHON_CASES_SPOILERS -->

---

## Шпаргалки и конспекты

<!-- START_PYTHON_GUIDES_SPOILERS -->
<details>
<summary><b>📚 Основы Python для системного аналитика</b></summary><br>

Конспект для автоматизации рабочих задач: структуры данных и их сложность, изменяемые и неизменяемые типы, функции, потоковая работа с файлами, парсинг JSON/CSV, даты (`datetime`), обработка исключений.

---

#### 1. Типы данных: изменяемые (Mutable) vs неизменяемые (Immutable)

Один из самых частых вопросов на собеседованиях — деление типов данных по признаку изменяемости в памяти.

| Категория | Типы данных | Особенности и где применяются |
| :--- | :--- | :--- |
| **Неизменяемые (Immutable)** | `int`, `float`, `bool`, `str`, `tuple` (кортеж), `frozenset` | При попытке изменить значение создаётся **новый объект** в памяти. Только неизменяемые типы могут быть **ключами словаря (`dict`)** и **элементами множества (`set`)**, так как от них можно вычислить хэш. |
| **Изменяемые (Mutable)** | `list` (список), `dict` (словарь), `set` (множество) | Изменяются «на месте» по той же ссылке в памяти. При передаче в функцию изменения внутри функции затронут исходный объект снаружи. |

##### Сравнение базовых коллекций и сложность поиска

| Коллекция | Синтаксис | Упорядоченность и дубли | Скорость поиска (`in`) | Когда использовать аналитику |
| :--- | :--- | :--- | :---: | :--- |
| **`list` (список)** | `[1, 2, 2]` | Упорядочен, допускает дубли | $O(n)$ (перебор) | Хранение последовательностей записей, строк таблицы, очередей. |
| **`tuple` (кортеж)** | `(1, 2, 2)` | Упорядочен, **неизменяем** | $O(n)$ | Защита констант от случайного изменения, составные ключи словаря. |
| **`set` (множество)** | `{1, 2}` | Не гарантирует порядок, **без дублей** | **$O(1)$** (мгновенно) | Дедупликация ID пользователей, поиск пересечений и разности выборок (`&`, `|`, `-`). |
| **`dict` (словарь)** | `{'id': 1}` | Сохраняет порядок вставки (Python 3.7+), ключи уникальны | **$O(1)$** (по ключу) | Справочники для быстрого обогащения данных (аналог `LEFT JOIN` в памяти), парсинг JSON. |

---

#### 2. Полезные приёмы работы со строками, списками и словарями

##### 2.1. Срезы (Slicing) и арифметика
* **Формат среза:** `seq[start:stop:step]` (правая граница `stop` не включается).
* **Разворот строки или списка:** `text[::-1]`
* **Получение 1 или 2 средних символов строки (в зависимости от чётности длины):**
  ```python
  mid = word[(len(word) - 1) // 2 : (len(word) + 2) // 2]
  ```
* **Извлечение разрядов числа без перевода в строку:**
  ```python
  # Для 6-значного числа number = 369741:
  first_digit = number // 100000        # 3
  second_digit = number // 10000 % 10   # 6
  last_digit = number % 10              # 1
  ```

##### 2.2. Идиоматичный Python (Pythonic way)
* **Безопасное чтение из словаря:** `user.get('phone', 'не указан')` — не падает с `KeyError`, если ключа нет.
* **Поиск ключа с максимальным значением:** `max(stats, key=stats.get)`
* **Объединение вложенных списков в множество уникальных элементов:**
  ```python
  unique_ids = set().union(*ids.values())  # быстро и без лишних копий в памяти
  ```
* **Генераторы списков и словарей (Comprehensions):**
  ```python
  lengths = [len(q.split()) for q in queries]
  active_users = {u['id']: u['name'] for u in users if u['is_active']}
  ```

---

#### 3. Работа с файлами, JSON, CSV и датами (`datetime`)

##### 3.1. Потоковое чтение больших логов (Best Practice)
Никогда не используйте `f.readlines()` для больших файлов — это загрузит весь файл в оперативную память и может вызвать `MemoryError`.

```python
import json

### 1. Потоковое чтение построчного JSON (JSON Lines)
purchases = {}
with open('purchase_log.txt', 'r', encoding='utf-8') as f:
    f.readline()  # пропускаем строку заголовка
    for line in f:
        row = json.loads(line.strip())
        purchases[row['user_id']] = row['category']

### 2. Построчная фильтрация и запись в CSV
with open('visit_log.csv', 'r', encoding='utf-8') as src, \
     open('funnel.csv', 'w', encoding='utf-8') as dst:
    for line in src:
        cols = line.strip().split(',')
        if cols in purchases:
            cols.append(purchases[cols])
            dst.write(','.join(cols) + '\n')
```

##### 3.2. Работа с датами (`datetime`)
* **`datetime.strptime(date_str, format)`** — **p**arse: распарсить строку в объект `datetime`.
* **`datetime.strftime(dt_obj, format)`** — **f**ormat: отформатировать объект `datetime` обратно в строку.
* **Основные коды формата:** `%Y` (год 4 цифры: `2026`), `%y` (год 2 цифры: `26`), `%m` (месяц `01–12`), `%d` (день `01–31`), `%H:%M:%S` (время), `%B` (полное название месяца на англ.), `%A` (день недели).

```python
from datetime import datetime, timedelta

dt = datetime.strptime('2026-11-24', '%Y-%m-%d')
next_week = dt + timedelta(days=7)
print(next_week.strftime('%d.%m.%Y'))  # '01.12.2026'
```

---

#### 4. Функции и обработка исключений (`try / except`)

##### 4.1. Правила чистых функций
1. **Разделяйте `return` и `print()`:** функция `print()` всегда возвращает `None`. Функция должна либо возвращать значение через `return`, либо печатать текст через `print()` без `return`.
2. **Узкий блок `try / except`:** оборачивайте в `try` только те 1–2 строки, которые могут выбросить ожидаемое исключение (например, `ValueError` при парсинге даты или `json.JSONDecodeError`), и всегда указывайте конкретный тип ошибки вместо голого `except:`.
3. **Защита точки входа:** используйте конструкцию `if __name__ == '__main__':`, чтобы скрипт можно было безопасно импортировать как модуль без автоматического запуска интерактивного ввода.

📄 [Открыть исходный файл](./notes/guide-python-basics.md)
</details>

<details>
<summary><b>📚 Pandas для системного аналитика (шпаргалка перехода с SQL)</b></summary><br>

Практический конспект по анализу и трансформации табличных данных в Python: сопоставление с SQL, векторизованная фильтрация (`.loc` / `.iloc`), группировки и сводные таблицы, объединение датафреймов (`merge` / `concat`), очистка пропусков (`NaN`) и задачи с собеседований.

---

#### 1. Базовые структуры данных и первичный осмотр (EDA)

* **`Series`** — одномерный массив с метками (индексом), аналог одного столбца таблицы.
* **`DataFrame`** — двумерная таблица, состоящая из столбцов `Series` с общим индексом.

##### Команды первичной разведки данных (Exploratory Data Analysis)

| Задача | Код в Pandas | Что показывает |
| :--- | :--- | :--- |
| **Загрузка данных** | `df = pd.read_csv('file.csv', sep=';', encoding='utf-8')` | Читает CSV с нужным разделителем и кодировкой (также `read_excel`, `read_json`, `read_html`). |
| **Первые / последние строки** | `df.head(10)` / `df.tail(5)` | Быстрый просмотр структуры и примеров значений. |
| **Размер таблицы** | `df.shape` | Кортеж `(количество_строк, количество_столбцов)`. |
| **Типы данных и пропуски** | `df.info()` | Типы столбцов (`int64`, `float64`, `object`, `datetime64`), число непустых (`non-null`) значений и расход ОЗУ. |
| **Описательная статистика** | `df.describe()` | `count`, `mean`, `std`, `min`, квартили (`25%`, `50%`, `75%`), `max` для числовых полей. |
| **Уникальные значения** | `df['col'].unique()` / `df['col'].nunique()` | Список уникальных значений / количество уникальных значений. |
| **Частотный подсчёт** | `df['col'].value_counts(dropna=False)` | Сколько раз встречается каждое значение (включая `NaN`, если `dropna=False`). |

---

#### 2. Шпаргалка перехода: SQL ↔ Pandas

Для системного аналитика проще всего запоминать синтаксис `pandas` через прямые аналоги из SQL:

| Операция в SQL | Аналог в Pandas | Пример кода |
| :--- | :--- | :--- |
| `SELECT col1, col2` | Выбор списка столбцов | `df[['col1', 'col2']]` |
| `WHERE a > 10 AND b = 'x'` | Логическая фильтрация (условия в скобках `()`) | `df[(df['a'] > 10) & (df['b'] == 'x')]` |
| `WHERE col IN ('a', 'b')` | Метод `.isin()` | `df[df['col'].isin(['a', 'b'])]` |
| `WHERE col BETWEEN 5 AND 10` | Метод `.between()` | `df[df['col'].between(5, 10)]` |
| `WHERE col LIKE '%news%'` | Строковые методы `.str` | `df[df['col'].str.contains('news', na=False)]` |
| `ORDER BY col DESC` | Сортировка `.sort_values()` | `df.sort_values('col', ascending=False)` |
| `GROUP BY grp` + агрегаты | `.groupby().agg()` | `df.groupby('grp', as_index=False).agg(cnt=('id', 'count'), total=('amt', 'sum'))` |
| `CASE WHEN ... THEN ... END` | Векторизация через `.loc` или `np.where` | `df.loc[df['age'] >= 18, 'segment'] = 'adult'` |
| `LEFT JOIN t2 ON ...` | `pd.merge(..., how='left')` | `pd.merge(t1, t2, on='user_id', how='left')` |
| `UNION ALL` | `pd.concat([...], ignore_index=True)` | `pd.concat([df_jan, df_feb], ignore_index=True)` |
| `ROW_NUMBER() OVER(...)` | `.rank()` или `.cumcount()` | `df['rn'] = df.groupby('user_id').cumcount() + 1` |

> **Важно про логические операторы:** В фильтрах `pandas` вместо привычных `and`, `or`, `not` всегда используются побитовые операторы `&` (И), `|` (ИЛИ), `~` (НЕ), а каждое условие **обязательно** берётся в круглые скобки `(...)`.

---

#### 3. Индексация (`.loc` vs `.iloc`) и векторизация

| Метод | Принцип адресации | Включает ли правую границу среза? | Пример |
| :--- | :--- | :---: | :--- |
| **`.loc[rows, cols]`** | По **меткам (именам)** индекса и названиям столбцов | **Да** (`'a':'c'` включает `'c'`) | `df.loc[df['rating'] == 5, ['title', 'year']]` |
| **`.iloc[rows, cols]`** | По **числовым позициям** (как в обычных списках Python, с `0`) | **Нет** (`0:3` вернёт `0, 1, 2`) | `df.iloc[0:10, 0:3]` |

##### Почему `.loc` предпочтительнее `.apply()` для бизнес-правил
* **`.apply(func, axis=1)`** вызывает Python-функцию построчно для каждой записи — на сотнях тысяч строк это работает медленно.
* **Векторизованное присваивание через `.loc`** обрабатывает целый столбец на уровне оптимизированного C-кода и спасает от предупреждения `SettingWithCopyWarning` (которое возникает при цепной индексации вида `df[mask]['col'] = val`).

```python
### Правильно: быстрая векторизация через .loc
df['source_type'] = df['traffic_source']
df.loc[df['traffic_source'].isin(['yandex', 'google']), 'source_type'] = 'organic'
df.loc[df['traffic_source'].isin(['paid', 'email']) & (df['region'] == 'Russia'), 'source_type'] = 'ad'
```

---

#### 4. Объединение таблиц: `merge` vs `join` vs `concat`

| Метод | Назначение | Ключевые параметры |
| :--- | :--- | :--- |
| **`pd.merge(left, right)`** | Объединение по значениям одного или нескольких столбцов (аналог SQL `JOIN`) | `on='id'` (или `left_on='a', right_on='b'`), `how='left' \| 'inner' \| 'right' \| 'outer'`, `suffixes=('_left', '_right')`. |
| **`df1.join(df2)`** | Быстрое присоединение по **индексу** (или столбца к индексу) | `how='left'`, `lsuffix`, `rsuffix`. |
| **`pd.concat([df1, df2])`** | «Склейка» таблиц вертикально (добавление строк, `axis=0`) или горизонтально (`axis=1`) | `axis=0`, `ignore_index=True` (пересчитывает индекс заново от `0` до `N-1`). |

---

#### 5. Работа с пропусками (`NaN`), дублями и типами данных

* **Проверка пропусков:** `df.isna().sum()` — покажет количество `NaN` в каждом столбце.
* **Удаление строк с пропусками:** `df.dropna(subset=['user_id', 'amount'])` — удалит строки, где пусто хотя бы в одном из указанных полей.
* **Заполнение пропусков:**
  * константой: `df['category'] = df['category'].fillna('unknown')`
  * медианой / средним: `df['price'] = df['price'].fillna(df['price'].median())`
* **Удаление дубликатов:** `df.drop_duplicates(subset=['user_id'], keep='last')` — оставит последнюю по порядку запись для каждого `user_id`.
* **Приведение типов:**
  * даты: `df['created_at'] = pd.to_datetime(df['created_at'], format='%Y-%m-%d', errors='coerce')` (`errors='coerce'` превратит битые даты в `NaT` вместо падения скрипта);
  * числа: `df['amount'] = pd.to_numeric(df['amount'], errors='coerce')`.

📄 [Открыть исходный файл](./notes/guide-python-pandas.md)
</details>
<!-- END_PYTHON_GUIDES_SPOILERS -->
