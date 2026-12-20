import Ast
import parser.Parser

Grammar :: [].{
	parse : Str -> Try(Ast.Document, [MissingUsage, InvalidPattern(Str), InvalidOption(Str)])
	parse = |source| {
		var $intro = []
		var $usage = []
		var $options = []
		var $section = Introduction
		for raw in source.split_on("\n") {
			line = raw.trim()
			match $section {
				Introduction => {
					if line.starts_with("Usage:") {
						$section = Usage
						inline = line.drop_prefix("Usage:").trim()
						if !inline.is_empty() {
							$usage = $usage.append(parse_pattern(inline)?)
						}
					} else {
						$intro = $intro.append(raw)
					}
				}
				Usage => {
					if line == "Options:" {
						$section = Options
					} else if line.is_empty() {
						if !$usage.is_empty() {
							$section = Options
						}
					} else {
						$usage = $usage.append(parse_pattern(line)?)
					}
				}
				Options => {
					if !line.is_empty() and line != "Options:" {
						$options = $options.append(parse_option(line)?)
					}
				}
			}
		}
		if $usage.is_empty() {
			Err(MissingUsage)
		} else {
			Ok({ introduction: Str.join_with($intro, "\n").trim(), usage: $usage, options: $options })
		}
	}

	space = |b| b == ' ' or b == '\t'
	letter = |b| (b >= 'a' and b <= 'z') or (b >= 'A' and b <= 'Z')
	alnum = |b| letter(b) or (b >= '0' and b <= '9')
	word = |first, rest| {
		Parser.Utf8.codeunit_satisfies(first)
			.skip(Parser.chomp_while(rest))
			.span()
			.map(|bytes| Str.from_utf8(bytes) ?? "")
	}
	name = |{}| word(alnum, |b| alnum(b) or b == '_' or b == '-')
	spaces = |{}| Parser.Utf8.codeunit_satisfies(space).skip(Parser.chomp_while(space))
	after = |prefix, parser| Parser.const(|x| x).skip(Parser.Utf8.string(prefix)).keep(parser)
	argument = |{}| after("<", name({})).skip(Parser.Utf8.string(">"))
	long_name = |{}| after("--", name({}))

	parse_pattern = |line| {
		Parser.const(|program| |expression| { program, expression })
			.keep(name({}))
			.skip(spaces({}))
			.keep(expression_parser({}))
			.parse_str(line)
			.map_err(|_| InvalidPattern(line))
	}

	expression_parser = |{}| {
		nested = Parser.lazy(|_| expression_parser({}))
		atom = Parser.one_of([
			Parser.Utf8.string("[options]").map(|_| Ast.Expression.OptionsShortcut),
			after("[", nested).skip(Parser.Utf8.string("]")).map(|x| Ast.Expression.Optional(x)),
			after("(", nested).skip(Parser.Utf8.string(")")).map(|x| Ast.Expression.Required(x)),
			argument({}).map(|x| Ast.Expression.Argument(x)),
			Parser.const(
				|opt| |arg| match arg {
					Ok(a) => Ast.Expression.OptionWithArgument(opt, a)
					Err(_) => Ast.Expression.LongOption(opt)
				},
			).keep(long_name({})).keep(after("=", argument({})).maybe()),
			after("-", word(alnum, alnum)).map(
				|x| if x.to_utf8().len() == 1 {
					Ast.Expression.ShortOption(x)
				} else {
					Ast.Expression.StackedOptions(x)
				},
			),
			name({}).map(|x| Ast.Expression.Command(x)),
		])
		repeated = Parser.const(
			|x| |dots| if dots.is_ok() {
				Ast.Expression.OneOrMore(x)
			} else {
				x
			},
		)
			.keep(atom).keep(Parser.Utf8.string("...").maybe())
		sequence = repeated.sep_by_one_or_more(spaces({})).map(
			|xs| match xs {
				[x] => x
				_ => Ast.Expression.Sequence(xs)
			},
		)
		pipe = Parser.chomp_while(space).skip(Parser.Utf8.string("|")).skip(Parser.chomp_while(space))
		sequence.sep_by_one_or_more(pipe).map(
			|xs| match xs {
				[x] => x
				_ => Ast.Expression.Either(xs)
			},
		)
	}

	parse_option = |line| {
		short_name = after("-", Parser.Utf8.codeunit_satisfies(alnum).span().map(|bytes| Str.from_utf8(bytes) ?? ""))
		alias = Parser.Utf8.string(",").maybe().skip(Parser.Utf8.string(" "))
		names = Parser.one_of([
			Parser.const(|s| |l| { short: Some(s), long: Some(l) }).keep(short_name).skip(alias).keep(long_name({})),
			short_name.map(|s| { short: Some(s), long: None }),
			long_name({}).map(|l| { short: None, long: Some(l) }),
		])
		parsed = Parser.const(|opts| |arg| { opts, arg }).keep(names).keep(after("=", argument({})).maybe())
			.run_str(line).map_err(|_| InvalidOption(line))?
		if !parsed.rest.is_empty() and !parsed.rest.starts_with("  ") {
			return Err(InvalidOption(line))
		}
		text = parsed.rest.trim()
		match text.split_on("[default: ") {
			[description, suffix] => match suffix.split_on("]") {
				[value, ending] => Ok({ short: parsed.value.opts.short, long: parsed.value.opts.long, argument: optional(parsed.value.arg), description: Str.concat(description.trim(), ending), default: Some(value) })
				_ => Err(InvalidOption(line))
			}
			_ => Ok({ short: parsed.value.opts.short, long: parsed.value.opts.long, argument: optional(parsed.value.arg), description: text, default: None })
		}
	}

	optional = |result| match result {
		Ok(value) => Some(value)
		Err(_) => None
	}
}
