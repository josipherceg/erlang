# chat

Jednostavan TCP chat server u Erlang/OTP-u (završni projekt, lekcija 8a).

## Pokretanje
```bash
rebar3 shell
```
Server sluša na portu 5555 (mijenja se u `src/chat.app.src`, ključ `env`).

## Spajanje (u više terminala)
```bash
nc localhost 5555
```
Naredbe: `/tko`, `/izlaz`.

## Arhitektura
```
chat_sup (rest_for_one)
  ├── chat_soba         gen_server: članovi sobe, slanje svima
  ├── chat_klijent_sup  supervisor (simple_one_for_one): jedan chat_klijent po konekciji
  └── chat_slusac       gen_server: gen_tcp:listen + accept
```
