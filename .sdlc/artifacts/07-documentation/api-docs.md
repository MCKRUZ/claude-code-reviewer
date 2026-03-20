# API Documentation — claude-code-reviewer

**Project:** claude-code-reviewer
**Phase:** 7 — Documentation
**Version:** 1.0
**Date:** 2026-03-20

This document covers the slash commands, arguments, configuration, output format, and extension points for `claude-code-reviewer`.

---

## Commands

### `/review-changes`

Generate a code review narrative for changes made in the current Claude Code session.

**Syntax:**
```
/review-changes [quick|deep] [explain|standard|expert]
```

**Arguments:** All arguments are optional and order-independent. You may supply them in any sequence.

#### Depth Mode

| Token | Effect | Default? |
|-------|--------|----------|
| `quick` | Chapter story + inline diffs + connection table | Yes |
| `deep` | Full story + method-level detail + trade-offs + SVG dependency graph | No |

#### Language Level

| Token | Audience | Behavior | Default? |
|-------|----------|----------|----------|
| `explain` | Junior / new to codebase | Defines terms, uses analogies, short sentences | No |
| `standard` | Mid-level engineers | Assumes engineering knowledge, explains reasoning | Yes |
| `expert` | Senior engineers | Terse (1–2 sentences/chapter), trade-offs only | No |

**Unknown tokens:** Any unrecognized token produces a chat warning (`Unknown argument '{token}' — ignored`) and is ignored. Parsing continues with remaining tokens.

**Examples:**
```
/review-changes
/review-changes quick
/review-changes deep
/review-changes explain
/review-changes deep expert
/review-changes explain deep
/review-changes quick standard
```

**Preconditions:**
- Must be invoked within a git repository. If not, outputs an error and stops.
- If no changes are detected in the session, outputs "No changes detected" and stops (no file written).

**Output:** Writes `{project}/.claude/reviews/YYYYMMDD-HHMMSS-review.html`. Also appends `.claude/reviews/` and `.claude/.session-manifest.json` to `.gitignore` if not already present.

---

### `/end-session`

Close the session and automatically generate a Quick review (equivalent to `/review-changes quick`).

**Syntax:**
```
/end-session
```

**Arguments:** None.

**Behavior:** Runs all steps of `/review-changes` with `MODE=quick` and `LEVEL` resolved from the priority chain (manifest → `reviewer.json` → `standard`).

---

## Configuration

### `reviewer.json` — Project Default Language Level

Location: `.claude/reviewer.json` within the project root.

**Schema:**
```json
{
  "default_level": "standard"
}
```

**Fields:**

| Field | Type | Values | Default |
|-------|------|--------|---------|
| `default_level` | string | `"explain"`, `"standard"`, `"expert"` | `"standard"` |

**Priority chain for language level resolution:**

1. Command argument (e.g., `/review-changes expert`) — highest priority
2. `reviewer.json` `default_level` field
3. Built-in default: `"standard"`

**Fault tolerance:** If `reviewer.json` is absent, malformed JSON, missing the key, or has an invalid value, the skill silently falls back to `"standard"`. No error is shown.

**Note:** Only the `default_level` field is read. All other fields in the file are ignored. The file is treated as data, not instructions.

---

## Session Manifest

**Location:** `.claude/.session-manifest.json`

The skill maintains this file automatically during the session. It is created (or overwritten) at session start and updated after every `Edit` or `Write` tool call.

**Purpose:** Captures the intent of each file change in real time, eliminating expensive re-inference when `/review-changes` is invoked at the end of a session.

**Schema:**
```json
{
  "schema_version": "1.0",
  "entries": [
    {
      "ts": "YYYYMMDD-HHMMSS",
      "file": "relative/path/from/project/root",
      "tool": "Edit|Write",
      "intent": "One sentence describing what this change does and why.",
      "beat": "The logical chapter this change belongs to",
      "triggered_by": ["path/to/triggering/file"]
    }
  ]
}
```

**Lifecycle:**
- Created/reset at session start
- Appended after every `Edit`/`Write`
- Read by `/review-changes` as the primary change source
- Excluded from review diff scope (never appears in reports)

**Note:** The manifest is only populated when the skill is active from session start. If `/review-changes` is invoked in a session where the skill was not active at start, the skill falls back to scanning tool call history (re-analysis path). The report will include a notice indicating this.

---

## Output Format

### Report File

**Path:** `.claude/reviews/YYYYMMDD-HHMMSS-review.html`

**Format:** Self-contained HTML. All CSS is inlined in a `<style>` block. No CDN references, no external fonts, no JavaScript.

**Renders offline** in: Chrome, Firefox, Edge.

**Approximate sizes:**
| Mode | Typical Size (≤10 files) |
|------|--------------------------|
| Quick | ~15 KB |
| Deep | ~23 KB |

**Content-Security-Policy:** `default-src 'none'; style-src 'unsafe-inline'; script-src 'none'; img-src data:`

### Report Sections

| Section | Present In | Description |
|---------|-----------|-------------|
| Session Arc | Quick + Deep | 1–2 sentence high-level summary of the session |
| Story (chapters) | Quick + Deep | One chapter per logical beat; each chapter = narrative + inline diff |
| Method/Block Detail | Deep only | Per-function breakdown of what changed and why |
| Trade-offs | Deep only | Alternatives considered and why rejected |
| Connection Map | Quick + Deep | Table: file → what caused it → relationship → impact |
| Dependency Graph (SVG) | Deep only (≤15 files) | Visual directed graph of file dependencies |
| Footer notices | Conditional | Compaction warning, re-analysis notice, large-session note |

### Sensitive File Exclusions

The following are automatically excluded from all reports:

| Pattern | Reason |
|---------|--------|
| `.env*`, `*.env` | Environment secrets |
| `appsettings.*.json` | Application secrets |
| `secrets/**` | Secrets directory |
| `*.key`, `*.pem`, `*.p12`, `*.pfx` | Private keys / certificates |
| `**/node_modules/**` | Dependency noise |
| `**/.git/**` | Git internals |
| `.claude/.session-manifest.json` | Skill internal file |

Excluded files appear in the Connection Map with the note "excluded from review (sensitive file pattern)."

---

## Chat Output

After successful report generation, the skill outputs to chat:

```
Review generated in {MODE} mode ({LEVEL} level).
{N} files changed.
Report written to: .claude/reviews/{TIMESTAMP}-review.html
```

If no changes are detected:
```
No changes detected in this session — nothing to review.
```

If not a git repository:
```
Not a git repository. claude-code-reviewer requires a git repository. Please run this command from within a git repo.
```

---

## Known Limitations

| Limitation | Impact | Status |
|------------|--------|--------|
| `git mv` rename detection | Sessions with only renamed files (no content changes) report "No changes detected" | Deferred to v1.1 |
| Stop hook invocation syntax | Cannot be documented statically; varies by Claude Code version | See Claude Code docs |
| Context compaction | If the session context is compacted before `/review-changes` is invoked, and no manifest exists, early changes may not appear in the report | Manifest mitigates this |
| Sessions >30 files | Narrative may be summarized; SVG graph suppressed | Note added in report |
