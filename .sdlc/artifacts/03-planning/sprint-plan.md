# Sprint Plan — claude-code-reviewer v1

## Overview

| Item | Value |
|------|-------|
| Project | claude-code-reviewer |
| Version | v1 |
| Sections | 5 |
| Implementation order | Sequential (each section gates the next) |
| Primary constraint | Token overhead KILL gate after S-003 |

---

## Section Schedule

### S-001: Core Skill Scaffold
**Goal:** Installable plugin with stub commands.
**Exit condition:** `/review-changes quick` invokes without error and outputs placeholder message.
**Gate before S-002:** S-001 installed and smoke-tested.
**Also during S-001:** Prototype Stop hook invocation syntax; document working command or flag as open item.

---

### S-002: Change Discovery Engine
**Goal:** Skill correctly identifies all changed files from tool call history.
**Exit condition:** All 7 acceptance criteria in S-002 section plan pass on manual test cases.
**Gate before S-003:** Test with real sessions — at least 3 edge cases (no changes, deleted file, non-git project).

---

### S-003: Quick Mode Narrative (Haiku)
**Goal:** Chapter-by-chapter story with inline diffs and connection table.
**Exit condition:** `/review-changes quick` on a 5-file session produces correct chapter grouping and readable narrative.
**CRITICAL GATE after S-003:** Measure token overhead. If >10%, rework Haiku prompt before continuing. **Do not proceed to S-004 until this gate passes.**

---

### S-004: HTML Report Template
**Goal:** Self-contained HTML report renders offline in all target browsers.
**Exit condition:** All 10 acceptance criteria in S-004 section plan pass. Report validated offline in Chrome + Firefox.
**Note:** S-003 and S-004 can partially overlap — template can be designed once the chapter schema (interface contract) is locked from S-003. Full integration test requires both complete.

---

### S-005: Deep Mode Narrative (Sonnet) + Graph
**Goal:** Extended report with method-level detail and SVG dependency graph.
**Exit condition:** `/review-changes deep` on a 5-file session produces extended chapters, trade-offs, and rendered SVG graph. Token overhead ≤35%.
**Gate after S-005:** Token overhead measurement.

---

## Implementation Notes

1. **Test with real sessions** — don't use synthetic data. Use this SDLC project's own sessions as test data (it has real multi-file edits).
2. **Token overhead is the primary risk** — measure early, not late.
3. **SVG graph is P1** — if it can't be done cleanly in one sprint, ship without it and add as v1.1. The connection table is the fallback.
4. **One section per session** — sections are not small. Each section plan is a full working session minimum.

---

## Definition of Done (Phase 4 Exit)

- [ ] All 5 sections implemented and passing acceptance criteria
- [ ] Token overhead measured: Quick ≤10%, Deep ≤35%
- [ ] Report renders correctly offline in Chrome and Firefox
- [ ] No sensitive file content appears in any report
- [ ] `/review-changes quick` and `/review-changes deep` both work end-to-end
- [ ] `/end-session` delegates to quick mode correctly
- [ ] `.claude/reviews/` gitignore append works on first run
- [ ] Stop hook syntax documented (working or flagged as open item)
- [ ] `implementation-notes.md` written with any deviations from section plans
