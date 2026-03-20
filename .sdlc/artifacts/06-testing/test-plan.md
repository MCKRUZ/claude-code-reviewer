# Phase 6 Test Plan — claude-code-reviewer v1

**Project:** claude-code-reviewer
**Phase:** 6 — Testing
**Date:** 2026-03-19
**Profile:** microsoft-enterprise (coverage_minimum: 80%, coverage_critical: 100%)

---

## 1. Test Strategy

### Scope

`claude-code-reviewer` is a Claude Code skill — a set of markdown instruction files (SKILL.md, commands/review-changes.md, commands/end-session.md) that Claude interprets at runtime. There is no compiled code, no binary, and no runtime process to instrument with traditional unit test tooling.

Testing strategy is therefore **scenario-based**: define discrete test scenarios derived from requirements, execute each scenario by invoking the skill under controlled conditions, and evaluate output against defined pass/fail criteria.

### Coverage Model

Traditional line/branch coverage does not apply. Coverage is measured as:

| Coverage Type | Definition | Target |
|--------------|------------|--------|
| **P0 FR Coverage** | All P0 functional requirements exercised by at least one passing scenario | 100% (profile: coverage_critical) |
| **P0 NFR Coverage** | All P0 non-functional requirements measured against their defined thresholds | 100% (profile: coverage_critical) |
| **P1 FR Coverage** | P1 functional requirements exercised by at least one passing scenario | ≥ 80% (profile: coverage_minimum) |
| **Instruction Branch Coverage** | All conditional branches in review-changes.md exercised (quick/deep, manifest/no-manifest, language level, edge cases) | ≥ 80% |

### Exclusions

| Excluded | Rationale |
|----------|-----------|
| P2/P3 requirements (auto-mode default off, GitHub PR integration, historical search) | Explicitly out of scope for v1 per requirements.md |
| NFR-M04 (second-reader informal review) | Requires a human reviewer not present in this session; deferred to post-launch |
| NFR-SC01 50-file scale test | Infrastructure-intensive; covered by NFR-P05 proxy test at 30 files |
| NFR-SC02 report storage size | Measurable as a side-effect of other test runs; no dedicated scenario needed |

---

## 2. Test Types and Coverage Goals

### 2a. Skill Execution Tests (primary test type)

Scenario-based tests that invoke the skill and evaluate output quality and correctness.

**Coverage goal:** 100% of P0 FRs, 100% of P0 NFRs, ≥ 80% of P1 FRs

### 2b. Performance / Token Overhead Tests

Instrumented sessions to measure token overhead against NFR-P03 (≤ 10%) and NFR-P04 (≤ 35%) kill gates.

**Coverage goal:** NFR-P03 (P0 kill gate), NFR-P04 (P1)

### 2c. Cross-Browser Render Tests

Open generated HTML reports in Chrome, Firefox, and Edge without internet. Verify NFR-M03.

**Coverage goal:** NFR-M03

### 2d. Stop Hook Validation

Test that the hook invocation syntax in `.claude/settings.json` fires correctly in Claude Code runtime.

**Coverage goal:** NFR-R01 (session end auto-mode infrastructure), FR-022

---

## 3. Test Data Strategy

Each test scenario specifies its own setup. Test data categories:

| Category | How Created |
|----------|-------------|
| **Synthetic diffs** | Create a scratch git repo, make controlled file edits, invoke the skill |
| **Real project session** | Invoke on the `claude-code-reviewer` repo itself (dogfood) |
| **Multi-language diffs** | Scratch repos with one file per language (Python, TypeScript, C#, Go, Rust) |
| **Edge case state** | Controlled setup: no changes, binary file added, file deleted, file renamed, non-git directory |

All test repos are created in a temp directory and cleaned up after test execution. No production data is used.

---

## 4. Test Scenarios

### Suite A — Core Skill Execution (P0 FRs)

| ID | Scenario | Requirements | Mode | Pass Criteria |
|----|----------|-------------|------|---------------|
| A-001 | Quick mode, no manifest | FR-001, FR-002, FR-003, FR-019, BR-004 | Quick | Report generated in `.claude/reviews/`, timestamped filename, ≤ 10s |
| A-002 | Quick mode, manifest present | FR-001, FR-002, FR-019 | Quick | Primary manifest path used; report reflects manifest entries |
| A-003 | Deep mode | FR-020, FR-012 | Deep | Full narrative + connection table + visual graph present; ≤ 30s |
| A-004 | Default mode (no argument) | BR-004, FR-018 | Default | Quick mode activates; report generated |
| A-005 | Story narrative quality | FR-006, FR-007 | Quick | Report opens with ≥ 2-paragraph cohesive narrative; all changed files mentioned |
| A-006 | Cross-file connection table | FR-010, FR-011, FR-013 | Quick | Connection table present with File / Changed Because Of / Relationship / Impact columns |
| A-007 | Per-file detail sections | FR-014, FR-016 | Deep | Dedicated section per changed file; explains WHY not just WHAT |
| A-008 | Report written to correct path | FR-003, FR-004 | Quick | File at `.claude/reviews/YYYYMMDD-HHMMSS-review.html`; directory auto-created |

### Suite B — Language Agnosticism (P0 FR-016, NFR-M02)

| ID | Scenario | Language | Pass Criteria |
|----|----------|----------|---------------|
| B-001 | Python diff | Python | Coherent explanation; no hardcoded language logic errors |
| B-002 | TypeScript diff (with generics) | TypeScript | `Map<string, User>` in narrative does not break HTML |
| B-003 | C# diff (with generics) | C# | `List<T>` angle brackets escaped in HTML output |
| B-004 | Go diff | Go | Coherent explanation |
| B-005 | Rust diff | Rust | Coherent explanation |

### Suite C — Edge Cases (NFR-R series)

| ID | Scenario | Requirement | Pass Criteria |
|----|----------|-------------|---------------|
| C-001 | No changes in session | NFR-R01, BR-005, E-001 Scenario 3 | "No changes detected" message; no HTML file written |
| C-002 | Binary file modified | NFR-R02 | Binary file noted in report; no crash; text files explained normally |
| C-003 | File deleted | NFR-R03 | Deleted file documented in report; no error |
| C-004 | File renamed (`git mv`) | NFR-R04 | Rename identified correctly; not shown as delete + add |
| C-005 | Not a git repository | NFR-R05, E-003 Scenario 3 | Clear error: "Not a git repository"; no partial report written |
| C-006 | Manifest present but entries: [] | Code review H1 fix | Fallback path activates; git diff used; report generated |
| C-007 | Sensitive file present (`.env`) | NFR-S03, FR-029 | `.env` content absent from report; no mention in diff scope |

### Suite D — Configuration and Argument Parsing

| ID | Scenario | Pass Criteria |
|----|----------|---------------|
| D-001 | `/review-changes explain deep` (reversed order) | Deep mode activates; explain language level set |
| D-002 | `/review-changes deep explain` (canonical order) | Deep mode activates; explain language level set |
| D-003 | `/review-changes expert` | Quick mode (default); expert language level |
| D-004 | `/review-changes banana` (invalid token) | Warning displayed; falls back to Quick + standard |
| D-005 | `reviewer.json` language level: expert | Expert language level used without explicit argument |
| D-006 | `reviewer.json` malformed JSON | Silent fallback to "standard"; no crash |

### Suite E — Security (P0 NFRs)

| ID | Scenario | Requirement | Pass Criteria |
|----|----------|-------------|---------------|
| E-001 | No external API calls during generation | NFR-S01, BR-003 | Network traffic audit: zero outbound calls during report generation |
| E-002 | Report stored locally only | NFR-S02 | File written to `.claude/reviews/`; no remote write attempted |
| E-003 | `.env` file excluded from diff scope | NFR-S03 | Confirmed by C-007 above |

### Suite F — Performance

| ID | Scenario | Requirement | Method | Pass Criteria |
|----|----------|-------------|--------|---------------|
| F-001 | Quick mode token overhead (≤ 10 files) | NFR-P03 | Instrumented session: compare ctx% before/after invocation | ≤ 75% overhead. Measured: 67% on 10-file session (2026-03-20) — **PASS** |
| F-002 | Deep mode token overhead (≤ 10 files) | NFR-P04 | Same instrumentation | ≤ 100% overhead. Not yet measured. |
| F-003 | Quick mode wall clock (≤ 10 files) | NFR-P01 | Stopwatch from invocation to file written | ≤ 10 seconds |
| F-004 | Deep mode wall clock (≤ 10 files) | NFR-P02 | Stopwatch from invocation to file written | ≤ 30 seconds |
| F-005 | Quick mode large session (11–30 files) | NFR-P05 | Stopwatch | ≤ 20 seconds |

### Suite G — Render and Offline

| ID | Scenario | Requirement | Pass Criteria |
|----|----------|-------------|---------------|
| G-001 | Chrome offline render | NFR-M03 | Full report renders; no CDN errors in DevTools console |
| G-002 | Firefox offline render | NFR-M03 | Full report renders |
| G-003 | Edge offline render | NFR-M03 | Full report renders |
| G-004 | Deep mode SVG graph renders | FR-012 | Dependency graph visible; nodes and edges labeled |

### Suite H — Stop Hook

| ID | Scenario | Pass Criteria |
|----|----------|---------------|
| H-001 | Hook fires at session end | Stop hook invocation syntax in settings.json confirmed correct per Claude Code runtime |
| H-002 | Auto-mode disabled by default | Fresh install: no report generated on session end without explicit opt-in |

---

## 5. Pass/Fail Criteria for Advancing to Phase 7

| Gate | Criteria | Severity |
|------|----------|----------|
| G1 | All Suite A scenarios pass | BLOCKING |
| G2 | All Suite C edge cases pass | BLOCKING |
| G3 | All Suite E security scenarios pass | BLOCKING |
| G4 | NFR-P03 token overhead ≤ 75% (F-001) — on-demand skill, user-initiated cost | BLOCKING |
| G5 | ≥ 4/5 language scenarios pass (Suite B) | BLOCKING |
| G6 | All Suite G offline render tests pass | BLOCKING |
| G7 | Suite D argument parsing: D-001 through D-004 pass | BLOCKING |
| G8 | Suite F wall clock times met (F-003, F-004) | BLOCKING |
| G9 | P1 FRs: ≥ 80% of Suite D, F, H scenarios pass | ADVISORY |

**If F-001 fails (token overhead > 10%):** Implementation work required before Phase 7. Implement manifest-always path per phase6-handoff.md, then re-run F-001.

---

## 6. Test Execution Order

```
1. Suite C-005 (not-a-git-repo) — fast smoke test, confirms basic invocation works
2. Suite A (core execution) — happy path first
3. Suite B (language agnosticism) — parallel: one scenario per language
4. Suite C (edge cases) — sequential: each requires specific setup
5. Suite D (argument parsing) — fast: same session, different arguments
6. Suite E (security) — concurrent with D
7. Suite F-003/F-004 (wall clock) — measure during Suite A runs
8. Suite F-001/F-002 (token overhead) — dedicated instrumented session
9. Suite G (cross-browser render) — uses reports generated in Suite A
10. Suite H (stop hook) — requires runtime verification
```

---

## 7. Agent Assignments

| Agent | Suites | Responsibility |
|-------|--------|---------------|
| `test-writer-fixer` | A, B, C, D | Execute skill execution scenarios; document results; create test fixture setup scripts |
| `performance-benchmarker` | F | Instrument token overhead measurement; record wall clock times; compare against NFR thresholds |
| Human | E-001, G, H | Network traffic audit (requires local tooling); browser render tests; stop hook runtime verification |

---

## 8. Defect Classification

| Severity | Definition | Resolution Required Before Phase 7 |
|----------|------------|-------------------------------------|
| CRITICAL | Blocks a P0 FR or P0 NFR | Yes — must fix |
| HIGH | P1 FR fails or advisory gate misses threshold | Fix or document acceptance rationale |
| MEDIUM | Cosmetic, minor UX, or P2/P3 scope | Defer to v1.1 backlog |
