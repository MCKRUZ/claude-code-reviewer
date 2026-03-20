# S-003: Quick Mode Narrative (Haiku)

## Summary
Implement Quick mode narrative generation using the Haiku model. Given the change manifest from S-002, Claude produces a chapter-by-chapter story where each chapter covers one logical intent beat — a narrative paragraph explaining why changes were made, followed immediately by the relevant inline diff snippet(s) for that beat. Also generates the connection table.

**When manifest is present (primary path — ADR-006):** Intent, beat groupings, and triggered_by relationships are pre-known. Haiku writes prose around structured data. This is the fast, low-overhead path.

**When manifest is absent (fallback path — ADR-001):** Haiku infers intent, groupings, and relationships from diffs. Higher token cost; same output structure.

Both paths produce identical output for S-004. The token overhead gate applies to the fallback path (worst case); the primary path is expected to be well within budget.

---

## Scope

### In Scope
- Chapter generation: group changes by **intent** (not by file); one chapter per logical beat
- Per chapter (Quick mode):
  - Chapter heading — describes the intent, not the filename (e.g., "Adding the Route Handler", not "api.ts")
  - Narrative paragraph — explains WHY this change was made in the context of the session
  - Inline diff snippet(s) — only the change(s) belonging to this beat, labelled with filename
- Session Arc: 1–2 sentence high-level summary of what the session accomplished
- Connection table: cross-file relationships with columns: File, Changed Because Of, Relationship, Impact
- Model: Haiku (`claude-haiku-4-5-20251001`)
- Mode badge: `quick` in report header

### Out of Scope
- Method/block level commentary (S-005 Deep mode only)
- Trade-off discussion (S-005 Deep mode only)
- SVG dependency graph (S-005 Deep mode only)
- HTML rendering (S-004)

---

## Acceptance Criteria

1. For a 5-file session with 3 causal groups, report produces 3 chapters (not 5)
2. Each chapter heading describes intent, not a filename
3. Each chapter contains: narrative paragraph + inline diff(s) for that beat only
4. A file changed for 2 different reasons appears in 2 separate chapters
5. Connection table populated with correct relationships for all changed files
6. Session Arc is present and meaningful (not generic)
7. Token overhead: invoking `/review-changes quick` on a 5-file session adds ≤10% to session token count — **KILL CONSTRAINT** (NFR-P03). Measure this immediately after S-003 is working.
8. Report is readable and coherent without deep technical knowledge of the codebase

---

## Chapter Grouping Algorithm

Claude reasons over the change manifest and groups changes by causal intent:

1. Read all changes in the manifest
2. Identify causal chains: which changes were required by / triggered by other changes?
3. Group into logical beats: each beat = one reason why a set of changes was made
4. Order beats chronologically (as they occurred in the session)
5. Name each beat with an active intent phrase (verb + noun: "Fixing the route handler", "Adding session auth")

**Examples of correct grouping:**
- Interface change + implementation change + DI registration → ONE chapter (one intent: "Implementing the new interface")
- Bug fix in util.ts → SEPARATE chapter from new feature in api.ts (different intents)
- Style change in component.scss → may be combined with component.ts change if they're the same intent (e.g., "Implementing the modal component")

---

## Token Overhead Measurement Gate

After S-003 is implemented, measure **both paths**:

**Primary path (manifest present):**
1. Run a session with the skill active so the manifest is populated
2. Record token count BEFORE `/review-changes quick`
3. Invoke the command
4. Record token count AFTER
5. Target: well under 5% (prose-only, no inference)

**Fallback path (no manifest — worst case):**
1. Delete or rename `.session-manifest.json`
2. Record token count BEFORE `/review-changes quick`
3. Invoke the command (forces re-analysis)
4. Record token count AFTER
5. Calculate overhead: `(after - before) / before * 100`
6. **If fallback overhead > 10%: STOP. Rework the Haiku re-analysis prompt before proceeding to S-004.**

The kill constraint (NFR-P03) applies to the fallback path — that is the worst case any user will experience. The primary path will naturally be cheaper.

This gate exists because token overhead is a KILL CONSTRAINT (NFR-P03). A review skill that noticeably inflates the session token count will be disabled by users.

---

## Narrative Content Blocks (Output to S-004)

```
narrative: {
  session_arc: "1-2 sentence high-level summary",
  chapters: [
    {
      heading: "Intent-based chapter title",
      narrative: "Explanation paragraph of why this change was made",
      diffs: [
        {
          filepath: "src/api.ts",
          snippet: "relevant diff lines for this chapter"
        }
      ]
    }
  ],
  connection_table: [
    {
      file: "src/api.ts",
      changed_because_of: "src/types.ts",
      relationship: "implements",
      impact: "One-line description"
    }
  ],
  file_count: 5,
  mode: "quick",
  timestamp: "YYYYMMDD-HHMMSS"
}
```

---

## Interface Contract (Output to S-004)

S-003 produces the `narrative` content block. S-004 renders it into HTML. The contract is the schema above — S-004 must accept exactly this structure for both Quick and Deep modes.
