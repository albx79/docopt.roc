import Grammar

Docopt :: {}.{
	from_quote : Str -> Try(Docopt, [BadQuotedBytes(Str)])
	from_quote = |input| {
		_parsed = Grammar.parse(input).map_err(
			|e| BadQuotedBytes(
				match e {
					MissingUsage => "missing usage"
					InvalidPattern(p) => "invalid pattern ${p}"
					InvalidOption(o) => "invalid option ${o}"
				},
			),
		)?
		crash "not implemented"
	}

	parse : Docopt, List(a), (a -> Str) -> Try(t, [SyntaxError])
	parse = |_self, args, str_converter| {
		_args_utf8 = args.map(str_converter)

		crash "not implemented"
	}
}
