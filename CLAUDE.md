# Vialer

## Screenshots

`screenshots/` renders the store screenshots from the real app screens. Merge
requests get a thread pointing out the screens that look different from main,
so a screen that isn't in there goes unchecked. See `screenshots/README.md`.

- A new screen gets a screenshot: add it to `screenshots/screens.dart`, with
  any data it needs in `screenshots/demo_data.dart`.
- For every other change, think about whether it's worth a screenshot, such as
  a new dialog, sub page or state the screens don't show yet, and say what you
  decided.
- Everything in them is published, so the data stays invented.
