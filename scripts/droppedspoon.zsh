#!/bin/zsh
# Build and install DroppedSpoon. See README.md.
emulate -L zsh
setopt ERR_EXIT PIPE_FAIL NO_UNSET

repo="${0:A:h:h}"
app=DroppedSpoon
identity="${DROPPEDSPOON_SIGNING_IDENTITY:-DroppedSpoon Local Signing}"
zip="${repo}/build/${app}.zip"
dest="${DROPPEDSPOON_DEST:-/Applications}"

die() { print -ru2 -- "droppedspoon: $*"; exit 1 }

build() {
    local derived="${repo}/build/DerivedData" log="${repo}/build/xcodebuild.log"
    mkdir -p "${repo}/build"
    cd "$repo"
    print -r -- "building; log: ${log}"
    # The Release scheme is upstream's. Only this Mac's architecture, which is what the dependencies in Lua rocks have too.
    xcodebuild -workspace Hammerspoon.xcworkspace -scheme Release -configuration Release \
        -destination "platform=macOS" -derivedDataPath "$derived" \
        ARCHS="${DROPPEDSPOON_ARCHS:-$(uname -m)}" COMPILER_INDEX_STORE_ENABLE=NO \
        build >"$log" 2>&1 || { grep -E 'error:|BUILD FAILED' "$log" | tail -20; die "build failed" }
    local built="${derived}/Build/Products/Release/${app}.app"
    codesign --verify --deep --strict "$built"
    ditto -c -k --keepParent "$built" "$zip"
    print -r -- "$zip"
}

install_app() {
    local from="${1:-$zip}" stage target="${dest}/${app}.app"
    [[ -f "$from" ]] || die "no such file: ${from}"
    (( ${+commands[macos-local-signing]} )) || die "macos-local-signing is not on PATH"
    macos-local-signing ready "$identity" || die "no signing identity; at this Mac's screen, run: macos-local-signing ensure '${identity}'"

    stage="$(mktemp -d "${dest}/.${app}.XXXXXX")"
    trap 'rm -rf -- "$stage"' EXIT
    ditto -x -k "$from" "$stage"
    macos-local-signing resign "$identity" "${stage}/${app}.app"

    # Move the old one aside first, so that a failed move leaves a working app
    if [[ -e "$target" ]]; then
        mv "$target" "${stage}/previous.app"
        mv "${stage}/${app}.app" "$target" || { mv "${stage}/previous.app" "$target"; die "could not install" }
    else
        mv "${stage}/${app}.app" "$target"
    fi
    print -r -- "installed ${target}; restart it if it was running"
}

case "${1:-}" in
    build) build ;;
    install) shift; install_app "$@" ;;
    *) die "usage: ${0:t} build | install [ZIP]" ;;
esac
