# Non-Functional Requirements

## Performance

| ID | Requirement | Metric | Test Method | Priority |
|----|-------------|--------|-------------|----------|
| NFR-P01 | Quick mode report generation time | Completes in ≤ 10 seconds for sessions with ≤ 10 changed files | Stopwatch from `/review-changes quick` invocation to file written | P0 |
| NFR-P02 | Deep mode report generation time | Completes in ≤ 30 seconds for sessions with ≤ 10 changed files | Stopwatch from `/review-changes deep` invocation to file written | P1 |
| NFR-P03 | Quick mode token overhead | ≤ 75% increase over baseline session token count. Acceptable because the skill is on-demand only — the user explicitly chooses to incur the cost. Measured at 67% on a 10-file session (2026-03-20). | Compare context window % before/after invocation | P0 |
| NFR-P04 | Deep mode token overhead | ≤ 100% increase over baseline session token count. On-demand only. | Compare context window % before/after invocation | P1 |
| NFR-P05 | Performance on large sessions | Quick mode ≤ 20 seconds, Deep mode ≤ 60 seconds for sessions with 11–30 changed files | Stopwatch with synthetic large-change test cases | P1 |

---

## Security

| ID | Requirement | Metric | Test Method | Priority |
|----|-------------|--------|-------------|----------|
| NFR-S01 | No code exfiltration | Zero bytes of source code sent to any external API or service during report generation | Network traffic inspection; code review of prompt construction | P0 |
| NFR-S02 | Report stored locally | HTML reports written only to `.claude/reviews/` within the project directory | File system audit; confirm no remote writes | P0 |
| NFR-S03 | No secrets in report | Report generation logic must not include `.env`, secrets, or credential files in diff scope | Inspect diff scoping logic; test with `.env` present | P0 |

---

## Scalability

| ID | Requirement | Metric | Test Method | Priority |
|----|-------------|--------|-------------|----------|
| NFR-SC01 | File count scaling | Tool produces usable output for sessions with up to 50 changed files | Test with 50-file synthetic session | P1 |
| NFR-SC02 | Report storage growth | Each report ≤ 500KB for typical sessions (≤ 10 files) | Measure file size of generated reports across test sessions | P2 |

---

## Reliability

| ID | Requirement | Metric | Test Method | Priority |
|----|-------------|--------|-------------|----------|
| NFR-R01 | Empty diff handling | Tool reports "no changes detected" cleanly with exit code 0 when git diff is empty | Run tool on clean working directory | P0 |
| NFR-R02 | Binary file handling | Tool skips binary files without crashing; notes their presence in report | Run tool on session that modified a binary file | P1 |
| NFR-R03 | Deleted file handling | Tool documents deleted files in the report without errors | Run tool after deleting a file | P1 |
| NFR-R04 | Renamed file handling | Tool correctly identifies renames (not as delete + add) | Run tool after `git mv` operation | P1 |
| NFR-R05 | Not-a-git-repo handling | Tool reports clear error if invoked outside a git repository | Run tool in a non-git directory | P0 |
| NFR-R06 | No git changes since session start | Tool handles the case where Claude made no tracked changes | Run tool after a session with only in-memory work | P0 |

---

## Maintainability

| ID | Requirement | Metric | Test Method | Priority |
|----|-------------|--------|-------------|----------|
| NFR-M01 | Zero external runtime dependencies | Skill runs using only tools available in Claude Code (git, standard shell) — no pip install, npm install, or additional setup | Fresh install test on clean machine | P0 |
| NFR-M02 | Language agnosticism | Report generation produces coherent output for Python, TypeScript, C#, Go, and Rust test cases | Run tool against 5 language-specific test diffs | P0 |
| NFR-M03 | Self-contained HTML output | Report HTML opens and renders correctly in Chrome, Firefox, Edge without internet connection | Open report file offline in each browser | P0 |
| NFR-M04 | Report must survive context loss | A developer not present in the session reads the report and correctly answers 4/5 "why" questions | Informal review test with a second reader | P1 |
