# Phase 4 Handoff — Planning → Implementation

## Planning Summary

1. **5 sections, sequential execution** — S-001 (Scaffold) → S-002 (Change Discovery) → S-003 (Quick Narrative) → S-004 (HTML Template) → S-005 (Deep + Graph). Each section gates the next.
2. **Token overhead kill gate after S-003** — Quick mode must be ≤10% overhead before any further work. This is non-negotiable.
3. **Pure Claude Code skill** — zero scripts, zero external dependencies. Implementation is entirely markdown prompt files.
4. **Interwoven blog-article format** — The HTML report tells a story chapter by chapter, with inline diff snippets woven into each chapter, not separated. This is the core UX insight from Phase 2.
5. **SVG graph is P1 (nice to have)** — connection table is the required fallback. Don't block S-005 delivery on graph quality.
6. **Test with real sessions** — this SDLC project itself has rich multi-file sessions that serve as excellent test data.

---

## What to Build First

Start with S-001: create `plugin.json`, `SKILL.md`, `commands/review-changes.md` (stub), `commands/end-session.md` (stub), and `README.md`. Verify `/review-changes quick` invokes without error. Also prototype the Stop hook invocation syntax during this section.

---

## File Layout (Target Repo: claude-code-reviewer)

```
claude-code-reviewer/
├── plugin.json                  # S-001
├── SKILL.md                     # S-001
├── README.md                    # S-001
└── commands/
    ├── review-changes.md        # S-001 stub → S-002/S-003/S-004/S-005 fill
    └── end-session.md           # S-001 stub → delegates to review-changes quick
```

---

## Interface Contracts (Implementation Reference)

| From | To | Contract |
|------|-----|---------|
| S-002 | S-003 | Change manifest: `changes[]` with filepath, status, tool_diff, git_diff |
| S-003 | S-004 | Narrative block: session_arc, chapters[], connection_table[], file_count, mode, timestamp |
| S-005 | S-004 | Extended narrative block: adds method_details[], tradeoffs[], graph_data{nodes[], edges[]} |

---

## Key Technical Decisions (from ADRs)

| Decision | Choice | Reason |
|----------|--------|--------|
| Change source | Tool call history (primary) + git diff (optional enrichment) | Works without git, scoped to what Claude actually changed |
| Quick model | Haiku (`claude-haiku-4-5-20251001`) | Token efficiency |
| Deep model | Sonnet (`claude-sonnet-4-6`) | Full reasoning capability |
| Implementation form | Pure Claude Code skill (markdown) | Zero dependencies, zero install friction |
| Output location | `.claude/reviews/YYYYMMDD-HHMMSS-review.html` | Organized, timestamped, project-local |
| Auto-mode | `/end-session` default, Stop hook opt-in | Developer-controlled default |

---

## Risks to Watch During Implementation

| Risk | ID | Action if triggered |
|------|----|-------------------|
| Token overhead >10% after S-003 | R-001 | STOP. Rework Haiku prompt before S-004. |
| Haiku can't do cross-file relationships | R-002 | Escalate Quick mode to Sonnet with shorter prompt |
| SVG graph unreadable | R-003 | Ship without graph; add as v1.1 |
| Context compaction misses early edits | R-004 | Add compaction warning banner in report |

---

## Open Items Entering Implementation

1. **Stop hook syntax** — prototype in S-001; document working command or flag as open item
2. **Token overhead measurement** — no baseline yet; establish during S-003
3. **`.gitignore` append** — implement in S-004 (first run check)
4. **SVG graph layout** — fixed left-to-right; revisit only if unreadable for typical sessions
