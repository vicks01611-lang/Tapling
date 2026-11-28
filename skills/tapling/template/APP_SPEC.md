# {{APP_NAME}}: app spec

> {{APP_DESCRIPTION}}

Describes what the app is and does. Fill it in before building features and update it whenever a
feature changes.

## 1. The idea
- **Original prompt:** _(the user's words, quoted exactly)_
- **Who it is for:** _(one sentence)_
- **The problem it solves:** _(one sentence)_
- **The core loop:** _(what the user does again and again, e.g. "open, log today's entry, see the streak")_

## 2. Version 1 features (MVP)
Three to five features. Each one is something a user can do end to end.

| # | Feature | Done when the user can... | Status |
|---|---------|---------------------------|--------|
| 1 | | | planned |

## 3. Screens and navigation
- **Tabs (2 to 5):** _(name: purpose)_
- **Pushed screens:** _(name: opened from where)_

## 4. Data
| Entity | Fields | Stored where |
|--------|--------|--------------|
| | | on device (`LocalStore`, key `<feature>.v1`) |

## 5. Device features and permissions
| Capability | Package | Info.plist key and the exact reason text shown to the user |
|------------|---------|-------------------------------------------------------------|
| _(none)_ | | |

## 6. Decisions and assumptions
Defaults chosen without asking the user, so they can change them later.
- Storage: on the device only, no account, no server (change if the app needs sharing or sync).
- Look: Material 3 from seed colour `{{SEED_COLOR}}`, light and dark, iPhone portrait.

## 7. Not in version 1
_(ideas deliberately left out, so they are not forgotten)_

## 8. Change log
| Date | Change |
|------|--------|
| | Project created from the Tapling skeleton |
