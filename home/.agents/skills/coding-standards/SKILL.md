---
name: coding-standards
description: Correct-by-construction TypeScript standards. Use for TypeScript engineering or when another skill needs the user's coding standards.
---
# TypeScript Coding Standards

Repo instructions and lint rules win. Apply these standards to all new code and refactored behavior; contain incompatible legacy patterns at the nearest boundary instead of copying them into new code or launching unrelated migrations.

## Core principles

- **Errors as values:** represent expected failures as typed tagged errors in the return type (`Effect` with `Schema.TaggedError` / `effect/Result` first, or a small local `Result<T, E>` union); throw/die only for unrecoverable defects.
- **Parse, don't validate:** turn unknown boundary input into branded/domain types at the edge (`parseX`, `makeX`, `isX`). Never pass raw `DTO` shapes or `z.infer` transport types through core logic; never put `DTO`/`Dto` in symbol names. Wrap secrets in `Redacted<T>`.
- **Make illegal states unrepresentable:** model lifecycles with discriminated unions instead of boolean bags; avoid control-flow boolean parameters and `Partial<T>` domain inputs.
- **Deep, cohesive modules:** separate **Domain Modules** (pure types, invariants, transitions), **Application Services** (policy, effect sequencing via narrow application-owned ports), and **Adapters** (protocol/DB/SDK translation). Reuse before adding; only add layers the behavior earns (run the deletion test).
- **Test through real seams:** E2E → integration → property (`fast-check`) → behavioral unit. Never use `vi.mock`/`jest.mock` for module mocking.
- **Strict TypeScript:** avoid `any`, `!`, and non-`as const` casts (rare casts need a `// SAFETY:` comment; avoid lint-disables by fixing the type or boundary). Direct imports over barrel files.
- **Discoverable by plain-text search:** 2–4 word domain-qualified exported names (`diffUserObjects`, `timeoutMs`), domain-prefixed filenames (no `utils.ts`/`helpers.ts`/`types.ts`), whole literal event/error strings (never interpolated prefixes), and minimal comments/JSDoc following the repo's comment policy.

## Deep references (load only when the task needs detail)

| Topic | Load when… | File |
|---|---|---|
| Errors, parsing, branded types, state machines, Redacted | Designing custom tagged errors, Effect/Zod boundary schemas, defect helpers, or lifecycle unions | [references/errors-and-parsing.md](references/errors-and-parsing.md) |
| Modules, ports, adapters, persistence, workflows | Structuring new modules/services/adapters, doing an adapter reuse audit, or handling retries/idempotency | [references/modules-and-ports.md](references/modules-and-ports.md) |
| Testing & `fast-check` arbitraries | Designing integration/DB tests or property-based tests & arbitraries | [references/testing.md](references/testing.md) |
| TypeScript style, discoverability, config | Writing casts/safety comments, naming/renaming symbols & files, or wiring startup config | [references/typescript-style.md](references/typescript-style.md) |
