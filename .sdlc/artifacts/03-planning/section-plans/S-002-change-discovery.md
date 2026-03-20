# S-002: Change Discovery Engine

## Summary
Implement the in-prompt logic that produces the change manifest for S-003. **Primary path:** reads `.claude/.session-manifest.json` (written incrementally during the session by the skill per ADR-006) for intent/grouping, and retrieves diff content from tool call history or git diff. **Fallback path:** if no manifest exists, scans tool call history for `Edit`/`Write` calls and infers intent via re-analysis (ADR-001 original path). Both paths produce the same output schema.

---

## Scope

### In Scope
- **Primary path:** Read `.claude/.session-manifest.json`; extract pre-captured intent, beat groupings, and triggered_by relationships; retrieve diff content from tool call history
- **Fallback path (no manifest):** Scan conversation history for all `Edit` and `Write` tool calls; extract per-file filepath and diff; infer intent via re-analysis
- Report footer note if fallback path used: "Generated via re-analysis — activate skill at session start for optimized reviews"
- Sensitive file exclusion: `.env*`, `*.env`, `appsettings.*.json`, `secrets/**`, `*.key`, `*.pem`, `*.p12`, `*.pfx`, `**/node_modules/**`, `**/.git/**`
- Git availability check: attempt `git status` silently; skip git enrichment if not a git repo or git not available
- Git enrichment: if git available, run `git diff <filepath>` per changed file for line-level precision
- Edge case handling:
  - No changes detected → clean exit message, no file written
  - Deleted files → detect from tool call history, mark status `deleted`
  - Binary files → detect by extension (`.png`, `.jpg`, `.gif`, `.pdf`, `.zip`, `.woff`, etc.) and mark as `binary — content not reviewable`
  - Very large sessions (>30 files) → proceed with note: "Large session — some details may be summarized"
  - Context compaction warning → if session appears long, add: "Note: session may have been compacted — early changes may not be captured"

### Out of Scope
- Narrative generation (S-003)
- HTML rendering (S-004)

---

## Acceptance Criteria

1. Given a session with 3 `Edit` calls and 1 `Write` call, the manifest contains 4 entries (deduped by filepath if same file changed multiple times — use final state)
2. Given a session with no `Edit`/`Write` calls, skill outputs `No changes detected in this session — nothing to review.` and exits cleanly
3. Sensitive files are excluded; report notes each exclusion as `{filename} — excluded from review (sensitive file pattern)`
4. In a git repo, each non-sensitive, non-binary changed file has a `git_diff` field populated
5. In a non-git directory, `git_diff` is null for all entries and no error is surfaced
6. Binary files appear in manifest with `status: binary` and no diff content
7. Deleted files appear in manifest with `status: deleted` and no diff content

---

## Change Manifest Schema

The output of Change Discovery is a structured list passed to S-003:

```
changes: [
  {
    filepath: "src/skill.md",           // relative to project root
    status: "modified",                 // modified | deleted | binary | excluded
    tool_diff: "<before/after from tool call history>",
    git_diff: "<output of git diff, or null>",
    exclusion_reason: null              // populated if status == excluded
  },
  ...
]
```

Multiple edits to the same file in one session → merge into single entry using final state.

---

## Interface Contract (Output to S-003)

| Field | Type | Description |
|-------|------|-------------|
| `changes[]` | array | One entry per unique changed file |
| `changes[].filepath` | string | Relative path from project root |
| `changes[].status` | enum | `modified`, `deleted`, `binary`, `excluded` |
| `changes[].tool_diff` | string\|null | Extracted from Edit/Write tool call |
| `changes[].git_diff` | string\|null | From `git diff`, null if unavailable |
| `changes[].intent` | string\|null | From manifest (primary) or inferred (fallback) |
| `changes[].beat` | string\|null | Logical chapter name from manifest or inferred |
| `changes[].triggered_by` | string[] | From manifest or inferred |
| `changes[].exclusion_reason` | string\|null | Set if status is `excluded` |
| `session_size` | string | `normal` or `large` (>30 files) |
| `compaction_warning` | bool | True if session appears compacted |
| `manifest_used` | bool | True if primary manifest path was taken |

---

## Token Overhead Note
Change Discovery runs entirely in Claude's reasoning — no additional API calls. The manifest is held in Claude's working memory and passed inline to S-003. No overhead measurement needed here; token budget is consumed in S-003 (Haiku generation).
