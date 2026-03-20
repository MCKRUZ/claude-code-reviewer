# Design Document — claude-code-reviewer

## Architecture Overview

claude-code-reviewer is a **pure Claude Code skill** — a markdown prompt file that Claude follows when invoked. There is no server, no background process, no external runtime. The entire system is Claude reading its own context, reasoning over it, and writing a file.

```
┌─────────────────────────────────────────────────────────────┐
│                     Claude Code Session                      │
│                                                             │
│  Developer  ──→  /review-changes [quick|deep]               │
│                         │                                   │
│                         ▼                                   │
│              ┌─────────────────────┐                        │
│              │   Skill Prompt      │                        │
│              │  (review-changes.md)│                        │
│              └──────────┬──────────┘                        │
│                         │                                   │
│              ┌──────────▼──────────┐                        │
│              │  Change Discovery   │                        │
│              │  1. Scan tool call  │                        │
│              │     history         │                        │
│              │  2. Git diff (opt.) │◄── git (if available)  │
│              └──────────┬──────────┘                        │
│                         │                                   │
│              ┌──────────▼──────────┐                        │
│              │ Narrative Generation│                        │
│              │  Quick → Haiku      │                        │
│              │  Deep  → Sonnet     │                        │
│              └──────────┬──────────┘                        │
│                         │                                   │
│              ┌──────────▼──────────┐                        │
│              │   HTML Report       │                        │
│              │   Write Tool        │                        │
│              └──────────┬──────────┘                        │
│                         │                                   │
│                         ▼                                   │
│            .claude/reviews/YYYYMMDD-HHMMSS-review.html      │
└─────────────────────────────────────────────────────────────┘

Auto-mode path:
  /end-session  ──→  same pipeline (Quick mode default)
  Stop hook     ──→  same pipeline (opt-in config)
```

---

## Components

### 1. Skill Prompt (`review-changes.md`)
**Owns:** All logic and instructions for the review process.
**Responsibilities:**
- Defines the `/review-changes [quick|deep]` invocation contract
- Contains Change Discovery instructions
- Contains Narrative Generation instructions (mode-conditional)
- Contains exact HTML structure template Claude must follow
- Issues the final Write tool call

### 2. Session Manifest (in-session incremental capture)
**Owns:** Real-time intent capture during the session.
**Responsibilities:**
- After each `Edit` or `Write` tool call, append a structured intent entry to `.claude/.session-manifest.json`
- Each entry records: file path, one-sentence intent, logical beat name, triggering files
- Active whenever the skill is loaded (instructed in `SKILL.md`)
- Creates the manifest file on first write if it does not exist
- Output: `.claude/.session-manifest.json` — consumed by Change Discovery at review time

### 3. Change Discovery (in-prompt logic)
**Owns:** Identifying what changed this session and producing the change manifest for narrative generation.
**Responsibilities:**
- **Primary path (manifest exists):** Read `.claude/.session-manifest.json`; use pre-captured intent and beat groupings; retrieve diff content from tool call history or git diff
- **Fallback path (no manifest):** Scan conversation history for all `Edit` and `Write` tool calls; extract file path and diff; infer intent and groupings via re-analysis (ADR-001 original path)
- If git is available: run `git diff <filepath>` for each file for line-level diff precision
- Apply sensitive file exclusion regardless of path taken
- Handle edge cases: deleted files, binary files, no changes, non-git projects
- Output: structured change manifest `{filepath, status, tool_diff, git_diff, intent, beat, triggered_by}[]`

### 4. Narrative Generation (Claude reasoning)
**Owns:** The story — WHY, connections, trade-offs.
**Responsibilities:**
- Quick mode (Haiku): story summary + connection table + brief per-file notes
- Deep mode (Sonnet): full story + connection table + visual graph + deep per-file analysis with trade-offs
- Produce content proportional to change complexity
- Identify cross-file causal relationships

### 5. HTML Report (Claude Write tool)
**Owns:** The physical output artifact.
**Responsibilities:**
- Render all narrative content into the HTML structure template
- Self-contained (all CSS inlined, no CDN)
- Written to `.claude/reviews/YYYYMMDD-HHMMSS-review.html`
- Report path output to developer in chat

### 6. End-Session Command (`end-session.md`)
**Owns:** The auto-mode entry point.
**Responsibilities:**
- Alias/wrapper that invokes the core review logic in Quick mode
- Optional: Stop hook configuration documented for always-on mode

---

## Key Data Flows

### Flow 1: On-Demand Quick Review
```
1. Developer types /review-changes quick
2. Skill activates with Quick mode flag
3. Change Discovery scans conversation for Edit/Write calls → file list + diffs
4. If git available: enrich each file's diff with git diff output
5. Haiku model generates: story summary (2-3 para) + connection table + per-file brief
6. HTML assembled using Quick mode template (story → connections → files)
7. Write tool writes .claude/reviews/{ts}-review.html
8. Chat response: "Review written to .claude/reviews/{ts}-review.html"
```

### Flow 2: On-Demand Deep Review
```
1. Developer types /review-changes deep
2. Skill activates with Deep mode flag
3. Change Discovery (same as above)
4. Sonnet model generates: full story + connection table + SVG dependency graph + deep per-file analysis with trade-offs and proportional depth
5. HTML assembled using Deep mode template (story → connections → graph → per-file)
6. Write tool writes .claude/reviews/{ts}-review.html
7. Chat response: "Deep review written to .claude/reviews/{ts}-review.html"
```

### Flow 3: End-Session Auto Review
```
1. Developer types /end-session (or Stop hook fires if opt-in enabled)
2. Core review logic invoked in Quick mode
3. Same as Flow 1, steps 3–8
4. Session closed / developer proceeds
```

### Flow 4: No Changes Detected
```
1. Change Discovery finds no Edit/Write tool calls this session
2. Skill outputs: "No changes detected in this session — nothing to review."
3. No HTML file written
4. Exit cleanly
```

---

## HTML Report Structure Contract

The report reads like a **technical blog article** — narrative and code changes are interwoven, not separated. The story drives the reader through the changes beat by beat, with each relevant code change appearing inline at the moment the narrative references it. This is not a story-then-changes layout; it is a unified narrative walk-through.

```
┌─────────────────────────────────────┐
│  HEADER                             │
│  Project | Session Date | Mode      │
├─────────────────────────────────────┤
│  SESSION ARC                        │
│  1–2 sentences: what this session   │
│  accomplished at the highest level  │
├─────────────────────────────────────┤
│  THE STORY                          │
│  Chapter 1: [narrative beat]        │
│  ├─ Explanation paragraph           │
│  └─ Inline code change(s)          │
│       for this beat                 │
│                                     │
│  Chapter 2: [narrative beat]        │
│  ├─ Explanation paragraph           │
│  └─ Inline code change(s)          │
│       for this beat                 │
│                                     │
│  ... (one chapter per logical beat) │
│                                     │
│  [Deep: each chapter also includes  │
│   method-level breakdown +          │
│   trade-offs considered]            │
├─────────────────────────────────────┤
│  CONNECTION MAP                     │
│  Cross-file relationship table      │
│  (reference — summarises what the   │
│   story already explained)          │
│  [Deep: + SVG dependency graph]     │
├─────────────────────────────────────┤
│  FOOTER                             │
│  Files changed count | Mode | Time  │
└─────────────────────────────────────┘
```

**What is a "chapter"?**
A chapter is one logical beat of the session — a coherent reason why a set of changes was made. A session with 5 changes across 4 files might produce 2–3 chapters if some changes are causally linked (e.g., interface + implementation + DI registration are one beat, not three). The AI groups changes by intent, not by file.

**What appears inline in a chapter?**
Each chapter shows only the changes that belong to that beat — the relevant diff snippet(s), labelled with filename. A file may appear in multiple chapters if it was changed for multiple reasons.

---

## Cross-Cutting Concerns

### Error Handling
- **No changes**: Detected in Change Discovery step, clean exit with message, no file written
- **Not a git repo**: Git enrichment silently skipped, tool call history used alone, no error surfaced
- **Binary files**: Detected by file extension and content inspection, listed in report as "Binary file changed — content not reviewable"
- **Deleted files**: Detected when a file appears in Edit/Write history but no longer exists; reported as "Deleted: {filename}"
- **Very large sessions**: If file count > 30, Quick mode should note "Large session — some details may be summarized" and proceed

### Security
- **Trust boundary:** The trust boundary is the Claude Code session process. Everything inside the session (conversation context, tool calls, file reads/writes) is trusted. Anything outside — network calls, external APIs, other processes — is untrusted and explicitly prohibited by this tool.
- Skill prompt must instruct Claude to exclude sensitive files from the review diff: `.env*`, `*.env`, `appsettings.*.json`, `secrets/**`, `*.key`, `*.pem`, `*.p12`, `*.pfx`
- No content crosses the trust boundary — all processing stays local within the Claude Code session
- Report is written within the project's `.claude/reviews/` directory only — no outbound writes

### Observability
- Every report generation notes mode (Quick/Deep), file count, and timestamp in both the chat response and the report footer
- The chat response always includes the exact file path of the written report

### Configuration
- Auto-mode Stop hook: documented in skill README as opt-in via `.claude/settings.json`
- No other configuration required for v1

---

## Technology Choices

| Choice | Decision | ADR |
|--------|----------|-----|
| Implementation form | Pure Claude Code skill markdown | ADR-003 |
| Change source | Intent manifest (primary) + tool call history diffs + optional git diff | ADR-001, ADR-006 |
| Quick mode model | claude-haiku-4-5 | ADR-002 |
| Deep mode model | claude-sonnet-4-6 | ADR-002 |
| Output format | Self-contained HTML | ADR-005 |
| Output location | `.claude/reviews/` | ADR-005 |
| Auto-mode trigger | `/end-session` (default), Stop hook (opt-in) | ADR-004 |
