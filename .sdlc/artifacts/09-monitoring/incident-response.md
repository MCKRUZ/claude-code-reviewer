# Incident Response — claude-code-reviewer v1.0.0

**Version:** 1.0.0
**Date:** 2026-03-20

---

## Incident Classification

| Priority | Definition | Example |
|----------|-----------|---------|
| P1 | Security issue or data loss | Secret content in report; report written to unexpected location |
| P2 | Core functionality broken for multiple users | Reports consistently blank; skill not found after install |
| P3 | Behavioral issue or degraded output quality | Missing files in report; wrong language level applied |

---

## Response Procedures

### P1 — Security Incident

**Detect:** GitHub issue with `severity: critical` label, or direct message to MCKRUZ.

**Diagnose:**
1. Reproduce locally with minimal test case
2. Identify which exclusion pattern failed (for secret leakage) or which step produces unexpected behavior
3. Determine if other users are affected (check GitHub issues for similar reports)

**Resolve:**
1. Patch `review-changes.md` at the failing step
2. Write a regression test scenario for the Phase 6 test suite
3. Release a patch version (v1.0.x)
4. Notify affected users via GitHub issue

**Communicate:**
- Update the GitHub issue with: root cause, fix applied, version containing the fix
- If credentials were exposed: advise rotation explicitly in the issue comment

---

### P2 — Core Functionality Broken

**Detect:** ≥2 independent GitHub issues reporting the same failure within a 2-week window.

**Diagnose:**
1. Identify the Claude Code version range where the issue appears
2. Check if a Claude Code update changed skill invocation behavior or tool behavior
3. Reproduce with a minimal diff (1 file changed, fresh session)

**Resolve:**
1. Patch the failing step in `review-changes.md`
2. Release a minor version (v1.x.0)
3. Update the RUNBOOK.md troubleshooting section if the issue is user-resolvable

**Communicate:**
- Comment on all related GitHub issues with the fix version

---

### P3 — Behavioral Issue

**Detect:** Single GitHub issue report; low user impact.

**Diagnose:**
1. Determine if this is a known limitation (check v1.1 backlog)
2. If known: close the issue with a reference to the v1.1 milestone
3. If new: reproduce and assess priority

**Resolve:**
1. Add to v1.1 backlog if P1 priority
2. Patch at next convenient release if P2 priority
3. Accept as known limitation if P3/advisory

---

## Escalation Matrix

| Severity | First Contact | Escalation | Timeline |
|----------|--------------|-----------|---------|
| P1 | MCKRUZ (project owner) | No further escalation — solo project | Acknowledge 24h, patch 48h |
| P2 | MCKRUZ via GitHub issue | — | Acknowledge 48h, investigate 1 week |
| P3 | GitHub issue | — | Triage within 2 weeks |

---

## Communication Templates

### User-Facing: Confirming Issue Received

```
Thank you for the report. I've reproduced the issue on [Claude Code version / OS].

Root cause: [brief description]
Fix: [what will change in review-changes.md]
Target version: v1.x.x

I'll update this issue when the fix is released.
```

### User-Facing: Fix Released

```
Fixed in v[version] (released [date]).

To update: replace `.claude/commands/review-changes.md` in your project with the version from this repository.

Please confirm the issue is resolved in your environment.
```

### User-Facing: Known Limitation (No Fix in v1)

```
This is a known limitation in v1.0 — [brief description of limitation].

This is tracked as DEF-003 and is planned for v1.1. No workaround is available in v1.

I'll update this issue when v1.1 is released.
```

---

## Post-Incident Process

For P1 incidents:

1. Write a brief post-mortem in the GitHub issue (no separate document needed for a solo project):
   - **What happened** — brief timeline
   - **Root cause** — one sentence
   - **Fix applied** — what changed in the skill
   - **Prevention** — was a test case added? Is there an NFR update needed?

2. Update `non-functional-requirements.md` if the incident reveals a gap in requirements coverage

3. Add a regression scenario to the Phase 6 test plan for the next release
