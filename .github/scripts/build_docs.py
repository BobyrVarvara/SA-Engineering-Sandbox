import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def count_files(directory: Path, pattern: str) -> int:
    if not directory.exists():
        return 0
    return len(list(directory.glob(pattern)))


def build_stats_table() -> str:
    req_examples = count_files(ROOT / "requirements" / "notes", "example-*.md")
    req_guides = count_files(ROOT / "requirements" / "notes", "guide-*.md")
    req_templates = count_files(ROOT / "requirements" / "notes", "template-*.md")
    diag_notes = count_files(ROOT / "diagrams" / "notes", "*.md")
    diag_images = len([
        p for p in (ROOT / "diagrams" / "img").glob("*")
        if p.suffix.lower() in {".png", ".jpg", ".jpeg", ".svg"}
    ]) + len([
        p for p in (ROOT / "architecture" / "video-hosting" / "img").glob("*")
        if p.suffix.lower() in {".png", ".jpg", ".jpeg", ".svg"}
    ])
    api_specs = count_files(ROOT / "api" / "src", "*.yaml") + count_files(ROOT / "api" / "src", "*.json")
    sql_scripts = count_files(ROOT / "db", "*.sql")
    sql_guides = count_files(ROOT / "db", "guide-*.md")
    py_examples = count_files(ROOT / "python" / "notes", "example-*.md")
    py_guides = count_files(ROOT / "python" / "notes", "guide-*.md")
    git_guides = count_files(ROOT / "git", "guide-*.md")

    total_guides = req_guides + sql_guides + py_guides + git_guides

    lines = [
        "| Направление | Что внутри | Количество |",
        "| :--- | :--- | :---: |",
        f"| **Требования и продуктовый анализ** | Сквозные проекты (CJM, SRS, бэклог) и практические кейсы | **{req_examples} кейсов** |",
        f"| **Диаграммы и архитектура** | BPMN 2.0, IDEF0, UML (Use Case, Class, Activity), System Design | **{diag_notes} кейсов / {diag_images} схем** |",
        f"| **API и интеграции** | Спецификации OpenAPI 3.0 (YAML) и коллекции автотестов Postman | **{api_specs} файлов** |",
        f"| **Базы данных и SQL** | Практические SQL-скрипты (DDL/DML, CTE, оконные функции, PL/pgSQL) | **{sql_scripts} скриптов** |",
        f"| **Python и анализ данных** | Скрипты обработки логов, алгоритмы и задачи в Pandas | **{py_examples} кейсов** |",
        f"| **Шаблоны и шпаргалки** | Готовые шаблоны документов (`{req_templates}`) и рабочие конспекты (`{total_guides}`) | **{req_templates + total_guides} документов** |",
    ]
    return "\n".join(lines)


def fix_relative_paths(text: str, folder_prefix: str) -> str:
    if not folder_prefix:
        return text
    text = text.replace("./../img/", f"./{folder_prefix}/img/")
    text = text.replace("../img/", f"./{folder_prefix}/img/")
    text = text.replace("./img/", f"./{folder_prefix}/img/")
    text = text.replace("./../src/", f"./{folder_prefix}/src/")
    text = text.replace("../src/", f"./{folder_prefix}/src/")
    text = text.replace("./src/", f"./{folder_prefix}/src/")
    text = text.replace("./notes/", f"./{folder_prefix}/notes/")
    text = re.sub(
        r"\(\./([a-zA-Z0-9_-]+\.(?:sql|md|yaml|json|bpmn))\)",
        rf"(./{folder_prefix}/\1)",
        text,
    )
    return text


def render_spoiler(rel_path: str, title: str, root_prefix: str = "", code_lang: str = "", large_summary: bool = False) -> str:
    file_path = ROOT / rel_path
    if not file_path.exists():
        return f"<!-- Файл не найден: {rel_path} -->"

    raw_text = file_path.read_text(encoding="utf-8").strip()

    if code_lang:
        body = f"```{code_lang}\n{raw_text}\n```"
    else:
        raw_lines = raw_text.splitlines()
        body_lines = raw_lines[1:] if raw_lines and raw_lines[0].startswith("# ") else raw_lines
        body = "\n".join(body_lines).strip()
        body = re.sub(r"^(#{1,4})\s+", lambda m: "#" * (len(m.group(1)) + 2) + " ", body, flags=re.MULTILINE)
        if root_prefix:
            body = fix_relative_paths(body, root_prefix)

        link_target = f"./{rel_path.split('/', 1)[1]}" if not root_prefix else f"./{rel_path}"
    summary_tag = f"<summary><h3>{title}</h3></summary>" if large_summary else f"<summary><b>{title}</b></summary><br>"
    footer_link = (
        f"📁 [Перейти в раздел целиком]({link_target})"
        if large_summary
        else f"📄 [Открыть исходный файл]({link_target})"
    )

    return (
        f"<details>\n"
        f"{summary_tag}\n\n"
        f"{body}\n\n"
        f"{footer_link}\n"
        f"</details>"
    )




def replace_block(text: str, marker: str, replacement: str) -> str:
    pattern = re.compile(
        rf"(<!-- START_{marker} -->).*?(<!-- END_{marker} -->)",
        flags=re.DOTALL,
    )
    return pattern.sub(lambda m: f"{m.group(1)}\n{replacement}\n{m.group(2)}", text)


def update_section_readme(readme_rel: str, blocks: dict) -> None:
    readme_path = ROOT / readme_rel
    if not readme_path.exists():
        return
    content = readme_path.read_text(encoding="utf-8")
    for marker, items in blocks.items():
        rendered = "\n\n".join(
            render_spoiler(path, title, code_lang=lang)
            for path, title, lang in items
        )
        content = replace_block(content, marker, rendered)
    readme_path.write_text(content, encoding="utf-8")


def update_all_sections() -> None:
    update_section_readme(
        "requirements/README.md",
        {
            "CLINIC_SPOILERS": [
                ("requirements/notes/example-clinic-cjm.md", "🗺️ Карта пользовательского пути (CJM): клиника «Запись на приём»", ""),
                ("requirements/notes/example-clinic-requirements.md", "📋 Формализованный реестр требований: клиника «Запись на приём»", ""),
                ("requirements/notes/example-clinic-srs.md", "📜 Спецификация требований к ПО (SRS IEEE 830–1998): клиника «Запись на приём»", ""),
                ("requirements/notes/example-clinic-backlog-and-roadmap.md", "🗓️ Бэклог и план-график разработки (Roadmap): клиника «Запись на приём»", ""),
            ],
            "WEATHER_SPOILERS": [
                ("requirements/notes/example-weather-cjm.md", "🗺️ Карта пользовательского пути (CJM): приложение «Погода»", ""),
                ("requirements/notes/example-weather-requirements.md", "📋 Формализованный реестр требований: приложение «Погода»", ""),
                ("requirements/notes/example-weather-srs.md", "📜 Спецификация требований к ПО (SRS IEEE 830–1998): приложение «Погода»", ""),
                ("requirements/notes/example-weather-user-stories.md", "📝 Пользовательские истории и критерии приёмки: приложение «Погода»", ""),
                ("requirements/notes/example-weather-backlog-and-roadmap.md", "🗓️ Бэклог и план-график разработки (Roadmap): приложение «Погода»", ""),
            ],
            "REQ_CASES_SPOILERS": [
                ("requirements/notes/example-alarms-requirements.md", "⏰ Формализованный реестр требований: приложение «Будильник»", ""),
                ("requirements/notes/example-notes-requirements.md", "🗒️ Формализованный реестр требований: приложение «Заметки»", ""),
                ("requirements/notes/example-counterparty-data-flow.md", "🏢 Спецификация экранной формы и ФЛК: Карточка поставщика (Юрлицо РФ)", ""),
                ("requirements/notes/example-photobooth-requirements.md", "📸 Требования и сценарии использования: терминал моментальной печати («Фотоавтомат»)", ""),
                ("requirements/notes/example-fitting-room-use-case.md", "👗 Сценарий использования (Use Case): бронирование товара для примерки", ""),
                ("requirements/notes/example-travel-business-model-canvas.md", "✈️ Business Model Canvas: фоторедактор для тревел-блогеров", ""),
                ("requirements/notes/example-telecom-support-interview.md", "🎙️ Подготовка к интервью с заказчиком: служба техподдержки", ""),
                ("requirements/notes/example-restaurant-website-mindmap.md", "🧠 Декомпозиция предметной области (MindMap) в Miro", ""),
            ],
            "REQ_GUIDES_SPOILERS": [
                ("requirements/notes/guide-documentation-and-srs.md", "📚 Документирование в IT-проектах, стандарты SRS / ТЗ", ""),
                ("requirements/notes/guide-requirements-vigers.md", "📚 Классификация требований по Карлу Вигерсу", ""),
                ("requirements/notes/guide-user-stories-invest.md", "📚 User Stories, INVEST, Критерии приёмки и MoSCoW", ""),
                ("requirements/notes/guide-requirements-management.md", "📚 Согласование и управление изменениями требований", ""),
                ("requirements/notes/template-cjm.md", "📄 Шаблон: Карта пользовательского пути (CJM)", ""),
                ("requirements/notes/template-srs-ieee830.md", "📄 Шаблон: Спецификация требований к ПО (SRS IEEE 830)", ""),
                ("requirements/notes/template-requirements-formalization.md", "📄 Шаблон: Формулирование требований (синтаксис Вигерса / EARS)", ""),
                ("requirements/notes/template-mindmap.md", "📄 Шаблон: Интеллект-карта предметной области (MindMap)", ""),
            ],
        },
    )

    update_section_readme(
        "diagrams/README.md",
        {
            "DIAGRAMS_SPOILERS": [
                ("diagrams/notes/example-hotel-and-coursework-bpmn-idef0.md", "🔄 Моделирование бизнес-процессов (BPMN 2.0 / IDEF0)", ""),
                ("diagrams/notes/example-rent-use-case-diagram.md", "🗺️ Use Case диаграмма: сервис краткосрочной аренды жилья", ""),
                ("diagrams/notes/example-fuel-cards-activity-diagram.md", "⚡ Диаграмма активности (Activity Diagram): поддержка топливных карт", ""),
                ("diagrams/notes/example-tree-class-diagram.md", "🧩 Диаграмма классов (Class Diagram): объектная модель", ""),
                ("diagrams/notes/template-plantuml.md", "📄 Шаблоны и шпаргалка по PlantUML", ""),
            ],
        },
    )

    update_section_readme(
        "api/README.md",
        {
            "API_SPOILERS": [
                ("api/notes/rest-api-cinema-iskorka.md", "🎬 Проектирование REST API: Кинотеатр «Искорка» (Описание и методы)", ""),
                ("api/src/cinema-iskorka-openapi-v1.yaml", "📄 OpenAPI v1.0 (YAML): базовое расписание и бронирование", "yaml"),
                ("api/src/cinema-iskorka-openapi-v2.yaml", "📄 OpenAPI v1.1 (YAML): пагинация limit/offset, XML и ошибки", "yaml"),
                ("api/src/cinema-iskorka-openapi-v3.yaml", "📄 OpenAPI v2.0 (YAML): бонусные карты, начисления и отчёты", "yaml"),
                ("api/notes/postman-api-testing.md", "🧪 Тестирование REST API в Postman (CRUD и автотесты)", ""),
                ("api/src/postman-users-crud.json", "📦 Коллекция запросов Postman (JSON)", "json"),
            ],
        },
    )

    update_section_readme(
        "db/README.md",
        {
            "DB_SCRIPTS_SPOILERS": [
                ("db/ddl_schema_design.sql", "🏗️ Проектирование реляционной схемы M:N и ограничения (DDL/DML)", "sql"),
                ("db/joins_aggregations.sql", "🔗 Сложные JOIN, группировки и бизнес-метрики (DML)", "sql"),
                ("db/window_functions_cte.sql", "📊 Оконные функции, CTE и рекурсивный обход иерархий (WITH RECURSIVE)", "sql"),
                ("db/postgres_performance.sql", "⚡ Оптимизация запросов: EXPLAIN ANALYZE и MATERIALIZED VIEW", "sql"),
                ("db/advanced_sql_features.sql", "⚙️ Транзакции (SAVEPOINT), права доступа (DCL) и PL/pgSQL (триггеры, функции)", "sql"),
            ],
            "DB_GUIDES_SPOILERS": [
                ("db/guide-sql.md", "📚 SQL и PostgreSQL: порядок выполнения запросов, JOIN и оконные функции", ""),
                ("db/guide-sql-advanced.md", "📚 PostgreSQL: проектирование, нормализация (1НФ–5НФ), транзакции и триггеры", ""),
            ],
        },
    )

    update_section_readme(
        "python/README.md",
        {
            "PYTHON_CASES_SPOILERS": [
                ("python/notes/example-data-processing-and-logs.md", "📂 Обработка JSON/CSV-логов без перегрузки памяти, метрики и даты", ""),
                ("python/notes/example-library-system.md", "📖 Консольное приложение учёта библиотечного фонда (match / case)", ""),
                ("python/notes/example-pandas-data-analysis.md", "📊 Анализ и трансформация табличных данных в Pandas", ""),
            ],
            "PYTHON_GUIDES_SPOILERS": [
                ("python/notes/guide-python-basics.md", "📚 Основы Python для системного аналитика", ""),
                ("python/notes/guide-python-pandas.md", "📚 Pandas для системного аналитика (шпаргалка перехода с SQL)", ""),
            ],
        },
    )

    update_section_readme(
        "git/README.md",
        {
            "GIT_GUIDES_SPOILERS": [
                ("git/guide-git.md", "📚 Шпаргалка по работе с Git и GitHub", ""),
                ("git/guide-markdown.md", "📚 Шпаргалка по оформлению документации в Markdown", ""),
            ],
        },
    )


def update_root_readme() -> None:
    readme_path = ROOT / "README.md"
    if not readme_path.exists():
        return

    sections = [
        ("requirements/README.md", "📐 1. Анализ и проектирование требований", "requirements"),
        ("diagrams/README.md", "🔄 2. Диаграммы и моделирование процессов (BPMN, IDEF0, UML)", "diagrams"),
        ("architecture/video-hosting/README.md", "🏗️ 3. Проектирование архитектуры систем (Видеохостинг до 50 ГБ)", "architecture/video-hosting"),
        ("api/README.md", "🌐 4. Проектирование и тестирование API (OpenAPI 3.0 и Postman)", "api"),
        ("db/README.md", "🗄️ 5. Базы данных и SQL-аналитика (PostgreSQL)", "db"),
        ("python/README.md", "🐍 6. Python и анализ данных (Логи, алгоритмы, Pandas)", "python"),
        ("git/README.md", "🐙 7. Git, Markdown и контроль версий (Шпаргалки)", "git"),
    ]

    rendered_sections = [
        render_spoiler(path, title, root_prefix=prefix, large_summary=True)
        for path, title, prefix in sections
    ]

    content = readme_path.read_text(encoding="utf-8")
    content = replace_block(content, "STATS_TABLE", build_stats_table())
    content = replace_block(content, "SANDBOX_SECTIONS", "\n\n".join(rendered_sections))
    readme_path.write_text(content, encoding="utf-8")



if __name__ == "__main__":
    update_all_sections()
    update_root_readme()
