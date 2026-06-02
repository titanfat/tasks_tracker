# Medical Task Tracker

Rails-приложение для task tracker модуля медицинской информационной системы. Проект реализует JSON API для задач, тегов и повторяемых задач, включая генерацию виртуальных occurrences только для запрошенного окна дат.

## Stack

- Ruby 3.4.4
- Rails 7.2
- PostgreSQL 16
- Docker / Docker Compose
- RSpec, FactoryBot, Faker, Shoulda Matchers
- Rswag / Swagger UI
- RuboCop Rails

## Local Run With Docker

Скопируйте переменные окружения:

```bash
cp .env.example .env
```

Соберите контейнеры:

```bash
docker compose build
```

Подготовьте базу данных и системные seed-данные:

```bash
docker compose run --rm api rails db:create db:migrate db:seed
```

Запустите приложение:

```bash
docker compose up
```

Приложение будет доступно на `http://localhost:3000`.

Healthcheck:

```bash
curl http://localhost:3000/up
```

## Commands

```bash
docker compose build
docker compose up
docker compose run --rm api rails db:create db:migrate db:seed
docker compose run --rm api bundle exec rspec
```

Сгенерировать Swagger/OpenAPI спецификацию:

```bash
docker compose run --rm api bundle exec rake rswag:specs:swaggerize
```

## API

Swagger UI доступен после запуска приложения:

```text
http://localhost:3000/api-docs
```

OpenAPI YAML:

```text
http://localhost:3000/api-docs/v1/swagger.yaml
```

Основные endpoints:

- `GET /api/v1/tasks`
- `GET /api/v1/tasks/:id`
- `POST /api/v1/tasks`
- `PATCH /api/v1/tasks/:id`
- `DELETE /api/v1/tasks/:id`
- `GET /api/v1/tags`
- `POST /api/v1/tags`
- `PATCH /api/v1/tags/:id`
- `DELETE /api/v1/tags/:id`
- `POST /api/v1/tasks/:task_id/tags/:tag_id`
- `DELETE /api/v1/tasks/:task_id/tags/:tag_id`
- `PATCH /api/v1/tasks/:task_id/occurrences/:date`

`GET /api/v1/tasks?from=2026-06-01&to=2026-06-30` возвращает обычные задачи из окна дат и occurrences повторяемых задач.

## Architecture

Приложение не `api_only`, но HTML-шаблоны не используются. API endpoints возвращают JSON через контроллеры и presenters.

Основные модели:

- `Task` - базовая задача с `title`, `description`, `due_date`, `status`.
- `Tag` - тег задачи. Системные теги защищены от изменения и удаления.
- `TaskTag` - join-модель many-to-many между задачами и тегами.
- `RecurrenceRule` - правило повторения задачи.
- `TaskOccurrence` - сохраненное состояние конкретного occurrence на конкретную дату.

JSON формируется plain presenters:

- `TaskPresenter`
- `TagPresenter`
- `RecurrenceRulePresenter`
- `TaskOccurrencePresenter`

Ошибки API возвращаются в едином формате:

```json
{
  "error": {
    "code": "unprocessable_entity",
    "message": "Validation failed",
    "details": {}
  }
}
```

## Recurring Tasks

Повторяемые задачи не материализуются бесконечным количеством записей в таблице `tasks`. Это важно, потому что правила без `ends_on` потенциально бесконечны, а создание всех экземпляров заранее приведет к неконтролируемому росту базы.

В базе хранится:

- одна базовая `Task`;
- одно правило `RecurrenceRule`;
- только измененные экземпляры в `TaskOccurrence`.

Occurrences генерируются сервисом `RecurringTasks::OccurrenceBuilder`. Он принимает `from` и `to`, вычисляет даты по `recurrence_rule` только для этого окна и возвращает виртуальные occurrences.

Если для даты уже есть запись `task_occurrences`, builder подставляет сохраненное состояние вместо виртуального. Поэтому отметка `done` для `2026-06-02` не меняет `2026-06-01` и `2026-06-03`.

Отмена или detached-изменение одного occurrence работает через:

```text
PATCH /api/v1/tasks/:task_id/occurrences/:date
```

Через этот endpoint можно:

- изменить `status` только выбранного occurrence;
- выставить `cancelled`;
- переопределить `title`, `description`, `due_date` только для выбранной даты.

Поддерживаемые recurrence kinds:

- `daily` - каждый n-й день;
- `monthly_day` - каждый месяц в конкретное число месяца;
- `specific_dates` - только заданные даты;
- `day_parity` - четные или нечетные дни месяца.

Edge cases:

- `monthly_day = 31` пропускает месяцы без 31 числа;
- recurrence без `ends_on` генерируется только в запрошенном окне;
- `specific_dates` вне `starts_on` / `ends_on` не попадают в результат.

## System Tags

Seed-файл создает обязательные системные теги:

- `отчетность`
- `операции`
- `звонок`

Их нельзя изменять и удалять, потому что они являются частью доменной модели и могут использоваться внешними процессами, отчетностью и фильтрами медицинской информационной системы. Защита реализована на уровне модели `Tag`; API возвращает `422`, если клиент пытается изменить или удалить системный тег.

## Assumptions

- API работает с датами в формате ISO 8601: `YYYY-MM-DD`.
- `status` задачи и occurrence имеет значения `pending`, `in_progress`, `done`, `cancelled`.
- `GET /api/v1/tasks` без пары `from/to` работает как список обычных задач с фильтрами по `due_date`, `from`, `to`, `statuses[]`.
- `GET /api/v1/tasks` с `from` и `to` возвращает календарное представление: обычные задачи и recurring occurrences.
- Для recurring task поле `due_date` у базовой задачи остается обязательным, но occurrence date вычисляется правилом повторения.
- Изменение `recurrence_rule` после создания задачи через `PATCH /api/v1/tasks/:id` не реализовано, чтобы не смешивать изменение базовой задачи и миграцию уже сохраненных occurrence overrides.
- Аутентификация и авторизация не входят в область тестового задания.
- Пагинация не реализована; для recurring задач размер ответа ограничивается запрошенным окном дат.

## History

История реализации доступна в [HISTORY.md](./HISTORY.md).
