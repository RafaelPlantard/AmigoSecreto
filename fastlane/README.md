fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios test

```sh
[bundle exec] fastlane ios test
```

Run the unit tests

### ios status

```sh
[bundle exec] fastlane ios status
```

Show what App Store Connect has for this app (versions and latest build)

### ios certs_readonly

```sh
[bundle exec] fastlane ios certs_readonly
```

Install the existing App Store certificate and profile (read-only, no API key needed)

### ios certs

```sh
[bundle exec] fastlane ios certs
```

Sync the App Store certificate and profile via match (creates them if missing)

### ios beta

```sh
[bundle exec] fastlane ios beta
```

Build and upload to TestFlight. In CI it waits for processing and exports the build for the promote step

### ios promote

```sh
[bundle exec] fastlane ios promote
```

Submit an already uploaded TestFlight build for App Store review (no rebuild). Options: version, build_number, auto_release (true = go live to 100% as soon as Apple approves)

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
