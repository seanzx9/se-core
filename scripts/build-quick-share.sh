#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
CORE_FILE="$REPO_ROOT/core/CORE.md"
GATES_DIR="$REPO_ROOT/core/gates"
OUTPUT_FILE="$REPO_ROOT/QUICK_SHARE.md"
GATE_ORDER=(debug ux plan review verify writing)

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
        echo "Error: Unlisted gate in core/gates/: $base.md (add to GATE_ORDER in scripts/build-quick-share.sh)" >&2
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
    printf '> Generated from `core/CORE.md` and `core/gates/*.md` via `scripts/build-quick-share.sh`. Do not edit directly.\n\n'
    printf '## Quick-Share Mode\n\n'
    printf '1. Start in `## Engineering Core` to pick the route and Risk Tier.\n'
    printf '2. Resolve every `gates/<name>.md` reference to the matching embedded `## <Name> Gate` section below; do not attempt to open external `gates/*.md` files or trigger the missing-gate hard stop while all embedded gates are present.\n'
    printf '3. Apply only the gates triggered by your route and Risk Tier (on simple Q&A, answer directly and skip change gates).\n\n'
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
