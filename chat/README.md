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

## Architecture
```
chat_sup (rest_for_one)
  ├── chat_room         gen_server: room members, broadcasting
  ├── chat_client_sup   supervisor (simple_one_for_one): one chat_client per connection
  └── chat_listener     gen_server: gen_tcp:listen + accept
```
