# DroppedSpoon

A personal fork of [Hammerspoon](https://github.com/Hammerspoon/hammerspoon) v1, which is [no longer maintained](https://github.com/Hammerspoon/hammerspoon/issues/3916). It keeps v1 working for existing Lua configurations until they move to [Hammerspoon 2](https://github.com/Hammerspoon/Hammerspoon2). It is not affiliated with the Hammerspoon project, and there are no binary releases or support.

Differences from upstream:

- `hs.task` no longer freezes the app when a task leaves a child process running, or stalls on output larger than a pipe ([#3926](https://github.com/Hammerspoon/hammerspoon/pull/3926)).
- `hs.ipc` no longer recurses without bound when something prints while a command is being handled ([#3893](https://github.com/Hammerspoon/hammerspoon/pull/3893)).
- The app is `DroppedSpoon.app`, with the bundle id `io.github.nightmachinery.DroppedSpoon`, so its preferences and privacy permissions are separate from Hammerspoon's.
- There is no automatic updater and no crash reporting.

What stays the same: the `hs` Lua API, `~/.hammerspoon/init.lua`, the `hammerspoon://` URL scheme, and the `hs` command line tool with its `Hammerspoon` message port. Do not run it at the same time as Hammerspoon, because both would load the same configuration and compete for the same port and hotkeys.

## Build and install

Building needs a full Xcode. All pods are in the repository.

```sh
scripts/droppedspoon.zsh build              # -> build/DroppedSpoon.zip
scripts/droppedspoon.zsh install [ZIP]      # sign with a local certificate, put in /Applications
scripts/droppedspoon.zsh switch             # quit Hammerspoon, copy its preferences, start this instead
scripts/droppedspoon.zsh switch-back        # the reverse
```

After the first `switch`, grant DroppedSpoon Accessibility and Screen Recording in System Settings. macOS does not carry them over from Hammerspoon.

`install` signs with [macos-local-signing](https://github.com/NightMachinery/macos-local-signing), so that macOS keeps the privacy permissions across rebuilds. Create the certificate once per Mac, at its screen: `macos-local-signing ensure "DroppedSpoon Local Signing"`. Building needs Xcode, installing does not, so one Mac can build for others.

A Mac without that certificate can also run a copy of the installed app from another Mac (`ditto` keeps the signature). Then skip `install`, and update it by copying again: macOS ties the permissions to the certificate, so signing with a different one means granting them again.

Upstream's README follows.

# IMPORTANT NOTE

Hammerspoon v1 is currently unmaintained. See https://github.com/Hammerspoon/hammerspoon/issues/3916 for more details.

## What is Hammerspoon?

This is a tool for powerful automation of OS X. At its core, Hammerspoon is just a bridge between the operating system and a Lua scripting engine.

What gives Hammerspoon its power is a set of extensions that expose specific pieces of system functionality, to the user. With these, you can write Lua scripts to control many aspects of your OS X environment.

## How do I install it?

### Manually

 * Download the [latest release](https://github.com/Hammerspoon/hammerspoon/releases/latest)
 * Drag `Hammerspoon.app` from your `Downloads` folder to `Applications`

### Homebrew

  * `brew install hammerspoon --cask`

## What next?

Out of the box, Hammerspoon does nothing - you will need to create `~/.hammerspoon/init.lua` and fill it with useful code. There are several resources which can help you:
 * [Getting Started Guide](https://www.hammerspoon.org/go/)
 * [API docs](https://www.hammerspoon.org/docs/)
 * [FAQ](https://www.hammerspoon.org/faq/)
 * [Sample Configurations](https://github.com/Hammerspoon/hammerspoon/wiki/Sample-Configurations) supplied by various users
 * [Contribution Guide](https://github.com/Hammerspoon/hammerspoon/blob/master/CONTRIBUTING.md) for developers looking to get involved
 * An IRC channel for general chat/support/development (#hammerspoon on Libera)
 * [Google Group](https://groups.google.com/forum/#!forum/hammerspoon/) for support

## What is the history of the project?

Hammerspoon is a fork of [Mjolnir](https://github.com/mjolnirapp/mjolnir). Mjolnir aims to be a very minimal application, with its extensions hosted externally and managed using a Lua package manager. We wanted to provide a more integrated experience.

## What is the future of the project?

Our intentions for Hammerspoon broadly fall into these categories:
 * Ever wider coverage of system APIs in Extensions
 * Tighter integration between extensions
 * Smoother user experience

