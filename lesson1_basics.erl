%% Lesson 1: values, pattern matching, functions, recursion.
%%
%% In the Erlang shell (run `erl` in this folder):
%%   c(lesson1_basics).
%%   lesson1_basics:area({circle, 2}).
%%   lesson1_basics:factorial(10).
%%   lesson1_basics:len([a, b, c]).
%%   lesson1_basics:classify(-5).
-module(lesson1_basics).
-export([area/1, factorial/1, len/1, classify/1, greet/1]).

%% Data types you'll use everywhere:
%%   Atoms:    ok, error, circle      (constants, lowercase)
%%   Numbers:  42, 3.14
%%   Tuples:   {circle, 2}            (fixed-size groups)
%%   Lists:    [1, 2, 3]              (linked lists, [Head | Tail])
%%   Strings:  "hi" is a list of chars; <<"hi">> is a binary (preferred in apps)
%%   Variables start with an Uppercase letter and can be bound only ONCE.

%% A function can have several clauses. Erlang picks the first
%% one whose pattern matches the argument.
area({circle, R})       -> 3.14159 * R * R;
area({rect, W, H})      -> W * H;
area({square, S})       -> S * S.

%% Recursion replaces loops. Guards (`when ...`) add conditions.
factorial(0)             -> 1;
factorial(N) when N > 0  -> N * factorial(N - 1).

%% Taking a list apart with [Head | Tail].
%% `_` means "I don't care about this value".
len([])      -> 0;
len([_ | T]) -> 1 + len(T).

%% `case` and guards inside a function body.
classify(N) ->
    case N of
        0            -> zero;
        X when X < 0 -> negative;
        _            -> positive
    end.

%% Printing: ~s = string, ~p = any Erlang term, ~n = newline.
greet(Name) ->
    io:format("Hello, ~s!~n", [Name]).
