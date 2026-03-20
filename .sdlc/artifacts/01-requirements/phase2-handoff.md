# Phase 2 Handoff — Requirements → Design

## Requirements Summary

| Priority | Count | Themes |
|----------|-------|--------|
| P0 — Launch blocker | 11 | Story narrative, cross-file connections, slash command, output format, language agnosticism, security |
| P1 — Core value | 9 | Deep mode, auto-mode, visual graph, per-file method-level explanation, report storage |
| P2 — Enhances | 2 | Auto-mode off by default, report size limits |
| P3 — Future | 3 | Watermark scope, GitHub/PR integration, historical search |

**Total:** 25 functional requirements, 16 NFRs, 6 epics

**The single most important requirement:** FR-006 — the story narrative. Everything else supports this. A technically correct report that reads like a scattered list has failed.

---

## Architectural Implications from NFRs

These NFRs directly constrain the design space — Phase 2 must make decisions that satisfy all of them:

| NFR | Architectural Implication |
|-----|--------------------------|
| NFR-P03: Quick mode ≤ 10% token overhead | Cannot pass full file contents to the model. Must use diff-only, with aggressive summarization. Consider: diff chunking, structured prompts with tight output limits, or Haiku model for Quick mode. |
| NFR-S01: Zero code exfiltration | All processing must happen locally within Claude Code. No calls to external APIs. The narrative generation runs within the Claude session itself via the skill prompt. |
| NFR-S03: No secrets in report | Diff scoping must explicitly exclude `.env`, `*.env`, `appsettings.*.json`, `secrets/**` from the diff before passing to the model. |
| NFR-M01: Zero external dependencies | No Python scripts, no npm packages, no separate runtime. The skill must use only git (shell) + Claude's own reasoning. This rules out post-processing pipelines. |
| NFR-M03: Self-contained HTML | All CSS and JS must be inlined. No Chart.js CDN, no Tailwind CDN. Everything embedded in the file. |
| NFR-R05/R06: Graceful error handling | Design must handle 4+ failure modes before the main generation path. Error handling is first-class, not afterthought. |

---

## Key Decisions Made in Requirements

| Decision | Rationale |
|----------|-----------|
| Session scope = current Claude session's changes (git diff HEAD) | Stakeholder confirmed; watermark-based scoping deferred to v2 |
| Output to `.claude/reviews/`, not auto-opened | Stakeholder preference — developer controls when to review |
| Quick mode default, Deep mode on explicit flag | Token overhead kill constraint; stakeholder wants control |
| No external dependencies | Constraint NFR-M01 — rules out Python post-processing |
| Story narrative is the primary output | Stakeholder: "less like a scattered series of changes" |
| AI explains, never grades | Business rule BR-001 |
| Auto-mode off by default | Stakeholder: manual by default, opt into auto |

---

## Open Questions Phase 2 Must Resolve

1. **Token architecture for Quick mode:** What is the exact prompt design that keeps Quick mode under 10% overhead? The model needs enough context to explain the WHY, but not so much that it reads entire files. The diff-scoping and prompt compression strategy must be designed and validated in Phase 2 before Phase 3 planning.

2. **Cross-file relationship detection:** How does the tool infer that File A was changed *because of* File B? Is this purely AI inference from the diff, or does it need some structural analysis (e.g., import graph, call graph)? If AI inference only — is that reliable enough to be the v1 approach?

3. **Visual dependency graph without external libraries:** The P1 visual graph must render in pure HTML/CSS/SVG. How is it laid out? Auto-layout is complex — does v1 use a simplified fixed layout, or is this more of a v1.1 feature?

4. **How does the skill detect "session start" for git diff scoping?** Claude Code doesn't expose session-start git state natively. Options: (a) store a git stash reference at session start, (b) diff against HEAD always, (c) require the developer to commit before the session. This is a design-level decision.

5. **Auto-mode hook:** The Stop hook fires at session end. Is that the right trigger, or should it be a PostToolUse hook on the last Edit/Write? What if the session ends with no changes — is the hook safe to fire with nothing to report?

6. **Report structure contract:** Phase 3 planning and Phase 4 implementation both need this locked. Phase 2 should define the exact HTML sections, their order, and the data model that populates them before planning begins.

---

## Risks and Ambiguities

| Risk | Probability | Impact | Mitigation |
|------|------------|--------|------------|
| Quick mode can't stay under 10% token overhead without sacrificing narrative quality | High | Critical | Design diff compression strategy in Phase 2; prototype early; be willing to revise the 10% threshold if quality demands it |
| Cross-file relationship detection is unreliable via AI inference alone | Medium | High | Prototype the inference approach in Phase 2 with real diffs; define a fallback ("relationships uncertain") rather than fabricating connections |
| "Session start" git state is hard to capture reliably | Medium | High | Resolve in Phase 2 design — this is a hard prerequisite for FR-001/FR-002 |
| Visual dependency graph is too complex for v1 | Medium | Low | Already P1 — if it can't be done cleanly in pure HTML, defer to v2 |
| Story narrative quality degrades for very large sessions (20+ files) | Low | Medium | Define a "session too large" warning threshold and graceful degradation path |

---

## Recommended Starting Point for Phase 2

**Start with two things in parallel:**

1. **The HTML report contract** — define exact sections, order, and data model. This is the output that all other design flows into. Lock this first.

2. **The token strategy prototype** — build a proof-of-concept of the Quick mode diff → narrative prompt pipeline and measure token cost against the 10% threshold. This is the kill constraint; if it can't be solved, the architecture needs to change before Phase 3 begins.

Do not start designing the auto-mode hook or visual graph until the story narrative pipeline and HTML contract are validated. Those are P1 — get P0 right first.
