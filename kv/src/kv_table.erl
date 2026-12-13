%%% Owner of the ETS table.
%%%
%%% An ETS table lives as long as the process that created it. That's why the
%%% owner is a deliberately "dumb" process with no logic: the less code, the
%%% fewer reasons to crash.
-module(kv_table).
-behaviour(gen_server).

-export([start_link/0]).
-export([init/1, handle_call/3, handle_cast/2]).

-define(TABLE, kv).

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

init([]) ->
    ?TABLE = ets:new(?TABLE, [set,                       % one record per key
                              named_table,               % accessed by the name 'kv'
                              public,                    % every process may read and write
                              {read_concurrency, true},  % optimised for many reads
                              {write_concurrency, true}]),
    {ok, no_state}.

handle_call(_Request, _From, S) -> {reply, ok, S}.
handle_cast(_Message, S) -> {noreply, S}.
