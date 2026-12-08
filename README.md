# Dataset

Generate synthetic Scout data and load it into CloudKit Development.

## Setup

Place a Scout checkout with the `AggregateSeeding` trait at `../scout`, or set `SCOUT_SEED_SCOUT_PATH` to an absolute path. ScoutDB 0.5.2 or newer resolves from GitHub by default. To use a local ScoutDB checkout, set `SCOUT_DB_SEED_PATH` to its absolute path for both manifests.

In Xcode, open `Package.swift` and select the **Dataset** scheme on **My Mac**.

## Preview and test

```sh
swift run scout-seed --dry-run
swift test --build-system native
```

## Load into CloudKit

Set `SCOUT_SEED_PROFILE` to a macOS development provisioning profile and `SCOUT_SEED_IDENTITY` to its signing identity. Build and sign for a fresh Development container:

```sh
swift run scout-seed build <container-id>
```

Run the signed executable printed by the build with `--pilot --container <container-id>` to verify one group. Run it with `--container <container-id>` to import or resume the full dataset. Progress is saved under `~/Library/Application Support/ScoutAggregateSeed/`.
