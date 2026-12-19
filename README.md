# fitness_app

## Cloud tests and web preview (GitHub Actions)
Every push runs: pub get, build_runner, analyze, test. On the default branch it then
builds the web app and publishes it to GitHub Pages.

One-time setup: repo Settings -> Pages -> Source: **GitHub Actions**.
The app opens at https://<your-account>.github.io/<repo-name>/
(Pages for a private repo needs a paid GitHub plan; a public repo works on the free plan.)

Without Supabase keys the app runs fully offline; data is stored in the browser (IndexedDB).
New users see onboarding first, then Home.

## Run locally
    flutter pub get
    dart run build_runner build
    flutter test
