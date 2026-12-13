%%% One TCP connection. A Redis-like text protocol, one command per line:
%%%
%%%   SET key value             -> OK
%%%   SET key value EX 10       -> OK     (expires in 10 seconds)
%%%   GET key                   -> value | (nil)
%%%   DEL key                   -> 1 | 0
%%%   TTL key                   -> seconds | -1 (no expiry) | -2 (doesn't exist)
%%%   KEYS                      -> list of keys
%%%   QUIT
-module(kv_connection).
-behaviour(gen_server).

-export([start_link/1, activate/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2]).

start_link(Socket) ->
    gen_server:start_link(?MODULE, Socket, []).

activate(Pid) ->
    gen_server:cast(Pid, activate).

init(Socket) ->
    {ok, Socket}.

handle_cast(activate, Socket) ->
    inet:setopts(Socket, [{active, once}]),
    {noreply, Socket}.

handle_call(_Request, _From, Socket) ->
    {reply, ok, Socket}.

handle_info({tcp, Socket, Line}, Socket) ->
    Words = string:lexemes(string:trim(Line), " "),
    case execute(Words) of
        quit ->
            gen_tcp:send(Socket, <<"BYE\r\n">>),
            gen_tcp:close(Socket),
            {stop, normal, Socket};
        Reply ->
            gen_tcp:send(Socket, [Reply, <<"\r\n">>]),
            inet:setopts(Socket, [{active, once}]),
            {noreply, Socket}
    end;
handle_info({tcp_closed, _}, Socket) ->
    {stop, normal, Socket};
handle_info({tcp_error, _, _}, Socket) ->
    {stop, normal, Socket}.

%%% ===== Commands =====
%%% Pattern matching on the list of words. Commands are case-insensitive.

execute([Command | Args]) ->
    execute(string:uppercase(Command), Args);
execute([]) ->
    <<"ERR empty command">>.

execute(<<"SET">>, [K, V]) ->
    kv:set(K, V),
    <<"OK">>;
execute(<<"SET">>, [K, V, Ex, Seconds]) ->
    case {string:uppercase(Ex), string:to_integer(Seconds)} of
        {<<"EX">>, {S, <<>>}} when S > 0 ->
            kv:set(K, V, S * 1000),
            <<"OK">>;
        _ ->
            <<"ERR syntax: SET key value EX seconds">>
    end;
execute(<<"GET">>, [K]) ->
    case kv:find(K) of
        {ok, V}   -> V;
        not_found -> <<"(nil)">>
    end;
execute(<<"DEL">>, [K]) ->
    case kv:delete(K) of
        true  -> <<"1">>;
        false -> <<"0">>
    end;
execute(<<"TTL">>, [K]) ->
    case kv:ttl(K) of
        infinity  -> <<"-1">>;
        not_found -> <<"-2">>;
        Ms        -> integer_to_binary((Ms + 999) div 1000)   % round up
    end;
execute(<<"KEYS">>, []) ->
    case kv:keys() of
        []   -> <<"(empty)">>;
        Keys -> lists:join(<<" ">>, lists:sort(Keys))
    end;
execute(<<"QUIT">>, []) ->
    quit;
execute(Command, _) ->
    [<<"ERR unknown command or wrong arguments: ">>, Command].
