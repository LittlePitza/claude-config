# NestJS

For the OOAM API and any other Nest service. The repository's existing modules are the pattern: read two neighbours before judging.

## Layers

- Controllers only translate HTTP: params in, service call, response out. Business rules, SQL and transactions live in services (or repositories).
- A service that imports another module's internals instead of its exported provider.
- Circular imports solved with `forwardRef` instead of moving the shared piece.

## Input [alto]

- DTOs with `class-validator` decorators for every field the client sends, and a global or route `ValidationPipe` with `whitelist: true` (and ideally `forbidNonWhitelisted`). Without it, extra fields reach the service.
- Params and queries transformed explicitly (`ParseIntPipe`, `ParseUUIDPipe`, or `transform: true` with typed DTOs); a string id compared to a number.
- Entities or raw rows returned straight to the client: they leak columns (passwords, internal flags). Map to a response DTO.

## Auth [alto]

- Every controller or route behind the guard the module uses; a new route without it is a finding.
- Role or permission checks inside the guard or a decorator, not repeated by hand (and forgotten) in each method.
- The user id comes from the request context set by the guard, never from the body.

## Data access

- Raw SQL built with template strings: use parameters. Check how the repository calls the database (TypeORM, Prisma, raw driver) and follow it.
- Several writes that must succeed together without a transaction; a transaction opened in one service and continued in another without passing the manager.
- `findOne` without checking for `null` before using the result; throw the matching `NotFoundException`.

## Errors

- Throwing plain `Error` from services when the repository uses Nest's HTTP exceptions or its own exception filter; catching an error just to rethrow a generic 500 without the cause.
- Exception filters that swallow the stack in logs.

## Config and lifecycle

- `process.env` read inside services instead of `ConfigService` (or the repository's config module), with validation at startup.
- Scheduled jobs (`@Cron`, intervals) that can overlap with themselves, or that run on every instance when there are several.
- Providers with request scope added without need: they are rebuilt on every request.

## Dates and money

- The time zone of the data source: OOAM integrations may report in a different zone than the database (for example a provider in UTC−5). Convert at the boundary, once.
- Amounts in floating point; use the repository's decimal handling and its rounding rule.
