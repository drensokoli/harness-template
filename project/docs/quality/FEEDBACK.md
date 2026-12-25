# Feedback: the app always shows what it is doing

A screen that is working and says nothing looks broken. People tap again, leave, or book twice. This file covers waiting, uploading and failing. `UI.md` covers how things look.

These rules are not ours. They come from Nielsen Norman Group ([usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/), [response times](https://www.nngroup.com/articles/response-times-3-important-limits/), [skeleton screens](https://www.nngroup.com/articles/skeleton-screens/)), Apple's HIG ([loading](https://developer.apple.com/design/human-interface-guidelines/loading), [feedback](https://developer.apple.com/design/human-interface-guidelines/feedback)) and Vercel's [Web Interface Guidelines](https://github.com/vercel-labs/web-interface-guidelines). When something here is unclear, read the source. Don't invent a rule.

## 1. How long is the wait?
| Wait | What the person sees |
| --- | --- |
| Every press | A pressed state within 0.1 s, on touch-down. |
| An action (save, book, delete) | The button that was pressed shows a spinner, keeps its label and its width, and can't be pressed twice. |
| Opening a screen | The bar at the top at once, then a skeleton shaped like the screen. Never a blank page. |
| Part of a screen (filter, next page, refresh) | The old content stays, marked busy. It is not replaced by a spinner. |
| Uploading a file | Its preview at once, with a bar that moves with the bytes sent, then "processing", then done. |
| Over 10 s | A percentage or the current step, a way to cancel, and whether it is safe to leave. |

A spinner may wait 150–300 ms before it appears so fast answers don't flicker. Something must be visible within 1 s.

## 2. When it ends
- **Done:** the result itself appears (the booking in the list). Add a toast if it lands somewhere the person can't see.
- **Failed:** say what happened and what to do, next to the thing that failed, with **Try again**. Everything typed or picked stays. Never fail silently, and never leave a spinner running: every request has a timeout.
- **One of many failed:** the others stay. The failed one is marked, with its own Try again and Remove.
- **Offline:** say so, keep what was entered.
- **Optimistic updates** only when the server almost always agrees, with rollback and a message. Never for bookings or payments.

## 3. Uploads
- One upload component for the whole app. Screens never talk to storage themselves.
- `onProgress` is a required argument. An empty one (`() => {}`) is a lint error.
- Per file: preview, bar, Cancel, Try again, Remove. Size and type are checked before the upload starts, and the message says the limit.
- Saving while a file is still uploading either waits and says so, or keeps the button's reason visible. It never drops the file.

## 4. In the markup
Screen readers and the tests both read these. On React Native the same `aria-*` and `role` props work.
- Busy button or region: `aria-busy="true"`.
- Upload bar and top bar: `role="progressbar"`, with `aria-valuenow` when the amount is known.
- Failure: `role="alert"`, in the user's language.

## 5. Checked by
- **lint** (fast gate and CI, on every commit): raw `<button>`, uploads outside the shared module, empty progress callbacks.
- **test** (`e2e/feedback.ts`): it holds the request back and looks at the screen. Every flow in `specs/04-screens.md` → Waits has:
  - `expectBusy`: something shows within 1 s, stays until the answer comes, and a second press sends nothing
  - `expectRecovers`: a failed request shows an alert, stops the spinner, keeps the input and can be retried
  - `expectUploadProgress` for uploads: the bar really moves on a slow connection
- **critic:** the ten questions below.

## 6. Ten questions for every screen (Nielsen's heuristics)
1. **Status:** can I tell what the app is doing right now?
2. **Real world:** are these the words a client or salon owner would use?
3. **Control:** can I go back, cancel or undo?
4. **Consistency:** does the same thing look, read and behave the same as elsewhere, and as on this phone's own apps?
5. **Prevention:** is the mistake impossible, or caught before I commit to it?
6. **Recognition:** is everything I need on the screen, or must I remember it from the last one?
7. **Efficiency:** is the thing I do every day quick?
8. **Minimalism:** what could be removed?
9. **Recovery:** does each error say what went wrong and how to fix it?
10. **Help:** could a first-time user do this without asking?
