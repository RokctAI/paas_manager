# Running the subscriptions_sdk tests

subscriptions_sdk registers its own database tables in manifest.json. In an app the
composer puts them into base_sdk's AppDatabase; run on its own, the SDK sees
plain base_sdk, so tests that use those tables don't compile.

Run the whole suite with core's test-database script, from this SDK's dart
folder, with RokctAI/core checked out next to this repo:

```
python3 ../../../core/scripts/sdk_test_database.py --test
```

It builds a local base_sdk copy with this SDK's tables under .dart_tool/, points
base_sdk at it with pubspec_overrides.yaml (gitignored), then runs
`flutter test`. Add `-- <flutter test args>` to pass arguments on, for example
`-- test/some_test.dart`. After that a plain `flutter test` also works. Run it with
`--clean` to go back to plain base_sdk.
