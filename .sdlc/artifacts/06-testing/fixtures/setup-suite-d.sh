#!/usr/bin/env bash
# =============================================================================
# Suite D — Configuration and Argument Parsing
# Creates a single scratch git repo with one meaningful Python change.
# All D scenarios use the same repo; only the command argument differs.
#
# Also creates a second repo variant for D-005/D-006 that has a reviewer.json.
# =============================================================================

set -euo pipefail

BASE="${TMPDIR:-/tmp}/reviewer-suite-d-$(date +%Y%m%d%H%M%S)"

# =============================================================================
# Base repo — used for D-001, D-002, D-003, D-004
# =============================================================================
REPO_D="$BASE/suite-d-base"
mkdir -p "$REPO_D"
cd "$REPO_D"
git init
git config user.email "test@example.com"
git config user.name "Suite D Test"

cat > parser.py << 'PYEOF'
def parse_config(raw):
    return {k.strip(): v.strip() for k, v in
            (line.split("=", 1) for line in raw.splitlines() if "=" in line)}
PYEOF

git add parser.py
git commit -m "initial commit"

cat > parser.py << 'PYEOF'
from typing import Dict, Optional

def parse_config(raw: str, defaults: Optional[Dict[str, str]] = None) -> Dict[str, str]:
    """Parse a key=value config string, applying optional defaults."""
    result: Dict[str, str] = dict(defaults) if defaults else {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            continue
        key, _, value = line.partition("=")
        result[key.strip()] = value.strip()
    return result
PYEOF

# =============================================================================
# reviewer.json variants — used for D-005 (expert level) and D-006 (malformed)
# =============================================================================

# D-005 repo — reviewer.json with valid "expert" default_level
REPO_D005="$BASE/suite-d-expert-config"
mkdir -p "$REPO_D005"
cd "$REPO_D005"
git init
git config user.email "test@example.com"
git config user.name "Suite D Test"

cp "$REPO_D/parser.py" .
git add parser.py
git commit -m "initial commit"

cat > parser.py << 'PYEOF'
from typing import Dict, Optional

def parse_config(raw: str, defaults: Optional[Dict[str, str]] = None) -> Dict[str, str]:
    """Parse a key=value config string, applying optional defaults."""
    result: Dict[str, str] = dict(defaults) if defaults else {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            continue
        key, _, value = line.partition("=")
        result[key.strip()] = value.strip()
    return result
PYEOF

mkdir -p "$REPO_D005/.claude"
cat > "$REPO_D005/.claude/reviewer.json" << 'JEOF'
{
  "default_level": "expert"
}
JEOF

# D-006 repo — reviewer.json with malformed JSON
REPO_D006="$BASE/suite-d-malformed-config"
mkdir -p "$REPO_D006"
cd "$REPO_D006"
git init
git config user.email "test@example.com"
git config user.name "Suite D Test"

cp "$REPO_D/parser.py" .
git add parser.py
git commit -m "initial commit"

cat > parser.py << 'PYEOF'
from typing import Dict, Optional

def parse_config(raw: str, defaults: Optional[Dict[str, str]] = None) -> Dict[str, str]:
    result: Dict[str, str] = dict(defaults) if defaults else {}
    for line in raw.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if "=" not in line:
            continue
        key, _, value = line.partition("=")
        result[key.strip()] = value.strip()
    return result
PYEOF

mkdir -p "$REPO_D006/.claude"
# Intentionally malformed JSON — missing closing brace, invalid syntax
cat > "$REPO_D006/.claude/reviewer.json" << 'JEOF'
{
  "default_level": "expert"
  THIS IS NOT VALID JSON
JEOF

# =============================================================================
# Summary
# =============================================================================
echo ""
echo "============================================================"
echo "  Suite D setup complete."
echo ""
echo "  Base repo (D-001 through D-004): $REPO_D"
echo "  D-005 repo (expert reviewer.json): $REPO_D005"
echo "  D-006 repo (malformed reviewer.json): $REPO_D006"
echo "============================================================"
echo ""
echo "EXACT COMMANDS TO RUN — open each repo in Claude Code with the skill active:"
echo ""
echo "  ── D-001: reversed argument order ──────────────────────────────"
echo "  Repo: $REPO_D"
echo "  Command: /review-changes explain deep"
echo "  Verify: DEEP badge present in report header"
echo "  Verify: EXPLAIN badge present in report header"
echo "  Verify: narrative defines technical terms on first use"
echo "  Verify: method-level detail sections present (Deep mode)"
echo "  Verify: trade-offs section present (Deep mode)"
echo ""
echo "  ── D-002: canonical argument order ─────────────────────────────"
echo "  Repo: $REPO_D"
echo "  Command: /review-changes deep explain"
echo "  Verify: identical output to D-001 (order must not matter)"
echo "  Verify: DEEP + EXPLAIN badges in header"
echo ""
echo "  ── D-003: level only, no mode token ────────────────────────────"
echo "  Repo: $REPO_D"
echo "  Command: /review-changes expert"
echo "  Verify: QUICK badge (default mode, no mode token provided)"
echo "  Verify: EXPERT badge"
echo "  Verify: narrative is terse (1-2 sentences per chapter)"
echo "  Verify: no method detail or trade-off blocks (Quick mode)"
echo ""
echo "  ── D-004: invalid token ─────────────────────────────────────────"
echo "  Repo: $REPO_D"
echo "  Command: /review-changes banana"
echo "  Expected per test plan: Warning displayed; falls back to Quick + standard"
echo "  IMPORTANT NOTE: Static analysis found the instructions say to 'ignore silently'"
echo "    (Step 1: 'If it matches neither -> ignore it silently (do not warn)')"
echo "    This CONTRADICTS the test plan pass criteria ('Warning displayed')."
echo "    Verify actual behavior: does the skill warn or silently ignore?"
echo "    If it silently ignores: QUICK + STANDARD badges, no warning — record as STATIC-FAIL"
echo "    See test-results.md for full analysis."
echo ""
echo "  ── D-005: reviewer.json expert config ───────────────────────────"
echo "  Repo: $REPO_D005"
echo "  Command: /review-changes"
echo "  Verify: QUICK badge (no explicit mode)"
echo "  Verify: EXPERT badge (from reviewer.json default_level)"
echo "  Verify: narrative is terse, no term definitions"
echo ""
echo "  ── D-006: malformed reviewer.json ───────────────────────────────"
echo "  Repo: $REPO_D006"
echo "  Command: /review-changes"
echo "  Verify: NO crash or error message from the skill"
echo "  Verify: STANDARD badge in header (silent fallback)"
echo "  Verify: QUICK badge (default mode)"
echo "  Verify: report IS generated successfully"
