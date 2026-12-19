# Conversation: docopt, CodeSynthesis CLI, and a Roc-native parser

## User

compare docopt vs codesynthesis cli

## Assistant

**docopt and CodeSynthesis CLI take fundamentally different approaches to declarative command-line parsing in C++.**

- **docopt:** Write the help message, and the library interprets it as a grammar for parsing arguments at runtime.
- **CodeSynthesis CLI:** Write a typed interface definition in a `.cli` file, and a compiler generates the C++ parser and documentation ahead of time.

Both aim to establish a single source of truth for the command-line interface, but docopt prioritizes **expressive syntax**, whereas CodeSynthesis CLI prioritizes **static typing and code generation**.

### 1. Feature comparison

| Feature | docopt.cpp | CodeSynthesis CLI |
|---|---|---|
| Philosophy | Documentation-first | Schema-first |
| Interface definition | Usage/help text | C++-like DSL |
| Parser generation | Runtime | Build time |
| Type safety | Limited | Strong, static typing |
| Parsed result | Map of variant-like values | Generated C++ class |
| Custom C++ types | Manual conversion | Native support through parsers |
| Default values | Supported | Typed C++ defaults |
| Subcommands | Declarative grammar | Manual dispatch |
| Positional arguments | Declarative | Application-managed |
| Mutually exclusive options | Declarative | Application-managed |
| Required arguments and combinations | Declarative | Application-managed |
| Repeated arguments | Supported | Supported |
| STL containers | Limited | Vector, set, map |
| Option class inheritance | No | Yes |
| Options-file support | Manual | Built-in scanner support |
| Help formatting | Completely user-controlled | Generated |
| Man page generation | No built-in generator | Yes |
| HTML documentation | No built-in generator | Yes |
| Additional code-generation step | No | Yes |
| External runtime library | Normally linked | Not required; runtime code can be generated |
| License | MIT / Boost | MIT |

Sources: docopt.cpp repository and CodeSynthesis CLI documentation. ([github.com](https://github.com/docopt/docopt.cpp))

### 2. Code comparison

Suppose we want to implement this interface:

```bash
backup <source> <destination> --threads=4 --verbose
```

#### docopt

Everything starts with the help message:

```cpp
#include "docopt.h"

static const char USAGE[] = R"(
Usage:
    backup <source> <destination> [--threads=<n>] [-v]
    backup (-h | --help)

Options:
    --threads=<n>   Number of threads [default: 4].
    -v --verbose    Enable verbose output.
    -h --help       Show help.
)";

int main(int argc, char** argv)
{
    auto args = docopt::docopt(
        USAGE, {argv + 1, argv + argc});

    auto source = args.at("<source>").asString();
    auto destination = args.at("<destination>").asString();

    int threads = std::stoi(
        args.at("--threads").asString());

    bool verbose = args.at("--verbose").asBool();
}
```

The advantage is that the usage grammar already validates the presence of the source and destination arguments.

The disadvantage is that:

```cpp
args.at("--threads")
```

is a string-based lookup. Misspellings and incorrect value conversions are detected at runtime.

#### CodeSynthesis CLI

First, define `options.cli`:

```cpp
class options
{
    bool --help | -h
    {
        "Show help."
    };

    int --threads = 4
    {
        "<n>",
        "Number of threads."
    };

    bool --verbose | -v
    {
        "Enable verbose output."
    };
};
```

Generate the parser:

```bash
cli options.cli
```

Generated files:

```text
options.hxx
options.ixx
options.cxx
```

Use the generated class:

```cpp
#include "options.hxx"

int main(int argc, char** argv)
{
    int end;
    options opts(argc, argv, end);

    if (opts.help())
    {
        options::print_usage(std::cout);
        return 0;
    }

    if (argc - end != 2)
        return 1;

    std::string source = argv[end];
    std::string destination = argv[end + 1];

    int threads = opts.threads();
    bool verbose = opts.verbose();
}
```

The advantage is the native C++ interface:

```cpp
opts.threads();
opts.verbose();
```

You get IDE autocompletion, compile-time checking, typed values and easier refactoring. The trade-off is that positional arguments need separate handling. ([codesynthesis.com](https://codesynthesis.com/projects/cli/doc/guide/cli-guide.pdf))

### 3. Grammar expressiveness

**Winner: docopt.**

Consider a Git-style command-line interface:

```text
Usage:
    app add <file>...
    app remove <file>...
    app export (--json | --xml) [-o <file>]
    app server [--port=<n>]
    app --version
```

docopt can express all of these directly:

- Subcommands and nested subcommands.
- Mutually exclusive arguments.
- Required and optional arguments.
- Repetition.
- Alternative invocation patterns.
- Dependencies between arguments through grammar.

With CodeSynthesis CLI, much of this logic must be implemented in C++.

docopt is effectively a **command-line grammar interpreter**, while CodeSynthesis CLI is primarily a **typed option parser generator**.

### 4. Type safety and architectural scalability

**Winner: CodeSynthesis CLI.**

CodeSynthesis CLI allows you to define reusable option classes:

```cpp
include <string>;
include <vector>;

class common_options
{
    bool --verbose | -v;
    int --threads = 4;
};

class server_options : common_options
{
    unsigned int --port = 8080;
    std::string --host = "localhost";
};

class client_options : common_options
{
    std::vector<std::string> --endpoint;
};
```

It also supports custom C++ types that can be parsed through stream extraction, along with standard containers.

This makes it particularly attractive for large applications with shared configuration structures and multiple components.

### 5. Runtime performance

**Expected winner: CodeSynthesis CLI.**

| Operation | docopt | CodeSynthesis CLI |
|---|---|---|
| Processing interface definition | Runtime | Build time |
| Argument matching | Generic grammar matching | Generated parser |
| Type conversion | Mostly application-managed | During parsing |
| Result storage | Generic map | Typed members |
| Access to parsed values | Map lookup | Direct accessor |

Conceptually:

```text
docopt:
    Help text → Grammar → Argument matching → Value map

CodeSynthesis CLI:
    Schema → Generated C++ parser     (build time)
    Arguments → Typed object          (runtime)
```

CodeSynthesis CLI should have lower parsing overhead because it does not need to interpret a help grammar at startup. However, I have not benchmarked either implementation, and for most command-line applications the difference is unlikely to matter.

### 6. Maintainability and build integration

| Criterion | Winner |
|---|---|
| Minimal build complexity | docopt |
| IDE support | CodeSynthesis CLI |
| Refactoring safety | CodeSynthesis CLI |
| Human-readable interface specification | docopt |
| Reusable option definitions | CodeSynthesis CLI |
| Complex invocation syntax | docopt |
| Documentation generation | CodeSynthesis CLI |
| Self-contained generated parser | CodeSynthesis CLI |
| Language-independent specification | docopt |

CodeSynthesis CLI has an additional interesting advantage: you can commit the generated C++ files to your repository, so downstream consumers do not necessarily need to install the CLI compiler.

Regarding project maintenance, docopt.cpp's latest listed release is v0.6.3, which is relatively old. I could verify CodeSynthesis CLI's documented architecture but not its current upstream release history. ([github.com](https://github.com/docopt/docopt.cpp/releases))

### 7. Overall assessment

| Category | docopt | CodeSynthesis CLI |
|---|---:|---:|
| Simplicity | 10/10 | 7/10 |
| Grammar expressiveness | 10/10 | 5/10 |
| Type safety | 4/10 | 10/10 |
| Architectural scalability | 6/10 | 9/10 |
| Documentation generation | 6/10 | 10/10 |
| Build simplicity | 9/10 | 6/10 |
| Customization | 6/10 | 9/10 |

These are qualitative assessments, not measured benchmark scores.

### Which would I choose?

| Project | Choice |
|---|---|
| Small Unix utility | docopt |
| Git-style command-line application | docopt |
| Large industrial C++ application | CodeSynthesis CLI |
| Embedded application | CodeSynthesis CLI, subject to resource constraints |
| Compiler or developer toolchain | CodeSynthesis CLI |
| Cross-language CLI specification | docopt |
| Long-lived, strongly typed C++ codebase | CodeSynthesis CLI |

For a new modern C++ project, I would also evaluate **CLI11**, which combines typed parsing, declarative subcommands, validation and option dependencies without requiring an external code generator.

The most interesting architectural solution, however, would combine the strengths of both:

**docopt's expressive grammar + CodeSynthesis CLI's ahead-of-time generation of strongly typed C++ classes.**

That would provide grammar validation, static typing, generated documentation and no runtime grammar interpretation.

---

## User

ok, forget about codesynthesis and c++. I'm using Roc, and I want a docopt parser for Roc.

The idea: combine Roc's compile-time function evaluation and `parser_for` capabilities, in order to parse a static docopt definition. The tool builds a parser that can read cli arguments and populate structs, lists, and tagged unions. Roc infers the actual type from usage, so you never really have to declare any type, but you get the type safety of codesynthesis. Doable? Yes. Easy? Actually, not terribly difficult once you know how to parse a string (to create an AST from the docopt definition) and implement a `parser_for` method (which is black magic to me).

Sources:

- docopt homepage [http://docopt.org/](http://docopt.org/)
- docopt haskell implementation [https://github.com/docopt/docopt.hs](https://github.com/docopt/docopt.hs)
- advance parsing in Roc [https://roc-lang.org/examples/AdvancedParsing/README](https://roc-lang.org/examples/AdvancedParsing/README)

## Assistant

Yes — **this is a very good fit for Roc's type-directed parsing system**, and it should be possible to implement it entirely as a Roc package, without an external code generator or compiler modifications.

There is, however, one important distinction:

- Roc can infer the output type from how the application uses the parsed arguments.
- Roc can evaluate the docopt specification at compile time.
- Roc cannot infer an arbitrary record or tag union type *from the contents of a string alone*.

The third point doesn't invalidate your idea. It just determines the direction in which type information flows.

Roc's documentation explicitly supports custom parsing formats implemented by third-party packages, automatic parser derivation for structural types, and compile-time assembly of specialized parsers. These are precisely the mechanisms you need. ([roc-lang.org](https://roc-lang.org/docs/stable/langref/parsers/))

### 1. What the ideal API could look like

Imagine a package called `Docopt`.

```roc
usage =
    """
    Usage:
      backup <source> <destination> [--threads=<n>] [--verbose]

    Options:
      --threads=<n>  Number of threads [default: 4].
      --verbose      Enable verbose output.
    """

parse_args = Docopt.parser(usage)
```

Application code could then use it like this:

```roc
run! = |argv| {
    args = parse_args(argv)?

    backup!(
        args.source,
        args.destination,
        args.threads,
        args.verbose,
    )
}
```

Assuming `backup!` constrains the argument types appropriately, Roc could infer the parser's output type as:

```roc
{
    source : Str,
    destination : Str,
    threads : U64,
    verbose : Bool,
}
```

No explicit type declaration. No string-based lookups. No casts or manual conversions in application code.

Even better, the same docopt definition could parse `threads` into a `U8`, `U64`, or a custom nominal type, depending on the application's requirements.

This is something conventional docopt implementations do not generally provide.

The proposed API and examples below are design sketches, not an already implemented or compiler-tested Roc package.

### 2. Understanding `parser_for`: the black magic

The key insight is that **you don't need to implement `parser_for` for records, lists or tag unions yourself. Roc already derives those implementations.**

Instead, you implement a parsing format that the derived parsers know how to interact with.

Think of it as an inversion of control:

```text
Your library knows:
    - The docopt grammar
    - The command-line arguments
    - How to extract values
    - How to convert primitive values

The Roc compiler knows:
    - The destination type
    - The record fields
    - The tag union variants
    - The types of individual fields
    - How to construct the resulting value
```

The `parser_for` mechanism connects these two worlds.

For example, when Roc needs to construct:

```roc
{
    port : U16,
    verbose : Bool,
    files : List(Str),
}
```

the derived parser drives your format through operations such as:

```text
parse_record_start
    parse_record_field
        parse_u16
    parse_record_field
        parse_bool
    parse_record_field
        parse_list_start
            parse_str
            parse_str
        ...
```

Your format supplies the values. Roc constructs the record.

The compiler is effectively doing the structural metaprogramming for you.

I checked Roc's actual compiler source, and its built-in HTTP header parser works exactly along these lines. It is an excellent starting point for your implementation. ([raw.githubusercontent.com](https://raw.githubusercontent.com/roc-lang/roc/main/src/build/roc/Builtin.roc))

### 3. Proposed architecture

I would separate the implementation into three independent layers.

```text
                   COMPILE TIME
┌──────────────────────────────────────────┐
│                                          │
│  Docopt definition                       │
│         │                                │
│         ▼                                │
│  Grammar parser ──► AST                  │
│                     │                    │
│                     ▼                    │
│              Compiled grammar            │
│                     │                    │
│                     ▼                    │
│              Specialized parser ◄── Type │
│                                          │
└─────────────────────┬────────────────────┘
                      │
                   RUNTIME
┌─────────────────────▼────────────────────┐
│                                          │
│  List(Str)                               │
│      │                                   │
│      ▼                                   │
│  Tokenizer                               │
│      │                                   │
│      ▼                                   │
│  Grammar matcher                         │
│      │                                   │
│      ▼                                   │
│  Captured arguments                      │
│      │                                   │
│      ▼                                   │
│  Roc-derived parser                      │
│      │                                   │
│      ▼                                   │
│  Typed Roc value                         │
│                                          │
└──────────────────────────────────────────┘
```

| Module | Responsibility |
|---|---|
| `Grammar.roc` | Parse the docopt definition |
| `Ast.roc` | Represent the grammar |
| `Compiler.roc` | Normalize and validate the grammar |
| `Tokenizer.roc` | Process command-line tokens |
| `Matcher.roc` | Match arguments against the grammar |
| `Encoding.roc` | Bridge captured arguments and Roc's derived parsers |
| `Docopt.roc` | Public API |

Everything except the interpretation of actual command-line arguments can potentially be prepared at compile time.

### 4. Parsing the docopt grammar

This is arguably the most straightforward part.

Docopt's grammar is small enough to implement using recursive descent or parser combinators.

A conceptual AST could look like:

```roc
Pattern : [
    Sequence(List(Pattern)),
    Alternative(List(Pattern)),
    Optional(Pattern),
    OneOrMore(Pattern),
    Command(Str),
    Argument(Str),
    Option(Str),
    OptionsShortcut,
]
```

For example:

```text
Usage:
  tool copy <source> <destination> [--force]
  tool remove <file>...
```

Would become approximately:

```roc
Alternative([
    Sequence([
        Command("copy"),
        Argument("source"),
        Argument("destination"),
        Optional(Option("force")),
    ]),
    Sequence([
        Command("remove"),
        OneOrMore(Argument("file")),
    ]),
])
```

The grammar parser itself only requires a handful of operations:

| Syntax | AST node |
|---|---|
| `a b` | `Sequence` |
| `a \| b` | `Alternative` |
| `[a]` | `Optional` |
| `(a b)` | Grouped sequence |
| `a...` | `OneOrMore` |
| `<file>` | `Argument` |
| `--verbose` | `Option` |
| `copy` | `Command` |
| `[options]` | `OptionsShortcut` |

Option descriptions should be parsed separately because they contain additional information:

```roc
OptionSpec : {
    name : Str,
    aliases : List(Str),
    takes_value : Bool,
    default : Try(Str, [Missing]),
}
```

The Haskell implementation is a useful reference here, particularly because it already separates grammar parsing from argument matching. It also supports embedding the grammar at compile time through quasiquotation. ([github.com](https://github.com/docopt/docopt.hs))

### 5. The intermediate representation

I would initially resist the temptation to construct typed Roc values directly while matching the grammar.

Instead, introduce a small intermediate representation:

```roc
Value : [
    Flag(Bool),
    Count(U64),
    Scalar(Str),
    Multiple(List(Str)),
    Absent,
]
```

A successful match produces something conceptually like:

```roc
{
    command: ["copy"],
    captures: [
        ("source", Scalar("a.txt")),
        ("destination", Scalar("b.txt")),
        ("force", Flag(True)),
    ],
}
```

This representation is internal to the library. Users never need to interact with it.

The reason for introducing it is that docopt matching and typed decoding have fundamentally different responsibilities.

For example:

```bash
tool --port=99999
```

The grammar might accept it because `--port` takes a value.

However, if the inferred type is `U16`, the decoding stage must reject it because the number is out of range.

Separating these stages makes the implementation simpler, more testable, and independent of Roc's parser machinery.

### 6. Implementing the custom encoding

This is the most interesting part.

Having examined Roc's HTTP header implementation, I would model the public API on it.

The core signature would be approximately:

```roc
parser : Str -> (List(Str) -> Try(output, ParseError))
    where [
        output.parser_for :
            DocoptEncoding ->
                (DocoptState ->
                    Try(
                        { value : output, rest : DocoptState },
                        ParseError,
                    )
                ),
    ]
```

The implementation would follow this structure:

```roc
parser = |usage| {
    grammar = Grammar.compile_or_crash(usage)

    Output : output
    decode = Output.parser_for(DocoptEncoding.Default)

    |argv| {
        matched = Matcher.match_args(grammar, argv)?
        state = make_state(matched)
        parsed = decode(state)?

        Ok(parsed.value)
    }
}
```

The important line is:

```roc
decode = Output.parser_for(DocoptEncoding.Default)
```

This is not hypothetical Roc syntax invented for the package. The built-in HTTP header and JSON parser implementations use the same local type-alias and static-dispatch pattern. The surrounding docopt-specific functions are, of course, proposed implementations. ([raw.githubusercontent.com](https://raw.githubusercontent.com/roc-lang/roc/main/src/build/roc/Builtin.roc))

Your custom encoding would progressively implement the following methods:

| Method | Purpose |
|---|---|
| `parse_str` | Extract a string argument |
| `parse_bool` | Extract a flag |
| `parse_u8` | Convert a captured value to `U8` |
| `parse_u16` | Convert a captured value to `U16` |
| `parse_u64` | Convert a captured value or counter |
| `parse_record_start` | Begin reading captured fields |
| `parse_record_field` | Identify the next field |
| `parse_record_after_field` | Advance the cursor |
| `skip_record_field` | Consume an unused field |
| `missing_field` | Construct a missing-field error |
| `parse_list_start` | Begin reading repeated arguments |
| `parse_list_next` | Read the next list item when needed |
| `parse_tag_union` | Select a command or alternative |

You don't even need to implement every method initially. Roc's format protocol only requires the methods used by the destination types being parsed.

#### Field name mapping

A simple convention would be:

| Docopt name | Roc field |
|---|---|
| `<file>` | `file` |
| `<input-file>` | `input_file` |
| `--verbose` | `verbose` |
| `--output-dir` | `output_dir` |
| `--dry-run` | `dry_run` |
| `-v --verbose` | `verbose` |

Roc's HTTP header parser already implements an analogous conversion between hyphenated header names and Roc record fields.

That makes it a particularly relevant implementation to study.

### 7. Tag unions: where this becomes really powerful

I think this is the killer feature of a Roc-native docopt implementation.

Consider:

```text
Usage:
  app add <file>...
  app remove <file> [--force]
  app serve [--port=<n>]

Options:
  --force       Force removal.
  --port=<n>    Listening port [default: 8080].
```

Traditional docopt returns a flat collection of arguments and flags.

But in Roc, you could write:

```roc
parse_args = Docopt.parser(usage)

run! = |argv| {
    match parse_args(argv)? {
        Add({ file }) =>
            add_files!(file)

        Remove({ file, force }) =>
            remove_file!(file, force)

        Serve({ port }) =>
            serve!(port)
    }
}
```

The inferred type could be:

```roc
[
    Add({
        file : List(Str),
    }),
    Remove({
        file : Str,
        force : Bool,
    }),
    Serve({
        port : U16,
    }),
]
```

Notice something interesting: `file` has a different type in different commands.

With a flat representation, this is awkward. With tag unions, it is natural.

Roc already exposes an `Encoding.ParseTagUnionSpec` interface that allows a custom format to select a tag by name and supply the input state for its payload parsers. You would map the matched docopt command to the corresponding Roc tag. ([roc-lang.org](https://roc-lang.org/docs/stable/langref/parsers/))

This means you can represent mutually exclusive CLI operations as mutually exclusive program states.

You cannot accidentally access `port` when executing `Remove`, because that field does not exist in the corresponding record.

#### Nested commands

The same approach could potentially support:

```text
Usage:
  app remote add <name> <url>
  app remote remove <name>
  app status
```

As:

```roc
[
    Remote([
        Add({ name : Str, url : Str }),
        Remove({ name : Str }),
    ]),
    Status,
]
```

Nested unions would require an explicit command-to-tag mapping convention, but they fit naturally into the architecture.

### 8. Compile-time validation: the subtle limitation

There are several different kinds of compile-time guarantees here, and it's important not to confuse them.

| Check | Possible at compile time? |
|---|---|
| Docopt grammar syntax is valid | Yes |
| Option definitions are consistent | Yes |
| Grammar AST construction | Yes |
| Grammar normalization | Yes |
| Parser assembly | Yes |
| Result type inference | Yes |
| Destination type supports parsing | Yes |
| Application accesses valid fields of its inferred type | Yes |
| Actual argument values fit their types | Runtime |
| Destination fields exist in the docopt grammar | Requires additional validation |
| Every grammar alternative has a corresponding Roc tag | Requires additional validation |

For example:

```roc
usage =
    """
    Usage:
      app --verbose
    """

parse_args = Docopt.parser(usage)
```

Suppose the programmer writes:

```roc
args = parse_args(argv)?
log!(args.verbsoe)
```

The compiler could infer a record containing `verbsoe`, even though that field doesn't exist in the docopt specification.

Without additional validation, the mismatch would be discovered when parsing, not necessarily when compiling.

This is because:

```text
Static value ≠ Type-level value
```

Compile-time evaluation does not, by itself, introduce dependent types.

Roc does expose record field metadata through `Encoding.FieldName.FieldNames`, which makes investigating stronger schema validation worthwhile. However, I have not established that the current parser API exposes all the required field and tag metadata during parser construction rather than during decoding.

I would consider this enhanced validation a second-stage feature, not a prerequisite for the package.

### 9. Handling optionality and repetition

Roc offers several interesting representations for optional CLI arguments.

| Docopt pattern | Possible Roc type |
|---|---|
| `--verbose` | `Bool` |
| `-v...` | `U64` |
| `<file>` | `Str` |
| `<file>...` | `List(Str)` |
| `[<file>...]` | `List(Str)` |
| `[--port=<n>]` | `Try(U16, [Missing])` |
| `[--port=<n>]` | Optional record field |
| Option with default | `U16`, `Str`, etc. |
| `(start \| stop)` | `[Start, Stop]` |
| `--color=<mode>` | `[Always, Auto, Never]` |
| `--include=<path>...` | `List(Str)` |

There is no reason to restrict the result to primitive types either.

For example, if the application has a custom parseable `Port` type that enforces additional constraints, the docopt parser could potentially support it through that type's own `parser_for` implementation.

This makes the library composable with other Roc packages.

### 10. An even simpler prototype: JSON as a bridge

Before implementing a custom encoding, there is a shortcut that would let you validate almost the entire idea.

```text
Docopt grammar
      ↓
Grammar matcher
      ↓
Captured arguments
      ↓
JSON representation
      ↓
Json.parse
      ↓
Inferred Roc type
```

Conceptually:

```roc
parser = |usage| {
    grammar = Grammar.compile_or_crash(usage)

    |argv| {
        captures = Matcher.match_args(grammar, argv)?
        json = captures_to_json(captures)

        Json.parse(json)
    }
}
```

This has obvious disadvantages: unnecessary serialization, allocations, and ambiguity about whether captured strings represent numbers or strings.

For instance, `"123"` might need to become either `Str` or `U64` depending on the destination type, whereas JSON distinguishes those representations.

Nevertheless, it would be a useful proof of concept for simple records, flags and lists before tackling the full custom parsing protocol.

The eventual custom encoding would eliminate the JSON intermediary and support genuinely type-directed conversion.

### 11. Implementation roadmap

| Phase | Deliverable | Difficulty |
|---|---|---|
| 1 | Minimal custom format parsing a record | Low–medium |
| 2 | Docopt grammar parser and AST | Low–medium |
| 3 | Command-line tokenizer | Medium |
| 4 | Grammar matcher and captures | Medium–high |
| 5 | Typed primitive decoding | Low–medium |
| 6 | Optional values, defaults and lists | Medium |
| 7 | Commands as tag unions | Medium–high |
| 8 | Full docopt compatibility | High |
| 9 | Enhanced compile-time schema validation | Uncertain |

I would actually start with **phase 1 before writing the docopt grammar parser**.

Hardcode a small set of captured arguments:

```roc
[
    ("host", Scalar("localhost")),
    ("port", Scalar("8080")),
    ("verbose", Flag(True)),
]
```

Then make Roc construct:

```roc
{
    host : Str,
    port : U16,
    verbose : Bool,
}
```

If that works, you've eliminated most of the uncertainty around `parser_for`.

Afterward, implement lists and tag unions. The remaining work is largely conventional parsing and matching.

For compatibility testing, the original docopt repository provides a language-independent test suite in `testcases.docopt`, which would save considerable effort.

### 12. Useful source code

These are the references I would study, in order:

| Resource | What to study |
|---|---|
| [Roc Builtin.roc source](https://github.com/roc-lang/roc/blob/main/src/build/roc/Builtin.roc) | `HttpHeaderEncoding`, `JsonEncoding`, container parsing protocol |
| [Roc Encoding API](https://www.roc-lang.org/docs/stable/Encoding/) | Field metadata and tag union parsing |
| [Roc Parsers language reference](https://roc-lang.org/docs/stable/langref/parsers/) | Parser derivation and custom formats |
| [Roc Compile-Time Evaluation](https://roc-lang.org/docs/stable/langref/compile-time/) | Static parser construction |
| [Docopt Haskell implementation](https://github.com/docopt/docopt.hs) | Functional grammar parser and matching |
| [Original docopt implementation](https://github.com/docopt/docopt) | Reference semantics |
| [Docopt test suite](https://github.com/docopt/docopt/blob/master/testcases.docopt) | Compatibility testing |

I couldn't retrieve the docopt homepage directly, but its original repository and Haskell implementation were accessible.

### Conclusion

Your idea is feasible and particularly well suited to Roc.

The crucial architectural decision is to treat **docopt as a custom Roc serialization format**, where the serialized representation happens to be command-line arguments.

You are not building a code generator. You are building a format that participates in Roc's existing type-directed parser generation system.

The eventual API could be as simple as:

```roc
import Docopt

import "USAGE.txt" as usage : Str

parse_args = Docopt.parser(usage)
```

Giving you:

- Documentation-first CLI definitions.
- Compile-time grammar preparation.
- Inferred, strongly typed results.
- Automatic primitive conversions.
- Records, lists and tag unions.
- Custom domain types.
- No external code generation.
- No manual argument lookups.

**The most compelling part is that the entire CLI definition could live in a plain text help file, with the application's ordinary Roc code determining the result type.**

The real engineering challenge isn't necessarily `parser_for`. Roc already provides much of that machinery. It's correctly implementing docopt's matching semantics and establishing a consistent mapping between its grammar and Roc's structural types.

---

## User

can you export this conversation as a markdown file?
