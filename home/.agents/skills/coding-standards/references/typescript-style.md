# TypeScript Style, Discoverability, JSDoc & Configuration

## Strict TypeScript & immutability

Prefer `strict: true`, `noUncheckedIndexedAccess: true`, `exactOptionalPropertyTypes: true`, `noImplicitOverride: true`, and `noFallthroughCasesInSwitch: true`. Prefer `readonly` properties and `ReadonlyArray<T>` in domain/application types; localize mutation inside imperative-shell internals or adapters.

## Casts, `any`, and non-null assertions

Avoid `any`, `!`, and `as Type` casts (`as const` is fine). Never use `!` — branch, parse, or refine instead.
Rare casts (generic helpers, branding internals, interop) require a `// SAFETY:` comment explaining why TS cannot express the invariant:

```ts
// SAFETY: parseEmailAddress normalized and verified the string before branding; callers cannot bypass this parser.
return normalized as EmailAddress;
```

Rare `any` also requires a targeted lint-disable comment with its safety justification.

## Discoverable naming & file layout (plain-text searchability)

Coding agents navigate by plain-text search, not hover/LSP:
- **2–4 word domain-qualified exported names** (`diffUserObjects`, `queueEventForDispatch`, `formatDurationMs`, `timeoutMs`, `isTrialOrg`). Give generic verbs their object (`sanitizeEmailHtml`, not `sanitize`). Don't rely on folder paths to disambiguate generic names.
- **One definition site, one spelling:** move shared helpers instead of copying; stick to the repo's existing term (`orgId` vs `organizationId`). Rename in the same commit when behavior or visibility changes.
- **No bare-role filenames:** never `utils.ts`, `helpers.ts`, `common.ts`, `misc.ts`, `config.ts`, `types.ts`. Prefix with the domain (`billing-plan-config.ts`, `email-address.ts`). One tiny explicit shared-primitives module is fine for `casesHandled`, `shouldNeverHappen`, `notYetImplemented`, `Redacted`, and broad type utilities.
- **One searchable concept per file; thin orchestrators:** answer "where is X done?" in a module named after X; colocate `foo.test.ts` next to `foo.ts`; mark dead ends `@deprecated` with the replacement path.
- **Keep strings whole:** never interpolate event names, flags, or error-message prefixes (`` `Webhook signature mismatch for ${id}` ``, never `` `${prefix}: mismatch` ``) so log/event strings grep straight to source.
- **Imports/exports:** direct imports from the owning file (avoid barrel `index.ts` re-export layers by default); namespace imports (`import * as EmailAddress from "./email-address"`) for domain modules; `import type` / `export type` for types; export only public API; avoid TS `namespace`.

## Comments & JSDoc

Comments explain invariants, trade-offs, non-obvious domain rules, and `SAFETY` proofs — never obvious code. If a comment states a unit, audience, or boolean meaning, rename the symbol instead.
- Document exported symbols/public members only when adding something the name and type cannot carry (why, constraints, external behavior) — and include the plain spaced-out search phrase (`Checks whether the user session has expired.` above `SessionExpiryChecker`).
- Never use `@inheritDoc` / `@inherit`. Use `@throws` only for unrecoverable defects or framework-required throws, never expected typed errors.

## Configuration & resources

Parse env/config once at startup into typed/branded/redacted config; never scatter `process.env` reads through inner code. Avoid import-time side effects (no servers, connections, or I/O at module top level) and mutable global singletons. Inject `Clock` / `Random` services (or pass explicit `now`/random values into pure domain functions) and manage resource lifecycles in bootstrap or Effect Layers.
