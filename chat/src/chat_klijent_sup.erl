%%% Supervizor za klijente: djeca se dodaju dinamički, jedno po konekciji.
-module(chat_klijent_sup).
-behaviour(supervisor).

-export([start_link/0, pokreni_klijenta/1, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

%% Poziva ga slušač za svaku novu konekciju.
pokreni_klijenta(Socket) ->
    supervisor:start_child(?MODULE, [Socket]).

init([]) ->
    SupFlags = #{strategy => simple_one_for_one, intensity => 10, period => 1},
    Predlozak = #{id => chat_klijent,
                  start => {chat_klijent, start_link, []},  % + [Socket] iz start_child
                  restart => temporary},                     % prekinuta konekcija se ne obnavlja
    {ok, {SupFlags, [Predlozak]}}.
