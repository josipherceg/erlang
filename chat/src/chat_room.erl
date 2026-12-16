%%% Room: knows who is connected and sends messages to everyone.
%%% State: a map #{Pid => Nick} with the clients on THIS node only.
%%%
%%% Every node runs its own room. The rooms find each other through the process
%%% group 'room' (pg) and forward messages, so together they act as one room.
-module(chat_room).
-behaviour(gen_server).

-export([start_link/0, join/1, send_message/1, who/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

-define(SCOPE, chat_pg).

%%% ===== API (called by the client process) =====

start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

%% Join with a nick. Returns ok or {error, taken}.
%% global guarantees that a nick is unique across the whole cluster, and
%% releases it automatically when the client process dies.
join(Nick) ->
    case global:register_name({chat_nick, Nick}, self()) of
        yes -> gen_server:call(?MODULE, {join, Nick});
        no  -> {error, taken}
    end.

%% Send text to everyone except yourself.
send_message(Text) ->
    gen_server:cast(?MODULE, {send_message, self(), Text}).

%% List of nicks on all nodes. Runs in the client process: if the rooms called
%% each other, two of them could wait for one another forever (deadlock).
who() ->
    Nodes = [node(Room) || Room <- pg:get_members(?SCOPE, room)],
    {Replies, _BadNodes} = gen_server:multi_call(Nodes, ?MODULE, who, 2000),
    lists:append([Nicks || {_Node, Nicks} <- Replies]).

%%% ===== Callbacks =====

init([]) ->
    ok = pg:join(?SCOPE, room, self()),
    {_Ref, _Rooms} = pg:monitor(?SCOPE, room),          % tell me when rooms come and go
    {ok, #{}}.

handle_call({join, Nick}, {Pid, _Tag}, Members) ->
    monitor(process, Pid),                              % tell me when the client goes away
    broadcast_all(Members, [<<"*** ">>, Nick, <<" joined the room\r\n">>]),
    {reply, ok, Members#{Pid => Nick}};
handle_call(who, _From, Members) ->
    {reply, maps:values(Members), Members}.

handle_cast({send_message, From, Text}, Members) ->
    case Members of
        #{From := Nick} ->
            Others = maps:remove(From, Members),
            broadcast_all(Others, [<<"[">>, Nick, <<"] ">>, Text, <<"\r\n">>]);
        _ ->
            ok                                          % clients without a nick can't send
    end,
    {noreply, Members};
%% Forwarded from a room on another node: deliver locally, DON'T forward again.
handle_cast({forwarded, Message}, Members) ->
    broadcast(Members, Message),
    {noreply, Members}.

handle_info({'DOWN', _Ref, process, Pid, _Reason}, Members) ->
    case maps:take(Pid, Members) of
        {Nick, Others} ->
            broadcast_all(Others, [<<"*** ">>, Nick, <<" left the room\r\n">>]),
            {noreply, Others};
        error ->
            {noreply, Members}
    end;
%% From pg:monitor/2: a room on another node appeared or disappeared.
handle_info({_Ref, join, room, Rooms}, Members) ->
    announce_nodes(Rooms, <<" connected\r\n">>, Members),
    {noreply, Members};
handle_info({_Ref, leave, room, Rooms}, Members) ->
    announce_nodes(Rooms, <<" disconnected\r\n">>, Members),
    {noreply, Members}.

%%% ===== Internal =====

%% To the clients on this node and, through the other rooms, on all nodes.
broadcast_all(Members, Message) ->
    broadcast(Members, Message),
    [gen_server:cast(Room, {forwarded, Message})
     || Room <- pg:get_members(?SCOPE, room), Room =/= self()],
    ok.

announce_nodes(Rooms, What, Members) ->
    [broadcast(Members, [<<"*** node ">>, atom_to_binary(node(Room)), What])
     || Room <- Rooms],
    ok.

%% Only to the clients on this node.
broadcast(Members, Message) ->
    [chat_client:deliver(Pid, Message) || Pid <- maps:keys(Members)],
    ok.
