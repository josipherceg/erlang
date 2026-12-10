%%% Periodično briše istekle ključeve, da ne zauzimaju memoriju zauvijek.
-module(kv_cistac).
-behaviour(gen_server).

-export([start_link/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

start_link(IntervalMs) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, IntervalMs, []).

init(IntervalMs) ->
    zakazi(IntervalMs),
    {ok, IntervalMs}.

handle_info(ocisti, IntervalMs) ->
    case kv:obrisi_istekle() of
        0 -> ok;
        N -> logger:info("kv_cistac: obrisano ~p isteklih kljuceva", [N])
    end,
    zakazi(IntervalMs),
    {noreply, IntervalMs}.

handle_call(_Zahtjev, _Od, S) -> {reply, ok, S}.
handle_cast(_Poruka, S) -> {noreply, S}.

%% Pošalji SAM SEBI poruku 'ocisti' nakon IntervalMs. Ovo je Erlang "timer".
zakazi(IntervalMs) ->
    erlang:send_after(IntervalMs, self(), ocisti).
