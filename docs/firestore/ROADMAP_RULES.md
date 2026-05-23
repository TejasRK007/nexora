# Firestore security — Smart Roadmap (and related collections)

The client uses:

| Collection | Purpose |
|------------|---------|
| `roadmaps/{templateKey}` | Optional CMS/AI overrides (`nodes` array). |
| `roadmap_progress/{uid}__{progressKey}` | Per-user progress; doc id **must** start with `uid + "__"`. |
| `completed_nodes` | Append-only completion events (`add`). |

## How to apply

1. In [Firebase Console](https://console.firebase.google.com) → **Firestore Database** → **Rules**, open your current rules.
2. Inside `match /databases/{database}/documents { ... }`, paste the contents of **`roadmap_rules.snippet`** (merge with your existing `match` blocks; do not duplicate `rules_version` or `service` wrappers).
3. Publish rules.

**Important:** If you deploy a rules file that contains *only* these matches and no rules for `users`, `questions`, Colearn, etc., every other path will stay **denied** (Firestore default). Always merge into your full rules file.

## Optional: CLI deploy

If you maintain a single `firestore.rules` at the repo root that already includes all Nexora collections, merge the snippet there, then:

```bash
firebase deploy --only firestore:rules
```
