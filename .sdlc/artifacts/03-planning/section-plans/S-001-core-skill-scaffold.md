# S-001: Core Skill Scaffold

## Summary
Create the Claude Code plugin structure: `plugin.json`, `SKILL.md`, and stub command files for `review-changes.md` and `end-session.md`. Install the skill so `/review-changes quick` invokes without error (even with placeholder output).

---

## Scope

### In Scope
- `plugin.json` with skill metadata, command declarations, and invocation aliases
- `SKILL.md` — top-level skill description loaded when plugin activates; **includes manifest maintenance instruction** (after each Edit/Write, append intent entry to `.claude/.session-manifest.json`)
- `commands/review-changes.md` — stub that accepts `quick` / `deep` arguments, outputs placeholder confirmation message
- `commands/end-session.md` — stub that delegates to review-changes quick
- `.claude/reviews/` directory creation note (skill documents that it creates this on first run)
- README.md with installation instructions

### Out of Scope
- Change discovery logic (S-002)
- Narrative generation (S-003, S-005)
- HTML report template (S-004)
- Stop hook invocation (documented in README, not implemented here)

---

## Acceptance Criteria

1. `/review-changes quick` invokes the skill without error
2. `/review-changes deep` invokes the skill without error
3. `/end-session` invokes the skill without error
4. Each command outputs a recognizable placeholder message (e.g., `[S-001] Scaffold active — change discovery not yet implemented.`)
5. `plugin.json` is valid JSON and declares all three commands
6. Skill installs cleanly on a fresh Claude Code session via the standard plugin installation path

---

## File Structure to Create

```
claude-code-reviewer/
├── plugin.json
├── SKILL.md
├── README.md
└── commands/
    ├── review-changes.md
    └── end-session.md
```

---

## Interface Contract (Output to S-002)

S-001 establishes the invocation surface that S-002 builds on:

| Signal | Value |
|--------|-------|
| Command file | `commands/review-changes.md` |
| Quick mode flag | Argument `quick` (default) |
| Deep mode flag | Argument `deep` |
| Session context | Claude's full conversation history is available |

S-002 replaces the placeholder body of `review-changes.md` with real change discovery logic.

---

## Token Overhead Note
The scaffold itself adds zero token overhead — stub commands are replaced wholesale by S-002/S-003. No measurement needed at this section.

---

## Stop Hook Validation (Open Question from Phase 3 Handoff)
The phase3-handoff.md flagged that the Stop hook invocation syntax should be prototyped in S-001. During implementation, attempt to configure the hook in a test project's `.claude/settings.json` and validate that it fires. Document the exact working syntax in README.md. If the syntax cannot be validated, note it as a known open item in implementation-notes.md for Phase 4.
