# Risk Register — claude-code-reviewer v1

## Risk Summary

| ID | Risk | Likelihood | Impact | Severity | Mitigation | Owner |
|----|------|-----------|--------|----------|------------|-------|
| R-001 | Token overhead exceeds 10% kill threshold | Medium | Critical | P0 | Measure immediately after S-003; Haiku prompt budget discipline; diff compression fallback | S-003 |
| R-002 | Haiku quality insufficient for cross-file relationship detection | Medium | High | P1 | Test with real multi-file diffs early; define escalation path to Sonnet if needed | S-003 |
| R-003 | SVG graph in pure HTML too complex for v1 | Low | Medium | P2 | Already gated: if graph can't be clean in one sprint, ship without it — connection table is the fallback | S-005 |
| R-004 | Context compaction causes Change Discovery to miss early session edits | Medium | Medium | P2 | Add compaction warning in report when session appears long; document limitation clearly | S-002 |
| R-005 | Stop hook invocation syntax unverifiable | Medium | Low | P3 | Document best-effort syntax; flag as open item; not a v1 blocker | S-001 |
| R-006 | Deep mode (Sonnet) token overhead exceeds 35% | Low | Medium | P2 | Reduce prompt verbosity; truncate method-level detail if needed; 35% is SHOULD not KILL | S-005 |

---

## Risk Detail

### R-001: Token Overhead Kill Constraint
**Description:** If invoking `/review-changes quick` adds >10% to the session token count, the tool fails its primary NFR (NFR-P03) and will be disabled by users or rejected outright.

**Why it's P0:** This is a KILL constraint — not a quality threshold. A tool that makes Claude noticeably more expensive per session won't be used.

**Mitigation:**
- Haiku prompt must be tight — no verbose preamble, no repetition
- Chapter narrative paragraphs capped at 3-4 sentences each
- Connection table capped at one row per changed file
- If overhead >10% after first implementation: compress diffs (show only ±3 context lines instead of full file), reduce chapter verbosity, re-measure
- If still >10% after compression: escalate to architectural review before proceeding to S-004

**Measurement protocol:** Record token count before/after invoke on a 5-file test session. Gate does not pass until ≤10%.

---

### R-002: Haiku Quality for Cross-File Relationships
**Description:** Haiku may not reliably detect causal relationships across files (e.g., "api.ts changed because types.ts changed") — it may produce generic or incorrect connection tables.

**Mitigation:**
- Test with real sessions from this repo (multiple related file changes exist in SDLC session history)
- Define acceptance: connection table must have ≥1 correct cross-file relationship for a session with known causality
- Escalation path: if Haiku quality is unacceptable, Quick mode uses Sonnet with a shorter prompt. This increases cost but keeps the tool usable. Document the change as a deviation in implementation-notes.md.

---

### R-003: SVG Graph Complexity
**Description:** Pure SVG/HTML dependency graph requires manually computed coordinates. For sessions with complex dependency graphs (many edges, circular dependencies), the fixed left-to-right layout may be unreadable.

**Mitigation:**
- Ship connection table as primary artifact; graph is enhancement
- Fixed layout works well for ≤10 files with linear dependency chains (the common case)
- >15 files: skip graph, show connection table only with a note
- Circular dependencies: detect and skip graph, show warning
- If graph implementation takes >half a sprint: defer to v1.1

---

### R-004: Context Compaction
**Description:** In long sessions, Claude Code compacts the context window. Early `Edit`/`Write` tool calls may be summarized or dropped, causing Change Discovery to miss early session changes.

**Mitigation:**
- Add session length heuristic: if session appears long (many tool calls visible), add warning banner in report
- Document limitation in README: "For very long sessions, early changes may not be captured. Use `/review-changes` earlier in long sessions or with git diff for complete coverage."
- Git diff as enrichment partially mitigates this — `git diff HEAD` shows all uncommitted changes regardless of context window

---

### R-005: Stop Hook Invocation Syntax
**Description:** The opt-in Stop hook requires a specific invocation syntax for calling a Claude Code skill from a hook command. This syntax is not yet fully documented and may require prototyping.

**Mitigation:**
- Prototype in S-001 using current Claude Code hook API
- If syntax cannot be validated, document best-effort command in README with a note: "syntax subject to Claude Code version"
- This is an opt-in feature — not a v1 blocker

---

### R-006: Deep Mode Token Overhead
**Description:** Sonnet generating method-level breakdowns and trade-off discussion for every chapter in a large session could exceed 35%.

**Mitigation:**
- 35% is a SHOULD threshold, not a kill constraint (NFR-P04)
- Reduce per-chapter method detail verbosity if needed
- Cap trade-off section at 2 alternatives per chapter
- Deep mode is user-selected — users who invoke it accept higher token use explicitly
