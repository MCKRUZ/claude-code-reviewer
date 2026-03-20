---
name: end-session
description: Close the session and auto-generate a Quick code review. Alias for /review-changes quick with a session-closing message.
---

# /end-session

Close this session and generate a Quick review of all changes made.

## Instructions

1. Output to chat: `Closing session — generating Quick review...`
2. Execute the full `/review-changes quick` workflow as defined in `commands/review-changes.md`, **skipping STEP 6** (do not output the STEP 6 chat response — this command provides its own closing message below).
3. After the report is written, output to chat:

```
Session closed.
{N} files changed this session.
Quick review written to: .claude/reviews/{YYYYMMDD-HHMMSS}-review.html
```

If no changes were detected, output:
```
Session closed. No changes detected — nothing to review.
```

Note: `/end-session` does not accept arguments. The language level is determined by `.claude/reviewer.json` `default_level` field, or defaults to `standard` if absent.
