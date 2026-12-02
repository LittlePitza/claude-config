# Performance

No number, no optimization. Measure the median of several runs before and after, under the same conditions, on the lab or local environment. Slow SQL itself (plans, indexes, locks) belongs to Cistern and the database skill.

## Round trips (most common)

- The same request fired twice on mount (two effects, or an effect plus a parent fetch); React 18 Strict Mode double-mounts only in development: check before reporting.
- N+1 from the front end: one request per row to fill a column. Ask the API for the joined data once.
- Sequential `await`s for independent calls; parallelize only what the database pool can take.
- Polling that keeps running on hidden tabs or after leaving the screen; intervals shorter than the data actually changes.
- Search inputs without debounce firing a request per keystroke.

## Payload

- Endpoints returning whole tables, every column or nested data nobody shows. Select the columns the screen uses, paginate on the server.
- Large lists filtered or sorted in the browser after downloading everything.
- Images and files served at full size for thumbnails.
- No caching for catalogs that change once a month (areas, statuses, users list).

## Server CPU and the event loop

- Synchronous work in request handlers (`fs.*Sync`, big `JSON.stringify`, `crypto` sync, Excel generation) blocks every user: move it out or make it async/streamed.
- `O(n²)` lookups: `array.find` or `filter` inside a loop over another array; build a `Map` once.
- Sorting or regex compiling inside a loop; string concatenation in big loops.
- Exports (Excel, CSV) built fully in memory for large ranges: stream them or cap the range (and say the cap in the UI).

## React rendering

- Typing in one input re-renders the whole page or a long list: state too high, or a context value recreated every render.
- Expensive work in render (sorting, grouping, formatting big lists) without `useMemo`, when it is measured as slow.
- `React.memo`, `useMemo`, `useCallback` added everywhere "just in case": only where a measurement shows the win.
- Lists of hundreds of rows with complex cells and no pagination or windowing.

## Bundle

- Heavy libraries on the first screen (charts, editors, Excel, PDF): load them when the screen that needs them opens (`React.lazy`, dynamic `import()`).
- Whole-library imports for one function (`import _ from 'lodash'`), duplicated libraries doing the same job, moment-style locales bundled in full.
- Compare the chunk sizes the build prints before and after the change.

## Memory

- Intervals, listeners, sockets and subscriptions without cleanup on unmount or on shutdown.
- In-memory caches without a size or time limit on a long-running server.
- Big arrays kept in module scope between requests.

## Reporting

`Medido` (numbers, command, conditions) · `Propuesto` (diff, expected gain, risk) · `Sin medir` (suspicion, and how to measure it).
