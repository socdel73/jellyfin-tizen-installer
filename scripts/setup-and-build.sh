#!/usr/bin/env bash

set -Eeuo pipefail

readonly SCRIPT_NAME="${0##*/}"
readonly JELLYFIN_WEB_REPOSITORY="https://github.com/jellyfin/jellyfin-web.git"
readonly JELLYFIN_TIZEN_REPOSITORY="https://github.com/jellyfin/jellyfin-tizen.git"
readonly SCRIPT_DIR="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly REPOSITORY_ROOT="$(cd -P -- "$SCRIPT_DIR/.." && pwd)"

BUILD_WORKSPACE=""
JELLYFIN_WEB_DIR=""
JELLYFIN_TIZEN_DIR=""
TIZEN_CLI=""
SDB_CLI=""
PACKAGE_FILE=""
PACKAGE_BASENAME=""
PACKAGE_OUTPUT_DIR=""
PACKAGE_VERIFIED=0
WORKSPACE_LOCK_DIR=""
WORKSPACE_LOCK_ACQUIRED=0
INSTALL_PERMIT_AVAILABLE=0

JELLYFIN_WEB_BRANCH=""
TIZEN_PROFILE_NAME=""
TV_ADDRESS=""
TV_TARGET_NAME=""
TIZEN_STUDIO_PATH=""

log() {
    printf '\n[%s] %s\n' "$1" "$2"
}

die() {
    printf '\nERROR: %s\n' "$1" >&2
    exit 1
}

cleanup() {
    if [[ "${PACKAGE_VERIFIED:-0}" -eq 0 && -n "${PACKAGE_OUTPUT_DIR:-}" && \
        -d "$PACKAGE_OUTPUT_DIR" && ! -L "$PACKAGE_OUTPUT_DIR" && \
        -n "${BUILD_WORKSPACE:-}" ]] && \
        path_is_within "$PACKAGE_OUTPUT_DIR" "$BUILD_WORKSPACE"; then
        rm -rf -- "$PACKAGE_OUTPUT_DIR" >/dev/null 2>&1 || true
    fi
    if [[ "${WORKSPACE_LOCK_ACQUIRED:-0}" -eq 1 && \
        -n "${WORKSPACE_LOCK_DIR:-}" && -d "$WORKSPACE_LOCK_DIR" ]]; then
        rmdir -- "$WORKSPACE_LOCK_DIR" >/dev/null 2>&1 || true
    fi
}

preserve_exit_status() {
    local exit_code=$?
    trap - EXIT
    cleanup
    exit "$exit_code"
}

on_error() {
    local exit_code=$?
    local line_number=${1:-unknown}
    printf '\nERROR: A critical step failed near line %s (exit code %s).\n' \
        "$line_number" "$exit_code" >&2
    exit "$exit_code"
}

trap preserve_exit_status EXIT
trap 'on_error "$LINENO"' ERR

require_command() {
    command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"
}

prompt_required() {
    local variable_name=$1
    local prompt_text=$2
    local value=""

    while [[ -z "$value" ]]; do
        IFS= read -r -p "$prompt_text: " value
        [[ -n "$value" ]] || printf 'A value is required.\n' >&2
    done

    printf -v "$variable_name" '%s' "$value"
}

reject_unsafe_argument() {
    local variable_name=$1
    local value=$2

    [[ -n "$value" ]] || die "$variable_name must not be empty."
    [[ "$value" != -* ]] || die "$variable_name must not start with a hyphen."
    (LC_ALL=C; [[ "$value" != *[[:cntrl:]]* ]]) || \
        die "$variable_name must not contain control characters."
}

normalize_tizen_studio_path() {
    if [[ "$TIZEN_STUDIO_PATH" == "~/"* ]]; then
        TIZEN_STUDIO_PATH="$HOME/${TIZEN_STUDIO_PATH#\~/}"
    fi

    while [[ "$TIZEN_STUDIO_PATH" != "/" && "$TIZEN_STUDIO_PATH" == */ ]]; do
        TIZEN_STUDIO_PATH=${TIZEN_STUDIO_PATH%/}
    done
}

collect_configuration() {
    log "Configuration" "Enter the required build and target values."
    printf 'Certificate passwords are handled directly by Tizen CLI and are never read by this script.\n'

    prompt_required JELLYFIN_WEB_BRANCH "Jellyfin Web branch"
    prompt_required TIZEN_PROFILE_NAME "Tizen certificate profile name"
    prompt_required TV_ADDRESS "TV address"
    prompt_required TV_TARGET_NAME "TV target name (as shown by sdb devices)"
    prompt_required TIZEN_STUDIO_PATH "Tizen Studio installation path"

    normalize_tizen_studio_path
}

validate_configuration() {
    log "Validation" "Validating configuration values."

    reject_unsafe_argument "JELLYFIN_WEB_BRANCH" "$JELLYFIN_WEB_BRANCH"
    reject_unsafe_argument "TIZEN_PROFILE_NAME" "$TIZEN_PROFILE_NAME"
    reject_unsafe_argument "TV_ADDRESS" "$TV_ADDRESS"
    reject_unsafe_argument "TV_TARGET_NAME" "$TV_TARGET_NAME"
    reject_unsafe_argument "TIZEN_STUDIO_PATH" "$TIZEN_STUDIO_PATH"

    git check-ref-format --branch "$JELLYFIN_WEB_BRANCH" >/dev/null 2>&1 || \
        die "JELLYFIN_WEB_BRANCH is not a valid Git branch name."

    [[ "$TV_ADDRESS" =~ ^[A-Za-z0-9][A-Za-z0-9._:%-]*$ ]] || \
        die "TV_ADDRESS must be a safe, whitespace-free SDB address token."
    [[ "$TV_TARGET_NAME" =~ ^[A-Za-z0-9][A-Za-z0-9._:-]*$ ]] || \
        die "TV_TARGET_NAME contains unsupported characters."
    [[ "$TIZEN_PROFILE_NAME" != *"/"* ]] || \
        die "TIZEN_PROFILE_NAME must be a profile name, not a path."
    [[ "$TIZEN_STUDIO_PATH" == /* ]] || \
        die "TIZEN_STUDIO_PATH must be an absolute path (or begin with ~/)."
    [[ -d "$TIZEN_STUDIO_PATH" ]] || \
        die "TIZEN_STUDIO_PATH is not an existing directory."
}

find_executable() {
    local variable_name=$1
    local executable_label=$2
    shift 2
    local candidate=""

    for candidate in "$@"; do
        if [[ -f "$candidate" && -x "$candidate" ]]; then
            printf -v "$variable_name" '%s' "$candidate"
            return 0
        fi
    done

    die "Could not find executable $executable_label under TIZEN_STUDIO_PATH."
}

check_node_version() {
    local node_version=""
    local node_major=""

    node_version=$(node --version)
    node_major=${node_version#v}
    node_major=${node_major%%.*}

    [[ "$node_major" =~ ^[0-9]+$ ]] || die "Could not parse Node.js version: $node_version"
    (( node_major >= 20 )) || die "Node.js 20 or newer is required; found $node_version."
}

check_temporary_npm_version() {
    local npm_version=""
    local npm_major=""

    npm_version=$(npx --yes npm@10 --version)
    npm_major=${npm_version%%.*}

    [[ "$npm_major" == "10" ]] || \
        die "Temporary npm resolution did not provide npm 10; found $npm_version."
    printf 'Temporary npm version: %s\n' "$npm_version"
}

check_dependencies() {
    log "Dependencies" "Checking Git, Node.js, npx, unzip, Tizen CLI, and SDB."

    require_command git
    require_command node
    require_command npx
    require_command unzip
    require_command mktemp
    require_command awk
    require_command find
    require_command grep
    require_command dirname
    require_command rmdir
    require_command rm

    check_node_version
    check_temporary_npm_version

    find_executable TIZEN_CLI "tizen" \
        "$TIZEN_STUDIO_PATH/tools/ide/bin/tizen" \
        "$TIZEN_STUDIO_PATH/tools/ide/bin/tizen.sh"
    find_executable SDB_CLI "sdb" \
        "$TIZEN_STUDIO_PATH/tools/sdb"

    git --version
    node --version
    npx --version
    "$TIZEN_CLI" version
    "$SDB_CLI" version

    if "$TIZEN_CLI" install-permit --help >/dev/null 2>&1; then
        INSTALL_PERMIT_AVAILABLE=1
    else
        INSTALL_PERMIT_AVAILABLE=0
        printf 'Warning: this Tizen CLI does not expose install-permit; Device Manager permission will be required before installation.\n' >&2
    fi
}

physical_directory() {
    (
        cd -P -- "$1"
        pwd
    )
}

path_is_within() {
    local candidate=$1
    local parent=$2

    [[ "$candidate" == "$parent" || "$candidate" == "$parent/"* ]]
}

resolve_future_directory() {
    local candidate=$1
    local existing=$candidate
    local suffix=""
    local component=""
    local existing_physical=""

    while [[ ! -e "$existing" ]]; do
        component=${existing##*/}
        suffix="/$component$suffix"
        existing=${existing%/*}
        [[ -n "$existing" ]] || existing="/"
    done

    [[ -d "$existing" ]] || die "An ancestor of the build workspace is not a directory."
    existing_physical=$(physical_directory "$existing")
    printf '%s%s\n' "$existing_physical" "$suffix"
}

prepare_workspace() {
    local cache_root=""
    local prospective_workspace=""

    if [[ -n "${XDG_CACHE_HOME:-}" ]]; then
        [[ "$XDG_CACHE_HOME" == /* ]] || \
            die "XDG_CACHE_HOME must be absolute when it is set."
        case "/$XDG_CACHE_HOME/" in
            */../*|*/./*)
                die "XDG_CACHE_HOME must not contain dot path components."
                ;;
        esac
        cache_root=$XDG_CACHE_HOME
    else
        cache_root="$HOME/.cache"
    fi

    BUILD_WORKSPACE="$cache_root/jellyfin-tizen-installer"
    JELLYFIN_WEB_DIR="$BUILD_WORKSPACE/jellyfin-web"
    JELLYFIN_TIZEN_DIR="$BUILD_WORKSPACE/jellyfin-tizen"

    prospective_workspace=$(resolve_future_directory "$BUILD_WORKSPACE")
    path_is_within "$prospective_workspace" "$REPOSITORY_ROOT" && \
        die "The persistent build workspace must not be inside this repository."

    mkdir -p -- "$BUILD_WORKSPACE"
    [[ -d "$BUILD_WORKSPACE" && -w "$BUILD_WORKSPACE" ]] || \
        die "Build workspace is not writable."

    BUILD_WORKSPACE=$(physical_directory "$BUILD_WORKSPACE")
    path_is_within "$BUILD_WORKSPACE" "$REPOSITORY_ROOT" && \
        die "The persistent build workspace must not be inside this repository."

    JELLYFIN_WEB_DIR="$BUILD_WORKSPACE/jellyfin-web"
    JELLYFIN_TIZEN_DIR="$BUILD_WORKSPACE/jellyfin-tizen"

    [[ ! -L "$JELLYFIN_WEB_DIR" ]] || die "The jellyfin-web checkout path must not be a symlink."
    [[ ! -L "$JELLYFIN_TIZEN_DIR" ]] || die "The jellyfin-tizen checkout path must not be a symlink."

    WORKSPACE_LOCK_DIR="$BUILD_WORKSPACE/.setup-and-build.lock"
    if ! mkdir -- "$WORKSPACE_LOCK_DIR" 2>/dev/null; then
        die "Another setup-and-build process may be using this workspace. Remove the lock only after confirming that no other process is active."
    fi
    WORKSPACE_LOCK_ACQUIRED=1

    log "Workspace" "Using a persistent local build workspace outside the repository."
}

canonical_repository_name() {
    local repository_url=$1

    repository_url=${repository_url#https://github.com/}
    repository_url=${repository_url#ssh://git@github.com/}
    repository_url=${repository_url#git@github.com:}
    repository_url=${repository_url%.git}
    printf '%s\n' "$repository_url"
}

verify_repository_origin() {
    local repository_dir=$1
    local expected_url=$2
    local actual_url=""
    local expected_name=""
    local actual_name=""

    actual_url=$(git -C "$repository_dir" remote get-url origin 2>/dev/null) || \
        die "Existing checkout has no origin remote: $repository_dir"
    expected_name=$(canonical_repository_name "$expected_url")
    actual_name=$(canonical_repository_name "$actual_url")

    [[ "$actual_name" == "$expected_name" ]] || \
        die "Existing checkout origin is not the expected official Jellyfin repository."
}

require_clean_checkout() {
    local repository_dir=$1
    local status_output=""

    status_output=$(git -C "$repository_dir" status --porcelain --untracked-files=all)
    [[ -z "$status_output" ]] || \
        die "Existing checkout contains local changes or untracked files: $repository_dir"
}

reject_local_checkout_influences() {
    local repository_dir=$1
    local hook=""
    local local_override=""

    [[ ! -L "$repository_dir/.git" ]] || \
        die "The checkout Git directory must not be a symlink: $repository_dir"
    [[ -z "$(git -C "$repository_dir" replace -l)" ]] || \
        die "Git replacement refs are not allowed in the persistent checkout."
    if git -C "$repository_dir" config --local --get core.hooksPath >/dev/null 2>&1; then
        die "A local core.hooksPath override is not allowed in the persistent checkout."
    fi

    if [[ -d "$repository_dir/.git/hooks" ]]; then
        for hook in "$repository_dir/.git/hooks/"*; do
            [[ -e "$hook" ]] || continue
            [[ "$hook" != *.sample ]] || continue
            [[ ! -x "$hook" ]] || \
                die "Executable local Git hooks are not allowed in the persistent checkout."
        done
    fi

    local_override=$(find "$repository_dir" -maxdepth 1 \( -type f -o -type l \) \
        \( -name '.npmrc' -o -name '.env' -o -name '.env.*' \) -print -quit)
    if [[ -n "$local_override" ]] && \
        ! git -C "$repository_dir" ls-files --error-unmatch -- \
            "${local_override#$repository_dir/}" >/dev/null 2>&1; then
        die "Untracked or ignored npm/environment override files are not allowed in the persistent checkout."
    fi
}

detect_remote_default_branch() {
    local repository_url=$1
    local default_branch=""

    default_branch=$(git ls-remote --symref "$repository_url" HEAD | awk '
        $1 == "ref:" && $2 ~ /^refs\/heads\// {
            sub(/^refs\/heads\//, "", $2)
            print $2
        }
    ')
    [[ -n "$default_branch" ]] || \
        die "Could not determine the current remote default branch."
    git check-ref-format --branch "$default_branch" >/dev/null 2>&1 || \
        die "The remote default branch name is invalid."
    printf '%s\n' "$default_branch"
}

clone_or_update_repository() {
    local label=$1
    local repository_url=$2
    local repository_dir=$3
    local branch=$4
    local local_commit=""
    local remote_commit=""

    log "Source" "Preparing the official $label repository."

    if [[ ! -e "$repository_dir" ]]; then
        git clone --branch "$branch" --single-branch \
            "$repository_url" "$repository_dir"
    else
        [[ ! -L "$repository_dir" && -d "$repository_dir/.git" ]] || \
            die "The $label workspace path is not a regular Git checkout."
        verify_repository_origin "$repository_dir" "$repository_url"
        require_clean_checkout "$repository_dir"
        reject_local_checkout_influences "$repository_dir"

        git -C "$repository_dir" fetch --prune origin \
            "+refs/heads/$branch:refs/remotes/origin/$branch"
        git -C "$repository_dir" show-ref --verify --quiet \
            "refs/remotes/origin/$branch" || \
            die "Requested $label branch does not exist on origin."

        if git -C "$repository_dir" show-ref --verify --quiet \
            "refs/heads/$branch"; then
            git -C "$repository_dir" merge-base --is-ancestor \
                "refs/heads/$branch" "refs/remotes/origin/$branch" || \
                die "Local $label branch contains commits not present on origin."
            git -C "$repository_dir" switch "$branch"
        else
            git -C "$repository_dir" switch --track "origin/$branch"
        fi

        git -C "$repository_dir" merge --ff-only "origin/$branch"
    fi

    reject_local_checkout_influences "$repository_dir"
    require_clean_checkout "$repository_dir"
    local_commit=$(git -C "$repository_dir" rev-parse "refs/heads/$branch")
    remote_commit=$(git -C "$repository_dir" rev-parse "refs/remotes/origin/$branch")
    [[ "$local_commit" == "$remote_commit" ]] || \
        die "The checked-out $label commit does not exactly match origin/$branch."
}

clone_or_update_jellyfin_web() {
    clone_or_update_repository \
        "jellyfin-web" "$JELLYFIN_WEB_REPOSITORY" \
        "$JELLYFIN_WEB_DIR" "$JELLYFIN_WEB_BRANCH"
}

clone_or_update_jellyfin_tizen() {
    local default_branch=""

    default_branch=$(detect_remote_default_branch "$JELLYFIN_TIZEN_REPOSITORY")
    clone_or_update_repository \
        "jellyfin-tizen" "$JELLYFIN_TIZEN_REPOSITORY" \
        "$JELLYFIN_TIZEN_DIR" "$default_branch"
}

remove_generated_directory() {
    local repository_dir=$1
    local relative_path=$2
    local repository_physical=""
    local target_path=""

    repository_physical=$(physical_directory "$repository_dir")
    path_is_within "$repository_physical" "$BUILD_WORKSPACE" || \
        die "Refusing to remove generated data outside the managed workspace."
    target_path="$repository_physical/$relative_path"

    case "$relative_path" in
        node_modules|dist|www|.buildResult)
            ;;
        *)
            die "Refusing to remove an unapproved generated path."
            ;;
    esac

    [[ ! -L "$target_path" ]] || \
        die "Refusing to remove a generated path that is a symlink: $relative_path"
    if [[ -e "$target_path" ]]; then
        [[ -d "$target_path" ]] || \
            die "Expected generated path to be a directory: $relative_path"
        rm -rf -- "$target_path"
    fi
}

build_jellyfin_web() {
    log "Build 1/3" "Installing jellyfin-web dependencies with temporary npm 10."
    remove_generated_directory "$JELLYFIN_WEB_DIR" node_modules
    remove_generated_directory "$JELLYFIN_WEB_DIR" dist
    (
        cd "$JELLYFIN_WEB_DIR"
        npx --yes npm@10 ci --no-audit
    )

    log "Build 1/3" "Building the Jellyfin Web production bundle with temporary npm 10."
    (
        cd "$JELLYFIN_WEB_DIR"
        USE_SYSTEM_FONTS=1 npx --yes npm@10 run build:production
    )

    [[ -d "$JELLYFIN_WEB_DIR/dist" ]] || \
        die "jellyfin-web build completed without creating dist/."
    find "$JELLYFIN_WEB_DIR/dist" -mindepth 1 -print -quit | grep -q . || \
        die "jellyfin-web dist/ is empty."
}

prepare_jellyfin_tizen() {
    log "Build 2/3" "Generating jellyfin-tizen/www with temporary npm 10."
    remove_generated_directory "$JELLYFIN_TIZEN_DIR" node_modules
    remove_generated_directory "$JELLYFIN_TIZEN_DIR" www
    (
        cd "$JELLYFIN_TIZEN_DIR"
        JELLYFIN_WEB_DIR="$JELLYFIN_WEB_DIR/dist" \
            npx --yes npm@10 ci --no-audit
    )

    [[ -d "$JELLYFIN_TIZEN_DIR/www" ]] || \
        die "jellyfin-tizen preparation completed without creating www/."
    find "$JELLYFIN_TIZEN_DIR/www" -mindepth 1 -print -quit | grep -q . || \
        die "jellyfin-tizen www/ is empty."
}

build_tizen_project() {
    log "Build 3/3" "Compiling the Tizen Web project."
    remove_generated_directory "$JELLYFIN_TIZEN_DIR" .buildResult
    (
        cd "$JELLYFIN_TIZEN_DIR"
        "$TIZEN_CLI" build-web \
            -e ".*" \
            -e gulpfile.babel.js \
            -e README.md \
            -e "node_modules/*" \
            -e "package*.json" \
            -e "yarn.lock"
    )

    [[ -d "$JELLYFIN_TIZEN_DIR/.buildResult" ]] || \
        die "Tizen build completed without creating .buildResult/."
    [[ -f "$JELLYFIN_TIZEN_DIR/.buildResult/config.xml" ]] || \
        die "Tizen build output does not contain config.xml."
}

package_and_sign() {
    local package_output_root=""

    log "Package" "Generating and signing the WGT package."
    printf 'If required, Tizen CLI will request the certificate password directly.\n'

    package_output_root="$BUILD_WORKSPACE/packages"
    [[ ! -L "$package_output_root" ]] || \
        die "The package output root must not be a symlink."
    mkdir -p -- "$package_output_root"
    package_output_root=$(physical_directory "$package_output_root")
    path_is_within "$package_output_root" "$BUILD_WORKSPACE" || \
        die "The package output root must remain inside the managed workspace."
    PACKAGE_OUTPUT_DIR=$(mktemp -d "$package_output_root/run.XXXXXX")
    (
        cd "$JELLYFIN_TIZEN_DIR"
        "$TIZEN_CLI" package \
            -t wgt \
            -s "$TIZEN_PROFILE_NAME" \
            -o "$PACKAGE_OUTPUT_DIR" \
            -- .buildResult
    )

    set -- "$PACKAGE_OUTPUT_DIR"/*.wgt
    [[ "$#" -eq 1 && -f "$1" ]] || \
        die "Expected exactly one WGT package in the run-specific output directory."
    PACKAGE_FILE=$1
    PACKAGE_BASENAME=${PACKAGE_FILE##*/}
    [[ -s "$PACKAGE_FILE" ]] || die "Generated WGT package is empty."
}

verify_package() {
    log "Verification" "Checking the generated package and signatures."

    unzip -Z1 "$PACKAGE_FILE" | awk '
        $0 == "author-signature.xml" { author_signature=1 }
        $0 == "signature1.xml" { distributor_signature=1 }
        END { exit !(author_signature && distributor_signature) }
    ' || die "WGT package does not contain both required signature files."
    PACKAGE_VERIFIED=1
}

sdb_address_is_connected() {
    local devices_output=$1

    printf '%s\n' "$devices_output" | awk -v address="$TV_ADDRESS" '
        $2 == "device" && ($1 == address || index($1, address ":") == 1) {
            matches++
        }
        $2 == "device" { connected++ }
        END { exit !((matches == 1) || (matches == 0 && connected == 1)) }
    '
}

optionally_install_on_tv() {
    local answer=""
    local devices_output=""

    printf '\nInstall the generated package on the configured TV? [y/N]: '
    IFS= read -r answer

    case "$answer" in
        y|Y|yes|YES|Yes)
            ;;
        *)
            log "Installation" "Skipped by the user."
            return 0
            ;;
    esac

    [[ "$INSTALL_PERMIT_AVAILABLE" -eq 1 ]] || \
        die "This Tizen CLI does not provide install-permit. Permit application installation in Tizen Studio Device Manager, then run the script again."

    log "Installation" "Connecting to the configured TV with SDB."
    "$SDB_CLI" connect "$TV_ADDRESS"
    devices_output=$("$SDB_CLI" devices)

    sdb_address_is_connected "$devices_output" || \
        die "The configured SDB address is not listed exactly once with state 'device'."

    log "Installation" "Requesting permission to install developer applications."
    if ! "$TIZEN_CLI" install-permit -t "$TV_TARGET_NAME"; then
        die "Install permission failed. Use Tizen Studio Device Manager to permit application installation, then run the script again."
    fi

    log "Installation" "Installing the signed WGT package on the configured target."
    (
        cd "$PACKAGE_OUTPUT_DIR"
        "$TIZEN_CLI" install -n "$PACKAGE_BASENAME" -t "$TV_TARGET_NAME"
    )
}

print_summary() {
    local web_commit=""
    local tizen_commit=""

    web_commit=$(git -C "$JELLYFIN_WEB_DIR" rev-parse HEAD)
    tizen_commit=$(git -C "$JELLYFIN_TIZEN_DIR" rev-parse HEAD)

    log "Complete" "Build workflow finished successfully."
    printf 'jellyfin-web commit:   %s\n' "$web_commit"
    printf 'jellyfin-tizen commit: %s\n' "$tizen_commit"
    printf 'Package:                %s\n' "$PACKAGE_FILE"
    printf 'Manual validation on the physical TV is still required.\n'
}

main() {
    [[ -t 0 && -t 1 ]] || die "$SCRIPT_NAME must be run from an interactive terminal."

    printf 'WARNING: Git, npm, Tizen, and SDB output can contain environment-specific paths or device identifiers. Review terminal output before sharing it; this script does not create persistent logs.\n'

    collect_configuration
    validate_configuration
    check_dependencies
    prepare_workspace
    clone_or_update_jellyfin_web
    clone_or_update_jellyfin_tizen
    build_jellyfin_web
    prepare_jellyfin_tizen
    build_tizen_project
    package_and_sign
    verify_package
    optionally_install_on_tv
    print_summary
}

main "$@"
