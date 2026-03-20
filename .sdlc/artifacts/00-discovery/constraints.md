# Constraints

| Constraint | Type | Rationale | Impact if Violated |
|-----------|------|-----------|-------------------|
| Token overhead must stay minimal | Performance / **KILL CONSTRAINT** | Developer is already paying for Claude; overhead that doubles or significantly increases session cost will cause the tool to be disabled immediately | Project abandoned — developer turns it off and doesn't look back |
| Must be installable as a Claude Code plugin or skill | Technical | The tool must live in the Claude Code ecosystem; no separate server, process, or repo to maintain | Adoption failure — setup friction kills usage before the tool is ever evaluated |
| Must be togglable (on/off) | UX | Any session where Claude makes undictated changes triggers comprehension need, but the developer needs control — always-on with no override is unacceptable | Tool gets permanently disabled; defeats the purpose |
| Must work on any language/stack | Technical | Designed for any Claude Code developer, not a specific stack; prompts cannot hardcode assumptions | Tool is useless for any project outside the hardcoded stack; constant per-language maintenance burden |
| Output must be readable without session context | Quality | A person not present in the session must be able to read the report and understand all changes — this is a core value, not a nice-to-have | Report is only useful during the session; audit trail and shareability value is destroyed |
| Primary output format: self-contained HTML report in browser | UX | Developer explicitly requires visual output beyond CLI text; command-line output is insufficient for the depth of explanation needed | Core UX goal fails; output will be skipped or ignored |
| Must not require a running background server or external API for report generation | Technical | No additional services to manage; no sending code to third-party services | Maintenance burden and privacy concerns; adoption blocked in enterprise or offline contexts |
| v1 scope: no GitHub/PR integration | Scope | Explicitly deferred by stakeholder; v1 validates core narrative quality before adding integrations | Scope creep; delays core value delivery |
| v1 scope: no historical search across sessions | Scope | Audit trail is a side effect, not a v1 goal | Scope creep |
| v1 scope: no team sharing or collaboration features | Scope | Solo-first; sharing can be manual via the HTML file for now | Scope creep |
| AI should explain, not grade or score changes | Behavioral | Tool provides context for the developer to decide — it does not pass judgment on the quality of AI decisions | Erodes trust; developer feels judged rather than informed |
