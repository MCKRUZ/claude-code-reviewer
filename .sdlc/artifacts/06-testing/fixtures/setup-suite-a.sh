#!/usr/bin/env bash
# =============================================================================
# Suite A — Core Skill Execution
# Sets up a scratch git repo with 3 changed Python files.
# After running this script, open the directory in Claude Code with the
# claude-code-reviewer skill active, then invoke each command below.
# =============================================================================

set -euo pipefail

SCRATCH_DIR="${TMPDIR:-/tmp}/reviewer-suite-a-$(date +%Y%m%d%H%M%S)"
mkdir -p "$SCRATCH_DIR"
cd "$SCRATCH_DIR"

echo "Creating scratch repo at: $SCRATCH_DIR"

# ── Init git repo ─────────────────────────────────────────────────────────────
git init
git config user.email "test@example.com"
git config user.name "Suite A Test"

# ── Create initial committed state (baseline) ─────────────────────────────────
cat > auth.py << 'PYEOF'
class AuthService:
    def __init__(self, db):
        self._db = db

    def login(self, username, password):
        user = self._db.find_user(username)
        if not user:
            return None
        return user if user.check_password(password) else None
PYEOF

cat > models.py << 'PYEOF'
class User:
    def __init__(self, username, email):
        self.username = username
        self.email = email
        self._password_hash = None

    def set_password(self, raw):
        import hashlib
        self._password_hash = hashlib.sha256(raw.encode()).hexdigest()

    def check_password(self, raw):
        import hashlib
        return self._password_hash == hashlib.sha256(raw.encode()).hexdigest()
PYEOF

cat > api.py << 'PYEOF'
from flask import Flask, request, jsonify

app = Flask(__name__)

@app.route("/health")
def health():
    return jsonify({"status": "ok"})
PYEOF

git add auth.py models.py api.py
git commit -m "initial commit"

# ── Make meaningful changes (uncommitted) ────────────────────────────────────
# Change 1: auth.py — add token-based login support
cat > auth.py << 'PYEOF'
import secrets
import time

class AuthService:
    TOKEN_TTL = 3600  # seconds

    def __init__(self, db):
        self._db = db
        self._tokens = {}

    def login(self, username, password):
        user = self._db.find_user(username)
        if not user:
            return None
        if not user.check_password(password):
            return None
        token = secrets.token_hex(32)
        self._tokens[token] = {"user": user, "exp": time.time() + self.TOKEN_TTL}
        return token

    def validate_token(self, token):
        entry = self._tokens.get(token)
        if not entry:
            return None
        if time.time() > entry["exp"]:
            del self._tokens[token]
            return None
        return entry["user"]
PYEOF

# Change 2: models.py — add email validation
cat > models.py << 'PYEOF'
import re
import hashlib

EMAIL_RE = re.compile(r"^[^@]+@[^@]+\.[^@]+$")

class User:
    def __init__(self, username, email):
        if not EMAIL_RE.match(email):
            raise ValueError(f"Invalid email address: {email}")
        self.username = username
        self.email = email
        self._password_hash = None

    def set_password(self, raw):
        self._password_hash = hashlib.sha256(raw.encode()).hexdigest()

    def check_password(self, raw):
        return self._password_hash == hashlib.sha256(raw.encode()).hexdigest()
PYEOF

# Change 3: api.py — add login endpoint wired to auth service
cat > api.py << 'PYEOF'
from flask import Flask, request, jsonify
from auth import AuthService

app = Flask(__name__)
_auth = None  # injected at startup

@app.route("/health")
def health():
    return jsonify({"status": "ok"})

@app.route("/login", methods=["POST"])
def login():
    body = request.get_json(force=True)
    token = _auth.login(body.get("username"), body.get("password"))
    if not token:
        return jsonify({"error": "invalid credentials"}), 401
    return jsonify({"token": token})
PYEOF

echo ""
echo "============================================================"
echo "  Suite A setup complete."
echo "  Scratch repo: $SCRATCH_DIR"
echo "  3 files modified (uncommitted): auth.py, models.py, api.py"
echo "============================================================"
echo ""
echo "NEXT STEPS — run each scenario in Claude Code with the skill active:"
echo ""
echo "  A-001: Open $SCRATCH_DIR in Claude Code, run: /review-changes"
echo "         Verify: report at .claude/reviews/YYYYMMDD-HHMMSS-review.html"
echo "         Verify: completes in <= 10 seconds"
echo "         Verify: fallback (no manifest) notice shown in report"
echo ""
echo "  A-002: Before running the skill, manually create:"
echo "         mkdir -p $SCRATCH_DIR/.claude"
echo "         cat > $SCRATCH_DIR/.claude/.session-manifest.json << 'EOF'"
echo '         {"schema_version":"1.0","entries":['
echo '           {"ts":"20260319-120000","file":"auth.py","tool":"Write","intent":"Added token-based login returning a signed secret token and expiry tracking.","beat":"Adding Token Authentication","triggered_by":[]},'
echo '           {"ts":"20260319-120100","file":"models.py","tool":"Write","intent":"Added email format validation to User constructor to enforce valid addresses.","beat":"Hardening the User Model","triggered_by":["auth.py"]},'
echo '           {"ts":"20260319-120200","file":"api.py","tool":"Write","intent":"Wired login endpoint to AuthService token flow.","beat":"Exposing the Login API","triggered_by":["auth.py"]}'
echo '         ]}'
echo "         EOF"
echo "         Then run: /review-changes"
echo "         Verify: manifest path used (no re-analysis notice in report)"
echo ""
echo "  A-003: Run: /review-changes deep"
echo "         Verify: visual dependency graph section present in HTML"
echo "         Verify: method-level detail bullets present per chapter"
echo "         Verify: trade-offs section present per chapter"
echo "         Verify: completes in <= 30 seconds"
echo ""
echo "  A-004: Run: /review-changes  (no argument)"
echo "         Verify: QUICK badge in report header (default mode)"
echo ""
echo "  A-005: Run: /review-changes quick"
echo "         Verify: Session Arc section present with 1-2 sentence overview"
echo "         Verify: all 3 changed files appear somewhere in report"
echo ""
echo "  A-006: Run: /review-changes quick"
echo "         Verify: Connection Map table has columns: File, Changed Because Of, Relationship, Impact"
echo "         Verify: auth.py, models.py, api.py each have a row"
echo ""
echo "  A-007: Run: /review-changes deep"
echo "         Verify: each chapter has a 'Method / Block Detail' subsection"
echo "         Verify: narrative explains WHY (not just what) each change was made"
echo ""
echo "  A-008: Run: /review-changes quick"
echo "         Verify: .claude/reviews/ directory was auto-created"
echo "         Verify: filename matches pattern YYYYMMDD-HHMMSS-review.html"
echo "         Verify: .gitignore contains line: .claude/reviews/"
echo "         Verify: .gitignore contains line: .claude/.session-manifest.json"
