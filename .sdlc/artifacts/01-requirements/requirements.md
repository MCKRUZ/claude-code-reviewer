# Functional Requirements

## Summary Table

| Priority | Count | Description |
|----------|-------|-------------|
| P0 — Launch blocker | 11 | Must be present for v1 to ship |
| P1 — Core value | 9 | Delivers full value; v1 is limited without these |
| P2 — Enhances | 2 | Nice to have; deferred to v1.1 |
| P3 — Future | 3 | Logged for roadmap; explicitly out of v1 |

| Domain | P0 | P1 | P2 | P3 |
|--------|----|----|----|----|
| Report Generation | 3 | 2 | 1 | 0 |
| Story Narrative | 2 | 2 | 0 | 0 |
| Cross-File Connections | 2 | 2 | 0 | 0 |
| Per-File Detail | 2 | 2 | 0 | 0 |
| Configuration / Toggle | 2 | 1 | 1 | 3 |

---

## Functional Requirements

### Domain: Report Generation

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-001 | The system SHALL generate a change review report scoped to changes made during the current Claude Code session | P0 | Discovery: session scope = current Claude session |
| FR-002 | The system SHALL read changed files using `git diff` between the session-start state and current working directory | P0 | Discovery: git diff is source of truth |
| FR-003 | The system SHALL produce output as a self-contained HTML file written to `.claude/reviews/` in the target project | P0 | Discovery: output location = `.claude/reviews/`, developer opens manually |
| FR-004 | The system SHALL name report files with a timestamp: `YYYYMMDD-HHMMSS-review.html` | P1 | Discovery: reports saved for record |
| FR-005 | The system SHALL NOT auto-open the report — the developer opens it when ready | P1 | Discovery: stakeholder preference |

### Domain: Story Narrative

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-006 | The system SHALL open every report with a cohesive story narrative that explains the entire session as a single connected arc — not a list of changes | P0 | Discovery: "it tells a story and less like a scattered series of changes" — primary UX principle |
| FR-007 | The system SHALL explain WHY each change was made, not just what changed | P0 | Discovery: core problem statement verbatim |
| FR-008 | The system SHALL explain trade-offs and alternatives considered by the AI where they can be inferred | P1 | Discovery: "honest about trade-offs" success criterion |
| FR-009 | The system SHALL scale explanation depth proportionally — simple changes get brief context, complex changes get full rationale | P1 | Discovery: "proportional depth" success criterion |

### Domain: Cross-File Connections

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-010 | The system SHALL identify and display causal relationships between file changes (File A was changed because of / in support of File B) | P0 | Discovery: v1 MUST-nail feature |
| FR-011 | The system SHALL present cross-file connections as: (1) story summary at top, (2) connection table, (3) per-file detail — in that order | P0 | Discovery: "progressive disclosure — high level first" |
| FR-012 | The system SHALL render a visual dependency representation showing file relationships | P1 | Discovery: stakeholder selected this as desired |
| FR-013 | The connection table SHALL include: File, Changed Because Of, Relationship Type, Impact | P1 | Derived from connection view requirements |

### Domain: Per-File Detail

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-014 | The system SHALL provide a dedicated section for each changed file explaining the changes made within it | P0 | Discovery: per-file explanation required |
| FR-015 | The system SHALL explain changes at the code block or method level for significant changes | P1 | Discovery: "three line change within a class file — why?" |
| FR-016 | The system SHALL be language and stack agnostic — it SHALL NOT hardcode any language-specific logic | P0 | Constraint: must work on any codebase |
| FR-017 | The system SHALL handle edge cases gracefully: deleted files, renamed files, binary files, empty diffs | P1 | NFR derived from reliability constraint |

### Domain: Quick / Deep Mode

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-018 | The system SHALL support two narrative modes selectable at runtime: Quick and Deep | P0 | Discovery: "let me decide per-session — quick vs deep" |
| FR-019 | Quick mode SHALL produce a brief story summary + connection table with minimal token usage | P0 | Discovery: token overhead kill constraint |
| FR-020 | Deep mode SHALL produce the full narrative: story + connection table + visual graph + per-file deep explanation | P1 | Discovery: stakeholder wants full depth on demand |

### Domain: Configuration / Toggle

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-021 | The system SHALL be invokable on-demand via a `/review-changes` slash command | P0 | Discovery: toggle = slash command |
| FR-022 | The system SHALL support an auto-mode that generates a review automatically at the end of every Claude session when enabled | P1 | Discovery: "both — slash command AND auto-mode" |
| FR-023 | The system SHALL be installable as a Claude Code skill with no external dependencies | P0 | Constraint: must live in Claude Code ecosystem |
| FR-024 | Auto-mode SHALL be disabled by default | P2 | Discovery: "manual by default, opt into auto" |
| FR-025 | The system SHALL support a watermark-based "changes since last review" scope as a v2 enhancement | P3 | Discovery: "stagegate-ish thing in future releases" |
| FR-026 | The system SHALL support GitHub/PR integration | P3 | Constraint: explicitly out of scope for v1 |
| FR-027 | The system SHALL support historical search across past reviews | P3 | Constraint: explicitly out of scope for v1 |

### Domain: Security & Access Control

| ID | Requirement | Priority | Source |
|----|-------------|----------|--------|
| FR-028 | Authentication: The system SHALL NOT implement its own authentication — access is controlled entirely by the host operating system and Claude Code session | P0 | SOC 2 CC6.1: tool is local-only; OS filesystem permissions are the authentication boundary |
| FR-029 | Authorization: The system SHALL only read files within the current project directory — it SHALL NOT traverse or read files outside the project root | P0 | SOC 2 CC6.1: authorization boundary = project root; no access to files outside the working directory |
| FR-030 | The system SHALL inherit the authorization context of the Claude Code session that invokes it — no elevated permissions are required or requested | P0 | SOC 2 CC6.1: principle of least privilege |

---

## Business Rules

| ID | Rule |
|----|------|
| BR-001 | The tool explains AI decisions — it does not score, grade, or criticize them |
| BR-002 | Report output must be fully understandable without the conversation that produced it |
| BR-003 | No code content is sent to any external service or API for report generation |
| BR-004 | Quick mode is the default when no mode is specified |
| BR-005 | If there are no changes in the current session, the tool reports this clearly rather than generating an empty report |

---

## Traceability Matrix

| Requirement ID | Phase 0 Pain Point |
|---------------|-------------------|
| FR-006, FR-007 | "This whole holistic picture is missing every time code is changed by an agent" |
| FR-010, FR-011 | "How does it play out in the grand scheme of things?" |
| FR-007 | "Why did it make that three-line change?" |
| FR-008 | "Offer insight as to why it made those decisions" |
| FR-018, FR-019 | Token overhead kill constraint |
| FR-021, FR-022 | Toggle requirement |
| FR-016 | Language/stack agnostic constraint |
| FR-003 | Output written to `.claude/reviews/`, self-contained HTML |
