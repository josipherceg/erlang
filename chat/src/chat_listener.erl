%%% Listener (acceptor): opens the TCP port and accepts new connections.
-module(chat_listener).
-behaviour(gen_server).

-export([start_link/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

start_link(Port) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Port, []).

init(Port) ->
    Options = [binary,               % data arrives as a binary, not as a list
               {packet, line},       % one message = one line of text
               {active, false},      % no messages until the owner says otherwise
               {reuseaddr, true}],   % the port can be reused right after a restart
    {ok, ListenSocket} = gen_tcp:listen(Port, Options),
    io:format("chat: listening on port ~p~n", [Port]),
    self() ! accept,                 % don't block init; start accepting right after it
    {ok, ListenSocket}.

handle_info(accept, ListenSocket) ->
    {ok, Socket} = gen_tcp:accept(ListenSocket),            % waits for a new connection
    {ok, Pid} = chat_client_sup:start_client(Socket),
    ok = gen_tcp:controlling_process(Socket, Pid),          % the socket now belongs to the client
    chat_client:activate(Pid),                              % only now may it start reading
    self() ! accept,                                        % next connection
    {noreply, ListenSocket}.

handle_call(_Request, _From, S) -> {reply, ok, S}.
handle_cast(_Message, S) -> {noreply, S}.

terminate(_Reason, ListenSocket) ->
    gen_tcp:close(ListenSocket).
