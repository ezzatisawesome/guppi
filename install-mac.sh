#!/usr/bin/env bash
# ============================================================================
# Guppi installer for macOS (Apple Silicon): hub + rack + the guppi command,
# for THIS user: no sudo, nothing system-wide, nothing that starts at login.
#
#   curl -fsSL https://github.com/ezzatisawesome/guppi/releases/latest/download/install-mac.sh | bash
#
# Options (after `bash -s --` when piped):
#   --network      let other computers open the dashboard (Guppi has no login there)
#   --local-only   back to this Mac only (the default)
#   --uninstall [--purge]
#
# Installs into ~/Library/Guppi (with a private PostgreSQL on 127.0.0.1:55432);
# rig settings stay in ~/.guppi. Every download is checksum-verified.
# GUPPI_REF=<tag> picks a release. A failed upgrade puts the previous tree back.
# ============================================================================
# bash 3.2. No errtrace (set -E): a failure inside $(...) must not roll back.
set -euo pipefail

REPO="ezzatisawesome/guppi"
GUPPI_REF="${GUPPI_REF:-}"   # the release workflow pins this line to its own tag

HOME_DIR="${HOME%/}"   # no trailing slash: own_processes matches by this prefix
ROOT="$HOME_DIR/Library/Guppi"
BIN="$ROOT/bin"
ETC="$ROOT/etc"
DATA="$ROOT/data"
PGDIST="$ROOT/pgsql"
PGDATA="$DATA/pg"
PGSOCK="$DATA/pgsock"
RACK_HOME="$HOME_DIR/.guppi"
PG_PORT=55432   # off 5432, so a Postgres already on this Mac is left alone

UV_VERSION=0.13.7
NATS_VERSION=v2.15.2
POSTGREST_VERSION=v16.5
PG_VERSION=18.6.1
UV_ASSET=uv-aarch64-apple-darwin
UV_SHA256=81b811b57e4624df7ed3aac148e0359100d9962f3d9dce00aec533dc2e086731
NATS_ASSET=nats-server-$NATS_VERSION-darwin-arm64
NATS_SHA256=cbd2219d01502c38733485ac684269da585ee479fa3b1377264beecdefdf9e9d
PGRST_ASSET=postgrest-$POSTGREST_VERSION-macos-aarch64.tar.xz
PGRST_SHA256=d8095cb439de0a3151036df542139e7afca5cebb109ce7f1bae52b3a97e9846a
PG_ASSET=postgresql-$PG_VERSION-aarch64-apple-darwin
PG_SHA256=89e91cc80650a43d22c018b95ca356a0c9e15838a1182fed2880bfb5d7d9c9a6

PROFILE_BEGIN="# >>> guppi >>>"
PROFILE_END="# <<< guppi <<<"

MOVED=0     # 1 once the last good tree is in src.prev
PREV_REF=""
TMP=""
HUB_PID=""
PG_OURS=0   # 1 only while a database THIS run started may be up

step() { echo ""; echo "── $* ──"; }
note() { echo "   $*"; }
warn() { echo "!  $*" >&2; }
fail() { echo "" >&2; echo "✗ $*" >&2; exit 1; }   # on_exit cleans up and rolls back

pg_stop() {
  if [ -x "$PGDIST/bin/pg_ctl" ] && [ -f "$PGDATA/postmaster.pid" ]; then
    "$PGDIST/bin/pg_ctl" -D "$PGDATA" -m fast -w stop >/dev/null 2>&1 || true
  fi
}

# Put the last good release back after a failed upgrade, unless a bench was
# started from it meanwhile (deleting a running rack's folder breaks it).
rollback() {
  [ "$MOVED" = 1 ] && [ -d "$ROOT/src.prev" ] || return 1
  if [ -n "$(own_processes || true)" ]; then
    echo "   Guppi was started while installing, so nothing was put back: stop it, then re-run the installer." >&2
    return 1
  fi
  rm -rf "${ROOT:?}/src" "${ROOT:?}/ui"
  mv "$ROOT/src.prev" "$ROOT/src"
  if [ -d "$ROOT/ui.prev" ]; then mv "$ROOT/ui.prev" "$ROOT/ui"; fi
  MOVED=0
  echo "   The previous version (${PREV_REF:-the last install}) is back, so guppi still works." >&2
}

# SIGTERM, as Ctrl-C: never kill -9, or (no parent-death signal) its servers keep their ports.
stop_check_hub() {
  if [ -n "$HUB_PID" ] && kill -0 "$HUB_PID" 2>/dev/null; then
    kill -TERM "$HUB_PID" 2>/dev/null || true
    for _ in $(seq 1 120); do kill -0 "$HUB_PID" 2>/dev/null || break; sleep 0.5; done
    if kill -0 "$HUB_PID" 2>/dev/null; then warn "the check's hub (pid $HUB_PID) didn't stop within 60 s; stop it before guppi up."; fi
  fi
  HUB_PID=""
  if [ "$PG_OURS" = 1 ]; then pg_stop; fi
  PG_OURS=0
}

FAILED_LINE=""
on_exit() {
  local rc=$?
  stop_check_hub
  if [ "$rc" -ne 0 ] && [ "$MODE" = install ] && [ -n "$TMP" ]; then
    if [ -n "$FAILED_LINE" ]; then echo "✗ Install failed at line $FAILED_LINE (see the message above)." >&2; fi
    rollback || true
    echo "  Re-running the installer is safe: it picks up where it left off." >&2
  fi
  if [ -n "$TMP" ]; then rm -rf "$TMP"; fi
  return "$rc"
}

MODE=install
trap 'FAILED_LINE=$LINENO' ERR
trap on_exit EXIT

PURGE=0
NET=""
for arg in "$@"; do
  case "$arg" in
    --uninstall) MODE=uninstall ;;
    --purge) PURGE=1 ;;
    --network) NET=network ;;
    --local-only) NET=local ;;
    -h|--help) sed -n '3,15s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "✗ Unknown option: $arg (see --help)" >&2; exit 2 ;;
  esac
done
if [ "${GUPPI_PURGE_DATA:-0}" = 1 ]; then PURGE=1; fi

[ "$(uname -s)" = Darwin ] || { echo "✗ install-mac.sh is for macOS; on Linux use install.sh, on Windows install.ps1." >&2; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "✗ Run it WITHOUT sudo: everything installs for your user." >&2; exit 1; }

fetch() { curl -fsSL --retry 3 --retry-delay 2 --connect-timeout 15 --speed-limit 1024 --speed-time 30 "$@"; }
release_url() { echo "https://github.com/$REPO/releases/download/$GUPPI_REF/$1"; }
sha256_of() { shasum -a 256 "$1" | cut -d' ' -f1; }
verify() {  # file, expected sha256, what
  local got
  got=$(sha256_of "$1")
  [ "$got" = "$2" ] || fail "$3 failed its checksum (got $got, expected $2). Re-run the installer; if it happens again, report it."
}
check_sum() {  # file, published name, sums file: fails CLOSED
  local want
  [ -s "$3" ] || fail "No SHA256SUMS to verify $2 against: refusing to install unverified code."
  want=$(awk -v n="$2" '$2 == n || $2 == "*" n { print $1; exit }' "$3")
  [ -n "$want" ] || fail "$2 isn't listed in SHA256SUMS: refusing to install unverified code."
  verify "$1" "$want" "$2"
}
get_tool() {  # name, url, sha256, tar flags: download, verify, unpack into $TMP/<name>
  fetch -o "$TMP/$1.tar" "$2" || fail "Couldn't download $1"
  verify "$TMP/$1.tar" "$3" "$1"
  mkdir -p "$TMP/$1" && tar "$4" "$TMP/$1.tar" -C "$TMP/$1"
}
secret() { od -An -N24 -tx1 /dev/urandom | tr -d ' \n'; }   # od, not `tr | head`: pipefail
port_owner() { { lsof -nP -iTCP:"$1" -sTCP:LISTEN 2>/dev/null || true; } | awk 'NR == 2 { print $1 " (pid " $2 ")" }'; }

# This install's running programs (command under ~/Library/Guppi, or a rack
# holding its identity lock), leaving out this script and whoever ran it.
own_processes() {
  {
    ps -axo pid=,command= | awk -v r="$ROOT/" -v me="$$" -v p1="$PPID" -v p2="${GUPPI_UNINSTALL_PARENT:-0}" '
      { pid = $1; $1 = ""; sub(/^ +/, "") }
      index($0, r) == 1 && pid != me && pid != p1 && pid != p2 { print "pid " pid ": " substr($0, 1, 90) }'
    local lock="$RACK_HOME/identity.json.lock" pid
    if [ -f "$lock" ]; then
      for pid in $( { lsof -t "$lock" 2>/dev/null || true; } ); do
        case " $$ $PPID ${GUPPI_UNINSTALL_PARENT:-0} " in *" $pid "*) continue ;; esac
        echo "pid $pid: a rack (it holds ~/.guppi/identity.json.lock)"
      done
    fi
  } | awk '!seen[$2]++'
}
refuse_while_running() {
  local running
  running=$(own_processes || true)
  [ -n "$running" ] || return 0
  echo "$running" | sed 's/^/   /' >&2
  echo "✗ Guppi is running (above): stop it (Ctrl-C where guppi up runs), then $1." >&2
  exit 1
}

remove_path_block() {
  local f tmp
  for f in "$HOME/.zprofile" "$HOME/.bash_profile"; do
    [ -f "$f" ] && grep -qF "$PROFILE_BEGIN" "$f" || continue
    tmp=$(mktemp)
    awk -v b="$PROFILE_BEGIN" -v e="$PROFILE_END" '$0 == b { skip = 1; next } $0 == e { skip = 0; next } !skip' "$f" >"$tmp"
    cat "$tmp" >"$f"; rm -f "$tmp"   # in place: keeps permissions and symlinks
    note "removed Guppi from PATH in ${f/#$HOME/~}"
  done
}
add_path_block() {
  local f files="$HOME/.zprofile"
  if [ -f "$HOME/.bash_profile" ] || [ "${SHELL:-}" = /bin/bash ]; then files="$files $HOME/.bash_profile"; fi
  for f in $files; do
    if [ -f "$f" ] && grep -qF "$PROFILE_BEGIN" "$f"; then continue; fi
    printf '\n%s\nexport PATH="%s:$PATH"\n%s\n' "$PROFILE_BEGIN" "$BIN" "$PROFILE_END" >>"$f"
    note "added $BIN to PATH in ${f/#$HOME/~}"
  done
}

# ── Uninstall ───────────────────────────────────────────────────────────────
if [ "$MODE" = uninstall ]; then
  refuse_while_running "run the uninstall again"
  remove_path_block
  [ -d "$ROOT" ] || { echo "Nothing to uninstall: $ROOT doesn't exist."; exit 0; }
  pg_stop   # one an interrupted hub left running
  if [ "$PURGE" = 1 ]; then
    rm -rf "${ROOT:?}"
    echo "Removed $ROOT: Guppi's programs, the database and the bench's data."
  else
    rm -rf "${ROOT:?}"/{src,src.prev,ui,ui.prev,bin,python,cache,pgsql}
    rm -f "$ETC"/{hub.env,nats.conf,postgrest.conf,version,install-mac.sh}
    echo "Removed Guppi's programs. Kept the database and data ($DATA) and its password file ($ETC/db.secret)."
    echo "  To delete those too: GUPPI_PURGE_DATA=1 guppi uninstall"
  fi
  if [ -d "$RACK_HOME" ]; then echo "Kept: the rig settings ($RACK_HOME)."; fi
  exit 0
fi

# ── Preflight ───────────────────────────────────────────────────────────────
echo "Guppi for macOS"
# Some of the rack's and the CLI's wheels have no Intel-Mac builds.
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" != 1 ]; then
  fail "Guppi for macOS needs a Mac with Apple Silicon (M1 or later); this one is Intel.
  Run the bench on a Raspberry Pi, a Linux box or a Windows PC, and use just the guppi command here:
  curl -fsSL https://github.com/$REPO/releases/latest/download/install.sh | bash -s -- cli"
fi
refuse_while_running "re-run the installer"
busy=""
for pair in "8000:the hub" "4222:NATS" "9222:NATS for browsers" "3010:PostgREST" "$PG_PORT:PostgreSQL"; do
  owner=$(port_owner "${pair%%:*}")
  if [ -n "$owner" ]; then busy="$busy
   port ${pair%%:*} (${pair#*:}) is in use by $owner"; fi
done
[ -z "$busy" ] || fail "Another program has ports the hub needs:$busy
  Stop it, then re-run the installer."

mkdir -p "$BIN" "$ETC" "$DATA/artifacts" "$RACK_HOME"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/guppi-mac.XXXXXX")

# ── 1. The release ──────────────────────────────────────────────────────────
step "1/7 Guppi release"
if [ -z "$GUPPI_REF" ]; then   # the tag releases/latest redirects to (no API rate limit)
  url=$(curl -fsSL --connect-timeout 15 -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest" 2>/dev/null || true)
  case "$url" in */tag/v*) GUPPI_REF="${url##*/}" ;; esac
fi
[ -n "$GUPPI_REF" ] || fail "Couldn't find Guppi's latest release (offline?). Re-run when online, or set GUPPI_REF=<tag>."
note "release $GUPPI_REF"
SUMS="$TMP/SHA256SUMS"
fetch -o "$SUMS" "$(release_url SHA256SUMS)" 2>/dev/null || rm -f "$SUMS"   # missing: check_sum refuses
for asset in guppi-src.tar.gz guppi-ui-local.tar.gz install-mac.sh; do
  fetch -o "$TMP/$asset" "$(release_url "$asset")" || fail "Couldn't download $asset from release $GUPPI_REF."
  check_sum "$TMP/$asset" "$asset" "$SUMS"
done

# Again: a bench started during the downloads would run from the tree we move.
refuse_while_running "re-run the installer"
if [ -d "$ROOT/src" ]; then
  # Only a finished install (etc/version is written last) is worth rolling back to.
  if [ -f "$ETC/version" ]; then PREV_REF=$(cat "$ETC/version"); note "upgrading from $PREV_REF"; fi
  if [ -d "$ROOT/src.prev" ]; then
    note "recovering from an interrupted update: keeping the last good tree"
    rm -rf "${ROOT:?}/src" "${ROOT:?}/ui"
    MOVED=1
  elif [ -f "$ETC/version" ]; then
    mv "$ROOT/src" "$ROOT/src.prev"
    if [ -d "$ROOT/ui" ]; then mv "$ROOT/ui" "$ROOT/ui.prev"; fi
    MOVED=1
  else
    rm -rf "${ROOT:?}/src" "${ROOT:?}/ui"
  fi
fi
mkdir -p "$ROOT/src" "$ROOT/ui"
tar -xzf "$TMP/guppi-src.tar.gz" -C "$ROOT/src" --strip-components=1
tar -xzf "$TMP/guppi-ui-local.tar.gz" -C "$ROOT/ui"
AGENT="$ROOT/src/packages/agent"
CLI="$ROOT/src/packages/cli"
RACK="$ROOT/src/packages/rack"
for d in "$AGENT" "$CLI" "$RACK"; do
  [ -d "$d" ] || fail "Release $GUPPI_REF has no ${d#"$ROOT"/src/}."
done

# ── 2. Tools ────────────────────────────────────────────────────────────────
step "2/7 uv, nats-server, PostgREST"
get_tool uv "https://github.com/astral-sh/uv/releases/download/$UV_VERSION/$UV_ASSET.tar.gz" "$UV_SHA256" -xzf
install -m 0755 "$TMP/uv/$UV_ASSET/uv" "$BIN/uv"
get_tool nats "https://github.com/nats-io/nats-server/releases/download/$NATS_VERSION/$NATS_ASSET.tar.gz" "$NATS_SHA256" -xzf
install -m 0755 "$TMP/nats/$NATS_ASSET/nats-server" "$BIN/nats-server"
# PostgREST publishes no checksums: the hash is GitHub's for this asset. Bump both together.
get_tool postgrest "https://github.com/PostgREST/postgrest/releases/download/$POSTGREST_VERSION/$PGRST_ASSET" "$PGRST_SHA256" -xJf
install -m 0755 "$TMP/postgrest/postgrest" "$BIN/postgrest"
"$BIN/uv" --version >/dev/null 2>&1 || fail "uv doesn't run on this Mac."
"$BIN/nats-server" --version >/dev/null 2>&1 || fail "nats-server doesn't run on this Mac."

# ── 3. PostgreSQL ───────────────────────────────────────────────────────────
step "3/7 PostgreSQL"
# A cluster belongs to one Postgres major: an existing install keeps its binaries.
if [ ! -x "$PGDIST/bin/postgres" ]; then
  get_tool pg "https://github.com/theseus-rs/postgresql-binaries/releases/download/$PG_VERSION/$PG_ASSET.tar.gz" "$PG_SHA256" -xzf
  rm -rf "$PGDIST"
  mv "$TMP/pg/$PG_ASSET" "$PGDIST"
fi
"$PGDIST/bin/postgres" --version >/dev/null 2>&1 || fail "PostgreSQL doesn't run on this Mac: try $PGDIST/bin/postgres --version."
# PostgREST's macOS build wants Homebrew's libpq; the private one stands in
# (as the hub starts it: GUPPI_POSTGREST_LIBS).
DYLD_FALLBACK_LIBRARY_PATH="$PGDIST/lib:$HOME/lib:/usr/local/lib:/usr/lib" "$BIN/postgrest" --version >/dev/null 2>&1 \
  || fail "PostgREST can't start. See why: DYLD_FALLBACK_LIBRARY_PATH=$PGDIST/lib $BIN/postgrest --version"

SECRET_FILE="$ETC/db.secret"   # the database's three passwords, kept across upgrades
if [ ! -s "$SECRET_FILE" ]; then
  (umask 077; { echo "postgres=$(secret)"; echo "guppi=$(secret)"; echo "authenticator=$(secret)"; } >"$SECRET_FILE")
fi
chmod 600 "$SECRET_FILE"
pw() { sed -n "s/^$1=//p" "$SECRET_FILE"; }
PW_POSTGRES=$(pw postgres); PW_GUPPI=$(pw guppi); PW_AUTH=$(pw authenticator)
[ -n "$PW_POSTGRES" ] && [ -n "$PW_GUPPI" ] && [ -n "$PW_AUTH" ] || fail "$SECRET_FILE is damaged (a password is missing)."

if [ ! -f "$PGDATA/PG_VERSION" ]; then
  (umask 077; printf '%s' "$PW_POSTGRES" >"$TMP/pw")
  "$PGDIST/bin/initdb" -D "$PGDATA" -U postgres --pwfile="$TMP/pw" -E UTF8 --no-locale \
      --auth=scram-sha-256 >"$TMP/initdb.log" 2>&1 \
    || { cat "$TMP/initdb.log" >&2; fail "Creating the database cluster failed (above)."; }
  printf "\nlisten_addresses = '127.0.0.1'\nport = %s\nunix_socket_directories = '%s'\n" \
    "$PG_PORT" "$PGSOCK" >>"$PGDATA/postgresql.conf"
fi
mkdir -p "$PGSOCK" && chmod 700 "$PGSOCK"

# ── 4. Python environments ──────────────────────────────────────────────────
step "4/7 Python environments (the first run downloads Python)"
# Only a uv-managed Python in the bench's folder; trust the keychain's roots
# (a network that inspects TLS).
export UV_PYTHON=3.12 UV_PYTHON_PREFERENCE=only-managed UV_SYSTEM_CERTS=1
export UV_PYTHON_INSTALL_DIR="$ROOT/python" UV_CACHE_DIR="$ROOT/cache/uv"
sync_venv() {  # package, import check
  local dir="$ROOT/src/packages/$1"
  if ! (cd "$dir" && "$BIN/uv" sync --frozen --no-dev -q); then
    note "uv sync failed in $1: clearing its venv and retrying once"
    rm -rf "$dir/.venv"
    (cd "$dir" && "$BIN/uv" sync --frozen --no-dev -q) || fail "Building the $1 Python environment failed (above)."
  fi
  "$dir/.venv/bin/python" -c "$2" || fail "The $1 environment doesn't import ($2)."
}
sync_venv agent "import fastapi, uvicorn, asyncpg"
sync_venv cli "import guppi_cli.hub"
sync_venv rack "import pyvisa, serial, usb.core, libusb_package"
"$RACK/.venv/bin/python" -c "import libusb_package, sys; sys.exit(0 if libusb_package.get_libusb1_backend() else 1)" \
  || warn "the rack's bundled libusb didn't load: USB instruments won't be found (serial and LAN still work)."

# ── 5. Database ─────────────────────────────────────────────────────────────
step "5/7 Database"
export PGPASSWORD="$PW_POSTGRES"
"$PGDIST/bin/pg_ctl" -D "$PGDATA" -l "$DATA/pg-install.log" -w -s start \
  || fail "PostgreSQL didn't start (its log: $DATA/pg-install.log)."
PG_OURS=1
PSQL=("$PGDIST/bin/psql" -h 127.0.0.1 -p "$PG_PORT" -U postgres -v ON_ERROR_STOP=1 -qAt)
if [ "$("${PSQL[@]}" -d postgres -c "SELECT 1 FROM pg_database WHERE datname='guppi'")" != 1 ]; then
  "${PSQL[@]}" -d postgres -c "CREATE ROLE guppi LOGIN PASSWORD '$PW_GUPPI'" >/dev/null
  "${PSQL[@]}" -d postgres -c "CREATE DATABASE guppi OWNER guppi" >/dev/null
fi
PGOPTIONS='-c client_min_messages=warning' "${PSQL[@]}" -d guppi \
  -f "$AGENT/infrastructure/schema/core.sql" -f "$AGENT/infrastructure/schema/local.sql" >/dev/null \
  || fail "Applying the database schema failed (above)."
"${PSQL[@]}" -d guppi >/dev/null <<EOF || fail "Granting the hub its tables failed (above)."
ALTER DATABASE guppi SET synchronous_commit = off;
GRANT ALL ON SCHEMA public TO guppi;
GRANT ALL ON ALL TABLES IN SCHEMA public TO guppi;
ALTER ROLE guppi PASSWORD '$PW_GUPPI';
ALTER ROLE guppi_authenticator PASSWORD '$PW_AUTH';
EOF
"$PGDIST/bin/pg_ctl" -D "$PGDATA" -m fast -w -s stop >/dev/null || true
PG_OURS=0
unset PGPASSWORD

# ── 6. Configuration and commands ───────────────────────────────────────────
step "6/7 Configuration and commands"
# This Mac only unless --network (the dashboard has no login, NATS is
# anonymous); a re-run with neither option keeps the last choice.
HUB_HOST=127.0.0.1
if [ "$NET" = network ] || { [ -z "$NET" ] && grep -qs '^GUPPI_HUB_HOST="0.0.0.0"' "$ETC/hub.env"; }; then HUB_HOST=0.0.0.0; fi

cat >"$ETC/nats.conf" <<EOF
host: $HUB_HOST
port: 4222
websocket { host: $HUB_HOST, port: 9222, no_tls: true }
jetstream { store_dir: ".nats-data" }
EOF

(umask 077
cat >"$ETC/hub.env" <<EOF
GUPPI_BACKEND="local"
DATABASE_URL="postgresql://guppi:$PW_GUPPI@127.0.0.1:$PG_PORT/guppi"
GUPPI_DATA_DIR="$DATA"
GUPPI_UI_DIR="$ROOT/ui"
GUPPI_HUB_HOST="$HUB_HOST"
NATS_URL="nats://127.0.0.1:4222"
GUPPI_NATS_SERVER="$BIN/nats-server"
GUPPI_NATS_CONF="$ETC/nats.conf"
GUPPI_POSTGREST="$BIN/postgrest"
GUPPI_POSTGREST_CONF="$ETC/postgrest.conf"
GUPPI_POSTGREST_LIBS="$PGDIST/lib"
GUPPI_AGENT_DIR="$AGENT"
GUPPI_AGENT_PYTHON="$AGENT/.venv/bin/python"
GUPPI_PG_BIN="$PGDIST/bin"
GUPPI_PG_DATA="$PGDATA"
GUPPI_PG_PORT="$PG_PORT"
EOF
cat >"$ETC/postgrest.conf" <<EOF
db-uri = "postgres://guppi_authenticator:$PW_AUTH@127.0.0.1:$PG_PORT/guppi"
db-schemas = "public"
db-anon-role = "web_anon"
server-host = "$HUB_HOST"
server-port = 3010
db-max-rows = 10000
db-pool = 8
db-pool-acquisition-timeout = 10
EOF
)

# Seeded once, never overwritten: instruments are added from the dashboard.
if [ ! -f "$RACK_HOME/rig_config.yml" ] && [ -f "$RACK/rig_config.yml" ]; then
  cp "$RACK/rig_config.yml" "$RACK_HOME/rig_config.yml"
fi

# The shims only point at guppi: how a service starts is written once, in
# guppi_cli/host/install.py bench_service.
ln -sfn "$CLI/.venv/bin/guppi" "$BIN/guppi"
for svc in guppi-hub guppi-rack; do
  printf '#!/bin/sh\nexec "$(dirname "$0")/guppi" _service %s "$@"\n' "$svc" >"$BIN/$svc"
  chmod 0755 "$BIN/$svc"
done
"$BIN/guppi" --help >/dev/null 2>&1 || fail "$BIN/guppi was installed but doesn't run."
cp "$TMP/install-mac.sh" "$ETC/install-mac.sh"   # `guppi uninstall` runs it, even offline
add_path_block

# ── 7. Check it starts ──────────────────────────────────────────────────────
step "7/7 Starting the hub once to check it answers"
refuse_while_running "re-run the installer"   # a bench started meanwhile owns these ports
if [ "$HUB_HOST" = 0.0.0.0 ]; then
  note "macOS may ask whether python, nats-server and postgrest may accept incoming connections: Allow."
fi
# A script's background job starts with SIGINT ignored, which its servers
# would inherit: put it back, as a terminal's guppi up has it.
"$CLI/.venv/bin/python" -c 'import runpy, signal, sys
signal.signal(signal.SIGINT, signal.SIG_DFL)
sys.argv = ["guppi_cli.hub", sys.argv[1]]
runpy.run_module("guppi_cli.hub", run_name="__main__")' "$ETC/hub.env" >"$TMP/hub.log" 2>&1 &
HUB_PID=$!
ok=0
for _ in $(seq 1 90); do
  kill -0 "$HUB_PID" 2>/dev/null || break
  health=$(curl -fsS -m 2 http://127.0.0.1:8000/health 2>/dev/null || true)
  # The database is ours to stop only once OUR hub answers.
  case "$health" in *'"postgres":"ok"'*) ok=1; PG_OURS=1; break ;; esac
  sleep 1
done
why=""
[ "$ok" = 1 ] || why="The hub didn't answer on :8000 within 90 s."
[ -n "$why" ] || curl -fsS -m 5 -o /dev/null http://127.0.0.1:3010/ 2>/dev/null || why="The hub answered, but PostgREST (:3010) didn't."
stop_check_hub
if [ -n "$why" ]; then tail -25 "$TMP/hub.log" >&2 || true; fail "$why Its log is above."; fi
rm -rf "${ROOT:?}/src.prev" "${ROOT:?}/ui.prev"
MOVED=0
echo "$GUPPI_REF" >"$ETC/version"

echo ""
echo "✓ Guppi $GUPPI_REF is installed in ~/Library/Guppi."
echo "  Start it (Ctrl-C stops it): ~/Library/Guppi/bin/guppi up   (plain 'guppi up' in new windows)"
echo "  then open http://localhost:8000. Update: guppi update. Remove: guppi uninstall."
