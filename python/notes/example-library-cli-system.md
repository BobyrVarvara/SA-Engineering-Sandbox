### CLI-система учёта библиотечного фонда на Python

**Направление:** Основы Python: функции, словари, вложенные структуры данных и `match / case`  
**Стек:** Python 3.10+ (стандартная библиотека)  
**Контекст:** Разработка консольного приложения для учёта книг и управления местами хранения (полками).

---

#### 1. Постановка задачи и бизнес-правила

Даны две связанные структуры данных:
* `books` — список словарей с метаданными книг (`genre`, `number`, `title`, `author`).
* `directories` — словарь распределения книг по номерам полок (`{номер_полки: [список_номеров_книг]}`).

Необходимо реализовать интерактивный консольный интерфейс, который в цикле запрашивает команду у пользователя и выполняет следующие сценарии:
1. **`book_info`** — по введённому номеру книги выводит её название и автора (или сообщение, что книга не найдена).
2. **`shelf`** — по названию книги (или части названия) определяет номер полки, на которой она хранится.
3. **`all`** — формирует сводный отчёт по всем книгам в базе с указанием номера, жанра, названия, автора и полки хранения.
4. **`add_shelf`** — добавляет новую пустую полку. Если полка с таким номером уже есть, дубль не создаётся, выводится предупреждение и список существующих полок.
5. **`del_shelf`** — удаляет полку по номеру **только при условии, что она пуста**. Если на полке есть книги или полки не существует — выводится соответствующее сообщение об ошибке.
6. **`q`** — завершает работу программы.

---

#### 2. Исходные данные и полный код программы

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


def find_book_info(book_number: str) -> str:
    """Возвращает название книги и её автора по регистрационному номеру."""
    for book in books:
        if book['number'] == book_number:
            return f"Название книги: {book['title']}\nАвтор: {book['author']}"
    return "Книга не найдена в базе."


def find_book_shelf(book_title: str) -> str:
    """Возвращает номер полки, на которой хранится книга, по её названию."""
    target_number = None
    for book in books:
        if book_title.lower() in book['title'].lower():
            target_number = book['number']
            break

    if target_number:
        for shelf, shelf_books in directories.items():
            if target_number in shelf_books:
                return f"Книга хранится на полке: {shelf}"

    return "Книга не найдена в базе."


def get_all_info() -> str:
    """Формирует сводный отчёт по всем книгам и полкам их хранения."""
    # Строим обратный индекс {book_number: shelf} для быстрого поиска без вложенных циклов
    book_to_shelf = {
        book_num: shelf
        for shelf, shelf_books in directories.items()
        for book_num in shelf_books
    }

    lines = []
    for book in books:
        shelf = book_to_shelf.get(book['number'], 'не назначена')
        lines.append(
            f"№: {book['number']}, жанр: {book['genre']}, "
            f"название: {book['title']}, автор: {book['author']}, полка хранения: {shelf}"
        )
    return "\n".join(lines)


def add_shelf(new_shelf: str) -> str:
    """Добавляет новую пустую полку, если её ещё нет в справочнике."""
    if new_shelf in directories:
        current_shelves = ', '.join(directories.keys())
        return f"Такая полка уже существует. Текущий перечень полок: {current_shelves}."

    directories[new_shelf] = []
    current_shelves = ', '.join(directories.keys())
    return f"Полка добавлена. Текущий перечень полок: {current_shelves}."


def delete_shelf(shelf_to_delete: str) -> str:
    """Удаляет пустую полку из справочника."""
    current_shelves = ', '.join(directories.keys())

    if shelf_to_delete not in directories:
        return f"Такой полки не существует. Текущий перечень полок: {current_shelves}."

    if directories[shelf_to_delete]:
        return (
            f"На полке есть книги, удалите их перед удалением полки. "
            f"Текущий перечень полок: {current_shelves}."
        )

    del directories[shelf_to_delete]
    updated_shelves = ', '.join(directories.keys())
    return f"Полка удалена. Текущий перечень полок: {updated_shelves}."


def main() -> None:
    """Основной цикл обработки пользовательских команд."""
    prompt = (
        "\nДоступные команды (вводить на латинице):\n"
        "  book_info — найти название книги и автора по номеру\n"
        "  shelf     — узнать полку хранения по названию книги\n"
        "  all       — вывести полную информацию по всем книгам\n"
        "  add_shelf — добавить новую полку\n"
        "  del_shelf — удалить пустую полку\n"
        "  q         — выйти из программы\n\n"
        "Введите команду: "
    )

    while True:
        user_command = input(prompt).strip().lower()
        match user_command:
            case 'q':
                print("Программа завершает работу.")
                break
            case 'book_info':
                num = input("Введите номер книги: ").strip()
                print(find_book_info(num))
            case 'shelf':
                title = input("Введите название книги: ").strip()
                print(find_book_shelf(title))
            case 'all':
                print(get_all_info())
            case 'add_shelf':
                shelf = input("Введите номер новой полки: ").strip()
                print(add_shelf(shelf))
            case 'del_shelf':
                shelf = input("Введите номер полки для удаления: ").strip()
                print(delete_shelf(shelf))
            case _:
                print(f"Некорректная команда: {user_command}")


if __name__ == '__main__':
    main()
```


