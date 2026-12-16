%%% Starts two real Erlang nodes (with peer) and talks to them over TCP.
%%% Run with: rebar3 eunit --sname test@localhost --setcookie demo
-module(chat_cluster_tests).
-include_lib("eunit/include/eunit.hrl").

-define(PORT_A, 15551).
-define(PORT_B, 15552).

cluster_test_() ->
    {foreach, fun start/0, fun stop/1,
     [fun(C) -> {timeout, 20, {"message crosses nodes", fun() -> message(C) end}} end,
      fun(C) -> {timeout, 20, {"nick is unique in the cluster", fun() -> unique_nick(C) end}} end,
      fun(C) -> {timeout, 20, {"the other node survives a crash", fun() -> node_crash(C) end}} end]}.

start() ->
    ?assert(is_alive()),                              % needs --sname
    {PeerA, NodeA} = start_node(chat_a, ?PORT_A),
    {PeerB, NodeB} = start_node(chat_b, ?PORT_B),
    pong = erpc:call(NodeB, net_adm, ping, [NodeA]),
    ok = erpc:call(NodeB, global, sync, []),          % names are shared only after a sync
    wait(fun() -> [2, 2] =:= [length(erpc:call(N, pg, get_members, [chat_pg, room]))
                              || N <- [NodeA, NodeB]] end),
    #{a => PeerA, b => PeerB}.

stop(#{a := A, b := B}) ->
    [peer:stop(P) || P <- [A, B], is_process_alive(P)].   % a test may have stopped one

start_node(Name, Port) ->
    {ok, Peer, Node} = peer:start(#{
        name => Name, host => "localhost",
        args => ["-setcookie", atom_to_list(erlang:get_cookie()), "-pa" | code:get_path()]}),
    ok = erpc:call(Node, application, load, [chat]),
    ok = erpc:call(Node, application, set_env, [chat, port, Port]),
    {ok, _} = erpc:call(Node, application, ensure_all_started, [chat]),
    {Peer, Node}.

message(_) ->
    Ana = join(?PORT_A, "Ana"),
    Ivo = join(?PORT_B, "Ivo"),
    expect(Ana, <<"*** Ivo joined the room">>),
    send(Ana, "hello"),
    expect(Ivo, <<"[Ana] hello">>),
    send(Ivo, "/who"),
    <<"In the room: ", Names/binary>> = line(Ivo),
    ?assertEqual([<<"Ana">>, <<"Ivo">>], lists:sort(binary:split(Names, <<", ">>, [global]))).

unique_nick(_) ->
    Ana = join(?PORT_A, "Ana"),
    Other = connect(?PORT_B),
    send(Other, "Ana"),
    expect(Other, <<"That nick is taken. Try another one:">>),
    send(Ana, "/quit"),
    wait(fun() ->                                     % the nick is free once Ana is gone
        send(Other, "Ana"),
        line(Other) =:= <<"Hi Ana! Commands: /who, /quit">>
    end).

node_crash(#{a := PeerA}) ->
    _Ana = join(?PORT_A, "Ana"),
    Ivo = join(?PORT_B, "Ivo"),
    peer:stop(PeerA),
    expect(Ivo, <<"*** node chat_a@localhost disconnected">>),
    send(Ivo, "/who"),
    expect(Ivo, <<"In the room: Ivo">>).

%%% ===== Helpers =====

connect(Port) ->
    {ok, S} = gen_tcp:connect("localhost", Port, [binary, {packet, line}, {active, false}]),
    expect(S, <<"Welcome to Erlang chat! Enter your nick:">>),
    S.

join(Port, Nick) ->
    S = connect(Port),
    send(S, Nick),
    expect(S, iolist_to_binary(["Hi ", Nick, "! Commands: /who, /quit"])),
    S.

send(S, Text) -> ok = gen_tcp:send(S, [Text, "\r\n"]).

line(S) ->
    {ok, Line} = gen_tcp:recv(S, 0, 5000),
    string:trim(Line).

expect(S, Expected) -> ?assertEqual(Expected, line(S)).

wait(Condition) -> wait(Condition, 50).
wait(_, 0) -> error(timeout);
wait(Condition, N) ->
    case Condition() of
        true  -> ok;
        false -> timer:sleep(50), wait(Condition, N - 1)
    end.
