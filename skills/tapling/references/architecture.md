# Architecture of an app made from the skeleton

One way to do each thing, small files, and every feature shaped the same.

## Stack
| Concern | Choice |
|---------|--------|
| UI | Flutter Material 3, iOS page transitions, `.adaptive` widgets |
| State | `flutter_riverpod` (no code generation) |
| Navigation | `go_router` with `StatefulShellRoute` (bottom tabs with their own back stacks) |
| Storage | `shared_preferences` behind `LocalStore`, and a repository per feature |
| Tests | `flutter_test` with in-memory storage |

## What the skeleton contains
```
lib/
  main.dart                      loads storage, ProviderScope with overrides
  app.dart                       MaterialApp.router
  core/                          shared by every feature; imports no feature (except the router)
    config/app_config.dart       name, tagline, seed colour
    theme/app_theme.dart         ThemeData (light/dark) + Gap spacing
    router/app_router.dart       AppRoutes paths, rootNavigatorKey, routerProvider
    router/app_shell.dart        bottom NavigationBar
    storage/local_store.dart     sharedPreferencesProvider, localStoreProvider, LocalStore
    widgets/                     AsyncValueView, ErrorView, EmptyState, confirm()
  features/
    home/home_screen.dart        first tab, a placeholder to replace
    settings/                    appearance (light/dark/auto), erase all data, about
test/
  test_helpers.dart              makeContainer(), pumpApp(), storedString()
  app_smoke_test.dart            tabs, dark mode, erase data through the real UI
  core/local_store_test.dart     unit-test pattern
```

## Layout of a feature
```
features/<feature>/
  domain/<entity>.dart                 immutable model, copyWith, toJson, tryFromJson
  data/<entity>_repository.dart        interface + local implementation + provider
  application/<entity>s_controller.dart  Notifier / AsyncNotifier + provider
  presentation/<screen>.dart           screens and feature-only widgets
```
Dependencies point one way: `presentation` > `application` > `data` > `domain`. Features may read each other's
controllers (Home showing totals), never each other's repositories.

## Adding a feature: the pattern
Example: a list of notes. Swap `Note` for the app's real entity.

**1. Model** `features/notes/domain/note.dart`
```dart
@immutable
class Note {
  const Note({required this.id, required this.text, required this.createdAt, this.done = false});

  final String id;
  final String text;
  final bool done;
  final DateTime createdAt;

  Note copyWith({String? text, bool? done}) =>
      Note(id: id, text: text ?? this.text, done: done ?? this.done, createdAt: createdAt);

  Map<String, Object?> toJson() =>
      {'id': id, 'text': text, 'done': done, 'createdAt': createdAt.toIso8601String()};

  /// Null for a record that cannot be read, so one bad row never breaks the list.
  static Note? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final text = json['text'];
    if (id is! String || text is! String) return null;
    return Note(
      id: id,
      text: text,
      done: json['done'] == true,
      createdAt: DateTime.tryParse('${json['createdAt']}') ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
```
Add `==`/`hashCode` when values are compared. Dates as ISO-8601 strings, enums by `.name`.

**2. Repository** `features/notes/data/note_repository.dart`
```dart
abstract interface class NoteRepository {
  Future<List<Note>> fetchAll();
  Future<void> saveAll(List<Note> notes);
}

final noteRepositoryProvider =
    Provider<NoteRepository>((ref) => LocalNoteRepository(ref.watch(localStoreProvider)));

class LocalNoteRepository implements NoteRepository {
  LocalNoteRepository(this._store);
  static const storageKey = 'notes.v1';
  final LocalStore _store;

  @override
  Future<List<Note>> fetchAll() async {
    final raw = _store.readJson(storageKey);
    if (raw is! List) return const [];
    return raw.map(Note.tryFromJson).whereType<Note>().toList();
  }

  @override
  Future<void> saveAll(List<Note> notes) =>
      _store.writeJson(storageKey, notes.map((n) => n.toJson()).toList());
}
```
Screens never see storage. To move to a database or an API later, write another implementation and change
the provider; nothing else changes.

**3. Controller** `features/notes/application/notes_controller.dart`
```dart
final notesControllerProvider =
    AsyncNotifierProvider<NotesController, List<Note>>(NotesController.new);

class NotesController extends AsyncNotifier<List<Note>> {
  NoteRepository get _repo => ref.read(noteRepositoryProvider);

  @override
  Future<List<Note>> build() => ref.watch(noteRepositoryProvider).fetchAll();

  Future<void> add(String text) async {
    final note = Note(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text.trim(),
      createdAt: DateTime.now(),
    );
    await _commit([note, ...await future]);
  }

  Future<void> toggle(String id) async => _commit([
        for (final n in await future) n.id == id ? n.copyWith(done: !n.done) : n,
      ]);

  Future<void> remove(String id) async =>
      _commit((await future).where((n) => n.id != id).toList());

  // Update the UI first, then save.
  Future<void> _commit(List<Note> next) async {
    state = AsyncData(next);
    await _repo.saveAll(next);
  }
}
```
Derived values (totals, streaks) are methods or a separate `Provider` that watches the controller, never
stored copies. Because the repository provider watches `localStoreProvider`, Settings > Erase all data resets
the feature automatically.

**4. Screens** `features/notes/presentation/notes_screen.dart`
```dart
class NotesScreen extends ConsumerWidget {
  const NotesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Add note',
        onPressed: () => context.push(AppRoutes.newNote),
        child: const Icon(Icons.add),
      ),
      body: AsyncValueView(
        value: ref.watch(notesControllerProvider),
        onRetry: () => ref.invalidate(notesControllerProvider),
        data: (notes) => notes.isEmpty
            ? EmptyState(
                icon: Icons.note_outlined,
                title: 'No notes yet',
                message: 'Add your first note to get started.',
                actionLabel: 'Add note',
                onAction: () => context.push(AppRoutes.newNote),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 96),
                itemCount: notes.length,
                separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                itemBuilder: (context, i) => Card(
                  child: ListTile(
                    title: Text(notes[i].text),
                    leading: Checkbox.adaptive(
                      value: notes[i].done,
                      onChanged: (_) =>
                          ref.read(notesControllerProvider.notifier).toggle(notes[i].id),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
```
- Lists: `ListView.separated` of `Card` + `ListTile`, bottom padding 96 so the button does not cover the last row.
- Delete: `Dismissible` (swipe) with an Undo `SnackBar`, or a delete button guarded by `confirm(...)`.
- Forms: a `ConsumerStatefulWidget` holding `TextEditingController`s in a `Form`, a Save `TextButton` in the
  app bar, `validator`s on required fields, `context.pop()` after saving. Check `if (!mounted) return;` after
  every `await` before using `context`.

**5. Routes** in `app_router.dart`
```dart
abstract final class AppRoutes {
  static const home = '/';
  static const notes = '/notes';
  static const newNote = '/notes/new';
  static const settings = '/settings';
}

// New tab: a branch, in the same position as its NavigationDestination in AppShell.
StatefulShellBranch(
  routes: [
    GoRoute(
      path: AppRoutes.notes,
      builder: (context, state) => const NotesScreen(),
      routes: [
        GoRoute(
          path: 'new',
          parentNavigatorKey: rootNavigatorKey, // covers the tab bar
          builder: (context, state) => const NoteEditorScreen(),
        ),
      ],
    ),
  ],
),
```
And in `AppShell.destinations`:
`NavigationDestination(icon: Icon(Icons.note_outlined), selectedIcon: Icon(Icons.note), label: 'Notes')`.

**6. Test** `test/features/notes/notes_controller_test.dart`
```dart
test('add, toggle and remove are saved', () async {
  final container = await makeContainer();
  final controller = container.read(notesControllerProvider.notifier);
  await container.read(notesControllerProvider.future);

  await controller.add('  Buy milk  ');
  final id = container.read(notesControllerProvider).value!.single.id;
  expect(container.read(notesControllerProvider).value!.single.text, 'Buy milk');

  await controller.toggle(id);
  expect(container.read(notesControllerProvider).value!.single.done, isTrue);

  await controller.remove(id);
  expect(container.read(notesControllerProvider).value, isEmpty);
});

test('bad stored rows are skipped', () async {
  final container = await makeContainer(stored: {
    LocalNoteRepository.storageKey: '[{"id":"1","text":"Kept"},{"broken":true}]',
  });
  expect(await container.read(notesControllerProvider.future), hasLength(1));
});
```
Then extend `test/app_smoke_test.dart` to walk the main journey through the UI (tap the tab, add, see it).

**7. Spec**: tick the feature in `APP_SPEC.md` and add a change-log line.

## State patterns
| Need | Use |
|------|-----|
| A saved list or record the user edits | `AsyncNotifier<List<T>>` (pattern above) |
| A simple saved setting | `Notifier<T>` reading `LocalStore` synchronously (like `ThemeModeController`) |
| A computed value from other state | `Provider<T>((ref) => ...ref.watch(other)...)` |
| Data that depends on an id | `FutureProvider.family<T, String>` or a getter on the controller |
| Form input in progress | `TextEditingController` in a `ConsumerStatefulWidget`; save through the controller |
| One-off UI feedback | `ScaffoldMessenger.of(context).showSnackBar(...)` from the screen, not the controller |

Avoid: `StateProvider` / `ChangeNotifierProvider` (legacy in Riverpod 3), global singletons, `setState` for data
other screens see, `BuildContext` inside controllers.

## When to move beyond shared_preferences
`LocalStore` keeps a whole list as one JSON string: fine up to a few hundred records. Move a feature to a
database (`references/recipes.md`, "Local database") when it needs thousands of rows, search, sorting by
several fields, or relations. Only that feature's repository changes. Keep settings in `LocalStore`.

## Changing the stored shape
Add optional fields with defaults in `tryFromJson` so old data still loads. For a breaking change, write to a
new key (`notes.v2`) and convert the old key's data once in the repository's `fetchAll()`.

## Look and feel
- Colours from `Theme.of(context).colorScheme`; change the brand by changing `AppConfig.seedColor` only.
- Text styles from `Theme.of(context).textTheme` (`headlineMedium`, `titleLarge`, `bodyMedium`, `labelMedium`).
- Spacing from `Gap` (4, 8, 16, 24, 32). Screen padding is `Gap.md`.
- iPhone feel: `CircularProgressIndicator.adaptive()`, `Switch.adaptive`, `Checkbox.adaptive`, `confirm()`
  (adaptive dialog), `HapticFeedback.selectionClick()` on toggles.
- Icons: `Icons.*_outlined` for unselected, filled for selected.

## Testing
- `makeContainer(stored: {...})`: a `ProviderContainer` on in-memory storage; seed `stored` to test loading
  old or broken data.
- `pumpApp(tester)`: the whole app. Navigate by tab label, `find.byTooltip`, `find.text`, and
  `await tester.pumpAndSettle()` after every tap.
- `storedString(key)`: what was saved.
- Test behaviour (what the user sees and what is saved), not widget internals.
