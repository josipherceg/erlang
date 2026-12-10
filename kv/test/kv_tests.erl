%%% EUnit testovi. Pokretanje: rebar3 eunit
%%% Svaka funkcija koja završava na _test je test.
%%% ?assertEqual(Ocekivano, Stvarno), ?assert(Uvjet), ?assertMatch(Uzorak, Izraz)...
-module(kv_tests).
-include_lib("eunit/include/eunit.hrl").

%% Fixture: prije svih testova pokreni aplikaciju, nakon njih je zaustavi.
kv_test_() ->
    {setup,
     fun pokreni/0,
     fun zaustavi/1,
     [fun postavi_i_dohvati/0,
      fun nepostojeci_kljuc/0,
      fun prepisivanje/0,
      fun brisanje/0,
      fun kljuc_istekne/0,
      fun ttl_vrijednosti/0,
      fun kljucevi_bez_isteklih/0,
      fun cistac_brise_istekle/0,
      fun pad_cistaca_ne_brise_podatke/0,
      fun paralelni_upisi/0]}.

pokreni() ->
    application:load(kv),
    application:set_env(kv, port, 16380),              % ne smeta pravom serveru
    application:set_env(kv, interval_ciscenja, 50),    % brz čistač za testove
    {ok, _} = application:ensure_all_started(kv),
    ok.

zaustavi(_) ->
    application:stop(kv).

postavi_i_dohvati() ->
    ok = kv:postavi(<<"grad">>, <<"Zagreb">>),
    ?assertEqual({ok, <<"Zagreb">>}, kv:dohvati(<<"grad">>)).

nepostojeci_kljuc() ->
    ?assertEqual(nije_pronadjen, kv:dohvati(<<"nema_me">>)).

prepisivanje() ->
    kv:postavi(a, 1),
    kv:postavi(a, 2),
    ?assertEqual({ok, 2}, kv:dohvati(a)).

brisanje() ->
    kv:postavi(b, 1),
    ?assert(kv:obrisi(b)),
    ?assertNot(kv:obrisi(b)),                          % drugi put više ne postoji
    ?assertEqual(nije_pronadjen, kv:dohvati(b)).

kljuc_istekne() ->
    kv:postavi(privremen, x, 30),
    ?assertEqual({ok, x}, kv:dohvati(privremen)),
    timer:sleep(40),
    ?assertEqual(nije_pronadjen, kv:dohvati(privremen)).

ttl_vrijednosti() ->
    kv:postavi(trajni, 1),
    kv:postavi(kratki, 1, 10000),
    ?assertEqual(infinity, kv:ttl(trajni)),
    ?assert(kv:ttl(kratki) > 9000),
    ?assertEqual(nije_pronadjen, kv:ttl(nema_me)).

kljucevi_bez_isteklih() ->
    kv:postavi(k_ziv, 1),
    kv:postavi(k_mrtav, 1, 10),
    timer:sleep(20),
    Kljucevi = kv:kljucevi(),
    ?assert(lists:member(k_ziv, Kljucevi)),
    ?assertNot(lists:member(k_mrtav, Kljucevi)).

cistac_brise_istekle() ->
    kv:postavi(za_ciscenje, 1, 10),
    ?assertMatch([_], ets:lookup(kv, za_ciscenje)),   % fizički je u tablici
    timer:sleep(150),                                  % čistač radi svakih 50 ms
    ?assertEqual([], ets:lookup(kv, za_ciscenje)).     % fizički obrisan

pad_cistaca_ne_brise_podatke() ->
    kv:postavi(vazno, 42),
    Stari = whereis(kv_cistac),
    exit(Stari, kill),
    timer:sleep(50),
    ?assertNotEqual(Stari, whereis(kv_cistac)),        % supervizor ga je ponovno pokrenuo
    ?assert(is_pid(whereis(kv_cistac))),
    ?assertEqual({ok, 42}, kv:dohvati(vazno)).          % rest_for_one: tablica netaknuta

paralelni_upisi() ->
    Ja = self(),
    N = 1000,
    [spawn(fun() -> kv:postavi({par, I}, I), Ja ! gotovo end) || I <- lists:seq(1, N)],
    [receive gotovo -> ok end || _ <- lists:seq(1, N)],
    ?assertEqual({ok, 500}, kv:dohvati({par, 500})),
    ?assertEqual(N, length([K || {par, _} = K <- kv:kljucevi()])).
