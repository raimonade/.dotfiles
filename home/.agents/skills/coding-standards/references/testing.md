# Testing & Property-Based Arbitraries

## Confidence order

Add an end-to-end test whenever behavior can be exercised through its real public entrypoint without unreliable third parties or unreasonable cost. Prefer:
1. End-to-end tests through real public entrypoints
2. Integration tests through real seams
3. Focused/property tests for pure Domain Modules
4. Unit tests for meaningful behavior (not implementation details)

## Real seams, no module mocks

Never use `vi.mock` or `jest.mock` for module mocking. Inject real seams instead:
- Effect services/layers
- Constructor-injected interfaces/classes
- Local DB substitutes (SQLite / local Postgres) when SQL/schema/transaction semantics matter
- Simple in-memory or fake external adapters

Assert observable outcomes (returned value/typed error, persisted state, emitted event, rendered response, recorded fake-adapter message). Avoid spy-driven `toHaveBeenCalledWith(...)` tests unless the interaction itself is the sole observable behavior.

## Property tests & arbitraries (`fast-check`)

Use `fast-check` where invariants beat examples: parsers/smart constructors, branded types, state machines, serialization roundtrips, normalization/idempotence, and lawful combinators.

Colocate tests and arbitraries beside the domain module they cover:

```txt
src/billing/
  invoice-number.ts
  invoice-number.test.ts
  invoice-number.arbitrary.ts
```

Tests must construct domain values through real parsers/smart constructors, never bypassing invariants with casts.
