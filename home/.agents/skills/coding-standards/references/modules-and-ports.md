# Modules, Ports, Adapters & Workflows

## Roles & dependency flow

**Domain Module**, **Application Service Module**, and **Adapter Module** name responsibilities, not mandatory folders or class suffixes. Dependencies point inward:

```txt
external input -> inbound Adapter -> Application Service -> Domain Module
                                           |
                                           +-> application-owned port -> outbound Adapter -> external system
```

An inbound Adapter may call a pure Domain Module directly when there is no authorization, policy, persistence, or effect sequencing. Only split code when it owns more than one reason to change:
- Business meaning, invariant, calculation, or legal transition → **Domain Module**
- Operation policy, authorization enforcement, or effect sequence → **Application Service**
- Protocol, framework, DB, runtime, or third-party API → **Adapter**
- Construction, config parsing, or resource wiring → **Composition root**

## Deep modules & deletion test

Hide substantial invariants, policy, sequencing, or translation behind a cohesive, low-burden interface. Avoid pass-through wrappers that merely forward calls or mirror tables.
- **Deletion test:** if deleting a module makes complexity disappear, it was waste; if complexity spreads across callers, it earns its keep.

## Domain Modules

Pure, deterministic, I/O-free abstract data types centered on one domain type or tight family. Co-locate type, parsers, smart constructors, combinators, predicates, legal transitions, formatting, and test arbitraries. May define pure permission decisions over parsed values; never authenticate, query storage, perform I/O, or expose transport DTOs. If using value classes: readonly fields, construct via `parse`/`make`, no hidden dependencies, no inheritance.

## Application Services

Own one cohesive capability (`PasswordReset`, `SubscriptionLifecycle`). Accept/return domain types with precise error unions, depend on narrow application-owned ports/services (Effect tags/layers or constructor injection — never dependency bags per call), and stay independent of HTTP/CLI/ORM/vendor types. Avoid vague `Manager`/`Processor`/`Helper` names unless established by the repo.

## Adapters & Composition Root

- **Inbound Adapters** (routes, resolvers, CLI commands, queue consumers) verify credentials into a parsed identity (`Principal`, `Session`), parse protocol input, invoke Application Service or pure Domain Module, and project outcomes.
- **Outbound Adapters** implement Application Service ports, translating raw DB rows/SDK values and external errors into domain types and tagged errors. Keep raw external types inside the Adapter or composition root.
- **Composition root** parses env/config, acquires resources, wires concrete Adapters/Layers to Services, and holds no domain rules or reusable translation.

## Application-owned ports & Adapter reuse audit

Define ports beside the Application Service in application terms using the smallest capability needed; a wider concrete Adapter satisfies narrow structural ports cleanly.

Before creating a new Adapter or Service:
1. Reuse an existing Adapter via a narrow dependency type.
2. Extend an existing Adapter if the method fits its cohesive capability and reason to change.
3. Create a new Adapter only when reuse/extension creates bad coupling.

Skip ADRs for routine feature modules; write an ADR for lasting architectural boundaries, shared patterns, provider strategies, or deliberate standard exceptions.

## Persistence

Avoid repository-per-table by default. Treat raw DB rows and ORM models as infrastructure projections; parse them into domain types inside persistence Adapters.

## Workflows, transactions & idempotency

Use ordinary calls or DB transactions for single-boundary work. Reach for durable workflows/sagas only when progress must survive crashes/redelivery, long delays, human approval, compensation, or multiple transaction boundaries.
- Adapters own safe short-lived technical retries; Application Services decide operation-level retries; durable workflows own crash-surviving retries.
- Never hold DB transactions open across network calls.
- Every retryable externally observable mutation needs an explicit idempotency strategy (idempotency key, unique constraint, dedup record, state-transition guard, or transactional outbox/inbox).
