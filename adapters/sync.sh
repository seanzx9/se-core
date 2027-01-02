#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: sync.sh --target <dir> [--mode link|copy] [--init-agents-md] [--track]

Options:
  --target <dir>         Target workspace directory (required)
  --mode <link|copy>     Deploy mode: symlink to core/ or read-only copy (default: copy)
  --init-agents-md       Scaffold root AGENTS.md if it does not already exist
  --track                Skip adding .agent-core/ to .git/info/exclude (copy mode only)
  -h, --help             Show this help message
EOF
}

TARGET_DIR=""
MODE="copy"
INIT_AGENTS_MD=0
TRACK=0

while [[ $# -gt 0 ]]; do
    case "$1" in
        --target)
            [[ $# -ge 2 ]] || { echo "Error: --target requires a value" >&2; exit 1; }
            TARGET_DIR="$2"
            shift 2
            ;;
        --mode)
            [[ $# -ge 2 ]] || { echo "Error: --mode requires a value" >&2; exit 1; }
            MODE="$2"
            shift 2
            ;;
        --init-agents-md)
            INIT_AGENTS_MD=1
            shift
            ;;
        --track)
            TRACK=1
            shift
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
done

if [[ -z "$TARGET_DIR" ]]; then
    echo "Error: --target is required" >&2
    usage >&2
    exit 1
fi

if [[ "$MODE" != "link" && "$MODE" != "copy" ]]; then
    echo "Error: --mode must be 'link' or 'copy' (got '$MODE')" >&2
    exit 1
fi

if [[ "$TRACK" -eq 1 && "$MODE" == "link" ]]; then
    echo "Error: Cannot use --track with --mode link (links point to a local path outside the repo). Use --mode copy --track to commit a snapshot, or omit --track for a local link." >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
CORE_REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd -P)"
CORE_DIST_DIR="$CORE_REPO_ROOT/core"

if [[ ! -f "$CORE_DIST_DIR/CORE.md" ]]; then
    echo "Error: Missing core distribution files at '$CORE_DIST_DIR'. Run this script from a complete agent-core checkout containing core/CORE.md." >&2
    exit 1
fi

if [[ ! -d "$TARGET_DIR" ]]; then
    echo "Error: Target directory does not exist or is not a directory: '$TARGET_DIR'. Create the folder first or pass a valid directory path to --target." >&2
    exit 1
fi

RESOLVED_TARGET="$(cd "$TARGET_DIR" && pwd -P)"
if [[ "$RESOLVED_TARGET" == "$CORE_REPO_ROOT" || "$RESOLVED_TARGET" == "$CORE_REPO_ROOT/"* ]]; then
    echo "Error: Target directory cannot be inside the agent-core repository: '$RESOLVED_TARGET'. Pass a separate project directory to --target." >&2
    exit 1
fi

DEST_CORE="$RESOLVED_TARGET/.agent-core"

# 1. Clean existing .agent-core (symlink or read-only folder)
if [[ -L "$DEST_CORE" ]]; then
    rm -f "$DEST_CORE"
elif [[ -e "$DEST_CORE" ]]; then
    chmod -R u+w "$DEST_CORE" 2>/dev/null || true
    rm -rf "$DEST_CORE"
fi

# 2. Link (symlink to core/ only) or Copy (read-only vendored snapshot)
if [[ "$MODE" == "link" ]]; then
    ln -s "$CORE_DIST_DIR" "$DEST_CORE"
    if [[ ! -L "$DEST_CORE" ]]; then
        chmod -R u+w "$DEST_CORE" 2>/dev/null || true
        rm -rf "$DEST_CORE"
        echo "Error: Symlink creation fell back to copying (common on Windows Git Bash without native symlink support). Use adapters/sync.ps1 -Mode link on Windows or pass --mode copy." >&2
        exit 1
    fi
    echo "Linked $DEST_CORE -> $CORE_DIST_DIR"
    echo "Note: Sandboxed or containerized agents may block symlinks outside the workspace; use --mode copy there."
else
    DEST_GATES="$DEST_CORE/gates"
    mkdir -p "$DEST_GATES"
    cp "$CORE_DIST_DIR/CORE.md" "$DEST_CORE/CORE.md"

    GATE_FILES=()
    shopt -s nullglob
    for gate_path in "$CORE_DIST_DIR/gates/"*.md; do
        if [[ -f "$gate_path" ]]; then
            GATE_FILES+=("$gate_path")
        fi
    done
    shopt -u nullglob

    if [[ "${#GATE_FILES[@]}" -eq 0 ]]; then
        echo "Error: No gate markdown files found in '$CORE_DIST_DIR/gates'. Restore core/gates/*.md from the agent-core repo and re-run." >&2
        exit 1
    fi
    cp "${GATE_FILES[@]}" "$DEST_GATES/"

    COMMIT="unknown"
    if command -v git >/dev/null 2>&1 && [[ -e "$CORE_REPO_ROOT/.git" ]]; then
        REV="$(git -C "$CORE_REPO_ROOT" rev-parse --short HEAD 2>/dev/null || true)"
        if [[ -n "$REV" ]]; then
            COMMIT="$REV"
        fi
    fi

    SYNCED_AT="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"
    cat > "$DEST_CORE/.sync-meta" <<EOF
mode=copy
source_commit=$COMMIT
synced_at=$SYNCED_AT
EOF

    find "$DEST_CORE" -type f -exec chmod 444 {} +
    echo "Copied core + gates to $DEST_CORE (read-only)"
fi

# 3. Manage local .git/info/exclude safely
EXCLUDE_PATH=""
IS_TRACKED=0
if command -v git >/dev/null 2>&1; then
    RAW_EXCLUDE="$(git -C "$RESOLVED_TARGET" rev-parse --git-path info/exclude 2>/dev/null || true)"
    if [[ -n "$RAW_EXCLUDE" ]]; then
        RAW_EXCLUDE="${RAW_EXCLUDE%$'\r'}"
        if [[ "$RAW_EXCLUDE" =~ ^[A-Za-z]:[/\\] ]]; then
            if command -v cygpath >/dev/null 2>&1; then
                if ! EXCLUDE_PATH="$(cygpath -u "$RAW_EXCLUDE")"; then
                    echo "Error: Failed to normalize exclude path: $RAW_EXCLUDE" >&2
                    exit 1
                fi
            else
                EXCLUDE_PATH="$RAW_EXCLUDE"
            fi
        elif [[ "$RAW_EXCLUDE" == /* ]]; then
            EXCLUDE_PATH="$RAW_EXCLUDE"
        else
            EXCLUDE_PATH="$RESOLVED_TARGET/$RAW_EXCLUDE"
        fi
    fi
    TRACKED_FILES="$(git -C "$RESOLVED_TARGET" ls-files -- .agent-core/ 2>/dev/null || true)"
    if [[ -n "$TRACKED_FILES" ]]; then
        IS_TRACKED=1
    fi
elif [[ -d "$RESOLVED_TARGET/.git" ]]; then
    EXCLUDE_PATH="$RESOLVED_TARGET/.git/info/exclude"
fi

if [[ "$TRACK" -eq 1 ]]; then
    if [[ -n "$EXCLUDE_PATH" && -f "$EXCLUDE_PATH" ]] && grep -qE '^[[:space:]]*/?\.agent-core/[[:space:]]*$' "$EXCLUDE_PATH"; then
        echo "Warning: .agent-core/ is still listed in $EXCLUDE_PATH. Remove it so newly added gate files are not ignored by Git." >&2
    fi
elif [[ "$IS_TRACKED" -eq 1 ]]; then
    echo "Warning: .agent-core/ is already tracked in Git; skipping info/exclude update. Pass --track explicitly when syncing a tracked copy." >&2
elif [[ -n "$EXCLUDE_PATH" ]]; then
    EXCLUDE_DIR="$(dirname "$EXCLUDE_PATH")"
    if ! mkdir -p "$EXCLUDE_DIR"; then
        echo "Error: Failed to create exclude directory: $EXCLUDE_DIR" >&2
        exit 1
    fi
    if [[ -e "$EXCLUDE_PATH" && ! -f "$EXCLUDE_PATH" ]]; then
        echo "Error: Exclude path is not a regular file: '$EXCLUDE_PATH'. Fix or remove that path, or pass --track to skip updating info/exclude." >&2
        exit 1
    fi
    if [[ ! -f "$EXCLUDE_PATH" ]] || ! grep -qE '^[[:space:]]*/?\.agent-core/[[:space:]]*$' "$EXCLUDE_PATH"; then
        PREFIX=""
        if [[ -s "$EXCLUDE_PATH" ]] && [[ -n "$(tail -c 1 "$EXCLUDE_PATH")" ]]; then
            PREFIX=$'\n'
        fi
        if ! (printf '%s.agent-core/\n' "$PREFIX" >> "$EXCLUDE_PATH"); then
            echo "Error: Failed to write exclude file: $EXCLUDE_PATH" >&2
            exit 1
        fi
        echo "Added .agent-core/ to $EXCLUDE_PATH"
    fi
fi

# 4. Optionally scaffold root AGENTS.md (never overwrites existing)
if [[ "$INIT_AGENTS_MD" -eq 1 ]]; then
    TEMPLATE_PATH="$SCRIPT_DIR/AGENTS.md.tpl"
    if [[ ! -f "$TEMPLATE_PATH" ]]; then
        echo "Error: Missing AGENTS.md template at '$TEMPLATE_PATH'. Restore adapters/AGENTS.md.tpl or omit --init-agents-md." >&2
        exit 1
    fi
    DEST_AGENTS="$RESOLVED_TARGET/AGENTS.md"
    if [[ ! -e "$DEST_AGENTS" ]]; then
        cp "$TEMPLATE_PATH" "$DEST_AGENTS"
        echo "Created $DEST_AGENTS"
    else
        echo "Skipped AGENTS.md (already exists)"
    fi
fi
