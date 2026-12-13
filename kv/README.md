# kv

A key-value store with TTL, a mini Redis in Erlang/OTP (final project, lesson 8b).

## Running
```bash
rebar3 shell        # server on port 6380
rebar3 eunit        # tests
```

## Protocol (`nc localhost 6380`)
```
SET key value             -> OK
SET key value EX 10       -> OK     (expires in 10 s)
GET key                   -> value | (nil)
DEL key                   -> 1 | 0
TTL key                   -> seconds | -1 (no expiry) | -2 (doesn't exist)
KEYS                      -> all keys
QUIT
```

## From the Erlang shell
```erlang
kv:set(city, <<"Zagreb">>).
kv:set(code, 1234, 5000).      % TTL in ms
kv:find(city).                 % {ok, <<"Zagreb">>}
kv:ttl(code).
```

## Architecture
```
kv_sup (rest_for_one)
  ├── kv_table            owner of the ETS table (deliberately has no logic)
  ├── kv_cleaner          deletes expired keys every 1000 ms
  ├── kv_connection_sup   simple_one_for_one: one kv_connection per connection
  └── kv_listener         gen_tcp accept
kv.erl                    public API, not a process: works directly on ETS
```
