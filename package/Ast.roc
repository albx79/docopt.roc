Ast :: [].{
	Document : {
		introduction : Str,
		usage : List(Ast.Pattern),
		options : List(Ast.OptionDescription),
	}

	Pattern : { program : Str, expression : Ast.Expression }

	Expression := [
		Command(Str),
		Argument(Str),
		ShortOption(Str),
		LongOption(Str),
		StackedOptions(Str),
		OptionWithArgument(Str, Str),
		OptionsShortcut,
		Optional(Ast.Expression),
		Required(Ast.Expression),
		Either(List(Ast.Expression)),
		Sequence(List(Ast.Expression)),
		OneOrMore(Ast.Expression),
	]

	OptionDescription : {
		short : [Some(Str), None],
		long : [Some(Str), None],
		argument : [Some(Str), None],
		description : Str,
		default : [Some(Str), None],
	}
}
