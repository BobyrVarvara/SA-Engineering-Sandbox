# Анализ и трансформация табличных данных в Pandas

**Направление:** Библиотеки Python для анализа данных (`Pandas`)  
**Стек:** Python 3.10+, `pandas`, регулярные выражения (`re`)  

**Контекст и задача:** Собрала практические задачи по очистке, фильтрации, категоризации и объединению табличных данных в Pandas (`merge`, `pivot_table`, `.loc`, регулярные выражения) на датасетах оценок фильмов, энергопотребления и веб-логов.

---


## 1. Фильтрация, агрегация и подсчёт рейтингов

### 1.1. Поиск фильма с наибольшим количеством оценок `5.0`
Объединила таблицы оценок и справочник фильмов по movieId, отфильтровала максимальные оценки (5.0) и нашла фильм-лидер по их количеству (Shawshank Redemption, The (1994)).

```python
import pandas as pd

data_movies = pd.read_csv('movies.csv')   # загрузили файл movies.csv
data_ratings = pd.read_csv('ratings.csv') # загрузили файл ratings.csv

movies_with_ratings = pd.merge(data_ratings, data_movies, on='movieId', how='left') # к файлу ratings.csv присоединили данные из файла movies.csv по полю movieId

# Исходное решение через группировку
five_star_ratings_max = (
    movies_with_ratings[movies_with_ratings['rating'] == 5]
    .groupby(['movieId', 'title'])['movieId']
    .count()
    .sort_values(ascending=False)
    .head(1)
) # отфильтровали фильмы с рейтингом 5, сгруппировали по полям movieId и title, посчитали количество и отсортировали по убыванию, выбрали 1 строку для результата
five_star_ratings_max.head() # результат: Shawshank Redemption, The (1994)

# Более короткий вариант с методом value_counts() (по рекомендации преподавателя)
movies_with_ratings[movies_with_ratings['rating'] == 5]['title'].value_counts().head(1)
```

### 1.2. Многоуровневая фильтрация и суммирование показателей (`power.csv`)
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

## 2. Классификация данных: векторизация (`.loc`) и функции (`.apply`)

### 2.1. Сегментация источников трафика (`visit_log.csv`)
Сегментировала источники трафика в новый столбец source_type через быстрое векторизованное присваивание .loc: разделила органический поиск (yandex, google), рекламу для России (paid, email) и прочие каналы.

```python
visit_log = pd.read_csv('visit_log.csv', sep=';') # загрузили файл с логами

visit_log['source_type'] = visit_log['traffic_source']
visit_log.loc[visit_log.traffic_source.isin(['yandex', 'google']), 'source_type'] = 'organic'
visit_log.loc[visit_log.traffic_source.isin(['paid', 'email']) & (visit_log.region == 'Russia'), 'source_type'] = 'ad'
visit_log.loc[visit_log.traffic_source.isin(['paid', 'email']) & (visit_log.region != 'Russia'), 'source_type'] = 'other'

visit_log.head(25)
```

### 2.2. Классификация рейтингов и гео-разметка поисковых запросов (`.apply`)
Написала две функции категоризации для применения через .apply(): разнесла фильмы по группам рейтинга (низкий, средний, высокий) и разметила поисковые запросы по макрорегионам на основе упоминания городов.

```python
# 1. Классификация фильмов по оценкам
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

# 2. Гео-классификатор поисковых запросов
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

## 3. Работа с регулярными выражениями и сводными таблицами (`pivot_table`)

### 3.1. Фильтрация новостных URL по регулярному выражению
Отфильтровала страницы с новостными статьями из общего списка ссылок портала с помощью регулярного выражения /\d{8}-

```python
import re

URLs = pd.read_csv('URLs.txt') # загрузили файл с адресами
regex_pattern = r'/\d{8}-' # создали переменную с паттерном согласно задания
URLs[URLs['url'].str.contains(regex_pattern, regex=True)].head(25) # отфильтровали строки, содержащие паттерн
```

### 3.2. Расчёт среднего времени жизни (Lifetime) активных пользователей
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

### 3.3. Проверка продуктовой гипотезы о среднем рейтинге фильмов по годам выпуска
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

## 4. Объединение таблиц (`pd.merge`) и парсинг HTML-таблиц

### 4.1. Сборка витрины выручки по видам перевозок (`outer` и `left` join)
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

### 4.2. Импорт табличных данных с веб-страницы (`pd.read_html`)
Извлекла первую HTML-таблицу напрямую с веб-страницы документации Microsoft в DataFrame с помощью pd.read_html().

```python
tables = pd.read_html('https://microsoft.com', encoding='utf-8')
tables[0]
```

