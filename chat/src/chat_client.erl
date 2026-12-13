%%% One process per TCP connection. Reads lines from the user and sends messages to them.
%%% State: #{socket => Socket, nick => undefined | binary()}.
-module(chat_client).
-behaviour(gen_server).

-export([start_link/1, activate/1, deliver/2]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

%%% ===== API =====

start_link(Socket) ->
    gen_server:start_link(?MODULE, Socket, []).        % no name: there are many clients

%% The listener has handed over the socket, so the client may start reading.
activate(Pid) ->
    gen_server:cast(Pid, activate).

%% The room sends a message to the user.
deliver(Pid, Message) ->
    gen_server:cast(Pid, {deliver, Message}).

%%% ===== Callbacks =====

init(Socket) ->
    {ok, #{socket => Socket, nick => undefined}}.

handle_cast(activate, S = #{socket := Socket}) ->
    write(Socket, <<"Welcome to Erlang chat! Enter your nick:\r\n">>),
    next_line(Socket),
    {noreply, S};
handle_cast({deliver, Message}, S = #{socket := Socket}) ->
    write(Socket, Message),
    {noreply, S}.

handle_call(_Request, _From, S) ->
    {reply, ok, S}.

%% A line of text has arrived from the network.
handle_info({tcp, Socket, Line}, S) ->
    Text = string:trim(Line),                           % strip \r\n and spaces
    case handle_line(Text, S) of
        {continue, NewS} ->
            next_line(Socket),
            {noreply, NewS};
        quit ->
            gen_tcp:close(Socket),
            {stop, normal, S}
    end;
handle_info({tcp_closed, _Socket}, S) ->
    {stop, normal, S};                                  % the user closed the connection
handle_info({tcp_error, _Socket, _Reason}, S) ->
    {stop, normal, S}.

%%% ===== Internal =====

%% No nick yet: the first line is the nick.
handle_line(<<>>, S = #{nick := undefined, socket := Socket}) ->
    write(Socket, <<"The nick can't be empty. Enter your nick:\r\n">>),
    {continue, S};
handle_line(Nick, S = #{nick := undefined, socket := Socket}) ->
    case chat_room:join(Nick) of
        ok ->
            write(Socket, [<<"Hi ">>, Nick,
                           <<"! Commands: /who, /quit\r\n">>]),
            {continue, S#{nick := Nick}};
        {error, taken} ->
            write(Socket, <<"That nick is taken. Try another one:\r\n">>),
            {continue, S}
    end;
%% Joined user: commands or a regular message.
handle_line(<<"/quit">>, _S) ->
    quit;
handle_line(<<"/who">>, S = #{socket := Socket}) ->
    Names = lists:join(<<", ">>, chat_room:who()),
    write(Socket, [<<"In the room: ">>, Names, <<"\r\n">>]),
    {continue, S};
handle_line(<<"/", _/binary>>, S = #{socket := Socket}) ->
    write(Socket, <<"Unknown command. Commands: /who, /quit\r\n">>),
    {continue, S};
handle_line(<<>>, S) ->
    {continue, S};                                      % empty line: ignore it
handle_line(Text, S) ->
    chat_room:send_message(Text),
    {continue, S}.

write(Socket, Data) ->
    gen_tcp:send(Socket, Data).

%% {active, once}: deliver ONLY the next line as a {tcp, ...} message.
next_line(Socket) ->
    inet:setopts(Socket, [{active, once}]).
