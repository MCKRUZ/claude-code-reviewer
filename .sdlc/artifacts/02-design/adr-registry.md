# ADR Registry

## Active ADRs

| # | Title | Status | Date | Decides |
|---|-------|--------|------|---------|
| [ADR-001](adrs/ADR-001.md) | Use Claude Tool Call History as Primary Change Source | Accepted (amended by ADR-006) | 2026-03-19 | How the tool discovers what changed in a session |
| [ADR-003](adrs/ADR-003.md) | Pure Claude Code Skill — Zero External Scripts | Accepted | 2026-03-19 | Implementation form: pure skill vs. skill + helper scripts |
| [ADR-004](adrs/ADR-004.md) | Manual /end-session as Default Auto-Mode Trigger, Stop Hook as Opt-In | Accepted | 2026-03-19 | Auto-mode trigger mechanism |
| [ADR-005](adrs/ADR-005.md) | Self-Contained HTML Written to .claude/reviews/ | Accepted | 2026-03-19 | Output format and storage location |
| [ADR-006](adrs/ADR-006.md) | Real-Time Intent Manifest as Primary Narrative Source | Accepted | 2026-03-19 | Captures intent at write time to eliminate re-inference cost at review time; amends ADR-001 |
| [ADR-007](adrs/ADR-007.md) | Language Level Configuration (explain / standard / expert) | Accepted | 2026-03-19 | Three-tier audience targeting; argument override + project config default |
| [ADR-008](adrs/ADR-008.md) | Accept Single-Model Execution; Revise Token Overhead Threshold to ≤75% | Accepted | 2026-03-20 | Single-model execution accepted; NFR-P03 threshold revised from ≤10% to ≤75% |

## Superseded ADRs

| # | Title | Superseded By | Reason |
|---|-------|---------------|--------|
| [ADR-002](adrs/ADR-002.md) | Use Haiku for Quick Mode, Sonnet for Deep Mode | ADR-008 | Claude Code skills cannot override model selection — the `model:` parameter per-invocation does not exist in the skill API |

## Proposed ADRs

| # | Title | Status | Proposed |
|---|-------|--------|----------|
| — | — | — | No proposed ADRs |
