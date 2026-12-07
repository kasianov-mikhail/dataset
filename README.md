# Dataset

Generate synthetic Scout data and load it into CloudKit Development.

## Setup

Place compatible checkouts at `../scout` and `../scout-db`. Scout needs the `AggregateSeeding` trait, and ScoutDB needs aggregate seeding (merged in `9be248c`). For other paths, set `SCOUT_SEED_SCOUT_PATH` and `SCOUT_DB_SEED_PATH`.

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
