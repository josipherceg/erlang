%%% Top-level supervisor.
%%%
%%%   kv_sup (rest_for_one)
%%%     ├── kv_table            owner of the ETS table: does NOTHING else, so it almost never crashes
%%%     ├── kv_cleaner          periodically deletes expired keys
%%%     ├── kv_connection_sup   supervisor: one kv_connection per TCP connection
%%%     └── kv_listener         accepts TCP connections
%%%
%%% rest_for_one: if the table crashes (the data is lost), everything after it
%%% is restarted. If the cleaner or the listener crashes, the data stays intact.
-module(kv_sup).
-behaviour(supervisor).

-export([start_link/0, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    {ok, Port} = application:get_env(kv, port),
    {ok, Interval} = application:get_env(kv, cleanup_interval),
    SupFlags = #{strategy => rest_for_one, intensity => 5, period => 10},
    Children = [
        #{id => kv_table,          start => {kv_table, start_link, []}},
        #{id => kv_cleaner,        start => {kv_cleaner, start_link, [Interval]}},
        #{id => kv_connection_sup, start => {kv_connection_sup, start_link, []},
          type => supervisor},
        #{id => kv_listener,       start => {kv_listener, start_link, [Port]}}
    ],
    {ok, {SupFlags, Children}}.
