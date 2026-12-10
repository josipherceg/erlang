%%% Soba: zna tko je spojen i šalje poruke svima.
%%% Stanje: mapa #{Pid => Nadimak}.
-module(chat_soba).
-behaviour(gen_server).

-export([start_link/0, pridruzi/1, posalji/1, tko/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

%%% ===== API (poziva ga proces klijenta) =====

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

%% Prijava s nadimkom. Vraća ok ili {error, zauzet}.
pridruzi(Nadimak) ->
    gen_server:call(?MODULE, {pridruzi, Nadimak}).

%% Pošalji tekst svima osim sebi.
posalji(Tekst) ->
    gen_server:cast(?MODULE, {posalji, self(), Tekst}).

%% Popis nadimaka u sobi.
tko() ->
    gen_server:call(?MODULE, tko).

%%% ===== Callbackovi =====

init([]) ->
    {ok, #{}}.

handle_call({pridruzi, Nadimak}, {Pid, _Tag}, Clanovi) ->
    case lists:member(Nadimak, maps:values(Clanovi)) of
        true ->
            {reply, {error, zauzet}, Clanovi};
        false ->
            monitor(process, Pid),                      % javi mi kad klijent nestane
            objavi(Clanovi, [<<"*** ">>, Nadimak, <<" ulazi u sobu\r\n">>]),
            {reply, ok, Clanovi#{Pid => Nadimak}}
    end;
handle_call(tko, _Od, Clanovi) ->
    {reply, maps:values(Clanovi), Clanovi}.

handle_cast({posalji, Od, Tekst}, Clanovi) ->
    case Clanovi of
        #{Od := Nadimak} ->
            Ostali = maps:remove(Od, Clanovi),
            objavi(Ostali, [<<"[">>, Nadimak, <<"] ">>, Tekst, <<"\r\n">>]);
        _ ->
            ok                                          % neprijavljeni ne mogu slati
    end,
    {noreply, Clanovi}.

handle_info({'DOWN', _Ref, process, Pid, _Razlog}, Clanovi) ->
    case maps:take(Pid, Clanovi) of
        {Nadimak, Ostali} ->
            objavi(Ostali, [<<"*** ">>, Nadimak, <<" izlazi iz sobe\r\n">>]),
            {noreply, Ostali};
        error ->
            {noreply, Clanovi}
    end.

%%% ===== Interno =====

objavi(Clanovi, Poruka) ->
    [chat_klijent:isporuci(Pid, Poruka) || Pid <- maps:keys(Clanovi)],
    ok.
