# erlang

Projekti i vježbe nastali dok sam učio Erlang/OTP.

| Folder / datoteka | Što je |
|---|---|
| [`chat`](chat) | TCP chat server: proces po konekciji, `gen_server`, stablo supervizije |
| [`kv`](kv) | Key-value spremište s TTL-om (mini Redis): ETS, timeri, EUnit testovi |
| `lesson1_basics.erl` – `lesson4_todo_server.erl` | Kratke vježbe: osnove, kolekcije, procesi, `gen_server` |

## Pokretanje

Potrebni su Erlang/OTP i [rebar3](https://rebar3.org). Razvijano na OTP 29.

```bash
cd chat        # ili: cd kv
rebar3 shell
```

Testovi (samo `kv`):

```bash
cd kv
rebar3 eunit
```

## Napomena

Ovo su projekti za učenje. Serveri nemaju prijavu ni enkripciju i slušaju na
svim mrežnim sučeljima, pa ih nemoj izlagati internetu.

## Licenca

`chat` i `kv` su pod licencom Apache 2.0 (vidi `LICENSE.md` u svakom folderu).
