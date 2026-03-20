# Phase 3 Handoff — Design → Planning

## Design Summary

1. **Pure Claude Code skill** — zero external dependencies. Two markdown files: `review-changes.md` (core skill) and `end-session.md` (auto-mode entry point).
2. **Tool call history as primary change source** — Claude reads its own `Edit`/`Write` history from context. Git diff is optional enrichment for line-level precision. Works with or without git.
3. **Model routing by mode** — Quick mode uses Haiku (cheap, fast), Deep mode uses Sonnet (full reasoning). Developer picks at invocation time.
4. **5 ADRs locked** — change source, model routing, implementation form, auto-mode trigger, output format. No open architectural questions.
5. **Strict HTML output contract** — exact section order: Story → Connections → Files → Footer. Both modes follow same structure; Deep mode adds graph and method-level depth.
6. **Auto-mode**: `/end-session` (default, developer-controlled), Stop hook (opt-in for always-on).

---

## Implementation Sections

Breaking the work into 5 implementable sections with clear boundaries:

### Section 1: Core Skill Scaffold
**What:** Create the plugin structure — `plugin.json`, `SKILL.md`, `commands/review-changes.md`, `commands/end-session.md`. Install the skill into Claude Code.
**Deliverable:** `/review-changes quick` invokes the skill without error (even if output is placeholder).
**Depends on:** Nothing — this is the foundation.

### Section 2: Change Discovery Engine
**What:** Implement the in-prompt logic that scans conversation history for `Edit`/`Write` tool calls, extracts the file list and diffs, checks git availability, and produces a structured change manifest.
**Deliverable:** Skill correctly identifies all changed files and their content from tool call history, with git enrichment when available. Handles all edge cases (no changes, deleted files, binary files, non-git).
**Depends on:** Section 1 (skill scaffold must exist to test)

### Section 3: Quick Mode Narrative (Haiku)
**What:** Implement Quick mode narrative generation — story summary, connection table, brief per-file notes. Model: Haiku. Output: populates the HTML Quick template.
**Deliverable:** `/review-changes quick` produces a correct, readable HTML report under the token overhead threshold.
**Depends on:** Section 2 (needs change manifest to generate narrative from)

### Section 4: HTML Report Template
**What:** Implement the self-contained HTML template that both modes populate. Includes all inline CSS, section structure, connection table rendering, per-file sections, footer.
**Deliverable:** Report renders correctly offline in Chrome/Firefox/Edge. Looks professional. Matches the Phase 0/1 report design language.
**Depends on:** Section 3 (template must accommodate Quick mode output structure)

### Section 5: Deep Mode Narrative (Sonnet) + Graph
**What:** Implement Deep mode — full story narrative, method-level per-file breakdown, trade-off discussion, SVG dependency graph (pure HTML/CSS). Model: Sonnet.
**Deliverable:** `/review-changes deep` produces a deep report with visual graph under the 35% token overhead threshold.
**Depends on:** Section 3 (shares same pipeline; Deep is an extension of Quick), Section 4 (graph renders in the same HTML template)

---

## Recommended Implementation Order

```
Section 1 (Scaffold)
    │
    ▼
Section 2 (Change Discovery)
    │
    ▼
Section 3 (Quick Mode Narrative)
    │
    ├──→ Section 4 (HTML Template) [can run in parallel with Section 3 once interface is clear]
    │
    ▼
Section 5 (Deep Mode + Graph)
```

**Rationale:** Get Quick mode working end-to-end first. Deep mode is an extension — don't build the graph before the core pipeline is validated. Token overhead must be measured after Section 3 before proceeding to Section 5.

---

## Interface Contracts Between Sections

| Consumer | Needs From | Contract |
|----------|-----------|----------|
| Section 3 | Section 2 | Structured change manifest: list of `{filepath, diff, status}` objects |
| Section 4 | Section 3 | Narrative content blocks: `{story, connections[], files[]}` |
| Section 5 | Section 3 | Same manifest + extended prompt; produces extended narrative blocks with `{graph_data, per_file_deep[]}` |
| Section 4 | Section 5 | Extended content blocks including `graph_data` for SVG rendering |

---

## Open Technical Questions for Phase 3 Planning

1. **Token measurement gate:** Section 3 must be tested for token overhead before Section 5 begins. If Quick mode Haiku overhead exceeds 10%, the prompt must be reworked before Deep mode is built. Build this measurement step into the sprint plan.

2. **SVG graph layout algorithm:** Deep mode needs a visual dependency graph in pure SVG/HTML. What layout algorithm? Options: (a) fixed left-to-right layout (simple, good enough for ≤ 10 files), (b) force-directed (complex in pure HTML). Recommend starting with fixed layout and revisiting if it looks wrong.

3. **Stop hook invocation syntax:** The opt-in Stop hook needs a tested invocation command. Claude Code's skill-from-hook invocation API should be prototyped in Section 1 to validate the configuration contract before it's documented.

4. **`.claude/reviews/` gitignore:** Should the skill automatically add `.claude/reviews/` to `.gitignore` if not already present? Or document as a manual step? Recommend: check and append during first run.

---

## Risks for Phase 3

| Risk | Impact | Mitigation |
|------|--------|------------|
| Haiku quality insufficient for cross-file relationship detection | High | Test with real multi-file diffs early in Section 3; define escalation path to Sonnet if needed |
| Token overhead exceeds 10% threshold even with Haiku | Critical | Measure immediately after Section 3; have diff compression fallback ready |
| SVG graph in pure HTML is too complex for v1 | Low | Already P1 — gate it: if graph can't be clean in 1 sprint, ship without graph, add as v1.1 |
| Context compaction causes Change Discovery to miss early session edits | Medium | Add a warning in the report if session appears long: "Note: session may have been compacted — early changes may not be captured" |
