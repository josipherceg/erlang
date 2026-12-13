%%% Supervisor for clients: children are added dynamically, one per connection.
-module(chat_client_sup).
-behaviour(supervisor).

-export([start_link/0, start_client/1, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

%% Called by the listener for every new connection.
start_client(Socket) ->
    supervisor:start_child(?MODULE, [Socket]).

init([]) ->
    SupFlags = #{strategy => simple_one_for_one, intensity => 10, period => 1},
    Template = #{id => chat_client,
                 start => {chat_client, start_link, []},  % + [Socket] from start_child
                 restart => temporary},                    % a closed connection is not restarted
    {ok, {SupFlags, [Template]}}.
