app [main!] {
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
	docopt: "../package/main.roc",
}

import pf.OsStr
import pf.Stdout
import docopt.Docopt

usage =
    \\Basic
    \\
    \\This is a basic example of what you can build with Docopt. You get safe parsing, useful error messages, all for the price of writing a simple help page!
    \\
    \\Usage:
    \\  myprog [options] <file> <files>...
    \\  myprog -h | --help
    \\  myprog --version
    \\
    \\Options:
    \\  -a, --alpha    Set the alpha level
    \\  -f, --force    Force the task to complete

Ok(cli_parser) = Docopt.from_quote(usage)

main! = |args| {
    match cli_parser.parse(args, OsStr.display) {
        Usage1({alpha, force, file, files}) =>
            Stdout.line!("Processing ${files} into ${file} with alpha=${alpha} and force=${force}")
        Usage2 => Stdout.line!(usage)
        Usage3 => Stdout.line!("basic 0.0.1")
    }
}
