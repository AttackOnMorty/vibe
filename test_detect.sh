#!/bin/bash
# Integration tests for dev command detection (fast path + Claude fallback)
set -euo pipefail

PASS=0
FAIL=0
TMPDIR_BASE=$(mktemp -d)

cleanup() {
  rm -rf "$TMPDIR_BASE"
}
trap cleanup EXIT

# Source detection functions from vibe (extract them to avoid running main)
source_functions() {
  eval "$(sed -n '/^detect_pkg_runner/,/^}/p' "$(dirname "$0")/vibe")"
  eval "$(sed -n '/^detect_dev_cmd/,/^}/p' "$(dirname "$0")/vibe")"
}
source_functions

assert_eq() {
  local test_name="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    echo "  ✅ $test_name"
    ((PASS++)) || true
  else
    echo "  ❌ $test_name"
    echo "     expected: '$expected'"
    echo "     actual:   '$actual'"
    ((FAIL++)) || true
  fi
}

assert_not_empty() {
  local test_name="$1" actual="$2"
  if [ -n "$actual" ]; then
    echo "  ✅ $test_name (got: '$actual')"
    ((PASS++)) || true
  else
    echo "  ❌ $test_name (got empty string)"
    ((FAIL++)) || true
  fi
}

assert_empty() {
  local test_name="$1" actual="$2"
  if [ -z "$actual" ]; then
    echo "  ✅ $test_name"
    ((PASS++)) || true
  else
    echo "  ❌ $test_name (expected empty, got: '$actual')"
    ((FAIL++)) || true
  fi
}

# ─── Fast path tests (detect_dev_cmd) ───

echo ""
echo "━━━ Fast path: detect_dev_cmd ━━━"

# Test: Next.js project with npm (has "dev" script)
echo ""
echo "▸ Node.js project with dev script (npm)"
dir="$TMPDIR_BASE/nextjs-npm"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "dev": "next dev", "build": "next build" } }
EOF
result=$(detect_dev_cmd "$dir")
assert_eq "detects npm run dev" "npm run dev" "$result"

# Test: Next.js project with pnpm
echo ""
echo "▸ Node.js project with dev script (pnpm)"
dir="$TMPDIR_BASE/nextjs-pnpm"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "dev": "next dev" } }
EOF
touch "$dir/pnpm-lock.yaml"
result=$(detect_dev_cmd "$dir")
assert_eq "detects pnpm dev" "pnpm dev" "$result"

# Test: Project with bun
echo ""
echo "▸ Node.js project with dev script (bun)"
dir="$TMPDIR_BASE/nextjs-bun"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "dev": "next dev" } }
EOF
touch "$dir/bun.lockb"
result=$(detect_dev_cmd "$dir")
assert_eq "detects bun dev" "bun dev" "$result"

# Test: Project with yarn
echo ""
echo "▸ Node.js project with dev script (yarn)"
dir="$TMPDIR_BASE/nextjs-yarn"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "dev": "next dev" } }
EOF
touch "$dir/yarn.lock"
result=$(detect_dev_cmd "$dir")
assert_eq "detects yarn dev" "yarn dev" "$result"

# Test: Project with only "start" script
echo ""
echo "▸ Node.js project with start script only"
dir="$TMPDIR_BASE/start-only"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "start": "node server.js", "build": "tsc" } }
EOF
result=$(detect_dev_cmd "$dir")
assert_eq "detects npm run start" "npm run start" "$result"

# Test: Project with only "serve" script
echo ""
echo "▸ Node.js project with serve script only"
dir="$TMPDIR_BASE/serve-only"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "serve": "vue-cli-service serve" } }
EOF
result=$(detect_dev_cmd "$dir")
assert_eq "detects npm run serve" "npm run serve" "$result"

# Test: Priority order — dev > start > serve
echo ""
echo "▸ Priority: dev wins over start and serve"
dir="$TMPDIR_BASE/priority"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "serve": "serve .", "start": "node index.js", "dev": "next dev" } }
EOF
result=$(detect_dev_cmd "$dir")
assert_eq "dev takes priority" "npm run dev" "$result"

# Test: package.json with no matching scripts
echo ""
echo "▸ package.json with no dev/start/serve"
dir="$TMPDIR_BASE/no-scripts"
mkdir -p "$dir"
cat > "$dir/package.json" <<'EOF'
{ "scripts": { "build": "tsc", "lint": "eslint ." } }
EOF
result=$(detect_dev_cmd "$dir")
assert_empty "returns empty" "$result"

# Test: No package.json at all
echo ""
echo "▸ No package.json (bare project)"
dir="$TMPDIR_BASE/bare"
mkdir -p "$dir"
echo "# Hello" > "$dir/README.md"
result=$(detect_dev_cmd "$dir")
assert_empty "returns empty" "$result"

# ─── Claude fallback tests ───

echo ""
echo "━━━ Claude fallback: claude --print ━━━"
echo "(these tests call Claude API — may take a few seconds each)"

claude_detect() {
  local dir="$1"
  local result
  result=$(cd "$dir" && env -u CLAUDECODE claude --print "Look at this project and determine the dev server command. Reply with ONLY the shell command to start the dev server (e.g. 'npm run dev', 'python manage.py runserver', 'cargo run'). If this project has no dev server or is not runnable, reply with exactly 'none'." 2>/dev/null || true)
  result=$(echo "$result" | head -1 | xargs)
  if [ -z "$result" ] || [ "$result" = "none" ]; then
    echo ""
  else
    echo "$result"
  fi
}

# Test: Python Flask project
echo ""
echo "▸ Python Flask project"
dir="$TMPDIR_BASE/flask-app"
mkdir -p "$dir"
cat > "$dir/app.py" <<'EOF'
from flask import Flask
app = Flask(__name__)

@app.route("/")
def hello():
    return "Hello World!"

if __name__ == "__main__":
    app.run(debug=True)
EOF
cat > "$dir/requirements.txt" <<'EOF'
flask==3.0.0
EOF
result=$(claude_detect "$dir")
assert_not_empty "Claude detects Flask command" "$result"
echo "     → Claude suggested: '$result'"

# Test: Python FastAPI project
echo ""
echo "▸ Python FastAPI project"
dir="$TMPDIR_BASE/fastapi-app"
mkdir -p "$dir"
cat > "$dir/main.py" <<'EOF'
from fastapi import FastAPI
app = FastAPI()

@app.get("/")
def read_root():
    return {"Hello": "World"}
EOF
cat > "$dir/requirements.txt" <<'EOF'
fastapi==0.110.0
uvicorn==0.27.0
EOF
result=$(claude_detect "$dir")
assert_not_empty "Claude detects FastAPI command" "$result"
echo "     → Claude suggested: '$result'"

# Test: Go project with main.go HTTP server
echo ""
echo "▸ Go HTTP server project"
dir="$TMPDIR_BASE/go-server"
mkdir -p "$dir"
cat > "$dir/main.go" <<'EOF'
package main

import (
    "fmt"
    "net/http"
)

func main() {
    http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
        fmt.Fprintf(w, "Hello World!")
    })
    http.ListenAndServe(":8080", nil)
}
EOF
cat > "$dir/go.mod" <<'EOF'
module example.com/server
go 1.21
EOF
result=$(claude_detect "$dir")
assert_not_empty "Claude detects Go command" "$result"
echo "     → Claude suggested: '$result'"

# Test: Bare project with just a README (nothing runnable)
echo ""
echo "▸ Bare project (just README, not runnable)"
dir="$TMPDIR_BASE/bare-readme"
mkdir -p "$dir"
cat > "$dir/README.md" <<'EOF'
# My Notes
Just some notes, not a runnable project.
EOF
result=$(claude_detect "$dir")
assert_empty "Claude returns empty for non-runnable project" "$result"

# Test: Bash CLI project (like vibe itself — not a server)
echo ""
echo "▸ Bash CLI project (not a server)"
dir="$TMPDIR_BASE/bash-cli"
mkdir -p "$dir"
cat > "$dir/mycli" <<'EOF'
#!/bin/bash
echo "I am a CLI tool, not a server"
EOF
chmod +x "$dir/mycli"
result=$(claude_detect "$dir")
assert_empty "Claude returns empty for CLI tool" "$result"

# ─── Summary ───

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━"
echo "Results: $PASS passed, $FAIL failed"
if [ "$FAIL" -gt 0 ]; then
  exit 1
fi
