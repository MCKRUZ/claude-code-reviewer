# Deployment Checklist — claude-code-reviewer v1.0.0

**Version:** 1.0.0
**Date:** 2026-03-20
**Deployer:** MCKRUZ

---

## Pre-Deployment

### Quality Gates (verify before proceeding)

| Check | Status | Evidence |
|-------|--------|----------|
| All Phase 6 P0 gates passed | ✅ | phase7-handoff.md gate decision: GO |
| All Phase 7 documentation complete | ✅ | state.yaml Phase 7 status: completed |
| README accurate (no incorrect model references) | ✅ | Phase 7 — Haiku/Sonnet references removed |
| ADRs finalized | ✅ | ADR-002 superseded; ADR-008 accepted |
| No CRITICAL or HIGH open defects | ✅ | DEF-001 fixed, DEF-002 fixed, DEF-003 deferred as P1/v1.1 |

### Environment Checks

| Check | Notes |
|-------|-------|
| No external runtime dependencies | ✅ Pure Claude Code skill — no pip, npm, or external tools needed |
| No secrets or credentials required | ✅ Confirmed. No API keys, no environment variables |
| No database migrations | ✅ N/A — stateless skill |
| No server provisioning | ✅ N/A — local file distribution |

### Stakeholder Notification

- [ ] Project owner (MCKRUZ) approves v1.0.0 release
- [ ] Release notes reviewed and approved

---

## Deployment Steps

### Target: Individual Project Installation

| Step | Action | Expected Outcome | How to Verify |
|------|--------|-----------------|---------------|
| 1 | Clone or download the `claude-code-reviewer` repository | Repository available locally | `ls claude-code-reviewer/` shows `SKILL.md`, `commands/`, `README.md` |
| 2 | Navigate to the target project's root directory | Working directory = project root | `pwd` or `cd` confirms correct directory |
| 3 | Ensure `.claude/commands/` directory exists | Directory present | `ls .claude/commands/` (create with `mkdir -p .claude/commands/` if absent) |
| 4 | Copy command files | Files in place | `ls .claude/commands/` shows `review-changes.md` and `end-session.md` |
| 5 | Copy SKILL.md (if using direct-reference installation) | Skill definition available | `.claude/SKILL.md` exists |
| 6 | (Optional) Create `.claude/reviewer.json` with preferred `default_level` | Config present | File exists with valid JSON |
| 7 | Start a Claude Code session in the target project | Session active | Prompt available |
| 8 | Run smoke tests (see Smoke Tests section) | All P0 smoke tests pass | See `smoke-test-results.md` |

### Target: Plugin Distribution (GitHub)

| Step | Action | Expected Outcome |
|------|--------|-----------------|
| 1 | Tag the repository: `git tag v1.0.0` | Tag created |
| 2 | Push tag: `git push origin v1.0.0` | Tag visible on GitHub |
| 3 | Create GitHub release from tag | Release page with release notes |
| 4 | Attach `release-notes.md` content to release description | Users can read release notes without cloning |

---

## Post-Deployment Verification

Run after installation is complete. See `smoke-test-results.md` for recorded results.

### Minimum Viable Smoke Test Set (P0)

| Test | Command | Expected Result |
|------|---------|-----------------|
| SM-01 | Run `/review-changes` with no prior edits | "No changes detected in this session — nothing to review." |
| SM-02 | Edit any file, then run `/review-changes` | Report written to `.claude/reviews/YYYYMMDD-HHMMSS-review.html` |
| SM-03 | Open the report in browser | Renders correctly offline; no CDN errors in DevTools |
| SM-04 | Run `/review-changes banana` | Warning: "Unknown argument 'banana' — ignored." + Quick review generated |
| SM-05 | Run `/review-changes` outside a git repo | "Not a git repository..." error; no file written |

---

## Rollback Procedure

**Decision criteria:** Roll back if:
- SM-01 through SM-05 fail on fresh install after 2 troubleshooting attempts
- Report HTML is consistently malformed or blank
- The skill crashes Claude Code session (unlikely — it's markdown instructions)

**Rollback steps:**

| Step | Action |
|------|--------|
| 1 | Delete `.claude/commands/review-changes.md` from target project |
| 2 | Delete `.claude/commands/end-session.md` from target project |
| 3 | Delete `.claude/SKILL.md` from target project (if direct-reference install) |
| 4 | Delete `.claude/.session-manifest.json` if present |
| 5 | The `.claude/reviews/` directory and existing reports are safe to keep (historical artifacts) |

Rollback is instantaneous — no server restart, no migration reversal.

---

## Sign-Off

| Role | Name | Date | Status |
|------|------|------|--------|
| Project Owner | MCKRUZ | 2026-03-20 | ☐ Pending approval |
