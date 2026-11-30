# Checks the claude-code flake input (sadjow/claude-code-nix) before it gets
# deployed. That repo's CI bumps the version and hashes hourly and auto-merges
# with no human review, and it takes the hashes from nix-prefetch-url, so a
# `flake update` would otherwise trust whatever it pushed. Two checks:
#
#  1. Every download in the claude-code derivation of each host that installs
#     it is an Anthropic release URL, and its pinned hash equals the checksum in
#     that release's manifest.json, whose GPG signature must come from the
#     key pinned below.
#  2. The input's .nix files are diffed against the revision locked in the
#     base commit (default HEAD). Changes beyond the version and hash lines
#     are printed and fail the check, because an installPhase can do
#     anything.
#
# Usage: verify-claude-code [--host NAME] [BASE_REV]  (run from the repo root)
#   --host NAME  check only that host's build, and skip with success if it
#                doesn't install claude-code (`make update` passes this one)

# Anthropic Claude Code Release Signing <security@anthropic.com>, as
# published at https://code.claude.com/docs/en/setup ("Binary integrity and
# code signing"). Verified on 2026-11-30 against the 2.1.332 manifest.
fingerprint=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
key_url=https://downloads.claude.ai/keys/claude-code.asc
releases=https://downloads.claude.ai/claude-code-releases
# The CDN's origin bucket, which package.nix lists as the fallback.
bucket=https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases

host=
if [[ ${1-} == --host ]]; then
  host=${2:?--host needs a name}
  shift 2
fi
base=${1:-HEAD}
input=claude-code

fail() {
  printf '\033[31mFAIL\033[0m %s\n' "$*" >&2
  exit 1
}
ok() { printf '\033[32mok\033[0m   %s\n' "$*"; }

[[ -f flake.lock ]] || fail "run this from the repo root (no flake.lock here)"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GNUPGHOME="$work/gnupg"
mkdir -m700 "$GNUPGHOME"

# Store path of a locked input, given its flake.lock node as JSON. The
# narHash in the lock makes this offline when the source is already cached.
fetch_locked() {
  printf '%s' "$1" >"$work/locked.json"
  nix eval --raw --impure --expr \
    "(builtins.fetchTree (builtins.fromJSON (builtins.readFile \"$work/locked.json\"))).outPath"
}

# --- 1. Downloads vs. Anthropic's signed manifest -------------------------

curl -fsSL "$key_url" -o "$work/key.asc" || fail "cannot download $key_url"
gpg --quiet --import "$work/key.asc" 2>/dev/null

# Downloads and verifies a release's manifest once, to
# $work/<version>/manifest.json. Not for $(...): fail must exit this shell.
manifest() {
  local version=$1 dir="$work/$1"
  if [[ ! -f $dir/manifest.json ]]; then
    mkdir -p "$dir"
    curl -fsSL "$releases/$version/manifest.json" -o "$dir/manifest.json" \
      || fail "cannot download the $version manifest"
    curl -fsSL "$releases/$version/manifest.json.sig" -o "$dir/manifest.json.sig" \
      || fail "cannot download the $version manifest signature"
    # VALIDSIG's last field is the primary key's fingerprint; gpg only
    # prints it for a good signature.
    gpg --status-fd 1 --verify "$dir/manifest.json.sig" "$dir/manifest.json" 2>/dev/null \
      | awk -v f="$fingerprint" '$2 == "VALIDSIG" && $NF == f { ok = 1 } END { exit !ok }' \
      || fail "the $version manifest is not signed by $fingerprint"
    [[ $(jq -r .version "$dir/manifest.json") == "$version" ]] \
      || fail "the $version manifest names a different version"
    ok "manifest $version: signature by $fingerprint"
  fi
}

# Every host's claude-code derivation, or null where the host doesn't install
# it (system-wide or through home-manager). The overlay is on all hosts, but
# only the ones that install it build it.
# shellcheck disable=SC2016 # the ${...} below is Nix, not shell
users=$(nix eval --json .#nixosConfigurations --apply '
  cs: let
    installs = c: let
      hm = builtins.attrValues (c.config.home-manager.users or {});
      pkgs = c.config.environment.systemPackages ++ builtins.concatMap (u: u.home.packages) hm;
    in builtins.any (p: (p.pname or "") == "claude-code") pkgs;
  in builtins.mapAttrs (_: c: if installs c then c.pkgs.claude-code.drvPath else null) cs')

if [[ -n $host ]]; then
  jq -e --arg h "$host" 'has($h)' <<<"$users" >/dev/null \
    || fail "no nixosConfigurations.$host in this flake"
  if jq -e --arg h "$host" '.[$h] == null' <<<"$users" >/dev/null; then
    printf 'skip %s does not install claude-code\n' "$host"
    exit 0
  fi
  users=$(jq -c --arg h "$host" '{($h): .[$h]}' <<<"$users")
fi
users=$(jq -c 'with_entries(select(.value != null))' <<<"$users")
printf 'note checking %s\n' "$(jq -r 'keys | join(", ")' <<<"$users")"
# One per distinct build; in practice one per system.
mapfile -t drvs < <(jq -r '[.[]] | unique[]' <<<"$users")
if ((${#drvs[@]} == 0)); then
  printf 'skip no host installs claude-code\n'
  exit 0
fi

for drv in "${drvs[@]}"; do
  show=$(nix derivation show "$drv")
  version=$(jq -r '.derivations[].env.version' <<<"$show")
  system=$(jq -r '.derivations[].system' <<<"$show")
  mapfile -t inputs < <(jq -r '.derivations[].inputs.drvs | keys[] | "/nix/store/" + .' <<<"$show")

  # The fixed-output inputs are the downloads; the rest are nixpkgs builds.
  fods=$(nix derivation show "${inputs[@]}" | jq -c '
    .derivations | to_entries[] | select(.value.outputs.out.hash != null)
    | { name: .key,
        hash: .value.outputs.out.hash,
        urls: (.value.structuredAttrs.urls // ((.value.env.urls // .value.env.url // "") | split(" "))) }')
  [[ -n $fods ]] || fail "$system: claude-code $version downloads nothing; the package changed shape"

  while read -r fod; do
    name=$(jq -r .name <<<"$fod")
    hex=$(nix hash convert --hash-algo sha256 --to base16 "$(jq -r .hash <<<"$fod")")
    [[ $(jq '.urls | length' <<<"$fod") -gt 0 ]] || fail "$system: $name has no URLs"
    platform=
    while read -r url; do
      case $url in
        "$releases/$version/"*/claude | "$bucket/$version/"*/claude) ;;
        *) fail "$system: $name fetches $url, which is not an Anthropic $version release" ;;
      esac
      p=${url%/claude}
      p=${p##*/}
      [[ -z $platform || $platform == "$p" ]] || fail "$system: $name mixes platforms $platform and $p"
      platform=$p
    done < <(jq -r '.urls[]' <<<"$fod")

    manifest "$version"
    want=$(jq -r --arg p "$platform" '.platforms[$p].checksum // empty' "$work/$version/manifest.json")
    [[ -n $want ]] || fail "$system: the $version manifest has no $platform build"
    [[ $hex == "$want" ]] || fail "$system: $name ($platform) is pinned to $hex, the manifest says $want"
    ok "$system: claude-code $version, $platform binary matches the signed manifest"
  done <<<"$fods"
done

# --- 2. Packaging changes since the base commit ---------------------------

new_node=$(jq -c --arg i "$input" '.nodes[$i].locked' flake.lock)
old_node=$(git show "$base:flake.lock" 2>/dev/null | jq -c --arg i "$input" '.nodes[$i].locked // empty' || true)
new_rev=$(jq -r '.rev // .narHash' <<<"$new_node")

if [[ -z $old_node ]]; then
  printf 'note no %s input in %s:flake.lock, skipping the packaging diff\n' "$input" "$base"
  exit 0
fi
old_rev=$(jq -r '.rev // .narHash' <<<"$old_node")
if [[ $old_rev == "$new_rev" ]]; then
  ok "packaging: $input still at ${new_rev:0:8}, same as $base"
  exit 0
fi

# Only the .nix files are evaluated; CI workflows, scripts and docs in that
# repo never reach the build.
nix_tree() {
  (cd "$1" && find . -name '*.nix' -type f -exec install -Dm644 {} "$2/{}" \;)
}
nix_tree "$(fetch_locked "$old_node")" "$work/old"
nix_tree "$(fetch_locked "$new_node")" "$work/new"

compare="https://github.com/$(jq -r '.owner + "/" + .repo' <<<"$new_node")/compare/$old_rev...$new_rev"
# A routine bump only touches the version and the per-platform hash lines.
if diff -ruN \
  -I '^ *version = "[^"]*";$' \
  -I '^ *"[a-z0-9-]*" = "[0-9a-z]\{52\}";$' \
  "$work/old" "$work/new" >/dev/null; then
  ok "packaging: ${old_rev:0:8} -> ${new_rev:0:8} only bumps the version and hashes"
  exit 0
fi

(cd "$work" && diff -ruN old new) || true
printf '\n%s\n' "$compare"
fail "packaging: ${old_rev:0:8} -> ${new_rev:0:8} changes more than the version and hashes; review the diff above, then deploy by hand if it is fine"
