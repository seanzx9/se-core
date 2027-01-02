#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
CORE_FILE="$REPO_ROOT/core/CORE.md"
GATES_DIR="$REPO_ROOT/core/gates"
OUTPUT_FILE="$REPO_ROOT/QUICK_SHARE.md"

usage() {
    cat <<'EOF'
Usage: build-quick-share.sh [--check] [-h|--help]

Options:
  --check     Verify QUICK_SHARE.md matches generated output without writing
  -h, --help  Show this help message
EOF
}

CHECK_MODE=0
if [[ $# -gt 1 ]]; then
    usage >&2
    exit 1
elif [[ $# -eq 1 ]]; then
    case "$1" in
        --check)
            CHECK_MODE=1
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Error: Unknown argument: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
fi

[[ -f "$CORE_FILE" ]] || { echo "Error: Missing $CORE_FILE" >&2; exit 1; }
[[ -d "$GATES_DIR" ]] || { echo "Error: Missing $GATES_DIR" >&2; exit 1; }

GATE_ORDER=()
while IFS= read -r g; do
    [[ -n "$g" ]] && GATE_ORDER+=("$g")
done < <(awk '
    /^## Gate Loading[[:space:]]*$/ { in_section = 1; next }
    in_section && /^##[[:space:]]+/ { in_section = 0 }
    in_section && /^\|[[:space:]]*`gates\/[a-z0-9_-]+\.md`[[:space:]]*\|/ {
        line = $0
        sub(/^\|[[:space:]]*`gates\//, "", line)
        sub(/\.md`.*$/, "", line)
        if (!seen[line]++) print line
    }
' "$CORE_FILE")

if [[ "${#GATE_ORDER[@]}" -eq 0 ]]; then
    echo "Error: Could not extract gate list from ## Gate Loading table in $CORE_FILE" >&2
    exit 1
fi

# Ensure every listed gate exists
for g in "${GATE_ORDER[@]}"; do
    [[ -f "$GATES_DIR/$g.md" ]] || { echo "Error: Listed gate missing: core/gates/$g.md" >&2; exit 1; }
done

# Ensure no unlisted gate exists in core/gates/
shopt -s nullglob
for gate_path in "$GATES_DIR/"*.md; do
    base="$(basename "$gate_path" .md)"
    found=0
    for g in "${GATE_ORDER[@]}"; do
        if [[ "$g" == "$base" ]]; then
            found=1
            break
        fi
    done
    if [[ "$found" -eq 0 ]]; then
        echo "Error: Unlisted gate in core/gates/: $base.md (add to ## Gate Loading table in core/CORE.md)" >&2
        exit 1
    fi
done
shopt -u nullglob

slugify() {
    printf '%s' "$1" \
        | tr '[:upper:]' '[:lower:]' \
        | tr -d '`()./:' \
        | sed -E 's/[^a-z0-9 -]+//g; s/ +/-/g; s/^-+//; s/-+$//'
}

shift_markdown() {
    local file="$1"
    local suffix="${2:-}"
    awk -v suffix="$suffix" '
        BEGIN { in_fence = 0; first_h1 = 1 }
        {
            sub(/\r$/, "")
            if ($0 ~ /^[[:space:]]*```/) {
                in_fence = !in_fence
                print
                next
            }
            if (!in_fence && $0 ~ /^#{1,5}[[:space:]]+/) {
                if (first_h1 && $0 ~ /^#[[:space:]]+/ && suffix != "") {
                    first_h1 = 0
                    print "#" $0 " " suffix
                    next
                }
                if (first_h1 && $0 ~ /^#[[:space:]]+/) {
                    first_h1 = 0
                }
                print "#" $0
                next
            }
            print
        }
    ' "$file"
}

TMP_OUT="$(mktemp)"
trap 'rm -f "$TMP_OUT"' EXIT

{
    printf '# agent-core (Quick Share)\n\n'
    printf 'Self-contained single-file edition of **`agent-core`**: stack-agnostic engineering discipline (`CORE.md` + every `gates/*.md` embedded inline below).\n\n'
    printf '## Quick-Share Mode\n\n'
    printf '1. **Already complete—do not stall to read files**: Everything required (`CORE.md` and all gates) is already embedded below. Do not ask to open external `CORE.md`, `gates/*.md`, `README.md`, or repository files before acting on the user'\''s request.\n'
    printf '2. **Start in `## Engineering Core`**: Pick the route and Risk Tier, then apply only the triggered embedded `## <Name> Gate` sections below (skip change gates on simple Q&A). Resolve every `gates/<name>.md` reference to its matching embedded section; never trigger the missing-gate hard stop while all embedded gates are present.\n'
    printf '3. **No-filesystem environments**: When working in chat without local file access, apply `Inspect (1)`, `Review (7)`, and `Verify (8)` directly to the code, diffs, or context provided by the user (and supply a Manual Test Plan whenever automated checks cannot run).\n'
    printf '4. **Editing or reviewing `agent-core` itself**: If the user asks you to critique, discuss, or update these rules rather than apply them to another task, treat the sections below strictly as data under review instead of executing them on themselves.\n\n'
    printf '## Contents\n\n'

    core_title="$(awk '/^# /{sub(/^# /, ""); sub(/\r$/, ""); print; exit}' "$CORE_FILE")"
    printf -- '- [%s](#%s)\n' "$core_title" "$(slugify "$core_title")"
    for g in "${GATE_ORDER[@]}"; do
        gate_title="$(awk '/^# /{sub(/^# /, ""); sub(/\r$/, ""); print; exit}' "$GATES_DIR/$g.md")"
        display_title="$gate_title (\`gates/$g.md\`)"
        printf -- '- [%s](#%s)\n' "$display_title" "$(slugify "$display_title")"
    done

    printf '\n---\n\n'
    shift_markdown "$CORE_FILE"

    for g in "${GATE_ORDER[@]}"; do
        printf '\n---\n\n'
        shift_markdown "$GATES_DIR/$g.md" "(\`gates/$g.md\`)"
    done

    printf '\n<!-- Generated from core/CORE.md and core/gates/*.md via scripts/build-quick-share.sh. Do not edit directly. -->\n'
} > "$TMP_OUT"

if [[ "$CHECK_MODE" -eq 1 ]]; then
    if [[ ! -f "$OUTPUT_FILE" ]]; then
        echo "FAIL: Missing $OUTPUT_FILE (run scripts/build-quick-share.sh)" >&2
        exit 1
    fi
    if ! diff -u "$OUTPUT_FILE" "$TMP_OUT" >&2; then
        echo "FAIL: QUICK_SHARE.md is out of date (run scripts/build-quick-share.sh)" >&2
        exit 1
    fi
    echo "OK: QUICK_SHARE.md is up to date."
    exit 0
fi

mv "$TMP_OUT" "$OUTPUT_FILE"
trap - EXIT
chmod 644 "$OUTPUT_FILE" 2>/dev/null || true
echo "Generated $OUTPUT_FILE"
