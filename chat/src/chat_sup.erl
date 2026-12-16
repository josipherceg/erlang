%%% Top-level supervisor.
%%%
%%%   chat_sup (rest_for_one)
%%%     ├── pg (chat_pg)      process group: finds the rooms on all nodes
%%%     ├── chat_room         gen_server: who is in the room, broadcasting
%%%     ├── chat_client_sup   supervisor: one chat_client per TCP connection
%%%     └── chat_listener     gen_server: waits for new TCP connections
%%%
%%% rest_for_one: if the room crashes, the clients and the listener are
%%% restarted too (clients make no sense without a room). If the listener
%%% crashes, only the listener is restarted.
-module(chat_sup).
-behaviour(supervisor).

-export([start_link/0, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    {ok, Port} = application:get_env(chat, port),
    SupFlags = #{strategy => rest_for_one, intensity => 5, period => 10},
    Children = [
        #{id => chat_pg,
          start => {pg, start_link, [chat_pg]}},
        #{id => chat_room,
          start => {chat_room, start_link, []}},
        #{id => chat_client_sup,
          start => {chat_client_sup, start_link, []},
          type => supervisor},
        #{id => chat_listener,
          start => {chat_listener, start_link, [Port]}}
    ],
    {ok, {SupFlags, Children}}.
