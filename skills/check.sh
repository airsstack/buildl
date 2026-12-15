#!/bin/sh
# Checks the AI skills under skills/: the Agent Skills format, the marketplace paths,
# the Lua tests, every lua block, the installer.
# Runs from anywhere; the work happens at the repository root.
cd "$(dirname "$0")/.." || exit 1

set -e
cargo build -p buildl-cli
BUILDL="${CARGO_TARGET_DIR:-$(pwd)/target}/debug/buildl"

if ! command -v airsl >/dev/null 2>&1; then
    echo "skills: airsl is not on PATH; install it with: cargo install --locked airsl-cli" >&2
    exit 1
fi
if ! command -v skills-ref >/dev/null 2>&1; then
    echo "skills: skills-ref is not on PATH; install it with:" >&2
    echo '  pip install "git+https://github.com/agentskills/agentskills@69ef37e9424c0a7ea9dd2293b559e43ec8176379#subdirectory=skills-ref"' >&2
    exit 1
fi
if ! command -v shellcheck >/dev/null 2>&1; then
    echo "skills: shellcheck is not on PATH; install it from https://www.shellcheck.net" >&2
    exit 1
fi

T="$(mktemp -d)"
W="$(mktemp -d)"
T2="$(mktemp -d)"
T3="$(mktemp -d)"
trap 'rm -rf "${T}" "${W}" "${T2}" "${T3}"' EXIT

for skill in skills/*/; do
    [ -f "${skill}SKILL.md" ] || continue
    skills-ref validate "${skill%/}"
done

# `claude plugin validate` does not check the skill paths the marketplace lists.
airsl run --allow-read . skills/tests/marketplace.lua

# The tests read fixtures/ relative to the folder they run from, and require the
# libraries they test as siblings.
cp -R skills/tests/. "${T}/"
for lib in skills/*/scripts/*.lua; do
    [ -f "${lib}" ] || continue
    if [ -e "${T}/$(basename "${lib}")" ]; then
        echo "skills: ${lib} has the name of another staged file" >&2
        exit 1
    fi
    cp "${lib}" "${T}/"
done
(cd "${T}" && airsl test --allow-read . .)

airsl run --allow-read skills --allow-read "${W}" --allow-write "${W}" skills/tests/snippets.lua "${W}"
for dir in "${W}"/*/; do
    [ -d "${dir}" ] || continue
    case "$(basename "${dir}")" in
        tests-fixtures-*)
            echo "skills: a test fixture's lua block was taken as skill content" >&2
            exit 1
            ;;
    esac
    if ! (cd "${dir}" && "${BUILDL}" check); then
        echo "skills: buildl check failed for $(basename "${dir}")" >&2
        exit 1
    fi
done

shellcheck skills/install.sh install/install.sh skills/check.sh plugins/check.sh examples/check-all.sh examples/check.sh
DRY="$(sh skills/install.sh --dry-run --dir "${T2}")"
if [ -n "$(ls -A "${T2}")" ]; then
    echo "skills: install.sh --dry-run wrote into ${T2}" >&2
    exit 1
fi
for name in buildl buildl-migrate; do
    if ! printf '%s\n' "${DRY}" | grep -E "^\+ cp -R .*skills/${name} " >/dev/null; then
        echo "skills: install.sh --dry-run prints no copy of skills/${name}" >&2
        exit 1
    fi
done
status=0
sh skills/install.sh >/dev/null 2>&1 || status=$?
if [ "${status}" -ne 2 ]; then
    echo "skills: install.sh with no option exited ${status}, not 2" >&2
    exit 1
fi

# The prebuilt routes: a copy of install.sh outside a clone, on a PATH that holds no cargo, buildl
# or airsl, only links to the tools the script uses. Nothing is downloaded: --dry-run only prints.
mkdir "${T3}/with-curl" "${T3}/no-curl"
for tool in sh curl tar cat sed rm dirname basename mkdir cp mktemp; do
    found="$(command -v "${tool}" || true)"
    case "${found}" in
        /*)
            ln -s "${found}" "${T3}/with-curl/${tool}"
            if [ "${tool}" != "curl" ]; then
                ln -s "${found}" "${T3}/no-curl/${tool}"
            fi
            ;;
        *)
            echo "skills: ${tool} is not on PATH as a program" >&2
            exit 1
            ;;
    esac
done
cp skills/install.sh "${T3}/install.sh"

status=0
PATH="${T3}/with-curl" sh "${T3}/install.sh" --dry-run --dir "${T3}/dest" >"${T3}/dry.out" 2>&1 || status=$?
if [ "${status}" -ne 0 ]; then
    echo "skills: install.sh --dry-run without cargo, buildl or airsl exited ${status}, not 0" >&2
    cat "${T3}/dry.out" >&2
    exit 1
fi
for url in https://airsstack.github.io/buildl/install.sh https://airsstack.github.io/airsl/install.sh; do
    if ! grep -F "curl -fsSL ${url}, then sh -c" "${T3}/dry.out" >/dev/null; then
        echo "skills: install.sh --dry-run prints no fetch of ${url}" >&2
        exit 1
    fi
done
if grep -F "cargo install" "${T3}/dry.out" >/dev/null; then
    echo "skills: install.sh --dry-run builds with cargo when the prebuilt route applies" >&2
    exit 1
fi

status=0
PATH="${T3}/no-curl" sh "${T3}/install.sh" --dry-run --dir "${T3}/dest" >/dev/null 2>&1 || status=$?
if [ "${status}" -ne 1 ]; then
    echo "skills: install.sh without curl exited ${status}, not 1" >&2
    exit 1
fi

# install/install.sh refuses a version that is not a version before it fetches anything.
status=0
BUILDL_VERSION='1;2' sh install/install.sh >/dev/null 2>&1 || status=$?
if [ "${status}" -ne 1 ]; then
    echo "skills: install/install.sh with BUILDL_VERSION='1;2' exited ${status}, not 1" >&2
    exit 1
fi
