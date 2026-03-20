# Release Notes — claude-code-reviewer v1.0.0

**Version:** 1.0.0
**Release Date:** 2026-03-20
**Status:** Initial Release

---

## Summary

`claude-code-reviewer` is a Claude Code skill that explains AI-made session changes as a cohesive story — the WHY, not just the WHAT — with cross-file connection mapping, in a self-contained HTML report. This is the first release. No prior version exists.

---

## New Features

### `/review-changes [quick|deep] [explain|standard|expert]`

Generate a code review narrative for changes made in the current Claude Code session.

- **Quick mode** (default): chapter story + inline diffs + connection table. Generates in ≤10 seconds for sessions with ≤10 changed files.
- **Deep mode**: full story + method-level detail + trade-offs + SVG dependency graph.
- **Language levels**: `explain` (junior audience), `standard` (default, mid-level), `expert` (senior, terse trade-offs only).
- Arguments are order-independent. Unknown arguments produce a warning and are ignored.

### `/end-session`

Close the session and auto-generate a Quick review. Equivalent to `/review-changes quick`.

### Session Manifest

When the skill is active from session start, it maintains `.claude/.session-manifest.json` — a lightweight file capturing the intent of each edit in real time. This eliminates expensive re-inference at review time and makes Quick mode significantly faster.

### Self-Contained HTML Reports

Reports are written to `.claude/reviews/YYYYMMDD-HHMMSS-review.html`. All CSS is inlined — no CDN, no external fonts. Renders offline in Chrome, Firefox, and Edge. Verified in Phase 6 testing.

### Sensitive File Exclusion

`.env*`, `appsettings.*.json`, `secrets/**`, `*.key`, `*.pem`, `*.p12`, `*.pfx`, and related patterns are automatically excluded from all reviews.

### Project Language Level Config

Create `.claude/reviewer.json` with `{ "default_level": "explain" }` to set a persistent language level for your project.

---

## Bug Fixes

N/A — initial release.

---

## Breaking Changes

None — initial release.

---

## Known Limitations

| Limitation | Detail | Planned Fix |
|------------|--------|-------------|
| `git mv` rename detection | Sessions with only renamed files (no content edits) report "No changes detected" | v1.1 |
| Stop hook syntax | Cannot be documented statically — varies by Claude Code version. See Claude Code docs. | N/A (upstream) |
| Deep mode token overhead | Not formally measured; estimated ~72% overhead on 10-file sessions | v1.1 measurement |
| Large-session wall clock (>30 files) | Not measured; covered by advisory advisory only | v1.1 measurement |
| Context compaction | Early session changes may not appear in reports if context was compacted before `/review-changes` ran and no manifest exists | Mitigated by starting sessions with skill active |

---

## Performance Baseline

| Metric | Value |
|--------|-------|
| Quick mode token overhead (10-file session) | ~67% over baseline (≤75% threshold — PASS) |
| Quick mode report generation | ≤10 seconds (PASS) |
| Quick report file size | ~15 KB |
| Deep report file size | ~23 KB |

---

## Installation

See `README.md` for installation instructions. Two paths are supported:
1. Plugin installation via Claude Code plugin system (recommended)
2. Direct file copy to `.claude/commands/` in your project

No external dependencies. No build step. No credentials required.

---

## Upgrade Path

N/A — initial release. Future upgrade instructions will appear in subsequent release notes.
