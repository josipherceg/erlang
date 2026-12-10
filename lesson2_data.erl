%% Lesson 2: working with collections — higher-order functions,
%% list comprehensions, and maps.
%%
%%   c(lesson2_data).
%%   lesson2_data:doubles([1, 2, 3]).
%%   lesson2_data:evens(lists:seq(1, 10)).
%%   lesson2_data:sum([1, 2, 3, 4]).
%%   P = lesson2_data:new_person("Ana", 30).
%%   lesson2_data:birthday(P).
%%   lesson2_data:word_count("the cat and the hat").
-module(lesson2_data).
-export([doubles/1, evens/1, sum/1, new_person/2, birthday/1, word_count/1]).

%% Anonymous functions: fun(Args) -> Body end
doubles(List) ->
    lists:map(fun(X) -> X * 2 end, List).

%% List comprehension: [Expression || Generator, Filter]
evens(List) ->
    [X || X <- List, X rem 2 =:= 0].

%% foldl walks the list carrying an accumulator (like reduce).
sum(List) ->
    lists:foldl(fun(X, Acc) -> X + Acc end, 0, List).

%% Maps are key-value dictionaries.
new_person(Name, Age) ->
    #{name => Name, age => Age}.

%% Match a key out of a map, and "update" it with :=
%% (data is immutable — this returns a NEW map).
birthday(#{age := Age} = Person) ->
    Person#{age := Age + 1}.

%% Putting it together: count words using a map as accumulator.
word_count(Text) ->
    Words = string:lexemes(Text, " "),
    lists:foldl(
      fun(W, Counts) -> maps:update_with(W, fun(C) -> C + 1 end, 1, Counts) end,
      #{},
      Words).
