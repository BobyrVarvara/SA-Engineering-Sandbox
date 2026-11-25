### Анализ и трансформация табличных данных на Python (`Pandas`)

**Направление:** Библиотеки Python для анализа данных (`Pandas`)  
**Стек:** Python 3.10+, `pandas`, регулярные выражения (`re`)  
**Контекст:** Практические кейсы по очистке, фильтрации, классификации, агрегации и объединению данных (`merge` / `pivot_table`) для продуктовой и системной аналитики.

---

#### 1. Фильтрация, агрегация и подсчёт рейтингов

##### 1.1. Поиск фильма с наибольшим количеством оценок `5.0`
* **Задача:** Объединить таблицы оценок (`ratings.csv`) и справочник фильмов (`movies.csv`) по `movieId` и определить фильм с максимальным числом максимальных оценок (`rating == 5.0`).
* **Методы:** `pd.merge(..., how='left')`, булева фильтрация, `.value_counts()`.

```python
import pandas as pd

data_movies = pd.read_csv('movies.csv')
data_ratings = pd.read_csv('ratings.csv')

movies_with_ratings = pd.merge(data_ratings, data_movies, on='movieId', how='left')

# Вариант 1: лаконичный подсчёт через value_counts() (рекомендуемый)
top_movie = movies_with_ratings[movies_with_ratings['rating'] == 5.0]['title'].value_counts().head(1)
print(top_movie)  # Shawshank Redemption, The (1994)

# Вариант 2: через группировку по паре полей (movieId, title)
top_movie_grouped = (
    movies_with_ratings[movies_with_ratings['rating'] == 5.0]
    .groupby(['movieId', 'title'])['movieId']
    .count()
    .sort_values(ascending=False)
    .head(1)
)
```

##### 1.2. Многоуровневая фильтрация и суммирование показателей (`power.csv`)
* **Задача:** Посчитать суммарное потребление энергии (`quantity`) для стран Прибалтики (`Latvia`, `Lithuania`, `Estonia`) по категориям `4`, `12` и `21` за период с `2005` по `2010` год, исключив отрицательные значения.
* **Методы:** `.isin()`, `.between()`, логические маски `&`, `.groupby().sum()`.

```python
data_power = pd.read_csv('power.csv')

baltic_countries = ['Latvia', 'Lithuania', 'Estonia']
target_categories = [4, 12, 21]

filtered_power = data_power[
    data_power['country'].isin(baltic_countries)
    & data_power['category'].isin(target_categories)
    & data_power['year'].between(2005, 2010)
    & (data_power['quantity'] > 0)
]

total_consumption = filtered_power['quantity'].sum()
print(f"Суммарное потребление стран Прибалтики (2005–2010): {total_consumption}")

# Детализация по каждой стране
by_country = filtered_power.groupby('country', as_index=False)['quantity'].sum()
print(by_country)
```

---

#### 2. Классификация данных: векторизация (`.loc`) vs функции (`.apply`)

##### 2.1. Сегментация источников трафика (`visit_log.csv`)
* **Задача:** Создать столбец `source_type` по бизнес-правилам:
  1. Для `yandex` и `google` — установить `'organic'`.
  2. Для `paid` и `email` из региона `'Russia'` — установить `'ad'`.
  3. Для `paid` и `email` не из `'Russia'` — установить `'other'`.
  4. Для остальных источников — оставить исходное значение `traffic_source`.
* **Методы:** Векторизованное присваивание через `.loc[mask, 'col']` (работает в десятки раз быстрее построчного `.apply()` на больших таблицах).

```python
visit_log = pd.read_csv('visit_log.csv', sep=';')

# По умолчанию копируем исходный источник
visit_log['source_type'] = visit_log['traffic_source']

# Правило 1: поисковый трафик -> organic
visit_log.loc[visit_log['traffic_source'].isin(['yandex', 'google']), 'source_type'] = 'organic'

# Правило 2: платный/email трафик из России -> ad
is_paid_or_email = visit_log['traffic_source'].isin(['paid', 'email'])
visit_log.loc[is_paid_or_email & (visit_log['region'] == 'Russia'), 'source_type'] = 'ad'

# Правило 3: платный/email трафик не из России -> other
visit_log.loc[is_paid_or_email & (visit_log['region'] != 'Russia'), 'source_type'] = 'other'

print(visit_log[['traffic_source', 'region', 'source_type']].head(10))
```

##### 2.2. Классификация рейтингов и гео-разметка поисковых запросов (`.apply`)
* **Задача 1:** Разметить оценки фильмов на категории: `<= 2` («низкий рейтинг»), `<= 4` («средний рейтинг»), `4.5` и `5` («высокий рейтинг»).
* **Задача 2:** По справочнику городов (`geo_data`) определить регион для каждого поискового запроса из `keywords.csv` (если город не найден — `'undefined'`).

```python
# 1. Классификация оценок
def classify_rating(rating: float) -> str:
    if rating <= 2:
        return 'низкий рейтинг'
    elif rating <= 4:
        return 'средний рейтинг'
    elif rating in (4.5, 5.0):
        return 'высокий рейтинг'
    return 'не определено'

data_ratings['class'] = data_ratings['rating'].apply(classify_rating)

# 2. Гео-классификатор поисковых запросов
data_keywords = pd.read_csv('keywords.csv')

geo_data = {
    'Центр': ['москва', 'тула', 'ярославль'],
    'Северо-Запад': ['петербург', 'псков', 'мурманск'],
    'Дальний Восток': ['владивосток', 'сахалин', 'хабаровск'],
}

def detect_region(keyword: str) -> str:
    keyword_lower = str(keyword).lower()
    for region, cities in geo_data.items():
        if any(city in keyword_lower for city in cities):
            return region
    return 'undefined'

data_keywords['region'] = data_keywords['keyword'].apply(detect_region)
print(data_keywords[data_keywords['region'] != 'undefined'].head(10))
```

---

#### 3. Работа с регулярными выражениями и сводными таблицами (`pivot_table`)

##### 3.1. Фильтрация новостных URL по регулярному выражению
* **Задача:** Из файла `URLs.txt` отобрать только ссылки на новостные статьи, шаблон которых содержит конструкцию `/`, далее 8 цифр, далее дефис `-` (например, `/20180514-news-title`).
* **Методы:** `Series.str.contains(pattern, regex=True)`.

```python
urls_df = pd.read_csv('URLs.txt')
news_pattern = r'/\d{8}-'

news_urls = urls_df[urls_df['url'].str.contains(news_pattern, regex=True, na=False)]
print(news_urls.head(10))
```

##### 3.2. Расчёт среднего времени жизни (Lifetime) активных пользователей
* **Задача:** По логу оценок `ratings.csv` найти пользователей, поставивших более 100 оценок, и рассчитать для них среднее время жизни (`max(timestamp) - min(timestamp)`) с переводом из секунд в дни.
* **Методы:** `.pivot_table()`, кастомная функция агрегации, фильтрация `.loc`.

```python
ratings = pd.read_csv('ratings.csv')

user_stats = ratings.pivot_table(
    index='userId',
    values=['rating', 'timestamp'],
    aggfunc={
        'rating': 'count',
        'timestamp': lambda x: x.max() - x.min(),
    },
)

active_users = user_stats.loc[user_stats['rating'] > 100].copy()
active_users['lifetime_days'] = active_users['timestamp'] / 86400

avg_lifetime_days = int(active_users['lifetime_days'].mean())
print(f"Среднее время жизни пользователей (> 100 оценок): {avg_lifetime_days} дн.")
```

##### 3.3. Проверка продуктовой гипотезы о рейтинге фильмов по годам выпуска
* **Задача:** Извлечь год выпуска (1950–2010) из строкового названия фильма (если год не указан — присвоить `1900`), рассчитать средний рейтинг по годам и отсортировать по убыванию.

```python
years_range = list(range(1950, 2011))

def extract_production_year(title: str) -> int:
    for year in years_range:
        if str(year) in str(title):
            return year
    return 1900

movies_with_ratings['year'] = movies_with_ratings['title'].apply(extract_production_year)

ratings_by_year = (
    movies_with_ratings.groupby('year', as_index=False)['rating']
    .mean()
    .sort_values('rating', ascending=False)
)
print(ratings_by_year.head(10))
```

---

#### 4. Объединение таблиц (`pd.merge`) и парсинг HTML-таблиц

##### 4.1. Сборка витрины выручки по видам перевозок (`outer` и `left` join)
* **Задача:** Объединить три независимых источника выручки (`rzd`, `auto`, `air`) так, чтобы не потерять клиентов, пользовавшихся только одним видом транспорта (`how='outer'`), а затем обогатить витрину адресами из справочника `client_base` (`how='left'`).

```python
rzd = pd.DataFrame({'client_id':, 'rzd_revenue': [1093, 2810, 10283, 5774, 981]})
auto = pd.DataFrame({'client_id':, 'auto_revenue': [57483, 83, 912, 4834, 98]})
air = pd.DataFrame({'client_id':, 'air_revenue': [81, 4, 13, 173]})

client_base = pd.DataFrame({
    'client_id':,
    'address': [
        'Комсомольская 4', 'Энтузиастов 8а', 'Левобережная 1а', 'Мира 14',
        'ЗЖБИиДК 1', 'Строителей 18', 'Панфиловская 33', 'Мастеркова 4'
    ]
})

# 1. Таблица по всем видам выручки без потери клиентов (FULL OUTER JOIN)
revenue_all = (
    rzd.merge(auto, on='client_id', how='outer')
       .merge(air, on='client_id', how='outer')
)

# 2. Обогащение адресами клиентов (LEFT JOIN)
revenue_with_address = revenue_all.merge(client_base, on='client_id', how='left')
print(revenue_with_address)
```

##### 4.2. Импорт табличных данных с веб-страницы (`pd.read_html`)
* **Задача:** Извлечь HTML-таблицу со страницы технической документации в `DataFrame`.

```python
tables = pd.read_html('https://microsoft.com', encoding='utf-8')
df_functions = tables[0]
print(df_functions.head())
```
