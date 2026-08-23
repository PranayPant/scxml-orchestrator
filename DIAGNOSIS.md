Actually, looking closely at your SCXML code, **Option 2 is not currently implemented.**

Here is exactly why your engine is getting stuck:

```xml
  <state id="running">
    <metadata>

```

Your `<state id="running">` tag is missing the `initial` attribute. Because it's not explicitly told where to go, the engine enters `running` and stops there, leaving `processing` dormant.

*(Note: While the strict W3C SCXML specification states an engine should default to the first child state if `initial` is missing, many real-world engines and visual editors—which it looks like you are using based on the `<ui:layout>` tags—require it to be explicitly defined to avoid ambiguity.)*

### How to fix it (Applying Option 2)

To tell the engine to automatically drop into `processing` when it enters `running`, you just need to add `initial="processing"` to the `running` state tag.

**Change this:**

```xml
  <state id="running">

```

**To this:**

```xml
  <state id="running" initial="processing">

```

With that single addition, your state machine will do the following:

1. Receive `start`.
2. Transition from `idle` to `running`.
3. Read `initial="processing"` and automatically activate the `processing` substate.
4. When `done` fires, the active `processing` state will catch it and transition to `finished`.