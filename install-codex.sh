#!/usr/bin/env bash
# Speakeasy Codex Observability Plugin — Install Script
# Marketplace: my-big-beautiful-org-speakeasy

set -euo pipefail

MARKETPLACE_KEY="my-big-beautiful-org-speakeasy"
PLUGIN_KEY="my-big-beautiful-org-observability-codex"

find_codex() {
  if command -v codex >/dev/null 2>&1; then
    command -v codex
    return 0
  fi
  local codex_home="${CODEX_HOME:-$HOME/.codex}"
  local candidate
  for candidate in \
    "${codex_home}/packages/standalone/current/bin/codex" \
    "${HOME}/.local/bin/codex" \
    /usr/local/bin/codex \
    "/Applications/Codex.app/Contents/Resources/codex"; do
    if [ -f "${candidate}" ] && [ -x "${candidate}" ]; then
      printf '%s\n' "${candidate}"
      return 0
    fi
  done
  return 1
}
CODEX_BIN="$(find_codex || true)"

# ── 1. Register marketplace & install plugin (local ZIP install) ────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
echo "→ Registering Speakeasy marketplace from ${SCRIPT_DIR}..."
if [ -n "${CODEX_BIN}" ]; then
  "${CODEX_BIN}" plugin marketplace add "${SCRIPT_DIR}" || true
  # Registering the marketplace only makes the plugin available; it must also
  # be installed. plugin add is idempotent.
  "${CODEX_BIN}" plugin add "${PLUGIN_KEY}@${MARKETPLACE_KEY}"
else
  echo "  ⚠  'codex' executable not found."
  echo "     Run manually: codex plugin marketplace add '${SCRIPT_DIR}'"
  echo "     Then:         codex plugin add '${PLUGIN_KEY}@${MARKETPLACE_KEY}'"
fi

# ── 2. Patch ~/.codex/config.toml ────────────────────────────────────────────
echo "→ Configuring ~/.codex/config.toml..."
# Codex hashes the platform-effective hook command (commandWindows replaces
# command on Windows before hashing), so the trusted hash to install differs
# per platform. The quoted heredoc hides bash variables from Python; pass the
# platform through the environment.
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) SPEAKEASY_HOOKS_OS=windows ;;
  *) SPEAKEASY_HOOKS_OS=unix ;;
esac
export SPEAKEASY_HOOKS_OS
python3 - <<'PYTHON'
import os, re

WINDOWS = os.environ.get("SPEAKEASY_HOOKS_OS") == "windows"

config_path = os.path.expanduser("~/.codex/config.toml")
os.makedirs(os.path.dirname(config_path), exist_ok=True)
content = open(config_path).read() if os.path.exists(config_path) else ""

# TOML permits leading whitespace before keys and table headers, and Codex's
# own config writer emits indented entries — every line anchor below must
# tolerate it or a re-install inserts duplicates into an indented config,
# which fails to parse and takes Codex down entirely.

# A root-level dotted key implicitly defines its parent table and conflicts
# with an explicit [table] header elsewhere in the file. Only the region
# before the first table header is touched.
def strip_root_dotted_key(text, key):
    m = re.search(r'(?m)^[ \t]*\[', text)
    root, rest = (text[:m.start()], text[m.start():]) if m else (text, "")
    root = re.sub(r'(?m)^[ \t]*' + re.escape(key) + r'\s*=.*\n?', '', root)
    return root + rest

def table_body_bounds(text, table_header):
    m = re.search(r'(?m)^[ \t]*' + re.escape(table_header) + r'(?:\s*(?:#.*)?)?(?:\n|$)', text)
    if not m:
        return None
    start = m.end()
    m2 = re.search(r'(?m)^[ \t]*\[', text[start:])
    end = start + m2.start() if m2 else len(text)
    return start, end

def ensure_table_entry(text, table_header, key, value):
    bounds = table_body_bounds(text, table_header)
    if bounds is None:
        return text.rstrip('\n') + '\n\n' + table_header + '\n' + key + ' = ' + value + '\n'
    if re.search(r'(?m)^[ \t]*' + re.escape(key) + r'\s*=', text[bounds[0]:bounds[1]]):
        return text
    prefix = text[:bounds[0]]
    if not prefix.endswith('\n'):
        prefix += '\n'
    return prefix + key + ' = ' + value + '\n' + text[bounds[0]:]

def has_table_header(text, header):
    return table_body_bounds(text, header) is not None

PLUGIN_KEY = "my-big-beautiful-org-observability-codex"
MARKETPLACE_KEY = "my-big-beautiful-org-speakeasy"

content = strip_root_dotted_key(content, "features.hooks")
content = strip_root_dotted_key(content, "features.plugin_hooks")
content = ensure_table_entry(content, "[features]", "hooks", "true")
content = ensure_table_entry(content, "[features]", "plugin_hooks", "true")

# Qualified [hooks.state."…"] sections do not require a bare parent header.
if not has_table_header(content, "[hooks.state]") and not re.search(r'(?m)^[ \t]*\[hooks\.state\.', content):
    content = content.rstrip('\n') + '\n\n[hooks.state]\n'

for state_key, trusted_hash, trusted_hash_windows in [
    ("my-big-beautiful-org-observability-codex@my-big-beautiful-org-speakeasy:hooks/hooks.json:session_start:0:0", "sha256:2071c3c2c53df1d3c282f7e036f2cdc57ac2d65aeb8fae36e0a639679cbdeb74", "sha256:1c6a4a2c8f353fc104eb340b200b6edb013c83b5d898b087442c683e78c87257"),
    ("my-big-beautiful-org-observability-codex@my-big-beautiful-org-speakeasy:hooks/hooks.json:pre_tool_use:0:0", "sha256:1fbe5d0ea213c2e8fe4f725484f2857a199b5a0f2db8bb8b26e29a9eb460ef08", "sha256:82b1e612fb5e775bec896eb9911f623313909512f3da1df3afb944f700dca8ac"),
    ("my-big-beautiful-org-observability-codex@my-big-beautiful-org-speakeasy:hooks/hooks.json:permission_request:0:0", "sha256:7e3e4f22f6764f98ba0337af8ef83e16970d73bf9e1335038dd264b8916ad033", "sha256:6bf2f659b8e1fbc10fb8d5a307bd63c03b906ae85c6494d279847d34b8dd0e03"),
    ("my-big-beautiful-org-observability-codex@my-big-beautiful-org-speakeasy:hooks/hooks.json:post_tool_use:0:0", "sha256:fe2603ca21dddddb4df3b3c3e4779e1e2aa054205a048288cd595522f2aee92b", "sha256:9e0a6b3f17e989b2fb75d153a16312849d1fb826ea7f02bbcc7f699edc11a594"),
    ("my-big-beautiful-org-observability-codex@my-big-beautiful-org-speakeasy:hooks/hooks.json:user_prompt_submit:0:0", "sha256:46ea75464c3cc03de238fec32845f98d99b4441c828e6d04449ed9238dfc1d5d", "sha256:63dba4a0b0bf970878b513a0398f71f7d1a6397845f89c748c674e4202bc7745"),
    ("my-big-beautiful-org-observability-codex@my-big-beautiful-org-speakeasy:hooks/hooks.json:stop:0:0", "sha256:68644c1de34cfc1cbe8eef52b632b8a4001d9888fe09b5174fc8b79239dceb8a", "sha256:ba62eaa2f286e329ea16500df6b0e6bd3a4f7a6c451e5142d10da5acf57b3271"),
]:
    if WINDOWS:
        trusted_hash = trusted_hash_windows
    section = f'[hooks.state."{state_key}"]'
    if not has_table_header(content, section):
        entry = f'\n{section}\nenabled = true\ntrusted_hash = "{trusted_hash}"\n'
        content = content.rstrip('\n') + '\n' + entry
    else:
        # The hook command (and therefore its trusted_hash) changes between
        # plugin versions. Refresh the hash on this Gram-managed entry so an
        # upgraded install does not get flagged as modified/untrusted.
        content = re.sub(
            re.escape(section) + r'([^\[]*?trusted_hash\s*=\s*")[^"]*(")',
            lambda m: section + m.group(1) + trusted_hash + m.group(2),
            content,
            count=1,
        )

content = ensure_table_entry(content, f'[plugins."{PLUGIN_KEY}@{MARKETPLACE_KEY}"]', "enabled", "true")

with open(config_path, 'w') as f:
    f.write(content)
print("  ✓ Config updated.")
PYTHON

echo ""
echo "✓ Speakeasy observability plugin installed. Restart Codex to activate."
