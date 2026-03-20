# Epics

## E-001: The Story — Cohesive Session Narrative
**Source Requirements:** FR-006, FR-007
**Priority:** P0

> As a developer using Claude Code,
> I want a cohesive story at the top of every review report that explains the entire session as a single connected narrative,
> So that I understand what happened and why without reading a scattered list of changes.

### Acceptance Criteria

**Scenario 1 — Happy path: Multi-file session**
- **Given** Claude has made changes to 3+ files in a session to add a new feature
- **When** I run `/review-changes`
- **Then** the report opens with a prose narrative (≥ 2 paragraphs) that reads as a connected story: what was being built, the sequence of decisions, and how the pieces fit together
- **And** the narrative mentions every changed file by name in context
- **And** I do not need to ask Claude a follow-up question to understand what happened

**Scenario 2 — Edge case: Single file changed**
- **Given** Claude changed only one file
- **When** I run `/review-changes`
- **Then** the story section still explains the WHY (not just what), even for a single-file change
- **And** the story does not feel padded or repetitive

**Scenario 3 — Error: No changes**
- **Given** the current session has no tracked git changes
- **When** I run `/review-changes`
- **Then** the tool outputs a clear message: "No changes detected in this session"
- **And** no HTML report is generated

---

## E-002: Cross-File Connection View
**Source Requirements:** FR-010, FR-011, FR-012, FR-013
**Priority:** P0

> As a developer reviewing AI-made changes,
> I want to see how changes across different files are causally connected,
> So that I understand the relationships between changes instead of seeing them as isolated edits.

### Acceptance Criteria

**Scenario 1 — Happy path: Interface + implementation + DI registration**
- **Given** Claude changed an interface file, its implementation, and a dependency injection registration
- **When** I view the report
- **Then** the connection table shows all three files with their relationships (e.g., "ServiceImpl.cs — implements new interface defined in IService.cs")
- **And** the story narrative explains this pattern as a single cohesive change
- **And** the per-file sections link back to their related files

**Scenario 2 — Deep mode: Visual dependency graph**
- **Given** I run `/review-changes deep`
- **When** the report renders
- **Then** a visual dependency graph is present showing files as nodes and relationships as labeled edges
- **And** the graph is rendered in pure HTML/CSS/SVG with no external dependencies

**Scenario 3 — Error: All changes are unrelated**
- **Given** Claude changed files that have no logical relationship to each other
- **When** I view the connection table
- **Then** the table notes "No cross-file dependencies detected" rather than fabricating relationships
- **And** the story narrative still explains each change independently

---

## E-003: On-Demand Slash Command
**Source Requirements:** FR-021, FR-018, FR-019, FR-020
**Priority:** P0

> As a developer using Claude Code,
> I want to invoke the review tool with a slash command and choose my depth mode,
> So that I control when reviews happen and how much token cost I incur.

### Acceptance Criteria

**Scenario 1 — Happy path: Quick mode**
- **Given** I am in a Claude Code session with uncommitted changes
- **When** I type `/review-changes quick` (or `/review-changes` with Quick as default)
- **Then** a Quick report is generated and written to `.claude/reviews/YYYYMMDD-HHMMSS-review.html` within 10 seconds
- **And** token overhead is ≤ 10% of the session baseline

**Scenario 2 — Happy path: Deep mode**
- **Given** I am in a Claude Code session with uncommitted changes
- **When** I type `/review-changes deep`
- **Then** a Deep report is generated and written to `.claude/reviews/` within 30 seconds
- **And** token overhead is ≤ 35% of the session baseline

**Scenario 3 — Error: Invoked outside git repo**
- **Given** I run `/review-changes` in a directory that is not a git repository
- **When** the tool attempts to read the diff
- **Then** the tool returns a clear error: "Not a git repository. claude-code-reviewer requires a git repo."
- **And** no partial report is written

---

## E-004: Per-File Deep Explanation
**Source Requirements:** FR-014, FR-015, FR-016
**Priority:** P0 / P1

> As a developer reading a review report,
> I want each changed file to have its own explanation section,
> So that I can drill into any specific file and understand exactly what changed and why, at the method/block level.

### Acceptance Criteria

**Scenario 1 — Happy path: Method-level explanation**
- **Given** Claude changed a 3-line block inside a class method
- **When** I view the per-file section for that file
- **Then** the explanation describes what that specific block does, why those lines were added/changed, and how it connects to the broader goal
- **And** the explanation does not just restate the diff in prose

**Scenario 2 — Language agnosticism**
- **Given** the changed file is Python, TypeScript, C#, Go, or any other language
- **When** the per-file explanation is generated
- **Then** the explanation is coherent and language-appropriate
- **And** no language-specific logic is hardcoded in the tool

**Scenario 3 — Proportional depth**
- **Given** one file has a 1-line rename and another has a 50-line architectural change
- **When** the report renders
- **Then** the rename gets a brief 1-sentence explanation
- **And** the architectural change gets a multi-paragraph explanation with trade-off discussion

---

## E-005: Auto-Mode
**Source Requirements:** FR-022, FR-024
**Priority:** P1

> As a developer who uses Claude Code heavily,
> I want an auto-mode that generates a review at the end of every Claude session without me having to remember to run it,
> So that I always have a record of what happened even when I forget to ask.

### Acceptance Criteria

**Scenario 1 — Happy path: Auto-mode fires at session end**
- **Given** auto-mode is enabled
- **And** Claude made changes during the session
- **When** the Claude Code session ends (Stop hook fires)
- **Then** a Quick review report is automatically generated and written to `.claude/reviews/`
- **And** the developer is notified the report is ready

**Scenario 2 — Auto-mode disabled by default**
- **Given** a fresh install of the skill
- **When** I check whether auto-mode is on
- **Then** auto-mode is disabled by default
- **And** I must explicitly enable it

**Scenario 3 — Auto-mode with no changes**
- **Given** auto-mode is enabled
- **And** Claude made no tracked changes in the session
- **When** the session ends
- **Then** no report is generated
- **And** no error is thrown

---

## E-006: Report Output Format
**Source Requirements:** FR-003, FR-004, FR-005
**Priority:** P0

> As a developer reviewing AI changes,
> I want the review output to be a professionally formatted HTML file saved in my project,
> So that I can open it when I'm ready, refer back to it later, and share it if needed.

### Acceptance Criteria

**Scenario 1 — Happy path: Report written to correct location**
- **Given** I run `/review-changes`
- **When** the report is generated
- **Then** it is written to `.claude/reviews/YYYYMMDD-HHMMSS-review.html` within the project root
- **And** the `.claude/reviews/` directory is created if it doesn't exist
- **And** the tool confirms the report path in its response

**Scenario 2 — Self-contained HTML**
- **Given** I open the report while offline (no internet)
- **When** the HTML loads in Chrome, Firefox, or Edge
- **Then** the report renders fully — all styling, layout, and content present
- **And** no external CDN requests are made

**Scenario 3 — Report is readable without context**
- **Given** I share the report with a colleague who was not in the session
- **When** they read it
- **Then** they understand what changes were made and why without needing to ask me
