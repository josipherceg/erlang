# erlang

Projects and exercises I wrote while learning Erlang/OTP.

| Folder / file | What it is |
|---|---|
| [`chat`](chat) | TCP chat server: one process per connection, `gen_server`, a supervision tree |
| [`kv`](kv) | Key-value store with TTL (mini Redis): ETS, timers, EUnit tests |
| `lesson1_basics.erl` – `lesson4_todo_server.erl` | Short exercises: basics, collections, processes, `gen_server` |

## Running

You need Erlang/OTP and [rebar3](https://rebar3.org). Developed on OTP 29.

```bash
cd chat        # or: cd kv
rebar3 shell
```

Tests (`kv` only):

```bash
cd kv
rebar3 eunit
```

## Note

These are learning projects. The servers have no authentication or encryption
and listen on all network interfaces, so don't expose them to the internet.

## License

`chat` and `kv` are licensed under Apache 2.0 (see `LICENSE.md` in each folder).
