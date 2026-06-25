# Structured Pool Observability & Priority Scheduling

There is no way to observe pool activity without polling internals, and all queued tasks dispatch FIFO regardless of urgency. Consumers need lifecycle signals for monitoring and priority-aware scheduling for latency-sensitive work.

The pool must expose `addObserver` and `removeObserver`. Observers expose optional methods: `onTaskEnqueue`, `onTaskStart`, `onTaskComplete`, `onWorkerSpawn`, `onWorkerExit`, and `onWorkerRecycle`. A throwing observer must not block others, and its error must surface via the pool `error` event. Registration is idempotent, and removing an unknown observer is a no-op. For queued tasks, ordering is guaranteed as `enqueue -> start -> complete`. Payloads carry numeric IDs (`taskId` or `workerId`). `onTaskStart` payload includes `wasQueued`. `onTaskComplete` payload includes `error` (null on success). `onWorkerSpawn` payload includes `reason` with values `"demand"` or `"replacement"`. Task IDs must be unique among concurrently running tasks.

Two utilities must be exported from `tinypool`:
- `FilteringObserver` with constructor `new FilteringObserver(innerObserver, predicateMap)`.
- `EventEmitterObserver` with constructor `new EventEmitterObserver(pool)` that bridges observer callbacks using exact event names: `task:start`, `task:enqueue`, `task:complete`, `worker:spawn`, `worker:exit`, and `worker:recycle`.

`FilteringObserver` behavior:
- If a predicate exists for a method, call the wrapped method only when the predicate returns true.
- If no predicate exists for a method, pass events through by default.

Tasks accept numeric `priority` (higher first, default 0) and `deadline` (milliseconds). Within a priority tier, dispatch order is FIFO (submission order). Expired deadlines reject at dispatch with `DeadlineExceededError` carrying `queueTime` and `deadline`. Full queues evict the lowest-priority task (oldest among ties) only when the incoming task has strictly higher priority. The evicted task must fail with `QueueEvictionError` including the evicted task `priority`. Otherwise, reject with `TaskQueueAtLimitError`.

`cancelPendingTasks()` must process pending tasks in priority-descending order. Within a priority tier, tasks whose deadlines are already exceeded must fail with `DeadlineExceededError` before other tasks in that tier are cancelled. Other cancelled tasks must fail with `CancelError`.

Custom `TaskQueue` implementations that do not support priority/deadline hooks must continue to work.
