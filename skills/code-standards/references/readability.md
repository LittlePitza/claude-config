# Readability: before and after

Real shapes from the crew's own code in the Helpdesk repositories (EventsManager, October 2026), trimmed. The rules are in sections 3, 6 and 7 of `SKILL.md`.

## 1. The same machinery in four hooks → one shared hook

Before, repeated in `useManagerData`, `useAttention`, `useWorkspace` and `useFilterCatalogs` (~20 lines each):

```js
const lastRequest = useRef(0);
const mounted = useRef(true);
useEffect(() => () => { mounted.current = false; }, []);
const load = async () => {
  const requestId = lastRequest.current + 1;
  lastRequest.current = requestId;
  ...
  if (!mounted.current || requestId !== lastRequest.current) return;
```

After: one hook in `hooks/useLatestRequest.js` with its contract on top; each feature hook keeps only its own state.

```js
// ?: Runs async loads where only the latest one may write state: a slow response cannot overwrite a newer
// ?: one and nothing is written after unmount. run(fn) resolves to fn's result, or undefined when superseded.
const useLatestRequest = () => {
  const lastRequest = useRef(0);
  const mounted = useRef(true);
  useEffect(() => () => { mounted.current = false; }, []);
  return useCallback(async (fn) => {
    const requestId = ++lastRequest.current;
    const result = await fn();
    const isCurrent = mounted.current && requestId === lastRequest.current;
    return isCurrent ? result : undefined;
  }, []);
};
```

```js
const runLatest = useLatestRequest();
const loadReservations = async (bodyFilters) => {
  setIsLoading(true);
  const res = await runLatest(() => services.getReservations({ filters: bodyFilters }, QUIET));
  if (!res) return; // superseded or unmounted
  ...
```

How you notice it: step 5 of the method, grepping your new files for a line you remember typing twice.

## 2. `ref.current = fn` during render → a named idiom

Before:
```js
const loadRef = useRef(loadAttention);
loadRef.current = loadAttention; // a side effect on every render
```
After:
```js
// ?: Latest value of something that changes every render, readable from memoized callbacks without
// ?: re-creating them.
const useLatest = (value) => {
  const ref = useRef(value);
  useEffect(() => { ref.current = value; });
  return ref;
};
```
Or avoid it: give the memoized callback the dependencies it really has.

## 3. A library's private member → state you track

Before:
```js
if (transaction._acquiredConnection !== null) await transaction.rollback();
```
After:
```js
let begun = false;
try {
  await transaction.begin();
  begun = true;
  ...
} catch (error) {
  if (begun) await rollbackSafe(transaction);
  throw error;
}
```

## 4. A dense one-liner → lines a reader can scan

Before (140 characters):
```js
const withActions = (index, reservation) => (reservation ? { ...reservation, actions: buildReservationActions(index, reservation) } : null);
```
After:
```js
// ?: Reservation row plus what this user can do with it; null stays null for callers that may get nothing.
const withActions = (index, reservation) => {
  if (!reservation) return null;
  return { ...reservation, actions: buildReservationActions(index, reservation) };
};
```

## 5. A swallowed error → a logged decision

Before:
```js
const reservation = await Model.getReservationRow(id).catch(() => null);
```
After:
```js
// ?: The change is already committed; a failed re-read must not report the action as failed.
const reservation = await Model.getReservationRow(id).catch((error) => {
  console.error('eventsManager: re-read after commit failed', { id, message: error.message });
  return null;
});
```

## 6. Loose equality and Spanish logs → the house habit is not the rule

Before:
```js
if (res.status == 1) setAttention(toAttention(res));
console.error('Error al obtener los pendientes de Atención:', error);
```
After:
```js
if (res.status === 1) setAttention(toAttention(res));
console.error('useAttention: load failed', error);
```

## 7. Mirrored name vs copied name

```js
const Servicios = () => { ... }; // copied from a sibling file; nothing outside calls it "Servicios"
const Services = () => { ... };  // the English name; the import already says Services
```
`idProyecto` and `fechaInicio` stay as they are: they travel to the API and the database under those names.

## 8. Where things live

```
services/eventsManager/permissionIndex.js   pure: no model imports, unit tested without a database
services/eventsManager/managerAccess.js     reads the database: imports models, re-exports nothing
```
A module that only re-exports another module hides where functions live. Import from the source.
