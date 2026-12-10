%%% Slušač (acceptor): otvara TCP port i prihvaća nove konekcije.
-module(chat_slusac).
-behaviour(gen_server).

-export([start_link/1]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2]).

start_link(Port) ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, Port, []).

init(Port) ->
    Opcije = [binary,               % podaci stižu kao binary, ne kao lista
              {packet, line},       % jedna poruka = jedan redak teksta
              {active, false},      % dok vlasnik ne kaže drukčije, ne šalji poruke
              {reuseaddr, true}],   % port se može odmah ponovno koristiti nakon restarta
    {ok, ListenSocket} = gen_tcp:listen(Port, Opcije),
    io:format("chat: slusam na portu ~p~n", [Port]),
    self() ! prihvati,              % ne blokiraj init; počni prihvaćati odmah nakon njega
    {ok, ListenSocket}.

handle_info(prihvati, ListenSocket) ->
    {ok, Socket} = gen_tcp:accept(ListenSocket),            % čeka novu konekciju
    {ok, Pid} = chat_klijent_sup:pokreni_klijenta(Socket),
    ok = gen_tcp:controlling_process(Socket, Pid),          % socket sada pripada klijentu
    chat_klijent:kreni(Pid),                                % tek sada smije čitati
    self() ! prihvati,                                      % sljedeća konekcija
    {noreply, ListenSocket}.

handle_call(_Zahtjev, _Od, S) -> {reply, ok, S}.
handle_cast(_Poruka, S) -> {noreply, S}.

terminate(_Razlog, ListenSocket) ->
    gen_tcp:close(ListenSocket).
