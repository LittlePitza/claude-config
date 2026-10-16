# Comments: real examples

Taken from the crew's own code in the Helpdesk repositories (EventsManager, October 2026), lightly trimmed. The rules are in section 4 of `SKILL.md`.

## Good: the why the code cannot say

```js
// ?: Same message for a missing reservation and one outside the user's areas, so ids from other areas
// ?: are not disclosed.
const RESERVATION_NOT_FOUND_MESSAGE = 'Reservación no encontrada.';
```
Without it, the next developer "fixes" it with two messages and leaks which ids exist.

```js
// ?: affectedRows is single-use: it is read right after the UPDATE, with no await in between.
return super.db.affectedRows() > 0;
```
A trap of the shared connection. The reader learns it before moving the line.

```js
// ?: null until the API answers, so the "Solo tus áreas" chip does not flash before the scope is known.
const [scope, setScope] = useState(null);
```
Explains a value choice (`null` instead of a default) that looks like an omission.

## Good: a mirror, so both sides change together

```js
// ?: Mirrors CARD_STATUS.FINISHED in the API and the events.catStatusCard table: a card in any other
// ?: column counts as pending.
export const CARD_STATUS_FINISHED = 5;
```

## Good: the contract of an export (up to four lines)

```js
// ?: Confirm and finish flows shared by the table rows and the detail dialog.
// ?: onDone(reservation, action) receives the updated row once the server confirmed, or null when the
// ?: API refused or could not read it back; the caller must reload in every case.
// ?: Mount movementCommentDialog in the JSX of the component that uses the hook.
const useReservationActions = ({ onDone }) => {
```

## Good: a shortcut on record

```js
// ?: shortcut: module and permission ids are fixed here, as in eventsController.js; move to lookups by
// ?: code when the environments stop sharing ids.
```

## Bad: narration

```js
// Keeps only positive integers; anything else is discarded.
const toIdList = (value) => ...
```
The comment is the function name. Rename it (`toPositiveIntegerList`) and delete the comment.

## Bad: two markers for the same purpose in one file

```js
// Reservation row plus what this user can do with it.
const withActions = ...
// ?: super.getDateMX().fecha is 'YYYY-MM-DD' in Mexico time.
```
Both explain. In a house that uses `// ?:`, every explanatory comment carries it.

## Bad: the comment that should be a name

```js
// active, allowed and without pending cards
if (ACTIVE_STATUSES.includes(id) && isAllowed(index, FINISH) && pending === 0) {
```
Name it instead:
```js
const canFinish = isActive && isAllowed(index, FINISH) && !hasPendingCards;
if (canFinish) {
```

## Bad: the brief, the plan or a note to yourself

```js
// Step 3 of the plan: add the endpoint
// TODO fix later
// I think this works
```
None of these helps the reader. Delete them, or turn the TODO into `shortcut: <limit>, <when to upgrade>`.

## Bad: trailing a long line

```js
const monthText = String(month).padStart(2, '0'); // pad because SQL Server wants two digits
```
Above the line, and only if it says something the code does not.

## Bad: stale

```js
// ?: Returns false when no row matched.
return { updated: super.db.affectedRows() > 0 };
```
The code changed, the comment did not. Now it lies.
