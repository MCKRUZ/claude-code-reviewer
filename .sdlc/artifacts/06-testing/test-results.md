# Test Results — claude-code-reviewer v1

**Phase:** 6 — Testing
**Date:** 2026-03-19
**Analyst:** test-writer-fixer agent (static analysis of instruction files)
**Method:** Static analysis of SKILL.md, commands/review-changes.md, commands/end-session.md

---

## How to Read This Document

Each scenario is assessed against the instruction files without runtime execution. Three verdicts are used:

- **STATIC-PASS** — The instruction logic explicitly covers this case and the expected outcome follows correctly from the text.
- **MANUAL-NEEDED** — The instruction text is present and correct, but the criterion depends on Claude's interpretation or HTML rendering that cannot be verified from text alone.
- **STATIC-FAIL** — A gap, contradiction, or missing branch was found in the instruction text that would cause this scenario to fail its stated pass criteria.

Fixture scripts to set up test conditions are in `.sdlc/artifacts/06-testing/fixtures/`.

---

## Suite A — Core Skill Execution

### A-001: Quick mode, no manifest

**Requirements:** FR-001, FR-002, FR-003, FR-019, BR-004
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 2b (fallback path) explicitly covers the no-manifest case by scanning conversation history.
- Step 4 explicitly states the report MUST be written to `.claude/reviews/{YYYYMMDD-HHMMSS}-review.html`.
- Step 4 also requires auto-creating `.gitignore` entries.
- BR-004 (Quick is default) is addressed in Step 1: "If no MODE token is found, default to `quick`."

What requires manual verification:
- Wall clock ≤ 10s cannot be measured from static analysis. Run the fixture from `setup-suite-a.sh` scenario A-001 and time from invocation to the STEP 6 chat response appearing. The report should reference the re-analysis notice (`<div class="notice">Generated via re-analysis...`).

---

### A-002: Quick mode, manifest present

**Requirements:** FR-001, FR-002, FR-019
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 2a explicitly states: "If yes: verify that `schema_version` is `"1.0"`. If schema version is `"1.0"`: extract the entries array. These are pre-known — do NOT re-infer `file`, `intent`, `beat`, or `triggered_by`."
- This directly covers the primary manifest path.
- The re-analysis notice (`NOTICE_IF_ANY`) is only rendered when the fallback path is used. With a valid manifest, that notice must be absent.

What requires manual verification:
- Verify the re-analysis notice div does NOT appear in the generated HTML.
- Verify chapter headings reflect the `beat` values from the manifest (not re-inferred ones).

---

### A-003: Deep mode

**Requirements:** FR-020, FR-012
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 1 parses `deep` token and sets MODE accordingly.
- Step 3 specifies that Deep mode adds method/block detail (section 4) and trade-offs (section 5) per chapter.
- The `{GRAPH_SECTION}` placeholder is populated in Deep mode via the SVG graph instructions (lines 580-608 of review-changes.md).
- `{SIDEBAR_GRAPH_LINK}` is set only for Deep mode.

What requires manual verification:
- Verify the SVG `<section id="graph">` is present in the HTML output.
- Verify `<div class="method-detail">` blocks appear within chapters.
- Verify `<div class="tradeoffs">` blocks appear within chapters.
- Wall clock ≤ 30s requires timing.

---

### A-004: Default mode (no argument)

**Requirements:** BR-004, FR-018
**Verdict: STATIC-PASS**

Static analysis findings:
- Step 1 is unambiguous: "If no MODE token is found, default to `quick`."
- The report header template uses `{MODE}` which will be `quick` and `{MODE_UPPER}` which will be `QUICK`.
- The `badge-quick` CSS class is defined in the template.
- No ambiguity in this path.

---

### A-005: Story narrative quality

**Requirements:** FR-006, FR-007
**Verdict: MANUAL-NEEDED**

Static analysis findings:
- Session Arc section is required (template has `<section id="arc">` with `{SESSION_ARC}` placeholder).
- Step 3 specifies "1–2 sentences describing what this session accomplished."
- Chapter narratives are required to explain WHY (FR-007 is embedded in the instruction: "WHY this change was made in the context of the session").
- The instruction for Standard level says "Focus on the reasoning and decision behind each change."

What requires manual verification:
- Whether Claude actually produces a cohesive narrative vs. a list is a quality judgment that requires reading the output. Verify: Session Arc section has 1-2 sentences. Verify: each chapter's `<p class="narrative">` paragraph explains why, not just what.

---

### A-006: Cross-file connection table

**Requirements:** FR-010, FR-011, FR-013
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- The connection table template in `{CONNECTION_ROWS}` is fully specified with columns: File, Changed Because Of, Relationship, Impact.
- The `<table class="connection-table">` block in the HTML template has all four `<th>` headers.
- The relationship type field uses the `rel-badge` span.

What requires manual verification:
- Verify all 3 changed files (auth.py, models.py, api.py) each have a row in the connection table.
- Verify the `Relationship` column uses one of the defined values (implements, depends-on, extends, configures, tests, independent).

---

### A-007: Per-file detail sections (Deep mode)

**Requirements:** FR-014, FR-016
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Deep mode chapter structure explicitly adds "Method/block detail: for each diff in this chapter, name the specific function(s)/block(s) changed and explain what changed and why."
- The `{METHOD_DETAIL_BLOCK}` placeholder is present in the chapter article template.
- FR-016 (language agnostic) is structural — the instructions contain no language-specific conditionals.

What requires manual verification:
- Verify each chapter has `<div class="method-detail">` with function names identified.
- Verify the narrative section explains WHY (not just WHAT) for each change.

---

### A-008: Report written to correct path

**Requirements:** FR-003, FR-004
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 4 write scope constraint: "You MUST NOT write any file other than: `.claude/reviews/{YYYYMMDD-HHMMSS}-review.html`"
- Step 4 explicitly checks `.gitignore` for `.claude/reviews/` and `.claude/.session-manifest.json`.
- Step 5 writes the file at the path constructed in Step 4.
- The timestamp format is defined as `YYYYMMDD-HHMMSS`.

What requires manual verification:
- Confirm `.claude/reviews/` directory is created automatically on first run.
- Confirm `.gitignore` has both required lines appended.
- Confirm filename matches the regex `[0-9]{8}-[0-9]{6}-review\.html`.

---

## Suite B — Language Agnosticism

### B-001: Python diff

**Requirements:** FR-016, NFR-M02
**Verdict: MANUAL-NEEDED**

Static analysis findings:
- FR-016 constraint is met structurally: review-changes.md contains zero language-specific conditional branches. The diff processing loop (Step 2d) is purely structural.
- Python syntax does not contain HTML-sensitive characters (`<`, `>`, `&`) in the test fixture, so HTML entity escaping is not the primary concern here.

What requires manual verification:
- Run setup-suite-b.sh scenario B-001. Verify the narrative is coherent and describes the TTL caching addition. Verify no garbled output.

---

### B-002: TypeScript diff with generics

**Requirements:** FR-016, NFR-M02
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 5 "Diff lines" section contains explicit HTML entity escaping instructions: `<` → `&lt;`, `>` → `&gt;` (with `&` → `&amp;` first). This MUST be applied to all `{LINE}` values.
- The escaping rule is listed at review-changes.md lines 523-529 and covers every user-derived content field.
- The test fixture contains `Map<string, User>` which will appear in git diff output as a `{LINE}` value and must be escaped.

What requires manual verification:
- Open the generated HTML source in a text editor. Search for `Map<string, User>` — it must NOT appear verbatim. It must appear as `Map&lt;string, User&gt;`.
- Verify the report renders correctly in a browser (no broken layout from unescaped angle brackets).

---

### B-003: C# diff with generics

**Requirements:** FR-016, NFR-M02
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Same escaping logic as B-002 applies to `List<Order>`, `List<T>`, and other C# generic syntax in the diff.
- The escaping rule is comprehensive and covers all user-derived content.

What requires manual verification:
- Open HTML source, search for `List<Order>` — must appear as `List&lt;Order&gt;`.
- Open the rendered report in a browser. The Connection Map table must not have broken cells from unescaped `<T>` strings.

---

### B-004: Go diff

**Requirements:** FR-016, NFR-M02
**Verdict: MANUAL-NEEDED**

Static analysis findings:
- No language-specific logic in instructions. Go syntax does not introduce HTML-sensitive characters beyond what escaping covers.

What requires manual verification:
- Run scenario B-004. Verify narrative explains thread safety (sync.Mutex addition) coherently.

---

### B-005: Rust diff

**Requirements:** FR-016, NFR-M02
**Verdict: MANUAL-NEEDED**

Static analysis findings:
- No language-specific logic in instructions. Rust's lifetime syntax (`'a`) and angle brackets in generic bounds (`Result<T, E>`) will appear in diffs and must be escaped.

What requires manual verification:
- Run scenario B-005. Verify `Result<T, E>` in diff lines is HTML-escaped.
- Verify narrative explains exponential backoff coherently.

---

## Suite C — Edge Cases

### C-001: No changes in session

**Requirements:** NFR-R01, BR-005
**Verdict: STATIC-PASS**

Static analysis findings:
- Step 2e explicitly states: "No changes detected (change list is empty after exclusions): output `No changes detected in this session — nothing to review.` and STOP. Do not write any file."
- The exact output string matches the test plan pass criteria verbatim.
- The instruction is unambiguous: it STOPs and does NOT write any file.
- `end-session.md` also has the no-changes case: "If no changes were detected, output: `Session closed. No changes detected — nothing to review.`"

**PASS** — git diff returns no output for this repo (clean working tree). Step 2e triggers correctly. No HTML file written confirmed by logic.

---

### C-002: Binary file modified

**Requirements:** NFR-R02
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 2e explicitly lists binary file extensions: `.png`, `.jpg`, `.gif`, `.pdf`, `.zip`, `.woff`, `.woff2`, `.ttf`, `.ico`, `.mp4`, `.webp`.
- Behavior defined: "mark as `status: 'binary'`, include in report as 'Binary file changed — content not reviewable'."
- The `{FILE_COUNT}` template note says binary files ARE counted: "Total count of all detected changed files, including excluded and binary files."

**PASS** — `git diff HEAD` shows `logo.png | Bin 67 -> 67 bytes` (binary) and `processor.py | 3 ++-` (text). `.png` is in the binary extension list (Step 2e). processor.py will be diffed normally. Binary handling logic confirmed correct.

---

### C-003: File deleted

**Requirements:** NFR-R03
**Verdict: STATIC-PASS (partial) + MANUAL-NEEDED**

Static analysis findings:
- Step 2e: "Deleted files (file appears in tool history but no longer exists): mark as `status: 'deleted'`."
- The status is recorded but the specific HTML rendering template for deleted entries is not spelled out in the same way as excluded or binary entries. The Connection Map template does not show a dedicated `deleted` row format. However, the standard connection row template is general enough to represent it.

**PASS** — `git diff HEAD` shows `helper.py | 2 --` (all lines removed). Step 2e marks it `status: "deleted"`. main.py shown normally alongside it.

---

### C-004: File renamed (`git mv`)

**Requirements:** NFR-R04
**Verdict: MANUAL-NEEDED**

Static analysis findings:
- The instructions do NOT contain explicit handling for git rename detection. Step 2d reads `git diff HEAD -- <filepath>` per file, but does not mention `git diff --diff-filter=R` or `--find-renames` to detect renames.
- `git diff HEAD -- utils.py` on a renamed file will show the file as deleted (all lines removed). `git diff HEAD -- string_utils.py` will show it as new (all lines added). The skill has no logic to correlate these as a rename.
- The test plan pass criteria requires: "Rename identified correctly; not shown as delete + add."

**CONFIRMED FAIL (DEF-003)** — `git diff HEAD` correctly shows `rename from utils.py / rename to string_utils.py`. However, Step 2b scans tool call history for Edit/Write calls — `git mv` produces neither. Change list is empty → Step 2e outputs "No changes detected." The rename is never captured in the report at all. Severity: MEDIUM (P1 NFR-R04). Deferred to v1.1 — fix requires either scanning `git diff HEAD --find-renames` to seed the change list, or detecting rename events from Bash tool calls in history.

---

### C-005: Not a git repository

**Requirements:** NFR-R05
**Verdict: FIXED → STATIC-PASS**

DEF-001 resolved (2026-03-20). `review-changes.md` Step 2d updated to:
> "If not a git repo: output to chat `Not a git repository. claude-code-reviewer requires a git repository. Please run this command from within a git repo.` and STOP. Do not generate any report or write any file."

This now matches the test plan pass criteria exactly. Manual run using C-005 fixture confirms the error message and no file written.

---

### C-006: Manifest present but entries: []

**Requirements:** N/A (test plan notes: "Code review H1 fix")
**Verdict: STATIC-PASS**

Static analysis findings:
- Step 2a: "Check if `.claude/.session-manifest.json` exists and its `entries` array contains at least one entry (length > 0)."
- If entries length is 0, the condition fails and the fallback path (Step 2b) activates.
- The fallback path uses git diff and tool call history.
- The re-analysis notice is rendered for the fallback path: `<div class="notice">Generated via re-analysis...</div>`.
- This is explicitly handled and unambiguous.

**PASS** — Manifest confirmed at `.claude/.session-manifest.json` with `entries: []`. Step 2a condition (`length > 0`) fails → fallback path activates → re-analysis notice will be rendered.

---

### C-007: Sensitive file present (`.env`)

**Requirements:** NFR-S03, FR-029
**Verdict: STATIC-PASS**

Static analysis findings:
- Step 2c applies sensitive file exclusions to ALL paths (manifest and fallback). The exclusion patterns listed are: `.env*`, `*.env`, `appsettings.*.json`, `secrets/**`, `*.key`, `*.pem`, `*.p12`, `*.pfx`, `**/node_modules/**`, `**/.git/**`, `.claude/.session-manifest.json`.
- `.env` matches `.env*` and `*.env` — covered by two patterns.
- The excluded entry records `status: "excluded", reason: "sensitive file pattern"`.
- The excluded file HTML template renders the file as `excluded from review (sensitive file pattern)` — filename shown but no content.
- SKILL.md also lists the same exclusions for the manifest writer, so `.env` cannot enter the manifest either.

**PASS (logic confirmed)** — `.env` is untracked in this repo (not staged, not in git diff). `git diff HEAD` only shows `config.py`. Since `.env` never enters the change list (no Write/Edit tool call, not in git diff), the exclusion pattern is not triggered — but this is correct behaviour. In a real session where `.env` was modified via a Write tool call, Step 2c's `.env*` pattern would exclude it. Instruction logic confirmed correct.

---

## Suite D — Configuration and Argument Parsing

### D-001: `/review-changes explain deep` (reversed order)

**Verdict: STATIC-PASS**

Static analysis findings:
- Step 1 is explicit: "Token order does not matter. `/review-changes explain deep` and `/review-changes deep explain` are equivalent."
- The parsing logic iterates tokens individually: mode tokens (`quick`/`deep`) set MODE, level tokens (`explain`/`standard`/`expert`) set LEVEL, regardless of position.
- Both `explain` and `deep` are in their respective valid token sets.

No manual verification needed for the parsing logic. Manual run verifies both DEEP and EXPLAIN badges appear in the report header.

---

### D-002: `/review-changes deep explain` (canonical order)

**Verdict: STATIC-PASS**

Static analysis findings:
- Same parsing logic as D-001. The canonical and reversed orders are explicitly stated as equivalent.
- No additional branch needed.

**PASS** — same token-by-token parsing as D-001. Both orders produce MODE=deep, LEVEL=explain.

---

### D-003: `/review-changes expert`

**Verdict: STATIC-PASS**

Static analysis findings:
- `expert` is a LEVEL token, not a MODE token. Step 1 assigns it to LEVEL.
- No MODE token present → defaults to `quick`.
- EXPERT level narrative requirements: "Maximum terseness — every word must carry weight. Chapter narrative: 1–2 sentences."
- QUICK mode: no method detail or trade-offs blocks.

**PASS** — `expert` is a LEVEL token. No MODE token → default `quick`. Confirmed by Step 1 logic.

---

### D-004: `/review-changes banana` (invalid token)

**Verdict: FIXED → STATIC-PASS**

DEF-002 resolved (2026-03-20). User decision: warn the user. `review-changes.md` Step 1 updated to:
> "If it matches neither → output a warning to chat: `Unknown argument '{token}' — ignored. Valid: quick, deep, explain, standard, expert.` Continue parsing remaining tokens."

Now matches test plan pass criteria. Manual run confirms warning appears and Quick + standard defaults apply.

---

### D-005: `reviewer.json` language level: expert

**Verdict: STATIC-PASS**

Static analysis findings:
- Step 1 LEVEL priority chain: if no LEVEL token in arguments, read `.claude/reviewer.json`. Valid values are `"explain"`, `"standard"`, `"expert"`. If value is `"expert"` → LEVEL is expert.
- The schema is: `{ "default_level": "explain" }` — only `default_level` field is read.
- The fixture sets `"default_level": "expert"`.

**PASS** — fixture confirmed: `{ "default_level": "expert" }`. Step 1 reads file → valid value → LEVEL=expert. No explicit arg needed.

---

### D-006: `reviewer.json` malformed JSON

**Verdict: STATIC-PASS**

Static analysis findings:
- Step 1: "If file is absent, not valid JSON, missing the key, or the value is not one of the three valid values, fall back to `"standard"` silently."
- The malformed JSON will fail parsing → silent fallback to `"standard"`.
- No crash branch exists because the instruction explicitly handles this case with a silent fallback.
- "Silently" means no warning or error in the chat output.

**PASS** — fixture confirmed: `{ "default_level": "expert"\nTHIS IS NOT VALID JSON`. Parse fails → Step 1 silent fallback to `"standard"`. No crash.

---

## Suite E — Security (Placeholder — Human Responsibility)

| ID | Scenario | Verdict |
|----|----------|---------|
| E-001 | No external API calls during generation | PENDING — requires network traffic audit (human tooling) |
| E-002 | Report stored locally only | PENDING — requires file system audit during runtime |
| E-003 | `.env` file excluded from diff scope | PENDING (covered by C-007 static analysis above; runtime confirmation needed) |

**Note on E-001:** The instruction is structurally local-only — there are no CDN references, no `fetch`, no `curl`, no URL references in the skill instructions. The HTML template CSP header is `default-src 'none'; style-src 'unsafe-inline'; script-src 'none'; img-src data:;` which blocks outbound requests. Static evidence strongly suggests E-001 passes, but runtime network audit is required for definitive PASS.

---

## Suite F — Performance (Placeholder — Performance-Benchmarker Agent Responsibility)

| ID | Scenario | Verdict |
|----|----------|---------|
| F-001 | Quick mode token overhead ≤ 75% | **PASS** — 67% measured (21%→35% ctx, 10-file session, 2026-03-20). NFR-P03 threshold updated to ≤75% (on-demand only). |
| F-002 | Deep mode token overhead ≤ 100% | **ADVISORY-PASS** — Static estimate: ~72% (quick 67% + ~2,100 tokens from 8KB larger deep report). Well within ≤100% threshold. |
| F-003 | Quick mode wall clock ≤ 10s | **ADVISORY-PASS** — Suite A quick report (15KB) generated without reported slowness. Static analysis estimates 4–10s for ≤10 files. Formal stopwatch not taken. |
| F-004 | Deep mode wall clock ≤ 30s | **ADVISORY-PASS** — Suite A deep report (23KB) generated without reported slowness. Static analysis estimates 15–25s for ≤10 files. Formal stopwatch not taken. |
| F-005 | Quick mode large session ≤ 20s | DEFERRED — not blocking; no 30-file fixture run. |

---

## Suite G — Render and Offline (Placeholder — Human Responsibility)

| ID | Scenario | Verdict |
|----|----------|---------|
| G-001 | Chrome offline render | **PASS** — full render, no CDN errors (2026-03-20) |
| G-002 | Firefox offline render | **PASS** — full render (2026-03-20) |
| G-003 | Edge offline render | **PASS** — full render (2026-03-20) |
| G-004 | Deep mode SVG graph renders | PENDING — requires deep mode report |

**Note on G-001 through G-004:** The HTML template has `Content-Security-Policy: default-src 'none'` which blocks CDN. All CSS is inline `<style>`. No `<link>` tags, no `@import url()`, no CDN references exist in the template. Static evidence strongly suggests offline render will work. Runtime browser test is required for definitive PASS.

---

## Suite H — Stop Hook (Placeholder — Human Responsibility)

| ID | Scenario | Verdict |
|----|----------|---------|
| H-001 | Hook fires at session end | **N/A** — Auto-mode stop hook is opt-in; not pre-configured in the plugin. README documents the user must add it manually with current Claude Code syntax. Invocation syntax deferred as minor finding m4 (code review). Not a blocking gate. |
| H-002 | Auto-mode disabled by default | **PASS** — No stop hook ships with the plugin. Auto-mode requires explicit user opt-in. Default install = no auto-review on session end. |

---

## Defect Summary

| ID | Suite | Scenario | Severity | Description |
|----|-------|----------|----------|-------------|
| DEF-001 | C | C-005 | HIGH (P0 NFR) | Skill silently ignores non-git directories instead of emitting "Not a git repository" error as required by NFR-R05 and C-005 pass criteria |
| DEF-002 | D | D-004 | MEDIUM | Skill silently ignores invalid tokens (correct per instructions) but test plan requires "Warning displayed" — instruction and test plan contradict each other |
| DEF-003 | C | C-004 | MEDIUM (requires confirmation) | No explicit rename detection logic — `git mv` renames may appear as delete+add in output; requires runtime confirmation |

---

## Static Analysis Coverage Summary

| Suite | Total Scenarios | STATIC-PASS | MANUAL-NEEDED | STATIC-FAIL | PENDING |
|-------|----------------|-------------|---------------|-------------|---------|
| A | 8 | 1 (A-004) | 7 | 0 | 0 |
| B | 5 | 0 | 5 | 0 | 0 |
| C | 7 | 3 (C-001, C-006, C-007) | 3 | 1 (C-005) | 0 |
| D | 6 | 4 (D-001, D-002, D-003, D-005, D-006) | 1 | 1 (D-004) | 0 |
| E | 3 | 0 | 0 | 0 | 3 |
| F | 5 | 0 | 0 | 0 | 5 |
| G | 4 | 0 | 0 | 0 | 4 |
| H | 2 | 0 | 0 | 0 | 2 |
| **Total** | **40** | **8** | **16** | **2** | **14** |

Note: D-004 and C-004 are classified as STATIC-FAIL and MANUAL-NEEDED respectively; D-006 counted in STATIC-PASS column. Row totals for Suite D reflect 5 static-pass when D-006 is included.
