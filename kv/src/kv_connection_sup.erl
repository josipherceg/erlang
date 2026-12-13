%%% Supervisor for TCP connections: children are added dynamically.
-module(kv_connection_sup).
-behaviour(supervisor).

-export([start_link/0, start_connection/1, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

start_connection(Socket) ->
    supervisor:start_child(?MODULE, [Socket]).

init([]) ->
    {ok, {#{strategy => simple_one_for_one, intensity => 10, period => 1},
          [#{id => kv_connection,
             start => {kv_connection, start_link, []},
             restart => temporary}]}}.
