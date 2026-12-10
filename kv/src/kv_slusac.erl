%%% Prihvaća TCP konekcije (isto kao chat_slusac iz projekta 8a).
-module(kv_slusac).
-behaviour(gen_server).

-export([start_link/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

start_link(Port) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Port, []).

init(Port) ->
    {ok, LSock} = gen_tcp:listen(Port, [binary, {packet, line},
                                        {active, false}, {reuseaddr, true}]),
    logger:notice("kv: slusam na portu ~p", [Port]),
    self() ! prihvati,
    {ok, LSock}.

handle_info(prihvati, LSock) ->
    {ok, Sock} = gen_tcp:accept(LSock),
    {ok, Pid} = kv_veza_sup:pokreni_vezu(Sock),
    ok = gen_tcp:controlling_process(Sock, Pid),
    kv_veza:kreni(Pid),
    self() ! prihvati,
    {noreply, LSock}.

handle_call(_Zahtjev, _Od, S) -> {reply, ok, S}.
handle_cast(_Poruka, S) -> {noreply, S}.

terminate(_Razlog, LSock) ->
    gen_tcp:close(LSock).
