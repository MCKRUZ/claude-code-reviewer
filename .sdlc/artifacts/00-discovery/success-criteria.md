# Success Criteria

## Overall Success Definition

A developer using Claude Code can finish any AI-assisted coding session and immediately understand — without asking follow-up questions — why every change was made, how the changes connect across files, and what trade-offs were considered.

---

## Measurable Dimensions

### 1. Cross-File Connection Clarity (v1 PRIORITY — must nail this)

*The holistic picture is the core value. Everything else is secondary.*

| | Value |
|--|--|
| **Baseline** | Zero visibility into how changes across files relate to each other |
| **Target** | Every multi-file session produces a connection map showing which changes are causally linked |
| **Stretch** | A developer can trace any change back to the original request in one read |
| **Measurement** | Show the connection output to a developer not present in the session — can they describe the thread? |
| **Timeline** | Must be present in v1 |
| ✅ Success | Out-of-session reader correctly traces cross-file relationships without help |
| ⚠️ Partial | Reader gets it right with one clarifying question |
| ❌ Failure | Reader can't connect the changes without re-reading the conversation |

---

### 2. Follow-Up Question Elimination

| | Value |
|--|--|
| **Baseline** | Developer asks follow-up "why did you do X?" questions for complex changes (frequency unknown — measure in Phase 1) |
| **Target** | Zero follow-up questions needed for changes covered by the review narrative |
| **Stretch** | Developer can explain any AI change to a teammate using only the report |
| **Measurement** | Count "why did you" / "what is" / "explain" follow-up prompts in sessions with vs. without the tool active |
| **Timeline** | Measurable after 2 weeks of use |
| ✅ Success | 0–1 follow-up questions per session |
| ⚠️ Partial | 2–3 follow-up questions per session |
| ❌ Failure | Same follow-up rate as without the tool |

---

### 3. Token Overhead (KILL CONSTRAINT — failure here ends the project)

| | Value |
|--|--|
| **Baseline** | 0 extra tokens (tool doesn't exist) |
| **Target** | Minimal overhead — specific threshold to be defined in Phase 1 based on architecture decision |
| **Stretch** | Negligible overhead — developer doesn't notice it in Langfuse |
| **Measurement** | Compare Langfuse session token counts with tool active vs. inactive |
| **Timeline** | Must pass before v1 release |
| ✅ Success | Overhead is unnoticeable in practice |
| ⚠️ Partial | Overhead is visible but acceptable (developer keeps it on) |
| ❌ Failure | Overhead causes developer to turn the tool off |

*Note: The exact threshold is an open question for Phase 1 — it is architecture-dependent.*

---

### 4. Output Readability Without Context

| | Value |
|--|--|
| **Baseline** | Current Claude summaries require full conversation context to interpret |
| **Target** | HTML report is fully understandable by someone not present in the session |
| **Stretch** | Report is shareable as a standalone artifact (e.g., attached to a commit or PR) |
| **Measurement** | Show report to someone not in the session — do they understand all changes without asking? |
| **Timeline** | Quality check at v1 |
| ✅ Success | Out-of-session reader understands all changes without assistance |
| ⚠️ Partial | Reader understands most changes but asks one clarifying question |
| ❌ Failure | Reader requires conversation context to understand |

---

### 5. Adoption (Tool stays on)

| | Value |
|--|--|
| **Baseline** | Tool doesn't exist |
| **Target** | Developer keeps the tool active (doesn't toggle it off) after the first week |
| **Stretch** | Becomes a "can't work without it" tool within 1 month |
| **Measurement** | Track whether the tool is being actively used; whether it gets disabled |
| **Timeline** | 1 week post-v1 |
| ✅ Success | Tool stays active; developer doesn't want to turn it off |
| ⚠️ Partial | Tool is used selectively (complex sessions only) |
| ❌ Failure | Tool is disabled within the first week |

---

## What v1 Must Get Right (Non-Negotiable)

The cross-file connection view is the ONE thing v1 must nail. The HTML can be basic, the depth can be rough — but if a developer can't see how their changes connect across files, the core value proposition is not delivered.
