# API Contracts

*Note: claude-code-reviewer is a Claude Code skill, not a web service. "API contracts" define the invocation interface, skill arguments, output contract, and configuration schema.*

---

## Skill Commands

### `/review-changes`

**Description:** Generate a code review narrative for changes made in the current Claude Code session.

**Invocation:**
```
/review-changes [quick|deep]
```

| Argument | Type | Required | Default | Description |
|----------|------|----------|---------|-------------|
| `quick` | flag | No | ✓ (default) | Quick mode — Haiku model, story summary + connection table + brief per-file notes |
| `deep` | flag | No | — | Deep mode — Sonnet model, full narrative + visual graph + per-file deep analysis |
| `explain` | flag | No | — | Language level: junior audience — defines terms, uses analogies, no jargon assumed |
| `standard` | flag | No | ✓ (default) | Language level: mid-level audience — assumes engineering knowledge (current style) |
| `expert` | flag | No | — | Language level: senior audience — terse, trade-offs only, skips obvious reasoning |

**Level resolution order:**
1. Command argument (`explain`, `standard`, or `expert`) — highest priority
2. `.claude/reviewer.json` → `"default_level"` field — project/team default
3. Built-in default: `standard`

**Project config file (`.claude/reviewer.json`):**
```json
{
  "default_level": "explain"
}
```

**Preconditions:**
- Must be invoked within an active Claude Code session
- At least one `Edit` or `Write` tool call must have occurred in the session (else: graceful no-op)

**Success Response (chat):**
```
Review generated in {mode} mode.
{N} files changed.
Report written to: .claude/reviews/{YYYYMMDD-HHMMSS}-review.html
```

**No-change Response (chat):**
```
No changes detected in this session — nothing to review.
```

**Error Response (chat):**
```
[Error description] — {specific message}
```

---

### `/end-session`

**Description:** Signal end of session and auto-generate a Quick review. Alias for `/review-changes quick` with a session-closing message.

**Invocation:**
```
/end-session
```

| Argument | Type | Required | Default | Description |
|----------|------|----------|---------|-------------|
| — | — | — | — | No arguments |

**Success Response (chat):**
```
Session closed.
{N} files changed this session.
Quick review written to: .claude/reviews/{YYYYMMDD-HHMMSS}-review.html
```

---

## Output Contract: HTML Report

### File Location
```
{project-root}/.claude/reviews/{YYYYMMDD-HHMMSS}-review.html
```
Example: `.claude/reviews/20260319-143022-review.html`

### Required Sections (both modes)

| Section | ID | Required | Notes |
|---------|----|----------|-------|
| Header | `#header` | Yes | Project name, date, mode badge |
| Session Arc | `#arc` | Yes | 1–2 sentence high-level summary of what the session accomplished |
| The Story | `#story` | Yes | N chapters — each chapter: narrative paragraph + inline code change(s). Changes are woven into the narrative, not listed separately. |
| Connection Map | `#connections` | Yes | Cross-file relationship table — reference summary of connections already explained in the story |
| Dependency Graph | `#graph` | Deep only | SVG, pure HTML/CSS |
| Footer | `#footer` | Yes | File count, mode, generation time |

**Story chapter structure (per chapter):**

| Element | Quick | Deep |
|---------|-------|------|
| Chapter heading (intent, not filename) | ✓ | ✓ |
| Narrative paragraph explaining why | ✓ | ✓ |
| Inline diff snippet(s) for this beat | ✓ | ✓ |
| Method/block level commentary | — | ✓ |
| Trade-offs / alternatives considered | — | ✓ |

**Chapter grouping rule:** Changes are grouped by *intent*, not by file. If 3 files changed for the same reason, they appear together in one chapter. If 1 file changed for 2 different reasons, it appears in 2 separate chapters.

### Connection Table Schema

| Column | Description |
|--------|-------------|
| File | Changed file path (relative to project root) |
| Changed Because Of | File(s) that caused or required this change |
| Relationship | `implements`, `depends-on`, `extends`, `configures`, `tests`, `independent` |
| Impact | One-line description of what this change enables |

### Per-File Section Schema

| Element | Quick | Deep |
|---------|-------|------|
| Filename + path | ✓ | ✓ |
| Change summary (1-2 sentences) | ✓ | ✓ |
| Why this change was made | ✓ | ✓ |
| Method/block level breakdown | — | ✓ |
| Trade-offs / alternatives considered | — | ✓ |
| Connection back-link | ✓ | ✓ |

### HTML Constraints
- All CSS must be inlined in `<style>` block — no `<link>` to external stylesheets
- No `<script src="...">` to CDN resources
- No external font imports (`@import url(...)`)
- Must render correctly offline in Chrome, Firefox, and Edge
- No JavaScript required for basic readability (JS may be used for progressive enhancement only)

---

## Session Intent Manifest Contract

### File Location
```
{project-root}/.claude/.session-manifest.json
```

### Schema
```json
{
  "schema_version": "1.0",
  "entries": [
    {
      "ts": "YYYYMMDD-HHMMSS",
      "file": "src/api.ts",
      "tool": "Edit",
      "intent": "Adding route handler for the new auth endpoint",
      "beat": "Implementing the auth interface",
      "triggered_by": ["src/types.ts"]
    }
  ]
}
```

### Field Contract

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `schema_version` | string | Yes | Always `"1.0"` for v1 |
| `entries[]` | array | Yes | One entry per Edit/Write tool call |
| `entries[].ts` | string | Yes | Timestamp `YYYYMMDD-HHMMSS` |
| `entries[].file` | string | Yes | File path relative to project root |
| `entries[].tool` | string | Yes | `"Edit"` or `"Write"` |
| `entries[].intent` | string | Yes | One sentence: what this change does and why |
| `entries[].beat` | string | Yes | Logical chapter name this change belongs to |
| `entries[].triggered_by` | string[] | No | Paths of files whose changes caused this one; empty array if independent |

### Behavioral Contract

- The skill appends one entry per `Edit`/`Write` tool call throughout the session
- Multiple edits to the same file each get their own entry (deduplication at review time)
- Sensitive files matching the exclusion patterns are NOT added to the manifest
- The manifest is consumed by Change Discovery at review time
- If the manifest is absent or empty, Change Discovery falls back to tool call history re-analysis (ADR-001 path)
- The manifest file must be gitignored (`.claude/` directory is excluded per ADR-005)

---

## Auto-Mode Configuration Contract

### Stop Hook (opt-in)

Add to `.claude/settings.json`:
```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "echo '{\"trigger\": \"stop-hook\"}' | claude --skill review-changes --arg quick"
          }
        ]
      }
    ]
  }
}
```

*Note: Exact hook invocation syntax subject to Claude Code skill API — to be finalized in Phase 4.*

---

## Sensitive File Exclusion Contract

The skill MUST exclude the following from diff analysis regardless of whether they appear in tool call history:

| Pattern | Reason |
|---------|--------|
| `.env*`, `*.env` | Environment secrets |
| `appsettings.*.json` | Application secrets (ASP.NET) |
| `secrets/**` | Secrets directory |
| `*.key`, `*.pem`, `*.p12`, `*.pfx` | Private keys / certificates |
| `**/node_modules/**` | Dependency noise |
| `**/.git/**` | Git internals |

If a sensitive file was changed, the report notes: `{filename} — excluded from review (sensitive file pattern)`.
