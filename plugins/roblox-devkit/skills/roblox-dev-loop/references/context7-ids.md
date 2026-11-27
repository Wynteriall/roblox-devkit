# Pinned Context7 Library IDs

Call `context7_context7/query-docs` directly with these verified library IDs instead of spending extra `resolve-library-id` round-trips (Context7 free tier allows 1,000 API calls/month):

| Library / Tool | Canonical Context7 Library ID | Scope |
| --- | --- | --- |
| **Vide** | `/centau/vide` (or `/littensy/vide`) | Reactive UI, `create`, `spring`, `show`, `indexes`, `cleanup` |
| **Charm** | `/littensy/charm` | Atomic state (`atom`, `computed`, `subscribe`, `effect`) |
| **Blink** | `/1axen/blink` | `.blink` IDL syntax, `Yield: Coroutine`, `TypesOutput`, structs |
| **ProfileStore** | `/madstudioroblox/profilestore` | Sessions, `Reconcile`, `ProfileStore.Mock`, `ViewProfileAsync` |
| **Lune** | `/lune-org/docs` | `@lune/fs`, `@lune/process`, `@lune/roblox`, `luau` |
| **Rojo** | `/rojo-rbx/rojo` | `default.project.json`, `sourcemap`, sync rules |
| **Luau-LSP** | `/johnnymorganz/luau-lsp` | `.luaurc`, `--flag:` options, type definitions |
| **Jecs** *(opt-in)* | `/ukendio/jecs` | ECS queries and components (only when a game opts into `jecs`) |
