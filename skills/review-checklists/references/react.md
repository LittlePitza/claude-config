# React

Covers React 16 (Helpdesk App, with class components, hooks and JSS) and React 18/19 (OOAM, `dragon-bg`). Check the version in `package.json` before applying an item: React 16 has no automatic batching outside event handlers, no `useId`, no transitions.

## Hooks [alto]

- A hook inside `if`, a loop, `&&`, a ternary or after an early return.
- Effects with missing dependencies, or an `eslint-disable` of `exhaustive-deps` without a comment that says why.
- Effects without cleanup: subscriptions, intervals, listeners, sockets, a fetch without `AbortController` or an "ignore stale response" flag. A slow response for the previous filter must not overwrite the current one.
- Stale closures: a handler or interval that reads a value captured long ago. Use the functional updater or a ref.
- `useEffect` that only computes state from props (derive it during render) or chains of effects that set state that triggers another effect.
- A custom hook not named `use...`.

## State and rendering

- State mutated in place (`list.push`, `obj.x = 1; setObj(obj)`; in classes, `this.state.x = ...`).
- `key={index}` in lists that can reorder, filter or delete: state sticks to the wrong row.
- The same data kept in two states, or in state and props, drifting apart.
- State initialized from a prop that later changes, with no `key` to reset the component.
- Context values created inline (`value={{...}}`) that re-render every consumer on every render.

## Every state of the screen

- Loading, empty, error and success each have their own view. An error must not look like an empty list.
- Buttons that submit are disabled or guarded while the request is in flight: double clicks create duplicates.
- Forms keep what the user typed after a server error.

## Security in the browser [alto]

- `dangerouslySetInnerHTML` with anything that came from a user or the server without a sanitizer at the same call site.
- `href`/`src` from user data without checking the scheme (`javascript:`, `data:`).
- Secrets in `VITE_*`, `REACT_APP_*` or `NEXT_PUBLIC_*` variables: everything there ships to the browser.
- Session tokens in `localStorage` when the project can use httpOnly cookies; at least, flag new places that copy the token.
- Hiding a button is not authorization: the server must check the same permission.

## Accessibility (minimum bar)

- Clickable `div`s instead of `button`; inputs without a label; images without `alt` (`alt=""` if decorative).
- `target="_blank"` without `rel="noopener noreferrer"`.
- Focus lost after closing a modal or after an action; keyboard can't reach the control; color as the only signal of an error.

## Styles

- In JSS (Helpdesk App), `gap` and other length values need a unit as a string (`'12px'`): JSS 10.4 doesn't add `px` and the browser drops the rule.
- New colors, spacings or breakpoints written by hand when the theme already has them.

## Size and shape

- A component over ~200 lines doing several jobs: split by job, not by line count.
- Prop drilling through three or more levels where composition or context is clearer.
- New class components in a file that is already function-based (and the reverse, rewriting a working class just because).
