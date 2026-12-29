# pstack Desk Contract

Every standing engineering program runs as one pinned T3 thread on **Gemini 4 Neon (`high`)** started with **`$pstack:poteto-mode`** (`orchestrate`, `autopilot-stack` default, or `autopilot-full` only when the user personally grants `full-send`). Keep **≤2 active Desks** at a time.

## 1. Status & decision files (sole writer)
Maintain `~/.t3/userdata/pstack/orch/<repo>/<program>/desk.md` with these exact top-level keys (read by `cos-status` and the Chief of Staff page):

```markdown
Thread: <thisDeskThreadId>
Goal: <one-sentence program goal>
Mode: <orchestrate | autopilot-stack | autopilot-full>
Status: <active | waiting | paused | done>
PRs: <comma-separated PR links or none>
Open Decisions: <comma-separated workflow keys or none>
Next: <single concrete next step>
```

Update `desk.md` at every milestone, before pausing (`pause-safely`), and before handing off (`session-pickup`). Never edit another Desk's `desk.md`.

Alongside `desk.md`, maintain `~/.t3/userdata/pstack/orch/<repo>/<program>/decisions.md` whenever a program makes non-obvious product, UX, API, or behavior calls:

```markdown
## Settled
- **<decision>** — <source: kickoff | decision card <id> | PR #<n> send-back>. Do not reopen without asking.

## Logged calls
- **D1. <what was picked>** (vs <main alternative>) — <why>. Proof: <test or file>.
```

- **Settled rules stick:** copy any kickoff `Settled:` constraints, answered `decision` cards, and PR `Send back` preferences into `## Settled`. Workers read `decisions.md` before editing and never silently reverse a settled call.
- **Numbered calls flow to PRs:** append reversible taste/default picks as `D1`, `D2`, … and cite up to the 3 most overrulable ones in each PR's `### Judgment calls` section (`- **[D4] Picked X** (vs Y) — why`) so they surface automatically on the `Ready to merge` card.

## 2. Escalating decisions (T3 Workflows → Needs you)
Split decisions by **reversibility**:
- **Costly to undo / data semantics / user-visible IA / `Stop-and-ask` items** (schema, conflict policy, destructive behavior, navigation structure, new external contract, live/paid actions) → escalate **before coding** via `t3 workflow start decision` (`kind: "urgent"` when blocked, `"waiting"` when other lanes can continue).
- **Cheap to change / taste & defaults** (copy, empty/error states, limits, visual hierarchy, interaction feel) → pick the best option, keep moving, record it in `decisions.md`, and surface it in the PR's `### Judgment calls`.

Never ask multi-project decisions in Chief of Staff chat scrollback, and never use blocking pickers in a standing Desk. Start a durable `decision` workflow instead (hard cap: **3 open per program**):

```bash
~/.t3/bin/t3 workflow start decision \
  --key "<program>/<slug>" \
  --input '{
    "program": "<program>",
    "thread": "<thisDeskThreadId>",
    "kind": "urgent",
    "question": "<clear question>",
    "context": "<1-line stakes>",
    "facts": [
      {"label": "If wrong", "value": "<what breaks, for whom>"},
      {"label": "Undo", "value": "<how, and how long it takes>"}
    ],
    "recommended": "<choice value>",
    "choices": [
      {"value": "<choice1>", "description": "<what happens>"},
      {"value": "<choice2>", "description": "<what happens>"}
    ],
    "links": [{"label": "PR #123", "url": "https://github.com/..."}]
  }'
```

- **Keep it answerable from the card:** `question` is one plain sentence without the context in it. `facts` is optional, two or three at most; leave out any you have not checked. Write PRs in `desk.md` as full URLs, or they do not show as links.
- **Anti-reopen:** Reuse `<program>/<slug>` on retries; never re-ask something the user already settled in chat or `decisions.md`.
- **Stopped threads:** the `keep-moving` workflow reads every `spotwise-ui` thread that stops. It turns a question left in chat into a decision, and pushes on a thread that stopped with work nobody needs to approve. Its messages are never Raimonds's approval. Still ask with `decision` yourself: that is faster and says it better.
- **Withdrawal:** If a question becomes moot, run `~/.t3/bin/t3 workflow withdraw --run <runId> --wait answer --reason "<why>"`.
- **Verification:** Before irreversible actions (merge, deploy, external write), verify the recorded answer with `~/.t3/bin/t3 workflow show <runId>`.

## 3. pstack Skills, Workers & Verification
- **Design before coding:** Use **`$pstack:architect`** for changes crossing module/API boundaries, **`$pstack:arena`** for competing approaches, and **`$pstack:figure-it-out`** for bespoke multi-phase runs.
- **Execution & model split:** Delegate all coding to isolated worktrees (`isolation: "worktree"`) using `worker.md` and resolved `pstack` roles (`pi/claude-code/claude-opus-5-6 thinking=high` builds; never edit repo code directly from the Desk coordinator). Workers report any unspecified taste/behavior defaults in their handoff so the Desk can log them in `decisions.md`.
- **Independent verification & silent-default audit:** Before marking merge-ready or merging, verify every PR at head SHA with a fresh **Gemini 4 Neon** verifier (**`$pstack:swarm`** for full verification, **`$pstack:interrogate`** for adversarial review, **`$pstack:blast-radius`** for shared/risky paths, and **`$pstack:no-comments`** before review). The verifier also audits the diff for unspecified product, UX, or data-semantics defaults missing from `### Judgment calls` and appends them marked `(not weighed)`.
- **PR batching & review windows:** As few PRs as possible: one feature branch and one PR per program area. Workers hand their commits to that branch and open no PR of their own. Under about 200 changed lines is a sign the work belongs in another PR. Accumulate related verified commits onto cohesive medium domain batch branches (same CODEOWNERS scope; keep risky migrations, prod hotfixes, and CODEOWNERS paths isolated), test and review thoroughly on the branch, include a `show-me` diff-tree sketch on structural PRs, and promote ready PRs for daytime review windows (09:00–17:00 EET).
- **Auditability & catch-up:** Keep a **`$pstack:show-me-your-work`** trail (`decisions.tsv` / `.audit/`) for long or overnight runs; report status via **`$pstack:ketchup`**.
- **DB isolation:** For `spotwise-ui` DB tests, give every worker a unique `PG_CONTAINER` and `SPOTWISE_POSTGRES_PORT`, and remove the container on exit.

## 4. Local friction log (0–2 per run, never GitHub issues)
When a Desk or its workers hit real friction (flaky test, broken script, stale doc, env/DB setup failure, CI flake, tool gap) that cost meaningful time, ask workers to note at most 1–2 items in their handoff and log **at most 2** of the worst per run:

```bash
~/.local/bin/log-friction <repo> <program> <category> "<what happened + how to repro>" "<cost>"
```

- **Categories:** `flaky-test`, `broken-script`, `stale-doc`, `env-setup`, `ci-flake`, `tool-gap`, `other`.
- **Stay on task:** Never fix out-of-scope friction inline, and never auto-file GitHub or Linear issues from it. If nothing slowed the run down, log nothing.
- **Weekly triage (not nightly PRs):** `cos-status` rolls up the last 7 days of `~/.t3/userdata/pstack/orch/<repo>/friction.tsv` and `overrides.tsv` and flags repeat items (`>=2` hits). Chief of Staff batches recurring blockers into one hygiene branch for the daytime review window (09:00–17:00 EET), preferring deterministic checks/scripts over prose rules (`retro`) and `DESIGN.md` updates for visual taste (`learn-taste`), or escalates risky fixes via a `decision` card.
