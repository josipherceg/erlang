%%% Javni API spremišta. NIJE proces: funkcije rade izravno nad ETS tablicom,
%%% u procesu pozivatelja, pa tisuće klijenata čita i piše paralelno.
%%%
%%% Zapis u tablici: {Kljuc, Vrijednost, IsticeU}
%%%   IsticeU = monotono vrijeme u ms, ili atom 'infinity' (nikad ne ističe).
%%%   Trik: u Erlangu je SVAKI broj manji od SVAKOG atoma, pa je
%%%   'infinity' > bilo koji broj. Zato radi usporedba IsticeU > Sada.
-module(kv).

-export([postavi/2, postavi/3, dohvati/1, obrisi/1, ttl/1, kljucevi/0, obrisi_istekle/0]).

-define(TABLICA, kv).

%% Postavi ključ bez isteka.
postavi(Kljuc, Vrijednost) ->
    ets:insert(?TABLICA, {Kljuc, Vrijednost, infinity}),
    ok.

%% Postavi ključ koji ističe nakon TtlMs milisekundi.
postavi(Kljuc, Vrijednost, TtlMs) when is_integer(TtlMs), TtlMs > 0 ->
    ets:insert(?TABLICA, {Kljuc, Vrijednost, sada() + TtlMs}),
    ok.

%% {ok, Vrijednost} ili nije_pronadjen. Istekli ključ se ponaša kao da ne postoji,
%% čak i ako ga čistač još nije stigao obrisati ("lijeno" istjecanje).
dohvati(Kljuc) ->
    Sada = sada(),
    case ets:lookup(?TABLICA, Kljuc) of
        [{_, Vrijednost, IsticeU}] when IsticeU > Sada -> {ok, Vrijednost};
        _                                              -> nije_pronadjen
    end.

%% true ako je ključ postojao.
obrisi(Kljuc) ->
    Postojao = dohvati(Kljuc) =/= nije_pronadjen,
    ets:delete(?TABLICA, Kljuc),
    Postojao.

%% Preostalo vrijeme u ms, 'infinity' ili nije_pronadjen.
ttl(Kljuc) ->
    Sada = sada(),
    case ets:lookup(?TABLICA, Kljuc) of
        [{_, _, infinity}]                 -> infinity;
        [{_, _, IsticeU}] when IsticeU > Sada -> IsticeU - Sada;
        _                                  -> nije_pronadjen
    end.

%% Svi ključevi koji nisu istekli.
kljucevi() ->
    Sada = sada(),
    %% Match spec: za zapise {K, _, I} gdje je I > Sada, vrati K.
    ets:select(?TABLICA, [{{'$1', '_', '$2'}, [{'>', '$2', Sada}], ['$1']}]).

%% Obriši sve istekle zapise. Vraća broj obrisanih. Poziva ga kv_cistac.
obrisi_istekle() ->
    Sada = sada(),
    ets:select_delete(?TABLICA, [{{'_', '_', '$1'}, [{'=<', '$1', Sada}], [true]}]).

sada() ->
    erlang:monotonic_time(millisecond).   % ne skače kad se promijeni sat sustava
