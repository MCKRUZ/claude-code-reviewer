# Monitoring Configuration — claude-code-reviewer v1.0.0

**Version:** 1.0.0
**Date:** 2026-03-20

---

## Context

`claude-code-reviewer` is a local, stateless Claude Code skill. There is no server, no process to instrument, no database, and no network traffic. Traditional infrastructure monitoring (CPU, memory, request rate, latency SLOs) does not apply.

Observability is achieved through: (1) GitHub Issues as the feedback channel, (2) quality signals tracked qualitatively, and (3) Phase 6 performance baselines as the "normal" reference.

---

## Dashboard Inventory

| Dashboard | What It Shows | Owner | Review Frequency |
|-----------|--------------|-------|-----------------|
| GitHub Issues — `claude-code-reviewer` | Open bugs, user-reported behavioral issues, feature requests | MCKRUZ | Weekly |
| GitHub Releases | Version adoption, download counts | MCKRUZ | Monthly |

No infrastructure dashboards exist or are needed.

---

## Metrics Catalog

| Metric | Source | Meaning | Baseline |
|--------|--------|---------|----------|
| Open CRITICAL issues | GitHub Issues (`severity: critical` label) | Active P1 incidents | 0 at launch |
| Open HIGH issues | GitHub Issues (`severity: high` label) | P2 issues affecting report quality | 0 at launch |
| Quick mode token overhead | User-reported / Phase 6 measurement | % increase in ctx over baseline on 10-file session | 67% (Phase 6 measured) |
| Quick report size | File size of generated `.html` | Report bloat indicator | ~15 KB (Phase 6) |
| Deep report size | File size of generated `.html` | Report bloat indicator | ~23 KB (Phase 6) |
| Quick mode generation time | User-reported wall clock | Time from invocation to file written | ≤10 seconds (Phase 6) |

---

## Coverage Assessment

| P0 Feature | Observable? | Signal |
|------------|-------------|--------|
| FR-001 Report generation | Yes | Report file exists in `.claude/reviews/` |
| FR-003 Timestamped filename | Yes | Filename matches `YYYYMMDD-HHMMSS-review.html` |
| NFR-M03 Offline HTML rendering | Yes | Open in browser without internet |
| NFR-S01 No external API calls | Yes | No network traffic during generation (local execution) |
| NFR-S02 Local storage only | Yes | No file written outside `.claude/reviews/` |
| NFR-S03 No secrets in report | Yes | `.env` content absent from report |
| NFR-P03 Token overhead ≤75% | Approximately | Context window % before/after in status bar |

All P0 features are observable at the qualitative level. No automated metric collection is possible without an external telemetry agent, which would violate NFR-M01 (zero dependencies).

---

## Baseline Measurements

Established during Phase 6 testing (2026-03-20):

| Metric | Baseline Value | Source |
|--------|---------------|--------|
| Quick mode token overhead | 67% | Phase 6 F-001 instrumented session |
| Quick mode generation time | ≤10s (verified multiple runs) | Phase 6 A-001, A-002, A-004 |
| Quick report file size | ~15 KB | Phase 6 Suite A reports |
| Deep report file size | ~23 KB | Phase 6 A-003 |
| Connection table rows (10 files) | 10 rows | Phase 6 A-006 |

"Normal" for this skill means: reports generate in ≤10 seconds, token overhead near 67%, report files ~15–25 KB, and all changed non-excluded files appear in the connection table.
