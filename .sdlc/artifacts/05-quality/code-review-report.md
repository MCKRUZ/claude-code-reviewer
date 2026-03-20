# Code Review Report — claude-code-reviewer v1

**Reviewer:** code-reviewer agent
**Date:** 2026-03-19
**Files reviewed:** SKILL.md, commands/review-changes.md, commands/end-session.md, plugin.json, README.md

---

## Summary

Well-structured skill with clear step-by-step execution instructions, a complete HTML template, and thoughtful edge case handling. The manifest-based architecture is sound. However, several instruction ambiguities and unhandled edge cases would cause inconsistent behavior across sessions. Argument parsing lacks order-independence specification; the manifest "append" instruction is mechanically ambiguous; "has entries" is ambiguous for empty arrays; HTML escaping gaps exist for template content beyond diffs.

---

## Findings

### CRITICAL

#### C1. Argument parsing does not specify order-independence

**File:** `commands/review-changes.md:28-44`

Instructions use singular "If argument is `deep`" but accept two tokens. `/review-changes explain deep` (reversed order) could fail to set deep mode if parsed positionally. Invalid tokens (e.g., `/review-changes banana`) silently fall through with no warning.

**Status:** Fixed — explicit token-by-token parsing added to STEP 1.

---

#### C2. Manifest "append" is mechanically ambiguous

**File:** `SKILL.md:27`

"Immediately append an entry" does not specify the required read-modify-write pattern. Claude could interpret "append" as appending text to end of file, producing invalid JSON after the closing `}` and `]`. Corrupts the manifest on first use.

**Status:** Fixed — instruction updated to explicit read-modify-write.

---

#### C3. "has entries" ambiguous for empty array

**File:** `commands/review-changes.md:52`

If manifest exists with `entries: []`, "has entries" is ambiguous (does the key exist, or is the array non-empty?). If Claude takes the primary path with an empty list, the fallback that finds actual changes is skipped.

**Status:** Fixed — changed to "entries array contains at least one entry (length > 0)".

---

#### C4. No HTML escaping for general template content (TypeScript/C#/JSX generics)

**File:** `commands/review-changes.md` (template filling instructions)

HTML escaping instruction only covered diff lines per the security review fix. Code with TypeScript/C# generics (`Map<string, User>`) or JSX (`<div>`) in narrative text (`{NARRATIVE_PARAGRAPH}`, `{CHAPTER_HEADING}`, etc.) would break HTML. The angle brackets get interpreted as HTML tags.

**Status:** Fixed — escaping instruction extended to all user-derived template values.

---

### MAJOR

#### M1. Stale manifest entries not handled (reverted files)

If a file was edited then reverted, manifest has an entry but `git diff` shows no changes. No definition of behavior.

**Status:** Fixed — reverted files are marked and excluded from narrative chapters.

#### M2. `git diff <filepath>` misses staged changes

Should be `git diff HEAD -- <filepath>` to capture both staged and unstaged changes.

**Status:** Fixed.

#### M3. `{FILE_COUNT}` definition is internally contradictory

"excluding... from the narrative, but include them in the count" reads as contradictory.

**Status:** Fixed — rewritten for clarity.

#### M4. No per-file error handling for `git diff` failures

Permission issues, submodule boundaries, large files misidentified as text.

**Status:** Fixed — per-file fallback to tool call history added.

#### M5. Compaction detection referenced in footer but never defined in steps

`{FOOTER_NOTES}` says "if compaction detected" but no step sets this flag.

**Status:** Fixed — heuristic added to STEP 2b.

#### M6. `end-session.md` does not document that language level comes from config only

Hardcodes `quick` but has no argument support. Should state this explicitly.

**Status:** Fixed — noted in end-session.md.

#### M7. reviewer.json invalid JSON not handled (only invalid values)

Malformed JSON file could cause parse error rather than silent fallback.

**Status:** Fixed — invalid JSON falls back to "standard" silently.

---

### MINOR

| ID | Issue | Status |
|----|-------|--------|
| m2 | `.svg` listed as binary (it's text/XML with meaningful diffs) | Fixed — removed from binary list |
| m3 | `{NOTICE_IF_ANY}` structure implies mutual exclusivity; conditions can co-occur | Fixed |
| m4 | README Stop hook uses fabricated CLI syntax | Fixed — example replaced with note |
| m7 | Quick/Deep descriptions reference model names (Haiku/Sonnet) that skill cannot control | Fixed — removed model names |
| m8 | end-session outputs redundant closing message on top of STEP 6 output | Fixed — end-session suppresses STEP 6 output |
| m1 | SVG arrowhead `refX="6"` causes 2px overlap | Deferred — cosmetic, low impact |
| m5 | SKILL.md trigger phrases may not activate skill per Claude Code plugin API | Deferred — requires runtime verification |
| m6 | `.gitignore` append doesn't check for broader existing pattern (`.claude/`) | Deferred — harmless, low priority |

---

---

## Second-Pass Findings (Post-Fix Review)

A second-pass review identified additional issues in the hardened files:

| ID | Sev | Finding | Status |
|----|-----|---------|--------|
| H1 | HIGH | Manifest not reset between sessions — stale entries from prior session included in report | ✅ Fixed |
| H2 | HIGH | Quick mode paragraph length (1-3 sentences) conflicts with language level lengths | ✅ Fixed |
| H3 | HIGH | `{NOTICE_IF_ANY}` if/if/otherwise pattern implies mutual exclusivity | ✅ Fixed |
| M1 | MED | "beat" / "intent" / "chapter" terminology conflated at "Group by intent (beat)" | ✅ Fixed |
| M2 | MED | SVG graph: circular dependency handling undefined; `{SHORT_FILENAME}` undefined | ✅ Fixed |
| M3 | MED | No max diff size per file; generated files (*.lock, *.min.js) not excluded | ✅ Fixed |
| M6 | MED | Manifest `schema_version` not validated at read time | ✅ Fixed |
| L1 | LOW | Emoji in footer compaction warning (global style: no emojis) | ✅ Fixed |
| L2 | LOW | README exclusion patterns still show old `.env`, `.env.*` form | ✅ Fixed |
| M4 | MED | reviewer.json malformed JSON — confirmed fully fixed in current file | ✅ Confirmed |
| M5 | MED | end-session language level docs — confirmed fixed | ✅ Confirmed |
| L3 | LOW | plugin.json triggers field | ⚠ Deferred — runtime verification needed |
| L4 | LOW | Diff context "+/-6 lines" ambiguous | ⚠ Deferred — low priority |
| L5 | LOW | end-session no error handling | ⚠ Deferred — low priority |

---

## Verdict

**PASS** — all Critical, High, and Major findings resolved. Five low-priority items deferred.

*Code review performed by Claude Code code-reviewer agent (two passes)*
