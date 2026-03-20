# Project Constitution — claude-code-reviewer

**Version:** 1.0
**Created:** 2026-03-19
**Profile:** microsoft-enterprise
**Status:** Active

---

## Project Identity

| Field | Value |
|-------|-------|
| **Project Name** | claude-code-reviewer |
| **Type** | Claude Code skill / plugin |
| **Owner** | MCKRUZ |
| **Created** | 2026-03-19 |
| **SDLC Profile** | microsoft-enterprise |
| **Target Audience** | Any developer using Claude Code as a coding agent |

---

## Mission Statement

claude-code-reviewer bridges the gap between what an AI coding agent does and what a developer understands. As AI-assisted development scales in complexity, the cognitive gap between AI output and human comprehension grows. This tool closes that gap — transforming every AI coding session from a black box into a transparent, navigable record of decisions. Every change is explained. Every connection across files is visible. Every developer stays in control of code they may not have written but must fully own.

---

## Governing Principles

1. **The holistic picture is the product.** Explaining a single change in isolation is table stakes. The unique value is showing how changes across files connect — the thread that ties a session together. If the cross-file view is missing or wrong, the tool has failed at its core job.

2. **Explain the why, not just the what.** Any output that only describes what changed has not delivered value. Every explanation must connect the change to the intent behind it, the trade-offs considered, and the architectural context it sits in.

3. **Token cost is a first-class feature.** The tool must be invisible in terms of overhead. A developer who notices their Claude sessions are getting significantly more expensive because of this tool will disable it. Token efficiency is not a performance metric — it is a survival requirement.

4. **Output must stand alone.** Every report must be fully understandable by someone who was not present in the session. If it requires the conversation to make sense, it is incomplete.

5. **Explain, never judge.** The tool provides information for the developer to make decisions. It does not score, grade, or criticize AI choices. The developer's job is evaluation; the tool's job is illumination.

---

## Decision Authority

| Decision Type | Authority | Notes |
|--------------|-----------|-------|
| Scope changes (in/out of v1) | Project owner (MCKRUZ) | Constraints table is the authoritative scope reference |
| Architecture decisions | Project owner, documented as ADR in Phase 2 | Token strategy decision is the most critical arch decision |
| Phase gate advancement | Project owner sign-off required | Manual gate — cannot auto-advance |
| Changes to this constitution | Project owner, increment version | Document reason in Amendment Log |

---

## Amendment Process

1. Identify the principle, constraint, or decision that needs updating.
2. Document the reason in the Amendment Log below.
3. Increment the version number.
4. Propagate the change to any artifacts that reference the amended item.

### Amendment Log

| Version | Date | Changed | Reason |
|---------|------|---------|--------|
| 1.0 | 2026-03-19 | Initial constitution | Project created. First discovery pass was discarded — artifacts were based on AI inference, not stakeholder input. This version is based on a proper discovery conversation. |
