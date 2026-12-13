---
name: coding-standards
description: Correct-by-construction TypeScript standards. Use for TypeScript engineering or when another skill needs the user's coding standards.
---
# TypeScript Coding Standards

Apply these standards to all new code and to the full behavior being refactored. Follow existing repo conventions only when compatible; contain weaker legacy patterns at the nearest boundary instead of copying them into new code or launching unrelated repo-wide migrations.

## Decision priority

1. Preserve correctness, safety, and debuggability.
2. Apply these standards to all new code and refactored behavior.
3. Follow compatible project architecture and conventions.
4. Contain incompatible existing patterns at the nearest boundary.
5. Leave unrelated legacy code untouched unless a broader migration is requested.
6. Document meaningful trade-offs with comments or ADRs.

## Core principles

- **Errors as values:** represent expected failures as typed tagged errors in the return type (`Effect` / `Schema.TaggedErrorClass` first, or a small local `Result<T, E>` union); throw/panic only for unrecoverable defects.
- **Parse, don't validate:** turn unknown boundary input into branded/domain types at the edge (`parseX`, `makeX`, `isX`). Never pass raw `DTO` shapes or `z.infer` transport types through core logic; never put `DTO`/`Dto` in symbol names.
- **Make illegal states unrepresentable:** model lifecycles with discriminated unions instead of boolean bags; avoid control-flow boolean parameters and `Partial<T>` domain inputs.
- **Deep, cohesive modules:** separate **Domain Modules** (pure types, invariants, transitions), **Application Services** (policy, effect sequencing via narrow application-owned ports), and **Adapters** (protocol/DB/SDK translation). Only add layers the behavior actually earns (run the deletion test).
- **Test through real seams:** E2E → integration → property (`fast-check`) → behavioral unit. Never use `vi.mock`/`jest.mock` for module mocking.
- **Strict TypeScript:** avoid `any`, `!`, and non-`as const` casts (rare casts need a `// SAFETY:` comment; rare `any` also needs an explicit lint ignore + justification). Direct imports over barrel files.
- **Discoverable by plain-text search:** 2–4 word domain-qualified exported names (`diffUserObjects`, `timeoutMs`), domain-prefixed filenames (no `utils.ts`/`helpers.ts`/`types.ts`), whole literal event/error strings (never interpolated prefixes), JSDoc on exports only for what the name + type cannot carry (include plain-words search phrases).

## Quick agent checklist (before & after editing)

- [ ] Inspected existing repo conventions for errors, schemas, DI, tests, telemetry, and adapters.
- [ ] Reused or extended existing Domain Modules, Application Services, and Adapters before adding new ones.
- [ ] Parsed untrusted inputs at the edge into domain/branded types; wrapped secrets in `Redacted<T>`.
- [ ] Modeled expected failures as precise typed error unions; preserved existing logging/tracing hooks.
- [ ] Kept effect dependencies as narrow application-owned ports; kept raw DB rows/SDK types inside Adapters.
- [ ] Tested observable behavior through public entrypoints and real seams (no module mocks or spy-only tests).
- [ ] Checked names, filenames, and error literals are uniquely greppable; removed dead code and redundant JSDoc.

## Deep references (load only when the task needs detail)

| Topic | Load when… | File |
|---|---|---|
| Errors, parsing, branded types, state machines, Redacted | Designing custom tagged errors, Effect/Zod boundary schemas, defect helpers, or lifecycle unions | [references/errors-and-parsing.md](references/errors-and-parsing.md) |
| Modules, ports, adapters, persistence, workflows | Structuring new modules/services/adapters, doing an adapter reuse audit, or handling retries/idempotency | [references/modules-and-ports.md](references/modules-and-ports.md) |
| Testing & `fast-check` arbitraries | Designing integration/DB tests or property-based tests & arbitraries | [references/testing.md](references/testing.md) |
| TypeScript style, discoverability, JSDoc, config | Writing casts/safety comments, naming/renaming symbols & files, writing JSDoc, or wiring startup config | [references/typescript-style.md](references/typescript-style.md) |
