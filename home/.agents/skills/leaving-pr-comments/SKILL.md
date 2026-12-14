---
name: leaving-pr-comments
description: Use whenever leaving comments on GitHub.
disable-model-invocation: true
---

# Leaving PR Comments

Do **not** add any AI attribution to GitHub comments. No `> [!NOTE]` callout,
no `🤖 <model> responding on behalf of <user>` header, no "Written by an AI
agent" banner, no model or harness name, and no signature footer.

This applies to top-level PR comments, issue comments, inline review comments,
replies to bots or reviewers, and written explanations used before resolving or
dismissing feedback.

Before posting, check the entire comment, including quoted text and
attachments, for secrets and private details.

Write the comment itself in a direct style:

- Lead with the conclusion.
- Cite the relevant code, behavior, check, or reproduction.
- Keep it concise and avoid filler, canned thanks, or status narration.
- Distinguish verified facts from judgment.

Preview the final Markdown before posting so quoting and blank lines render
cleanly. After posting, verify that GitHub returned the comment or review URL.
Resolve a review thread only after its response was posted successfully.
