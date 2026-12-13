%%% Application callback: starts the top-level supervisor.
-module(kv_app).
-behaviour(application).

-export([start/2, stop/1]).

start(_StartType, _StartArgs) ->
    kv_sup:start_link().

stop(_State) ->
    ok.
