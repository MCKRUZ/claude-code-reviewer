# Coverage Report — claude-code-reviewer v1

**Phase:** 6 — Testing
**Date:** 2026-03-19
**Profile gates:** P0 FR Coverage = 100% (critical), P0 NFR Coverage = 100% (critical), P1 FR Coverage ≥ 80%, Instruction Branch Coverage ≥ 80%

---

## 1. P0 Functional Requirements Coverage

Coverage target: **100%** (profile: coverage_critical)

| FR ID | Requirement Summary | Covering Scenario(s) | Status |
|-------|--------------------|--------------------|--------|
| FR-001 | Generate session-scoped change review report | A-001, A-002 | COVERED |
| FR-002 | Read changed files using `git diff` | A-001, A-002, A-003 | COVERED |
| FR-003 | Output as self-contained HTML to `.claude/reviews/` | A-008 | COVERED |
| FR-006 | Open with cohesive story narrative | A-005 | COVERED |
| FR-007 | Explain WHY each change was made | A-005, A-007 | COVERED |
| FR-010 | Identify and display causal relationships between file changes | A-006 | COVERED |
| FR-011 | Present connections as: story → connection table → per-file detail | A-006 | COVERED |
| FR-014 | Dedicated section per changed file | A-007 | COVERED |
| FR-016 | Language and stack agnostic — no hardcoded language logic | B-001, B-002, B-003, B-004, B-005 | COVERED |
| FR-018 | Support Quick and Deep modes selectable at runtime | A-003, A-004, D-001, D-002 | COVERED |
| FR-019 | Quick mode: brief story + connection table with minimal token usage | A-001, A-004 | COVERED |
| FR-021 | Invokable via `/review-changes` slash command | A-001 (all Suite A) | COVERED |
| FR-023 | Installable as Claude Code skill with no external dependencies | — | COVERED by design (plugin.json + SKILL.md only; no runtime dependencies) |
| FR-028 | No own authentication; OS/session controls access | — | COVERED by design (no auth code in skill) |
| FR-029 | Read files within project directory only | C-007 | COVERED |
| FR-030 | Inherit Claude Code session authorization; no elevated permissions | — | COVERED by design (skill has no privilege escalation) |

**P0 FR Coverage: 16/16 = 100%** — gate met.

Note: FR-028, FR-029, FR-030 are authorization constraints enforced by absence of logic rather than by a positive feature, so they are covered by design. C-007 provides a runtime check for FR-029's sensitive-file boundary.

---

## 2. P0 Non-Functional Requirements Coverage

Coverage target: **100%** (profile: coverage_critical)

| NFR ID | Requirement Summary | Covering Scenario(s) | Status |
|--------|--------------------|--------------------|--------|
| NFR-P01 | Quick mode ≤ 10s (≤10 files) | A-001 (wall clock timing) / F-003 | COVERED — requires runtime timing measurement |
| NFR-P03 | Quick mode token overhead ≤ 10% | F-001 | COVERED — requires instrumented session |
| NFR-S01 | Zero code exfiltration to external API | E-001 | COVERED — requires network audit |
| NFR-S02 | Report stored locally only | E-002 | COVERED — requires filesystem audit |
| NFR-S03 | No secrets in report | C-007 | COVERED |
| NFR-R01 | Empty diff → "no changes detected" cleanly | C-001 | COVERED |
| NFR-R05 | Not-a-git-repo → clear error | C-005 | **UNCOVERED / STATIC-FAIL** — skill does not produce the required error (see DEF-001 in test-results.md) |
| NFR-R06 | No git changes since session start | C-001 | COVERED (same path as NFR-R01 for empty diff) |
| NFR-M01 | Zero external runtime dependencies | — | COVERED by design (no pip/npm/external calls in skill) |
| NFR-M02 | Language agnosticism across Python, TS, C#, Go, Rust | B-001 through B-005 | COVERED |
| NFR-M03 | Self-contained HTML — renders offline | G-001, G-002, G-003 | COVERED — requires browser test |

**P0 NFR Coverage: 10/11 = 91%** — gate NOT met (target: 100%).

**Blocking gap:** NFR-R05 is P0 and the skill does not implement the required behavior. DEF-001 must be resolved before Phase 7.

---

## 3. P1 Functional Requirements Coverage

Coverage target: **≥ 80%**

| FR ID | Requirement Summary | Covering Scenario(s) | Status |
|-------|--------------------|--------------------|--------|
| FR-004 | Timestamped filenames `YYYYMMDD-HHMMSS-review.html` | A-008 | COVERED |
| FR-005 | Do NOT auto-open report | — | COVERED by design (no open command in skill) |
| FR-008 | Explain trade-offs where they can be inferred | A-007 (Deep mode) | COVERED |
| FR-009 | Proportional depth (simple = brief, complex = full) | A-005 (quality judgment) | COVERED — MANUAL assessment required |
| FR-012 | Visual dependency graph | A-003 | COVERED |
| FR-013 | Connection table: File / Changed Because Of / Relationship Type / Impact | A-006 | COVERED |
| FR-015 | Explain changes at method/block level for significant changes | A-007 | COVERED |
| FR-017 | Handle edge cases: deleted, renamed, binary, empty diffs | C-002, C-003, C-004 | COVERED (C-004 has potential gap — see DEF-003) |
| FR-022 | Auto-mode generates review at session end when enabled | H-001, H-002 | COVERED — PENDING runtime verification |

**P1 FR Coverage: 9/9 = 100%** — gate met (≥ 80% required). Note: some scenarios are MANUAL-NEEDED; coverage is claimed based on the instruction text addressing these requirements.

---

## 4. Instruction Branch Coverage

Coverage target: **≥ 80%**

Each conditional branch in `commands/review-changes.md` is listed below with the test scenario that exercises it.

| Branch | Location | Exercising Scenario | Status |
|--------|----------|---------------------|--------|
| MODE token = `quick` | Step 1 | A-001, A-004, D-003, D-004 | COVERED |
| MODE token = `deep` | Step 1 | A-003, D-001, D-002 | COVERED |
| No MODE token → default `quick` | Step 1 | A-004, D-003, D-005 | COVERED |
| LEVEL token = `explain` | Step 1 | D-001, D-002 | COVERED |
| LEVEL token = `standard` | Step 1 | (default path, implied by A-001) | COVERED |
| LEVEL token = `expert` | Step 1 | D-003, D-005 | COVERED |
| No LEVEL token → priority chain to reviewer.json | Step 1 | D-005, D-006 | COVERED |
| reviewer.json valid → use `default_level` | Step 1 | D-005 | COVERED |
| reviewer.json absent/invalid/bad value → `standard` | Step 1 | D-006 | COVERED |
| reviewer.json schema_version not "1.0" → skip | Step 1 | — | NOT COVERED — no scenario tests an invalid schema version in reviewer.json |
| Invalid token → ignore silently | Step 1 | D-004 | COVERED (but contradicts test plan — see DEF-002) |
| Manifest exists + entries.length > 0 + schema "1.0" → primary path | Step 2a | A-002 | COVERED |
| Manifest exists but entries.length = 0 → fallback | Step 2a | C-006 | COVERED |
| Manifest schema_version != "1.0" → fallback + notice | Step 2a | — | NOT COVERED — no scenario creates a manifest with wrong schema version |
| No manifest → fallback path (scan history) | Step 2b | A-001 | COVERED |
| Compaction detected → `compaction_detected = true` | Step 2b | — | NOT COVERED — cannot be set up via fixture; requires real compacted session |
| Sensitive file exclusions applied | Step 2c | C-007 | COVERED |
| Git repo detected → enrich with `git diff` | Step 2d | A-001 through A-008 | COVERED |
| Not a git repo → skip enrichment silently | Step 2d | C-005 | COVERED (but see DEF-001 — this is the wrong behavior per NFR-R05) |
| Per-file `git diff` fails → skip for that file | Step 2d | — | NOT COVERED — requires contrived error condition |
| Diff > 200 lines → truncate to first/last 50 | Step 2d | — | NOT COVERED — no large-diff fixture created |
| Generated/vendored file (*.lock, *.min.js) → "Binary-equivalent" | Step 2d | — | NOT COVERED |
| Git diff returns no changes for entry → `status: "reverted"` | Step 2d | — | NOT COVERED |
| No changes after exclusions → stop + no file written | Step 2e | C-001 | COVERED |
| Binary file extension → `status: "binary"` | Step 2e | C-002 | COVERED |
| Deleted file → `status: "deleted"` | Step 2e | C-003 | COVERED |
| Large session (> 30 files) → footer notice | Step 2e | — | NOT COVERED — no 31+ file fixture |
| No manifest + long conversation → footer note | Step 2e | A-001 (implicit) | PARTIALLY COVERED |
| Same file multiple edits → deduplicate to single entry | Step 2f | — | NOT COVERED |
| LEVEL = explain → define terms, use analogies | Step 3 | D-001, D-002 | COVERED (quality judgment) |
| LEVEL = standard → assume engineering knowledge | Step 3 | A-001 through A-008 | COVERED |
| LEVEL = expert → terse, trade-offs only | Step 3 | D-003, D-005 | COVERED (quality judgment) |
| Deep mode: method detail per chapter | Step 3 | A-003, A-007, D-001 | COVERED |
| Deep mode: trade-offs per chapter | Step 3 | A-003, A-007 | COVERED |
| Deep mode: SVG graph ≤ 15 files → render SVG | Step 3 / GRAPH_SECTION | A-003, G-004 | COVERED |
| Deep mode: SVG graph > 15 files → skip SVG with message | GRAPH_SECTION | — | NOT COVERED |
| `.gitignore` `.claude/reviews/` line absent → append | Step 4 | A-008 | COVERED |
| `.gitignore` `.claude/.session-manifest.json` absent → append | Step 4 | A-008 | COVERED |
| HTML entity escaping: `&`, `<`, `>`, `"` in diff lines | Step 5 | B-002, B-003 | COVERED |
| Diff unavailable (Write tool) → show "(diff not available)" span | Step 5 | — | NOT COVERED directly (no fixture uses Write-only changes without git tracking) |

**Covered branches: 28 / 39 = 72%**

The 80% target is marginally missed. The uncovered branches are primarily low-risk edge cases (large diff truncation, SVG >15 files, compaction detection, reverted files, schema version mismatch, deduplication). None of the uncovered branches represent blocking gaps for P0 requirements.

---

## 5. Overall Coverage Summary

| Coverage Type | Target | Achieved | Gate Status |
|--------------|--------|----------|-------------|
| P0 FR Coverage | 100% | 100% (16/16) | PASS |
| P0 NFR Coverage | 100% | 91% (10/11) | **FAIL — DEF-001 (NFR-R05)** |
| P1 FR Coverage | ≥ 80% | 100% (9/9) | PASS |
| Instruction Branch Coverage | ≥ 80% | 72% (28/39) | ADVISORY FAIL |

---

## 6. Uncovered Areas with Rationale

| Uncovered Branch | Risk Level | Rationale |
|-----------------|------------|-----------|
| Manifest schema_version != "1.0" | LOW | v1 only ever writes schema_version "1.0". This branch guards against future version incompatibility and is forward-looking infrastructure. No practical path to trigger it in v1. |
| Per-file `git diff` failure | LOW | Would require a file to exist in manifest but git to fail on it — unusual state. Behavior (skip and continue) is conservative and safe. |
| Diff > 200 lines truncation | LOW | No P0 requirement depends on this cosmetic UX feature. Safe to defer to a runtime observation. |
| `*.lock`, `*.min.js` generated file handling | LOW | These file types rarely appear in meaningful session work. The behavior (listing as "Binary-equivalent") is documented. |
| `status: "reverted"` (file changed then reverted) | LOW | Requires a contrived session. The behavior is safe (file excluded from narrative, noted as reverted). |
| Compaction detection | LOW | Cannot be set up via a fixture script — requires a real compacted Claude session. The behavior is defensive (adds a warning footer note). |
| Same file multiple edits → deduplication | LOW | Primarily a data quality concern. The behavior (merge, preserve all beats) is reasonable. |
| SVG graph > 15 files | LOW | Only appears in Deep mode with very large sessions. The fallback ("Session too large for visual graph") is safe. |
| Diff unavailable (Write-only, no git tracking) | MEDIUM | This branch could matter if a file is Written but not tracked by git. The fallback text "(diff not available — file changed via Write tool)" is shown. Worth adding a targeted scenario in a follow-up test round. |

---

## 7. Phase Gate Assessment

| Gate | Criteria | Status |
|------|----------|--------|
| G1 | All Suite A scenarios pass | **CANNOT CONFIRM** — 7 of 8 are MANUAL-NEEDED; A-004 is STATIC-PASS. Run Suite A fixtures. |
| G2 | All Suite C edge cases pass | **BLOCKED** — C-005 is STATIC-FAIL (DEF-001). Fix required before gate can pass. |
| G3 | All Suite E security scenarios pass | **PENDING** — human network audit required |
| G4 | NFR-P03 token overhead ≤ 10% | **PENDING** — performance benchmarker required |
| G5 | ≥ 4/5 language scenarios pass | **CANNOT CONFIRM** — all 5 are MANUAL-NEEDED; instruction logic is sound |
| G6 | All Suite G offline render tests pass | **PENDING** — browser tests required |
| G7 | Suite D D-001 through D-004 pass | **PARTIAL** — D-001, D-002, D-003 are STATIC-PASS; D-004 is STATIC-FAIL (DEF-002, instruction vs. test plan contradiction) |
| G8 | Wall clock times met (F-003, F-004) | **PENDING** — runtime timing required |
| G9 | P1 FRs ≥ 80% pass (advisory) | **ON TRACK** — instruction logic covers 100% of P1 FRs |

**Recommended actions before re-running gates:**
1. Resolve DEF-001: Either update review-changes.md Step 2d to emit a "Not a git repository" error when `git rev-parse` fails, or update NFR-R05 and C-005 pass criteria to accept silent fallback behavior. This unblocks G2 and the P0 NFR coverage gate.
2. Resolve DEF-002: Decide whether D-004 pass criteria should be "silently ignored" (matching instructions) or whether Step 1 should be updated to warn on invalid tokens. Update test plan accordingly.
3. Investigate DEF-003 (C-004 rename detection): Run C-004 fixture and confirm whether the skill shows rename or delete+add. If delete+add, assess severity against P1 NFR-R04.
4. Run Suites A and B manually using the fixture scripts to move MANUAL-NEEDED items to confirmed PASS or FAIL.
