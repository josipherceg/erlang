%% Lesson 4: OTP gen_server — the "real app" way to write a process.
%%
%% Lesson 3's counter hand-wrote a receive loop. gen_server is the
%% standard, battle-tested version of that loop: you only write the
%% callbacks (init, handle_call, handle_cast) and OTP handles the rest,
%% including timeouts, errors, and supervision.
%%
%%   c(lesson4_todo_server).
%%   lesson4_todo_server:start_link().
%%   lesson4_todo_server:add("buy milk").
%%   lesson4_todo_server:add("learn OTP").
%%   lesson4_todo_server:list().
%%   lesson4_todo_server:done(1).
%%   lesson4_todo_server:list().
-module(lesson4_todo_server).
-behaviour(gen_server).

%% Public API
-export([start_link/0, add/1, list/0, done/1]).
%% gen_server callbacks
-export([init/1, handle_call/3, handle_cast/2]).

%% ---- API: what other code calls ------------------------------------

start_link() ->
    %% Registers the process under the name ?MODULE so we don't need a Pid.
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

add(Text) ->
    gen_server:call(?MODULE, {add, Text}).   % call = waits for a reply

list() ->
    gen_server:call(?MODULE, list).

done(Id) ->
    gen_server:cast(?MODULE, {done, Id}).    % cast = fire and forget

%% ---- Callbacks: run inside the server process ----------------------

%% State: the next id plus a map of Id => #{text, done}.
init([]) ->
    {ok, #{next_id => 1, todos => #{}}}.

handle_call({add, Text}, _From, #{next_id := Id, todos := Todos} = State) ->
    NewTodos = Todos#{Id => #{text => Text, done => false}},
    {reply, {ok, Id}, State#{next_id := Id + 1, todos := NewTodos}};
handle_call(list, _From, #{todos := Todos} = State) ->
    Items = [{Id, T, D} || {Id, #{text := T, done := D}} <- lists:sort(maps:to_list(Todos))],
    {reply, Items, State}.

handle_cast({done, Id}, #{todos := Todos} = State) ->
    case Todos of
        #{Id := Todo} ->
            {noreply, State#{todos := Todos#{Id := Todo#{done := true}}}};
        _ ->
            {noreply, State}
    end.
