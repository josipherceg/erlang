# kv

Key-value spremište s TTL-om, mini Redis u Erlang/OTP-u (završni projekt, lekcija 8b).

## Pokretanje
```bash
rebar3 shell        # server na portu 6380
rebar3 eunit        # testovi
```

## Protokol (`nc localhost 6380`)
```
SET kljuc vrijednost          -> OK
SET kljuc vrijednost EX 10    -> OK     (ističe za 10 s)
GET kljuc                     -> vrijednost | (nil)
DEL kljuc                     -> 1 | 0
TTL kljuc                     -> sekunde | -1 (bez isteka) | -2 (ne postoji)
KEYS                          -> svi ključevi
QUIT
```

## Iz Erlang shella
```erlang
kv:postavi(grad, <<"Zagreb">>).
kv:postavi(kod, 1234, 5000).    % TTL u ms
kv:dohvati(grad).               % {ok, <<"Zagreb">>}
kv:ttl(kod).
```

## Arhitektura
```
kv_sup (rest_for_one)
  ├── kv_tablica    vlasnik ETS tablice (namjerno bez logike)
  ├── kv_cistac     svakih 1000 ms briše istekle ključeve
  ├── kv_veza_sup   simple_one_for_one: kv_veza po konekciji
  └── kv_slusac     gen_tcp accept
kv.erl              javni API, nije proces: radi izravno nad ETS-om
```
