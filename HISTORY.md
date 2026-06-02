# History

## Current

- Добавлена поддержка повторяемых задач через `RecurrenceRule` и `TaskOccurrence`.
- Реализована генерация virtual occurrences только для запрошенного окна дат.
- Добавлена Swagger/OpenAPI документация через rswag.
- Покрытие request specs и service specs: CRUD, tags, recurring tasks, occurrences, Swagger docs.
- Убраны N+1 на тегах/recurrence preload, добавлены транзакции для комплексного create/update задач и DB constraints для enum statuses.
