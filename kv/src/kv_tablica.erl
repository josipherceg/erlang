%%% Vlasnik ETS tablice.
%%%
%%% ETS tablica živi dok živi proces koji ju je napravio. Zato je vlasnik
%%% namjerno "glup" proces bez logike: što manje koda, to manje razloga za pad.
-module(kv_tablica).
-behaviour(gen_server).

-export([start_link/0]).
-export([init/1, handle_call/3, handle_cast/2]).

-define(TABLICA, kv).

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

init([]) ->
    ?TABLICA = ets:new(?TABLICA, [set,                       % jedan zapis po ključu
                                  named_table,               % pristup po imenu 'kv'
                                  public,                    % svi procesi smiju čitati i pisati
                                  {read_concurrency, true},  % optimizirano za puno čitanja
                                  {write_concurrency, true}]),
    {ok, nema_stanja}.

handle_call(_Zahtjev, _Od, S) -> {reply, ok, S}.
handle_cast(_Poruka, S) -> {noreply, S}.
