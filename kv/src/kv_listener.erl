%%% Accepts TCP connections (the same as chat_listener in project 8a).
-module(kv_listener).
-behaviour(gen_server).

-export([start_link/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

start_link(Port) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Port, []).

init(Port) ->
    {ok, LSock} = gen_tcp:listen(Port, [binary, {packet, line},
                                        {active, false}, {reuseaddr, true}]),
    logger:notice("kv: listening on port ~p", [Port]),
    self() ! accept,
    {ok, LSock}.

handle_info(accept, LSock) ->
    {ok, Sock} = gen_tcp:accept(LSock),
    {ok, Pid} = kv_connection_sup:start_connection(Sock),
    ok = gen_tcp:controlling_process(Sock, Pid),
    kv_connection:activate(Pid),
    self() ! accept,
    {noreply, LSock}.

handle_call(_Request, _From, S) -> {reply, ok, S}.
handle_cast(_Message, S) -> {noreply, S}.

terminate(_Reason, LSock) ->
    gen_tcp:close(LSock).
