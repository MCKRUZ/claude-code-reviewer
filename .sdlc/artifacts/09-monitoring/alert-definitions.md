# Alert Definitions — claude-code-reviewer v1.0.0

**Version:** 1.0.0
**Date:** 2026-03-20

---

## Alert Philosophy

This is a local, stateless skill with no server infrastructure. "Alerts" are therefore issue triage criteria — conditions that, when reported via GitHub Issues, require a specific response at a specific urgency level.

Every alert must be actionable. If the appropriate response is "monitor and wait," it is not an alert — it is an observation.

---

## Alert Table

| Alert | Condition | Severity | Recipient | Response SLA | Runbook |
|-------|-----------|----------|-----------|--------------|---------|
| Secret leakage | User reports that `.env` content, passwords, or API keys appear in a generated report | CRITICAL | MCKRUZ | Acknowledge in 24h; patch in 48h | See below |
| Skill crashes session | User reports that invoking `/review-changes` terminates or corrupts the Claude Code session | CRITICAL | MCKRUZ | Acknowledge in 24h; investigate in 48h | See below |
| Reports consistently blank or malformed | Multiple users report empty or unparseable HTML output | HIGH | MCKRUZ | Acknowledge in 48h; investigate within 1 week | See below |
| Wrong content in report | Report narrative describes changes that didn't happen, or omits major changes | HIGH | MCKRUZ | Investigate within 1 week | See below |
| Known limitation encountered (DEF-003) | User reports "No changes detected" after a `git mv` session | MEDIUM | MCKRUZ | Acknowledge, reference v1.1 roadmap | Note only |
| Token overhead significantly above baseline | User reports context exhaustion or overhead > 90% on a ≤10 file session | MEDIUM | MCKRUZ | Investigate within 2 weeks | See below |
| Render broken in browser | Report doesn't render correctly in a specific browser version | MEDIUM | MCKRUZ | Investigate within 2 weeks | See below |

---

## CRITICAL Alert Detail

### Secret Leakage

**Trigger:** User reports that sensitive content (passwords, API keys, tokens, `.env` values) appears in a generated report.

**Why critical:** Security incident. The sensitive file exclusion logic in Step 2c of `review-changes.md` failed to exclude the file, or the git diff included secret content from a file that should have been excluded.

**Immediate response:**
1. Ask user to delete the affected report file immediately
2. If the report was shared (email, Slack, etc.), treat as a credential exposure — advise rotation
3. Reproduce locally: identify which exclusion pattern failed
4. Fix the exclusion logic in `review-changes.md`
5. Release a patch version

**Resolution:** Patch `review-changes.md` Step 2c exclusion list. Test with the pattern that caused the leak.

---

### Skill Crashes Session

**Trigger:** User reports that invoking `/review-changes` causes Claude Code to hang, crash, or produce a corrupted session state.

**Why critical:** Loss of user work. Though the skill is markdown instructions (not executable code), it is possible that a malformed report write or an infinite loop in the instruction logic could produce this.

**Immediate response:**
1. Get Claude Code version and OS from user
2. Ask user to reproduce in a fresh session with a minimal diff (1 file changed)
3. If reproducible: identify which step causes the hang (narrow by asking user to try `quick` vs `deep`, manifest vs no-manifest)
4. File issue with full reproduction steps
5. Patch within 48h if root cause identified

---

## HIGH Alert Detail

### Reports Consistently Blank or Malformed

**Trigger:** Multiple independent users report empty HTML output or report files that don't open/render.

**Response:**
1. Check if a Claude Code update changed the Write tool behavior or output path handling
2. Verify `review-changes.md` Step 4 path construction logic
3. Test on the affected Claude Code version
4. Release a fix if needed

### Wrong Content in Report

**Trigger:** User reports that the narrative describes changes that weren't made, or significant changes are missing.

**Response:**
1. Determine if manifest was active (manifest path vs. re-analysis path) — the notice in the report will indicate
2. If re-analysis path: check if conversation compaction removed early tool calls from history
3. If manifest path: check if the manifest schema version check failed silently
4. Investigate and patch the relevant Step 2 logic

---

## Token Overhead Alert Detail

**Trigger:** User reports context exhaustion or overhead significantly above the 67% baseline.

**Possible causes:**
- Very large session (>30 files) — expected; mentioned in report footer
- Deep mode on a long diff — expected; not formally measured
- Unexpected context growth from manifest file size — investigate if manifest has thousands of entries

**Response:** Ask user for session file count, mode used, and approximate context % before and after. Compare to Phase 6 baseline. If abnormal, investigate manifest size and git diff output volume.
