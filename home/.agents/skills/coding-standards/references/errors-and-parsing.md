# Errors, Parsing, Branded Types & State Machines

## Adapting to existing codebases

Inspect the repo first for error handling, schema parsing, DI, testing, observability, adapters/services, and module layout. Apply these standards to all new and refactored behavior; translate incompatible legacy patterns at the nearest boundary while preserving existing logging, tracing, metrics, and error-reporting hooks.

## Expected failures are values

Every known failure mode (domain, parsing, authorization, integration, I/O, persistence, config, workflow) belongs in the return type as a custom tagged error, even when the immediate caller cannot recover. Translate to HTTP/CLI/retry/dead-letter outcomes at the outermost boundary.

Preferred order:
1. **Effect** (`Effect.Effect<A, E, R>` and `Schema.TaggedErrorClass` / `Data.TaggedError`) — primary default.
2. A small local tagged union when Effect is not in the repo:
   ```ts
   type Result<T, E extends Error> =
     | { readonly _tag: "ok"; readonly value: T }
     | { readonly _tag: "err"; readonly error: E };
   ```

Promise rejection is equivalent to throwing. Catch unclassified third-party rejections inside the owning Adapter and translate them into a known tagged error before crossing the Adapter boundary.

## Defects may throw or panic

Throw or die only for unrecoverable defects (violated internal invariants, impossible branches, temporary `notYetImplemented`, catastrophic runtime failure). Known startup/config failures are typed error values handled safely by the composition root.

Use shared defect helpers (`casesHandled(x: never): never`, `shouldNeverHappen(msg?: string): never`, `notYetImplemented(msg?: string): never`) instead of one-off `absurd`/`assertNever` helpers.

## Custom tagged errors

Extend `Schema.TaggedErrorClass` (in Effect) or `Error` with a stable `_tag = "..." as const`, useful message, structured safe context/telemetry fields, and optional `cause: unknown`. Keep error unions precise at module boundaries (`UserNotFound | UserStoreUnavailable`); avoid broad `AppError` unions except at entrypoints/rendering.

```ts
export class UserStoreUnavailable extends Error {
  readonly _tag = "UserStoreUnavailable" as const;
  constructor(
    readonly operation: "findActiveByEmail",
    readonly provider: "postgres",
    readonly cause: unknown,
  ) {
    super(`User store unavailable during ${operation}`);
  }
}
```

## Sensitive data & telemetry

Prefer end-to-end structured tracing with safe fields (domain IDs, operation names, provider names, state tags, retry counts, typed error tags). Never put secrets in errors, traces, logs, or snapshots. Wrap tokens/API keys/credentials at the boundary in `Redacted.Redacted` (Effect) or a local `Redacted<T>`, unwrapping only where the raw secret is required (usually an outbound Adapter).

## Parse, don't validate

Turn unknown boundary input into application/domain types before it enters inner code:
- `unknown -> CreateUserRequest -> CreateUserInput -> EmailAddress / UserId` (use a separate protocol type only when its shape differs meaningfully; never put `DTO`/`Dto` in symbol names).
- Do not thread `z.infer<typeof ...>` transport types through inner application code.
- Naming: `parseX` (untrusted input → typed value/error), `makeX`/`createX` (smart constructor from typed pieces), `isX` (type guard), `assertX` (rare; tests/framework boundaries). Avoid `validateX` when returning a parsed value.
- **Schemas:** use the repo's schema library (`Effect Schema` in Effect repos, Standard Schema for generic helpers, otherwise Zod 4, or small hand-written parsers when clearer).

## Branded types & correct construction

Brand primitive values that prevent realistic misuse: IDs (`UserId`, `OrgId`), parsed strings (`EmailAddress`, `NonEmptyString`, `Url`), constrained numbers (`PositiveInt`, `Cents`, `Percentage`), and units (`Milliseconds`, `Bytes`). Construct only via parsers/smart constructors. Push optionality outward; avoid `Partial<T>` inputs unless partiality is the real domain concept. Use capability-token parameter types (e.g. `OrgScopedDb`) for privileged operations.

## State machines & boolean blindness

Model meaningful lifecycle states as discriminated unions instead of boolean/nullable bags:

```ts
type Invoice =
  | { readonly _tag: "Draft"; readonly id: InvoiceId; readonly lines: NonEmptyArray<LineItem> }
  | { readonly _tag: "Sent"; readonly id: InvoiceId; readonly sentAt: Instant }
  | { readonly _tag: "Paid"; readonly id: InvoiceId; readonly paidAt: Instant };
```

Avoid control-flow boolean parameters (`createUser(input, true)` → `createUser(input, { emailVerification: "skip" })`). Booleans are fine as predicate return values (`isExpired`, `hasPermission`).
