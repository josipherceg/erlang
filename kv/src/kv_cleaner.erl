%%% Periodically deletes expired keys, so they don't take up memory forever.
-module(kv_cleaner).
-behaviour(gen_server).

-export([start_link/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

start_link(IntervalMs) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, IntervalMs, []).

init(IntervalMs) ->
    schedule(IntervalMs),
    {ok, IntervalMs}.

handle_info(cleanup, IntervalMs) ->
    case kv:delete_expired() of
        0 -> ok;
        N -> logger:info("kv_cleaner: deleted ~p expired keys", [N])
    end,
    schedule(IntervalMs),
    {noreply, IntervalMs}.

handle_call(_Request, _From, S) -> {reply, ok, S}.
handle_cast(_Message, S) -> {noreply, S}.

%% Send ITSELF a 'cleanup' message after IntervalMs. This is an Erlang "timer".
schedule(IntervalMs) ->
    erlang:send_after(IntervalMs, self(), cleanup).
