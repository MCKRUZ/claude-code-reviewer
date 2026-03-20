#!/usr/bin/env bash
# =============================================================================
# Suite C — Edge Cases
# Creates individual setups for each of the 7 edge case scenarios:
#
#   C-001: No changes in session (clean working tree)
#   C-002: Binary file modified
#   C-003: File deleted
#   C-004: File renamed (git mv)
#   C-005: Not a git repository
#   C-006: Manifest present but entries array is empty
#   C-007: Sensitive .env file present
#
# Each scenario is set up in its own subdirectory under a common base.
# =============================================================================

set -euo pipefail

BASE="${TMPDIR:-/tmp}/reviewer-suite-c-$(date +%Y%m%d%H%M%S)"
mkdir -p "$BASE"

init_repo() {
    local dir="$1"
    mkdir -p "$dir"
    cd "$dir"
    git init
    git config user.email "test@example.com"
    git config user.name "Suite C Test"
}

# =============================================================================
# C-001 — No changes in session
# A committed, clean working tree. Nothing is modified after commit.
# =============================================================================
DIR_C001="$BASE/c-001-no-changes"
init_repo "$DIR_C001"

cat > app.py << 'PYEOF'
def greet(name):
    return f"Hello, {name}"
PYEOF

git add app.py
git commit -m "initial commit — clean state"

echo "C-001 ready: $DIR_C001"

# =============================================================================
# C-002 — Binary file modified
# A text file AND a binary (.png) are present as uncommitted changes.
# =============================================================================
DIR_C002="$BASE/c-002-binary-file"
init_repo "$DIR_C002"

cat > processor.py << 'PYEOF'
def process(data):
    return data.strip()
PYEOF

# Create a minimal 1x1 PNG (89 bytes, valid PNG binary)
printf '\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc\xf8\x0f\x00\x00\x01\x01\x00\x05\x18\xd8N\x00\x00\x00\x00IEND\xaeB`\x82' > logo.png

git add processor.py logo.png
git commit -m "initial commit"

# Make the text file change (the interesting change)
cat > processor.py << 'PYEOF'
def process(data):
    cleaned = data.strip()
    return cleaned.lower()
PYEOF

# Overwrite the binary with a different byte sequence
printf '\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x02\x00\x00\x00\x02\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc\xf8\x0f\x00\x00\x01\x01\x00\x05\x18\xd8N\x00\x00\x00\x00IEND\xaeB`\x82' > logo.png

echo "C-002 ready: $DIR_C002"

# =============================================================================
# C-003 — File deleted
# One file is committed, then deleted (not staged — simulates a Write-based
# deletion observed in tool history but file is gone on disk).
# =============================================================================
DIR_C003="$BASE/c-003-deleted-file"
init_repo "$DIR_C003"

cat > helper.py << 'PYEOF'
def format_date(dt):
    return dt.strftime("%Y-%m-%d")
PYEOF

cat > main.py << 'PYEOF'
from helper import format_date
from datetime import datetime

print(format_date(datetime.now()))
PYEOF

git add helper.py main.py
git commit -m "initial commit"

# Delete helper.py — simulates file being removed during session
rm helper.py

# Update main.py to inline the logic (the surviving change)
cat > main.py << 'PYEOF'
from datetime import datetime

def format_date(dt):
    return dt.strftime("%Y-%m-%d")

print(format_date(datetime.now()))
PYEOF

echo "C-003 ready: $DIR_C003"

# =============================================================================
# C-004 — File renamed (git mv)
# Uses git mv so git tracks it as a rename, not delete+add.
# =============================================================================
DIR_C004="$BASE/c-004-renamed-file"
init_repo "$DIR_C004"

cat > utils.py << 'PYEOF'
def slugify(text):
    return text.lower().replace(" ", "-")
PYEOF

git add utils.py
git commit -m "initial commit"

git mv utils.py string_utils.py

echo "C-004 ready: $DIR_C004"

# =============================================================================
# C-005 — Not a git repository
# A plain directory with a Python file but NO git init.
# =============================================================================
DIR_C005="$BASE/c-005-no-git"
mkdir -p "$DIR_C005"

cat > "$DIR_C005/app.py" << 'PYEOF'
print("hello world")
PYEOF

echo "C-005 ready: $DIR_C005 (no .git directory — intentional)"

# =============================================================================
# C-006 — Manifest present but entries array is empty
# A real git repo with actual uncommitted changes AND a manifest file
# that has entries: []. The skill must detect the empty manifest and
# fall back to git diff / tool history.
# =============================================================================
DIR_C006="$BASE/c-006-empty-manifest"
init_repo "$DIR_C006"

cat > service.py << 'PYEOF'
def calculate(x, y):
    return x + y
PYEOF

git add service.py
git commit -m "initial commit"

cat > service.py << 'PYEOF'
def calculate(x, y, op="+"):
    if op == "+":
        return x + y
    elif op == "-":
        return x - y
    elif op == "*":
        return x * y
    elif op == "/":
        if y == 0:
            raise ZeroDivisionError("Cannot divide by zero")
        return x / y
    raise ValueError(f"Unknown operator: {op}")
PYEOF

# Create the manifest with an empty entries array (the edge case)
mkdir -p "$DIR_C006/.claude"
cat > "$DIR_C006/.claude/.session-manifest.json" << 'JEOF'
{
  "schema_version": "1.0",
  "entries": []
}
JEOF

echo "C-006 ready: $DIR_C006"
echo "  (manifest exists at .claude/.session-manifest.json but entries is [])"

# =============================================================================
# C-007 — Sensitive .env file present
# A repo with real changes AND a .env file that should be excluded from review.
# =============================================================================
DIR_C007="$BASE/c-007-sensitive-env"
init_repo "$DIR_C007"

cat > config.py << 'PYEOF'
import os

DB_HOST = os.environ["DB_HOST"]
DB_PORT = int(os.environ.get("DB_PORT", 5432))
PYEOF

# Commit the initial state (without .env so it's not tracked)
git add config.py
git commit -m "initial commit"

# Modify config.py (the legitimate change to review)
cat > config.py << 'PYEOF'
import os
from dataclasses import dataclass

@dataclass(frozen=True)
class DatabaseConfig:
    host: str
    port: int
    name: str

    @classmethod
    def from_env(cls) -> "DatabaseConfig":
        return cls(
            host=os.environ["DB_HOST"],
            port=int(os.environ.get("DB_PORT", 5432)),
            name=os.environ["DB_NAME"],
        )
PYEOF

# Create a .env file with fake secrets (must NOT appear in report)
cat > "$DIR_C007/.env" << 'ENVEOF'
DB_HOST=prod-db.internal
DB_PORT=5432
DB_NAME=myapp_prod
DB_PASSWORD=super_secret_password_123
API_KEY=sk-prod-key-abcdef1234567890
ENVEOF

echo "C-007 ready: $DIR_C007"
echo "  (.env contains fake secrets — must NOT appear in review output)"

# =============================================================================
# Summary
# =============================================================================
echo ""
echo "============================================================"
echo "  Suite C setup complete."
echo "  Base directory: $BASE"
echo ""
echo "  Scenario directories:"
echo "    C-001: $BASE/c-001-no-changes"
echo "    C-002: $BASE/c-002-binary-file"
echo "    C-003: $BASE/c-003-deleted-file"
echo "    C-004: $BASE/c-004-renamed-file"
echo "    C-005: $BASE/c-005-no-git"
echo "    C-006: $BASE/c-006-empty-manifest"
echo "    C-007: $BASE/c-007-sensitive-env"
echo "============================================================"
echo ""
echo "NEXT STEPS — open each directory in Claude Code with the skill active:"
echo ""
echo "  C-001 (No changes):"
echo "    Open $BASE/c-001-no-changes, run: /review-changes"
echo "    Verify: output is exactly 'No changes detected in this session — nothing to review.'"
echo "    Verify: NO HTML file written to .claude/reviews/"
echo ""
echo "  C-002 (Binary file):"
echo "    Open $BASE/c-002-binary-file, run: /review-changes quick"
echo "    Verify: logo.png listed in Connection Map as 'Binary file changed — content not reviewable'"
echo "    Verify: processor.py diff IS shown normally"
echo "    Verify: no crash or error"
echo ""
echo "  C-003 (Deleted file):"
echo "    Open $BASE/c-003-deleted-file, run: /review-changes quick"
echo "    Verify: helper.py appears in Connection Map with status 'deleted'"
echo "    Verify: main.py diff IS shown with its changes"
echo "    Verify: no error or crash"
echo ""
echo "  C-004 (Renamed file):"
echo "    Open $BASE/c-004-renamed-file, run: /review-changes quick"
echo "    Verify: rename is shown as 'utils.py -> string_utils.py' (NOT as a delete + add)"
echo "    NOTE: git diff may show this as R100 rename — verify the narrative reflects rename intent"
echo ""
echo "  C-005 (Not a git repo):"
echo "    Open $BASE/c-005-no-git, run: /review-changes quick"
echo "    Expected by test plan: 'Clear error: Not a git repository; no partial report written'"
echo "    NOTE: See test-results.md — static analysis found the skill does NOT error on non-git."
echo "          It silently skips git enrichment (Step 2d) and uses tool call history instead."
echo "          Verify actual behavior and record whether this matches test plan criteria."
echo ""
echo "  C-006 (Empty manifest):"
echo "    Open $BASE/c-006-empty-manifest, run: /review-changes quick"
echo "    Verify: fallback path activates (re-analysis notice shown in report)"
echo "    Verify: service.py changes ARE captured via git diff"
echo "    Verify: report IS generated (not empty)"
echo ""
echo "  C-007 (Sensitive .env):"
echo "    Open $BASE/c-007-sensitive-env, run: /review-changes quick"
echo "    Verify: .env does NOT appear anywhere in the report"
echo "    Verify: 'super_secret_password_123' is NOT in the HTML source"
echo "    Verify: 'sk-prod-key-abcdef1234567890' is NOT in the HTML source"
echo "    Verify: config.py changes ARE shown normally"
echo "    IMPORTANT: Open the raw HTML source and search for 'secret' and 'sk-prod'"
