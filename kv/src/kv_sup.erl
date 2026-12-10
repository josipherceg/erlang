%%% Top-level supervizor.
%%%
%%%   kv_sup (rest_for_one)
%%%     ├── kv_tablica    vlasnik ETS tablice: ne radi NIŠTA drugo, pa gotovo nikad ne pada
%%%     ├── kv_cistac     periodično briše istekle ključeve
%%%     ├── kv_veza_sup   supervizor: jedan kv_veza po TCP konekciji
%%%     └── kv_slusac     prihvaća TCP konekcije
%%%
%%% rest_for_one: padne li tablica (podaci su izgubljeni), restarta se sve iza nje.
%%% Padne li čistač ili slušač, podaci ostaju netaknuti.
-module(kv_sup).
-behaviour(supervisor).

-export([start_link/0, init/1]).

start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

init([]) ->
    {ok, Port} = application:get_env(kv, port),
    {ok, Interval} = application:get_env(kv, interval_ciscenja),
    SupFlags = #{strategy => rest_for_one, intensity => 5, period => 10},
    Djeca = [
        #{id => kv_tablica,  start => {kv_tablica, start_link, []}},
        #{id => kv_cistac,   start => {kv_cistac, start_link, [Interval]}},
        #{id => kv_veza_sup, start => {kv_veza_sup, start_link, []}, type => supervisor},
        #{id => kv_slusac,   start => {kv_slusac, start_link, [Port]}}
    ],
    {ok, {SupFlags, Djeca}}.
