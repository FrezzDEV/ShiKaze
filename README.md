# ShiKaze

Flutter manga reader with a modular API and mobile application.

## Android application identity

- Launcher name: `ShiKaze`
- Android application ID: `com.shikaze.wqt`
- The Dart package name in `pubspec.yaml` remains `shikaze`; it is an internal identifier and is not shown on the Android home screen.

## Chapter storage

By default, chapter files are stored in the app-specific external files directory:

`/storage/emulated/0/Android/data/com.shikaze.wqt/files/downloads`

The user can select another directory from **Profile → Downloads → Choose folder**. Android's Storage Access Framework grants persistent access to the selected folder; no broad storage permission is requested.

Each saved chapter is stored in its own directory with page images and a `chapter.json` manifest. The storage service is ready to receive chapter page bytes from the parser/API; the reader's real chapter-download flow is a separate integration step.

## Repository layout

```text
apps/
  mobile/      Flutter application
  api/         TypeScript API + ingestion scheduler
supabase/
  migrations/  PostgreSQL schema and RLS
docs/
  architecture.md
```

## Architecture rules

1. Presentation never talks to Supabase directly.
2. Features depend on repository contracts, not infrastructure.
3. Domain models do not depend on Flutter, Dio, Supabase or HTTP DTOs.
4. Source adapters are isolated from the reader and catalog.
5. `service_role` / secret keys are backend-only.
6. All user-owned data is protected with RLS.
7. Database changes are migrations, not manual production edits.
8. New infrastructure is added only when measured load requires it.

See `docs/architecture.md` for the detailed decisions.
