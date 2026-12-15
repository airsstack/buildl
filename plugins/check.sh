#!/bin/sh
# Runs the Lua tests of the plugins under plugins/.
# Runs from anywhere; the work happens at the repository root.
cd "$(dirname "$0")/.." || exit 1

set -e

if ! command -v airsl >/dev/null 2>&1; then
    echo "plugins: airsl is not on PATH; install it with: cargo install --locked airsl-cli" >&2
    exit 1
fi

T="$(mktemp -d)"
trap 'rm -rf "${T}"' EXIT

# The tests require the modules they test as siblings, so a plugin's modules and tests
# go in one folder. Each plugin gets a folder of its own, so two plugins may hold files
# of the same name.
for plugin in plugins/*/; do
    [ -d "${plugin}tests" ] || continue
    name="$(basename "${plugin}")"
    mkdir "${T}/${name}"
    for file in "${plugin}"*.lua "${plugin}"tests/*.lua; do
        [ -f "${file}" ] || continue
        if [ -e "${T}/${name}/$(basename "${file}")" ]; then
            echo "plugins: ${file} has the name of another staged file" >&2
            exit 1
        fi
        cp "${file}" "${T}/${name}/"
    done
    echo "plugins: ${name}"
    (cd "${T}/${name}" && airsl test --allow-read . .)
done
