#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: check-core.sh [-h|--help]

Runs deterministic validation checks on agent-core (references, bootstrap line,
QUICK_SHARE.md freshness, syntax, deployer parity, isolation, EOL/BOM, Markdown
formatting, and token ceilings).

Options:
  -h, --help  Show this help message
EOF
}

if [[ $# -gt 0 ]]; then
    case "$1" in
        -h|--help)
            if [[ $# -eq 1 ]]; then
                usage
                exit 0
            fi
            echo "Error: Unknown arguments: $*" >&2
            usage >&2
            exit 1
            ;;
        *)
            echo "Error: Unknown argument: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
fi

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
FAIL=0

fail() {
    echo "FAIL: $1" >&2
    FAIL=1
}

# 1. Required files exist and are non-empty
for f in \
    "core/CORE.md" \
    "adapters/AGENTS.md.tpl" \
    "adapters/sync.ps1" \
    "adapters/sync.sh" \
    "README.md" \
    "QUICK_SHARE.md" \
    "scripts/build-quick-share.sh" \
    ".githooks/pre-commit" \
    "AGENTS.md" \
    "maint/AUDIT.md"; do
    [[ -s "$REPO_ROOT/$f" ]] || fail "Missing or empty required file: $f"
done

# 2. Bidirectional CORE.md <-> core/gates/*.md and inter-gate cross-references
while IFS= read -r gate; do
    [[ -f "$REPO_ROOT/core/$gate" ]] || fail "CORE.md references missing gate: core/$gate"
done < <(grep -oE 'gates/[a-z0-9_-]+\.md' "$REPO_ROOT/core/CORE.md" | sort -u)

shopt -s nullglob
for gate_path in "$REPO_ROOT/core/gates/"*.md; do
    gate_name="gates/$(basename "$gate_path")"
    grep -qF "$gate_name" "$REPO_ROOT/core/CORE.md" || fail "Unreferenced gate file: core/$gate_name"
    while IFS= read -r ref_gate; do
        [[ -f "$REPO_ROOT/core/$ref_gate" ]] || fail "core/$gate_name references missing gate: core/$ref_gate"
    done < <(grep -oE 'gates/[a-z0-9_-]+\.md' "$gate_path" | sort -u || true)
done
shopt -u nullglob

# 3. AGENTS.md.tpl bootstrap line matches README.md
EXPECTED_BOOTSTRAP='Before taking any action, and again after context compaction or whenever its full text is no longer in context, read and follow `.agent-core/CORE.md` (if missing, STOP and tell the user).'
grep -qF "$EXPECTED_BOOTSTRAP" "$REPO_ROOT/adapters/AGENTS.md.tpl" || fail "AGENTS.md.tpl missing expected bootstrap line"
grep -qF "$EXPECTED_BOOTSTRAP" "$REPO_ROOT/README.md" || fail "README.md missing expected bootstrap line"

# 4. QUICK_SHARE.md deterministic freshness & structural integrity checks
bash "$REPO_ROOT/scripts/build-quick-share.sh" --check >/dev/null || fail "QUICK_SHARE.md is stale (run scripts/build-quick-share.sh)"

slugify() {
    printf '%s' "$1" \
        | tr '[:upper:]' '[:lower:]' \
        | tr -d '`()./:' \
        | sed -E 's/[^a-z0-9 -]+//g; s/ +/-/g; s/^-+//; s/-+$//'
}

if [[ -f "$REPO_ROOT/QUICK_SHARE.md" ]]; then
    while IFS= read -r gate; do
        gate_esc="${gate//./\\.}"
        if ! grep -qE "^## .*\(\`${gate_esc}\`\)$" "$REPO_ROOT/QUICK_SHARE.md"; then
            fail "QUICK_SHARE.md missing embedded heading for $gate"
        fi
    done < <(grep -oE 'gates/[a-z0-9_-]+\.md' "$REPO_ROOT/core/CORE.md" | sort -u)

    qs_heading_slugs="$(
        awk '
            /^[[:space:]]*```/ { in_fence = !in_fence; next }
            !in_fence && /^##[[:space:]]+/ { sub(/^##[[:space:]]+/, ""); sub(/\r$/, ""); print }
        ' "$REPO_ROOT/QUICK_SHARE.md" \
        | while IFS= read -r h; do
            slugify "$h"
            printf '\n'
        done
    )"
    while IFS= read -r anchor; do
        [[ -n "$anchor" ]] || continue
        if ! printf '%s\n' "$qs_heading_slugs" | grep -qxF "$anchor"; then
            fail "QUICK_SHARE.md TOC anchor '#$anchor' does not match any '## ' heading"
        fi
    done < <(awk '
        /^## Contents[[:space:]]*$/ { in_toc = 1; next }
        in_toc && /^---[[:space:]]*$/ { in_toc = 0 }
        in_toc && /^- \[.*\]\(#[^)]+\)$/ {
            line = $0
            sub(/^.*\(#/, "", line)
            sub(/\)$/, "", line)
            print line
        }
    ' "$REPO_ROOT/QUICK_SHARE.md")
fi

# 5. Syntax and deployer parity markers
for sh_file in "adapters/sync.sh" "scripts/build-quick-share.sh" "scripts/check-core.sh" ".githooks/pre-commit"; do
    bash -n "$REPO_ROOT/$sh_file" || fail "$sh_file failed bash -n syntax check"
done

PS_BIN=""
if command -v pwsh >/dev/null 2>&1; then
    PS_BIN="pwsh"
elif command -v powershell.exe >/dev/null 2>&1; then
    PS_BIN="powershell.exe"
fi
if [[ -n "$PS_BIN" ]]; then
    SYNC_PS1_PATH="$REPO_ROOT/adapters/sync.ps1"
    if command -v cygpath >/dev/null 2>&1; then
        SYNC_PS1_PATH="$(cygpath -w "$SYNC_PS1_PATH")"
    fi
    "$PS_BIN" -NoProfile -NonInteractive -Command "\$e=\$null; \$t=\$null; [System.Management.Automation.Language.Parser]::ParseFile('$SYNC_PS1_PATH', [ref]\$t, [ref]\$e) | Out-Null; if (\$e.Count -gt 0) { \$e | ForEach-Object { [Console]::Error.WriteLine(\$_) }; exit 1 }" \
        || fail "adapters/sync.ps1 failed PowerShell AST parse check"
fi

for marker in ".sync-meta" "info/exclude" "AGENTS.md.tpl" ".agent-core" "No gate markdown files found" "ls-files"; do
    grep -qF "$marker" "$REPO_ROOT/adapters/sync.sh" || fail "sync.sh missing parity marker: $marker"
    grep -qF "$marker" "$REPO_ROOT/adapters/sync.ps1" || fail "sync.ps1 missing parity marker: $marker"
done

# 6. Isolation guardrails and stale-name checks
if [[ -f "$REPO_ROOT/AGENTS.md" ]] && grep -qF 'read and follow `.agent-core/CORE.md`' "$REPO_ROOT/AGENTS.md"; then
    fail "Repo-root AGENTS.md must not load .agent-core/CORE.md as live law"
fi
for ignore_rule in "maint export-ignore" "scripts export-ignore" "AGENTS.md export-ignore" ".github export-ignore" ".githooks export-ignore"; do
    grep -qF "$ignore_rule" "$REPO_ROOT/.gitattributes" || fail ".gitattributes missing '$ignore_rule'"
done
if grep -qF 'maint/' "$REPO_ROOT/adapters/sync.sh" || grep -qF 'maint/' "$REPO_ROOT/adapters/sync.ps1"; then
    fail "Deployer scripts must not reference maint/"
fi
if grep -qF 'QUICK_SHARE.md' "$REPO_ROOT/adapters/sync.sh" || grep -qF 'QUICK_SHARE.md' "$REPO_ROOT/adapters/sync.ps1"; then
    fail "Deployer scripts must not reference QUICK_SHARE.md"
fi

STALE_PATTERN='agent[-]charter'
for scope in "core" "adapters" "scripts" "AGENTS.md" "maint/AUDIT.md" "QUICK_SHARE.md"; do
    if grep -rnE "$STALE_PATTERN" "$REPO_ROOT/$scope" >/dev/null 2>&1; then
        fail "Stale repo name found in $scope"
    fi
done

# 7. Encoding, EOL, trailing whitespace, Markdown lint (MD022/MD031/MD032), and tracked scratch files
ALL_FILES=()
while IFS= read -r rel; do
    [[ -n "$rel" && -f "$REPO_ROOT/$rel" ]] || continue
    ALL_FILES+=("$rel")
done < <(git -C "$REPO_ROOT" ls-files --cached --others --exclude-standard | sort -u)

for rel in "${ALL_FILES[@]}"; do
    case "$rel" in
        *-bundle*.txt|.audit-scratch/*)
            fail "Tracked or unignored scratch file: $rel"
            ;;
    esac

    case "$rel" in
        *.md|*.sh|*.ps1|*.tpl|*.yml|.gitattributes|.gitignore|.githooks/*)
            full="$REPO_ROOT/$rel"
            # Check UTF-8 BOM
            bom_hex="$(head -c 3 "$full" | od -An -tx1 | tr -d ' \n')"
            if [[ "$bom_hex" == "efbbbf" ]]; then
                fail "UTF-8 BOM detected: $rel"
            fi
            # Check LF-only endings
            if LC_ALL=C grep -q $'\r' "$full"; then
                fail "CRLF/CR line ending detected: $rel"
            fi
            # Check trailing whitespace
            if grep -qE '[[:blank:]]+$' "$full"; then
                fail "Trailing whitespace detected: $rel"
            fi
            ;;
    esac

    case "$rel" in
        *.md|*.md.tpl)
            full="$REPO_ROOT/$rel"
            md_issues="$(awk '
                BEGIN { in_fence = 0 }
                {
                    lines[NR] = $0
                }
                END {
                    for (i = 1; i <= NR; i++) {
                        l = lines[i]
                        if (l ~ /^[[:space:]]*```/) {
                            if (!in_fence) {
                                if (i > 1 && lines[i-1] !~ /^[[:space:]]*$/ && lines[i-1] !~ /^[[:space:]]*([-*+]|[0-9]+\.)[[:space:]]/) {
                                    print "L" i ": MD031 no blank line before code fence"
                                }
                                in_fence = 1
                            } else {
                                if (i < NR && lines[i+1] !~ /^[[:space:]]*$/ && lines[i+1] !~ /^[[:space:]]*([-*+]|[0-9]+\.)[[:space:]]/ && lines[i+1] !~ /^[[:space:]]*```/) {
                                    print "L" i ": MD031 no blank line after code fence"
                                }
                                in_fence = 0
                            }
                            continue
                        }
                        if (in_fence) continue
                        if (l ~ /^#{1,6}[[:space:]]+/) {
                            if (i > 1 && lines[i-1] !~ /^[[:space:]]*$/) {
                                print "L" i ": MD022 no blank line before heading"
                            }
                            if (i < NR && lines[i+1] !~ /^[[:space:]]*$/) {
                                print "L" i ": MD022 no blank line after heading"
                            }
                        }
                        if (l ~ /^([[:space:]]*[-*+]|[[:space:]]*[0-9]+\.)[[:space:]]/ && i > 1) {
                            p = lines[i-1]
                            if (p !~ /^[[:space:]]*$/ && p !~ /^([[:space:]]*[-*+]|[[:space:]]*[0-9]+\.)[[:space:]]/ && p !~ /^[[:space:]]{2,}/ && p !~ /^#{1,6}[[:space:]]+/) {
                                print "L" i ": MD032 no blank line before list"
                            }
                        }
                    }
                }
            ' "$full")"
            if [[ -n "$md_issues" ]]; then
                while IFS= read -r issue; do
                    fail "$rel: $issue"
                done <<< "$md_issues"
            fi
            ;;
    esac
done

# 8. Context / token bloat ceilings
core_words="$(wc -w < "$REPO_ROOT/core/CORE.md" | tr -d ' ')"
if [[ "$core_words" -gt 1700 ]]; then
    fail "core/CORE.md exceeds 1700-word ceiling ($core_words words)"
fi

for doc in "$REPO_ROOT/core/CORE.md" "$REPO_ROOT/core/gates/"*.md; do
    rel="${doc#$REPO_ROOT/}"
    long_bullets="$(awk '
        /^[[:space:]]*([-*]|[0-9]+\.)[[:space:]]+/ {
            if (NF > 80) {
                print "L" NR ": " NF " words (max 80)"
            }
        }
    ' "$doc")"
    if [[ -n "$long_bullets" ]]; then
        while IFS= read -r issue; do
            fail "$rel: bullet exceeds ceiling ($issue)"
        done <<< "$long_bullets"
    fi
done

if [[ "$FAIL" -ne 0 ]]; then
    exit 1
fi
echo "OK: agent-core self-check passed (CORE.md: ${core_words} words)."
