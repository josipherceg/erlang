%%% Supervizor za TCP konekcije: djeca se dodaju dinamički.
-module(kv_veza_sup).
-behaviour(supervisor).

-export([start_link/0, pokreni_vezu/1, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

pokreni_vezu(Socket) ->
    supervisor:start_child(?MODULE, [Socket]).

init([]) ->
    {ok, {#{strategy => simple_one_for_one, intensity => 10, period => 1},
          [#{id => kv_veza,
             start => {kv_veza, start_link, []},
             restart => temporary}]}}.
