# Implementation Notes — Phase 4

## What Was Built

All 5 sections implemented in a single phase. Since the entire skill is pure markdown, S-001 through S-005 are embodied in the following files:

| File | Sections covered |
|------|-----------------|
| `plugin.json` | S-001 |
| `SKILL.md` | S-001 + S-002 (manifest maintenance instruction) |
| `commands/review-changes.md` | S-002 + S-003 + S-004 + S-005 |
| `commands/end-session.md` | S-001 (end-session wrapper) |
| `README.md` | S-001 (installation + Stop hook documentation) |

---

## Key Implementation Decisions

### Session Manifest Maintenance (ADR-006)
The manifest maintenance instruction lives in `SKILL.md`. Claude appends a structured JSON entry to `.claude/.session-manifest.json` after every `Edit` or `Write` tool call when the skill is active. The instruction specifies the exact schema and the sensitive file exclusion list.

### Dual-Path Change Discovery
`review-changes.md` implements both paths:
- **Primary:** reads manifest → pre-known intent, beats, triggered_by
- **Fallback:** scans tool call history → infers intent

Both paths produce the same output contract for narrative generation. A notice is shown in the report footer if the fallback path was taken.

### HTML Template Approach
Rather than having Claude invent HTML each time, `review-changes.md` contains a complete HTML template with `{PLACEHOLDER}` markers. Claude fills the placeholders. This ensures:
- Consistent structure across every report
- Predictable CSS (all design tokens defined once)
- Reliable diff line rendering (explicit class mapping)

### Diff Display Limit
Diffs are limited to ±6 context lines around changes. Full-file diffs would bloat the HTML report for large files and are rarely useful in a narrative context.

### SVG Graph
The graph uses a fixed left-to-right column layout. Nodes assigned to tiers based on dependency depth. >15 files falls back gracefully to the connection table with an explanatory message. No JavaScript required.

---

## Deviations from Section Plans

### S-001: Stop Hook Syntax
The Stop hook invocation syntax (`claude --skill review-changes --arg quick`) is documented in README.md as best-effort. The exact syntax has not been validated against a running Claude Code instance in this phase — flagged as an open item per phase3-handoff.md. The hook configuration pattern follows the Claude Code settings schema but may require adjustment based on the actual plugin API.

### S-001 through S-005: Single-File Implementation
The section plans described 5 sequential sections. Because this is a pure markdown skill, the implementation collapsed into `commands/review-changes.md` as one cohesive prompt. The section boundaries are reflected in the step structure within the file (STEP 1 = mode detection, STEP 2 = change discovery, STEP 3 = narrative, STEP 4 = directory setup, STEP 5 = HTML write, STEP 6 = chat output).

---

## Token Overhead Measurement

**Not yet measured** — this requires a live session test. The measurement protocol (per S-003 section plan) is:

1. Run a real session with 3–5 file changes and the skill active (manifest populated)
2. Record token count before `/review-changes quick`
3. Invoke the command
4. Record token count after
5. Calculate: `(after - before) / before * 100`
6. Repeat with manifest deleted (fallback path)
7. **Gate: fallback path must be ≤10%**

This measurement is a Phase 5/6 quality gate task.

---

## Open Items

1. **Stop hook syntax** — validate against live Claude Code instance; update README.md if syntax differs
2. **Token overhead measurement** — measure both paths on a real session (Phase 5 task)
3. **Manifest write performance** — confirm that per-edit manifest writes do not produce noticeable latency in practice
