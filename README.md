# fitness_app

## Run the tests in the cloud (GitHub Actions)
1. Create a private GitHub repo and upload everything in this folder (drag and drop works).
   The workflow file must end up at `.github/workflows/ci.yml`.
2. Open the repo's **Actions** tab. Every push runs: pub get, build_runner, analyze, test.
3. Send the failing step's log back.

## Run interactively (GitHub Codespaces)
Repo -> Code -> Codespaces -> Create. When it finishes:
    flutter test
For the UI in a browser:
    flutter create . --platforms=web --project-name fitness_app
    rm -f test/widget_test.dart
    flutter run -d web-server --web-port 8080 --web-hostname 0.0.0.0
Open the forwarded port 8080. Optional Supabase: add
    --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
