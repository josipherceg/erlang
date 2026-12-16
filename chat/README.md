# chat

A simple TCP chat server in Erlang/OTP (final project, lesson 8a).

## Running
```bash
rebar3 shell
```
The server listens on port 5555 (change it in `src/chat.app.src`, key `env`).

## Connecting (in several terminals)
```bash
nc localhost 5555
```
Commands: `/who`, `/quit`.

## Several nodes
Run two servers and connect them into one room:
```bash
rebar3 shell --sname a@localhost --setcookie demo
ERL_FLAGS="-chat port 5556" rebar3 shell --sname b@localhost --setcookie demo
```
In the shell of `b`:
```erlang
net_adm:ping('a@localhost').    % pong
```
Users on ports 5555 and 5556 now see each other.

The cookie is not encryption: anyone who can reach a node and knows the cookie
can run any code on it. Use this only on your own machine or a trusted network.

## Tests
```bash
rebar3 eunit --sname test@localhost --setcookie demo
```

## Architecture
```
chat_sup (rest_for_one)
  ├── pg (chat_pg)      process group: finds the rooms on all nodes
  ├── chat_room         gen_server: room members, broadcasting
  ├── chat_client_sup   supervisor (simple_one_for_one): one chat_client per connection
  └── chat_listener     gen_server: gen_tcp:listen + accept
```
