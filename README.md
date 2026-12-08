# ShiKaze

Flutter manga reader with a modular API and mobile application.

## Android application identity

- Launcher name: `ShiKaze`
- Android application ID: `com.shikaze.wqt`
- The Dart package name in `pubspec.yaml` remains `shikaze`; it is an internal identifier and is not shown on the Android home screen.

## Manga parser API

The mobile app uses the standalone manga parser backend. Configure its public base URL as a GitHub Actions repository variable:

- Variable name: `MANGA_PARSER_API_BASE_URL`
- Variable value: backend root URL, for example `https://your-parser-host.example` (without the `/api` suffix)

In GitHub: **Settings → Secrets and variables → Actions → Variables → New repository variable**.

For a local build:

```bash
cd apps/mobile
flutter pub get
flutter build apk --release --dart-define=MANGA_PARSER_API_BASE_URL=https://your-parser-host.example
```

The app calls these backend endpoints:

- `GET /api/search?source=...&q=...`
- `GET /api/chapters?source=...&mangaId=...`
- `GET /api/pages?source=...&mangaId=...&chapterId=...`
- `GET /api/image?source=...&url=...`

On a free Render plan the backend goes to sleep after 15 minutes without traffic and needs up to a minute to wake. The app pings `GET /api/health` at startup to wake it early, waits up to 90 seconds for responses, and shows a hint if a load takes longer than a few seconds.

The *Popular* list on the home screen is served by a separate catalog backend configured with `--dart-define=API_BASE_URL=https://...`. When it is not set, the section shows an empty state instead of loading.

Search results retain the source and manga IDs. The details screen requests the chapter list, and the reader requests the actual page URLs. Page images are loaded through the backend image proxy so source-specific referer and user-agent handling remains on the server.

## Авторский перевод для изучения английского

В планах — командный авторский перевод глав с элементами изучения английского языка. Редакционная команда адаптирует текст на русский и намеренно оставляет в отдельных репликах подходящие английские слова или короткие выражения. Такие вставки должны быть заметно выделены и помогать читателю запоминать лексику в контексте; по нажатию на слово можно будет показывать перевод или пояснение. Подбор слов и проверка контекста остаются за командой переводчиков.

## Chapter downloads and storage

The download button in the reader requests the chapter's page URLs, then fetches and saves images sequentially. A complete `chapter.json` manifest is written after every page has been stored; incomplete chapter folders are removed after a failed download.

By default, chapter files are stored in the app-specific external files directory:

`/storage/emulated/0/Android/data/com.shikaze.wqt/files/downloads`

Each chapter is saved into its own folder with numbered image files and `chapter.json`. The user can select another directory from **Profile → Downloads → Choose folder**. Android's Storage Access Framework persists access to the chosen folder; no broad storage permission is requested.

Saved chapters are read locally by the reader, including from a user-selected SAF directory. Online chapters remain streamed from the parser image proxy.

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
