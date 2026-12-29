---
name: file-pr
description: File or update a concise pull request with real evidence and a one-step way for the reviewer to try it. Use whenever opening, filing, creating, or updating a pull request or its description.
---

# File PR

A reviewer should understand the change, see that it works, and be able to try it within a minute. Prose that describes a change is a claim, not evidence.

## 1. Before filing

- **Does this need its own PR?** Look for an open branch or PR of ours in the same area and add the commits there. Under about 200 changed lines is a sign it belongs in another PR. Exceptions: a risky migration, a production hotfix, a CODEOWNERS-gated path, or work that must ship on a different day.
- Check whether a PR for this branch already exists. Review the diff locally against the base branch (usually `origin/main`) to confirm its contents match the goal.
- **Autonomy:** for routine low-risk changes with green checks, open or update the PR directly without waiting for draft approval, unless the user asked to review the body first.
- Check the title, description, quotes, and attachments for secrets and customer/private material before submission.
- Keep the repository's PR template if it has one (the repo's template wins over the defaults below). No AI attribution or `Co-Authored-By` trailers (`BASE.md`).

## 2. Title

PR titles usually become commit messages, so follow the repository's title conventions. Prefer a concise, human-readable title that explains why the change matters:

- ❌ `perf(server): negotiate permessage-deflate on the websocket`
- ✅ `perf(server): cut websocket frame size by 70%+ with gzipping`

## 3. Description structure

Write the description the way you would explain the work to a colleague. Don't label the parts ("Why:", "Proof:", "Checks:"): that reads like a form. Use a heading only where a section has real content, such as `### Before and after`. Skip what doesn't apply.

1. **Opening paragraph:** open with a simple explanation of the problem based on the user's original prompt, then briefly explain the solution (real numbers when there are any). Never lead with an implementation inventory:
   - ❌ "Removed implicit workspace carry-over from every 'new thread' entry point... Deleted buildContextualThreadOptions..."
   - ✅ "My 'new worktree' default was ignored when starting new threads on existing worktrees. Super unintuitive. Now your preferences always apply."
2. **How to try it:** right after the opening, give the fastest way to try the change, ready to copy and introduced by a plain sentence:
   - **Page or UI:** the preview deployment URL of the changed page itself (from the deploy bot/status + path), not the deployment root.
   - **Package or CLI:** one command that runs the PR build (e.g. `npx https://pkg.pr.new/<package>@<pr> <command>`).
   - **API:** a snippet someone can paste.
   - **No preview or PR build yet:** the local command, and say the link will follow.
   Open each link once to verify it serves the change.
3. **Evidence:** show it works with evidence that fits the change:

   | Change | Evidence |
   | --- | --- |
   | UI | Before and after screenshots of the same element, same viewport and crop (plus phone width when layout is involved). Short video for motion, hover, or multi-step flows. Capture with `preview_*` or `browse`. |
   | CLI or build | Real output of the same command before and after, exit code included. Never retype or tidy it. |
   | Bug fix | Input and result before and after, and the regression test that failed first. |
   | Performance | What you measured and how (machine, runs, inputs), numbers on both sides, and variance across runs. |
   | AI or agent behaviour | Same real prompts on both sides, grading method, time/cost, and where grading is unreliable. |
   | New API or feature | The code someone writes to use it. |
   | Anything else | A small table, diagram, or HTML comparison. |

4. **Context the diff can't show:** trade-offs, migrations, what you tried that didn't work, what's left to do. For structural or multi-file changes, include one compact `diff`-formatted call-tree, component-tree, file-layout, or state-flow sketch (`show-me` style) so a reviewer grasps the new shape before reading hunks.
5. **Judgment calls (optional — omit on mechanical fixes/refactors):** when the PR settled taste, product, UX, or behavior defaults the user's request and repo conventions left open, add a `### Judgment calls` heading with at most 3 bullets, most likely to be overruled first, using this exact bullet shape (parsed by PR merge cards):
   - `- **<what you picked>** (vs <main alternative>) — <short why>`
   - Prefix with `[D<n>]` when tied to a Desk `decisions.md` entry, and note `(not weighed)` if caught in post-build review rather than weighed upfront. Skip the section completely if there were no real judgment calls.
6. **What CI doesn't show:** in plain sentences, note any check that failed, checks you ran locally that CI doesn't run, manual checks (real device, real project, browser), and what remains unverified. Don't restate green CI checks the reviewer already sees unless the repo's PR template asks for them.
7. **ELI5:** two or three plain sentences someone outside the project would follow, in `<details><summary>ELI5</summary> … </details>` at the end.

Keep prose short. Never spend it on file lists, commit lists, or restating the diff. Snippets and captured output are evidence, not prose.

## 4. Keep it honest

- "After" is the current branch; "Before" is production, the base branch, or the last deploy. Never revert or stash in your active checkout to fake a "before"; when you need a clean local base run, use a temporary `git worktree` inside `$(mktemp -d)` so `git status --short` stays clean.
- Look at every capture before embedding it, and check that every image URL loads.
- Embed evidence rather than only describing it. Use only real captured output—never invent numbers or leave placeholders. A code or `diff` block holds real output only; write summaries ("31 passed") as a sentence.
- Capture demo or sanitised data only: no real users, tokens, emails, or private messages.
- Report limits and failures too; never drop a caveat to keep the description short.
- Never commit screenshots or videos to the branch; upload them to the PR (or say why you couldn't).
- **Security fixes:** don't publish a reproduction, payload, or exploit in a public PR; describe impact at a high level and follow the project's security policy.

## 5. Submitting and comments

- Follow the repository's draft/ready policy (e.g., open as a draft when the repo gates CI runners on ready PRs); otherwise open a real PR so review bots run.
- Attach local screenshots/videos without committing them (`gh` 2.99+): write `body.md` in a temp folder with relative media paths (`./before.png`), then run `gh pr edit <n> --body-file body.md --attach ./before.png --attach ./after.png`, read the body back to verify every URL loads (videos append to the end of the body — move them under their caption), and delete the temp folder.
- If `gh pr create` fails on GraphQL rate limits, open it through REST with `gh api repos/<owner>/<repo>/pulls -f title=... -f head=... -f base=... -F body=@<file>`.
- If the user also asked to babysit it, continue with `~/.agents/skills/babysit-pr/SKILL.md`.
- Do not post a follow-up PR comment unless it serves the user's request. When posting a GitHub comment, lead with the conclusion, cite code/checks, avoid filler and AI attribution, verify GitHub returned the comment URL, and resolve a review thread only after its reply succeeded.
