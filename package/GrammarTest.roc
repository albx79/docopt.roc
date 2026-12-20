import Grammar
import Ast
import "../tests/basic.docopt" as basic : Str
import "../tests/my_program_1.docopt" as first : Str
import "../tests/my_program_2.docopt" as second : Str
import "../tests/my_program_3.docopt" as third : Str
import "../tests/myprog.docopt" as myprog : Str
import "../tests/naval-fate.docopt" as naval : Str

expect {
	doc = Grammar.parse(basic)?
	doc.usage.len() == 3 and doc.options.len() == 2 and doc.introduction.starts_with("Basic")
}
expect {
	doc = Grammar.parse(first)?
	doc.options.len() == 3 and match doc.usage {
		[{ program: "my_program", expression: Ast.Expression.Sequence([Ast.Expression.OptionsShortcut, Ast.Expression.Argument("path")]) }] => True
		_ => False
	}
}
expect Grammar.parse(second).is_ok()
expect {
	doc = Grammar.parse(third)?
	match doc.usage {
		[{ program: "my_program", expression: Ast.Expression.Sequence([Ast.Expression.Optional(Ast.Expression.StackedOptions("alh")), Ast.Expression.Argument("path")]) }] => True
		_ => False
	}
}
expect Grammar.parse(myprog).is_ok()
expect {
	doc = Grammar.parse(naval)?
	speed = doc.options.get(2)?
	doc.usage.len() == 6 and speed == { short: None, long: Some("speed"), argument: Some("kn"), description: "Speed in knots.", default: Some("10") }
}
expect {
	doc = Grammar.parse("Usage: tool [a (b|c)] <file>... | --help")?
	match doc.usage {
		[
			{
				program: "tool",
				expression: Ast.Expression.Either(
					[
						Ast.Expression.Sequence(
							[
								Ast.Expression.Optional(
									Ast.Expression.Sequence(
										[
											Ast.Expression.Command("a"),
											Ast.Expression.Required(Ast.Expression.Either([Ast.Expression.Command("b"), Ast.Expression.Command("c")])),
										],
									),
								),
								Ast.Expression.OneOrMore(Ast.Expression.Argument("file")),
							],
						),
						Ast.Expression.LongOption("help"),
					],
				),
			},
		] => True
		_ => False
	}
}
expect Grammar.parse("Usage: tool [--help").is_err()
expect Grammar.parse("Usage: tool a |").is_err()
expect Grammar.parse("Usage: tool --speed=<kn>\n\n--speed=<kn  Speed").is_err()
expect Grammar.parse("Usage:").is_err()
