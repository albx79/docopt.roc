Docopt :: {}.{
    from_quote : Str -> Try(Docopt, [BadQuotedBytes(Str)])
    from_quote = |_input| crash "not implemented"

    parse : Docopt, List(a), (a -> Str) -> Try(t, [SyntaxError])
    parse = |_self, _args, _str_converter| crash "not implemented"
}
