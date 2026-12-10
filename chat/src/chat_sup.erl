%%% Top-level supervizor.
%%%
%%%   chat_sup (rest_for_one)
%%%     ├── chat_soba         gen_server: tko je u sobi, slanje svima
%%%     ├── chat_klijent_sup  supervizor: jedan chat_klijent po TCP konekciji
%%%     └── chat_slusac       gen_server: čeka nove TCP konekcije
%%%
%%% rest_for_one: ako padne soba, restartaju se i klijenti i slušač
%%% (klijenti bez sobe nemaju smisla). Ako padne slušač, samo on.
-module(chat_sup).
-behaviour(supervisor).

-export([start_link/0, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    {ok, Port} = application:get_env(chat, port),
    SupFlags = #{strategy => rest_for_one, intensity => 5, period => 10},
    Djeca = [
        #{id => chat_soba,
          start => {chat_soba, start_link, []}},
        #{id => chat_klijent_sup,
          start => {chat_klijent_sup, start_link, []},
          type => supervisor},
        #{id => chat_slusac,
          start => {chat_slusac, start_link, [Port]}}
    ],
    {ok, {SupFlags, Djeca}}.
