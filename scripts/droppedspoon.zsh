#!/bin/zsh -f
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
    # The version build phase fails on the dSYM of a previous build. The compiled objects are elsewhere, and stay.
    rm -rf -- "${derived}/Build/Products" "$zip"
    # The Release scheme is upstream's. Only this Mac's architecture, which is what the dependencies in Lua rocks have too.
    xcodebuild -workspace Hammerspoon.xcworkspace -scheme Release -configuration Release \
        -destination "platform=macOS" -derivedDataPath "$derived" \
        ARCHS="${DROPPEDSPOON_ARCHS:-$(uname -m)}" COMPILER_INDEX_STORE_ENABLE=NO \
        CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
        CLANG_COVERAGE_MAPPING=NO CLANG_COVERAGE_MAPPING_LINKER_ARGS=NO CLANG_ENABLE_CODE_COVERAGE=NO \
        build >"$log" 2>&1 || { grep -E 'error:|BUILD FAILED' "$log" | tail -20; die "build failed" }
    local built="${derived}/Build/Products/Release/${app}.app"
    codesign --verify --deep --strict "$built"
    # It would let any process attach to an app that holds Accessibility and Screen Recording
    ! codesign -d --entitlements - "$built" 2>/dev/null | grep -q get-task-allow || die "the build has get-task-allow"
    # The Release scheme asks for coverage, which is slow and writes default.profraw into ~/.hammerspoon
    ! otool -l "${built}/Contents/MacOS/${app}" | grep -q __llvm_prf || die "the build is instrumented for coverage"
    ditto -c -k --keepParent "$built" "$zip"
    print -r -- "$zip"
}

install_app() {
    local from="${1:-$zip}" stage target="${dest}/${app}.app"
    [[ -f "$from" ]] || die "no such file: ${from}"
    (( ${+commands[macos-local-signing]} )) || die "macos-local-signing is not on PATH"
    macos-local-signing ready "$identity" || die "no signing identity; at this Mac's screen, run: macos-local-signing ensure '${identity}'"

    stage="$(mktemp -d "${dest}/.${app}.XXXXXX")"
    trap "rm -rf -- ${(q)stage}" EXIT  # expanded now: it runs once the function, and its locals, are gone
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

typeset -A bundle_ids=(Hammerspoon org.hammerspoon.Hammerspoon DroppedSpoon io.github.nightmachinery.DroppedSpoon)

ask() { gtimeout 15 hs -q -t 5 -c "$1" </dev/null 2>/dev/null || true }

# Make the app $2 the one that runs, starts at login and answers `hs`, instead of $1
switch_app() {
    local from="$1" to="$2" link i
    [[ -d "${dest}/${to}.app" ]] || die "${dest}/${to}.app is not installed"

    # Only the first time, so that going back and forth loses nothing. A key of our own records it:
    # merely opening the new app once already writes some of the app's own keys.
    if [[ "$to" == DroppedSpoon ]] && ! defaults read "${bundle_ids[$to]}" DroppedSpoonCopiedPreferences >/dev/null 2>&1; then
        defaults export "${bundle_ids[$from]}" - | defaults import "${bundle_ids[$to]}" -
        for i in SUAutomaticallyUpdate SUEnableAutomaticChecks SUHasLaunchedBefore SULastCheckTime SUSendProfileInfo SUUpdateGroupIdentifier; do
            defaults delete "${bundle_ids[$to]}" "$i" >/dev/null 2>&1 || true
        done
        defaults write "${bundle_ids[$to]}" DroppedSpoonCopiedPreferences -bool true
    fi

    if pgrep -xq "$from"; then
        # Both at login would compete for the same hotkeys and message port
        ask 'hs.autoLaunch(false)' >/dev/null
        pkill -x "$from" || true
        for i in {1..200}; do pgrep -xq "$from" || break; sleep 0.1; done
        ! pgrep -xq "$from" || die "${from} did not quit"
    fi

    for link in ${(f)"$(whence -ap hs)"}; do
        [[ -L "$link" && "$(readlink "$link")" == "${dest}/${from}.app/"* ]] || continue
        ln -sfn "${dest}/${to}.app/Contents/Frameworks/hs/hs" "$link"
        print -r -- "${link} -> ${to}"
    done
    rehash

    open -a "${dest}/${to}.app"
    for i in {1..20}; do
        [[ "$(ask 'return hs.processInfo.bundleID')" == *"${bundle_ids[$to]}"* ]] && break
        sleep 0.5
    done
    ask 'hs.autoLaunch(true)' >/dev/null
    print -r -- "running: $(ask 'return hs.processInfo.bundleID .. ", accessibility: " .. tostring(hs.accessibilityState()) .. ", screen recording: " .. tostring(hs.screenRecordingState()) .. ", at login: " .. tostring(hs.autoLaunch())')"
    print -r -- "Until ${to} has Accessibility and Screen Recording in System Settings > Privacy & Security, its hotkeys do not work."
}

case "${1:-}" in
    build) build ;;
    install) shift; install_app "$@" ;;
    switch) switch_app Hammerspoon DroppedSpoon ;;
    switch-back) switch_app DroppedSpoon Hammerspoon ;;
    *) die "usage: ${0:t} build | install [ZIP] | switch | switch-back" ;;
esac
