%% Lesson 3: processes and message passing — the heart of Erlang.
%%
%% Processes are extremely cheap (you can run millions). They share
%% no memory; they only talk by sending messages.
%%
%%   c(lesson3_processes).
%%   Pid = lesson3_processes:start_counter().
%%   lesson3_processes:increment(Pid).
%%   lesson3_processes:increment(Pid).
%%   lesson3_processes:get(Pid).        % -> 2
%%   lesson3_processes:ping_pong().
-module(lesson3_processes).
-export([start_counter/0, increment/1, get/1, ping_pong/0]).

%% spawn/1 starts a new process running the given function.
start_counter() ->
    spawn(fun() -> counter_loop(0) end).

%% A process "remembers" state by calling itself with the new value.
counter_loop(Count) ->
    receive
        increment ->
            counter_loop(Count + 1);
        {get, From} ->
            From ! {count, Count},
            counter_loop(Count);
        stop ->
            ok
    end.

%% `Pid ! Message` sends a message (asynchronous, never blocks).
increment(Pid) ->
    Pid ! increment,
    ok.

%% A request/reply: send our own Pid (self()) so the counter can answer.
get(Pid) ->
    Pid ! {get, self()},
    receive
        {count, N} -> N
    after 1000 ->
        timeout
    end.

%% Two processes bouncing a message back and forth.
ping_pong() ->
    Pong = spawn(fun pong/0),
    ping(3, Pong).

ping(0, Pong) ->
    Pong ! done,
    io:format("ping finished~n");
ping(N, Pong) ->
    Pong ! {ping, self()},
    receive
        pong -> io:format("ping got pong~n")
    end,
    ping(N - 1, Pong).

pong() ->
    receive
        {ping, From} ->
            io:format("pong got ping~n"),
            From ! pong,
            pong();
        done ->
            io:format("pong finished~n")
    end.
