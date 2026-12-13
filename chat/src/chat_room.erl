%%% Room: knows who is connected and sends messages to everyone.
%%% State: a map #{Pid => Nick}.
-module(chat_room).
-behaviour(gen_server).

-export([start_link/0, join/1, send_message/1, who/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

%%% ===== API (called by the client process) =====

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

%% Join with a nick. Returns ok or {error, taken}.
join(Nick) ->
    gen_server:call(?MODULE, {join, Nick}).

%% Send text to everyone except yourself.
send_message(Text) ->
    gen_server:cast(?MODULE, {send_message, self(), Text}).

%% List of nicks in the room.
who() ->
    gen_server:call(?MODULE, who).

%%% ===== Callbacks =====

init([]) ->
    {ok, #{}}.

handle_call({join, Nick}, {Pid, _Tag}, Members) ->
    case lists:member(Nick, maps:values(Members)) of
        true ->
            {reply, {error, taken}, Members};
        false ->
            monitor(process, Pid),                      % tell me when the client goes away
            broadcast(Members, [<<"*** ">>, Nick, <<" joined the room\r\n">>]),
            {reply, ok, Members#{Pid => Nick}}
    end;
handle_call(who, _From, Members) ->
    {reply, maps:values(Members), Members}.

handle_cast({send_message, From, Text}, Members) ->
    case Members of
        #{From := Nick} ->
            Others = maps:remove(From, Members),
            broadcast(Others, [<<"[">>, Nick, <<"] ">>, Text, <<"\r\n">>]);
        _ ->
            ok                                          % clients without a nick can't send
    end,
    {noreply, Members}.

handle_info({'DOWN', _Ref, process, Pid, _Reason}, Members) ->
    case maps:take(Pid, Members) of
        {Nick, Others} ->
            broadcast(Others, [<<"*** ">>, Nick, <<" left the room\r\n">>]),
            {noreply, Others};
        error ->
            {noreply, Members}
    end.

%%% ===== Internal =====

broadcast(Members, Message) ->
    [chat_client:deliver(Pid, Message) || Pid <- maps:keys(Members)],
    ok.
