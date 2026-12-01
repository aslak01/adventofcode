## Advent of Code helper (normally run through `mise run <task>`).
##
##   new    [day]                  scaffold days/DD: input, puzzle text, example + expected answer
##   fetch  [day]                  re-download the puzzle (picks up part 2's example + answer)
##   solve  [day] [roc opts] [file] run the solution on input.txt (or the given file)
##   test   [day]                  run the `expect`s in Solution.roc
##   submit [day] <part> [answer]  submit; without an answer, runs the solution and uses its output
##
## `day` defaults to today's puzzle (unlocks at midnight UTC-5). The year defaults to the
## current AoC year (override with AOC_YEAR). AOC_SESSION holds the session cookie.
app [main!] {
	http: "https://github.com/roc-lang/http/releases/download/1.0.0/6ZUwqYhCS8PU9Mo6MF7oV82ET2o7KYb57CLKDq4cq4sS.tar.zst",
	pf: platform "https://github.com/roc-lang/basic-cli/releases/download/0.28.1/7brgwR8YUqfeGrkdfF1V4GPPN7DnP7ftqub9KcrTEZtr.tar.zst",
}

import pf.OsStr
import pf.Stdout
import pf.Stderr
import pf.Path
import pf.Env
import pf.Http
import pf.Cmd
import pf.Utc
import http.Request
import Html
import AocDate

p1_placeholder = "TODO: part 1 example answer"
p2_placeholder = "TODO: part 2 example answer"

usage =
	\\usage: aoc <command> [day] ...
	\\  new    [day]                   scaffold days/DD and download everything
	\\  fetch  [day]                   re-download the puzzle (part 2 example + answer)
	\\  solve  [day] [roc opts] [file] run the solution (default input.txt)
	\\  test   [day]                   run the expect tests
	\\  submit [day] <part> [answer]   submit an answer (default: the solution's output)

main! : List(OsStr) => Try({}, _)
main! = |os_args| {
	args = os_args.map(OsStr.display)
	match args {
		["new", .. as rest] => cmd_new!(rest)
		["fetch", .. as rest] => cmd_fetch!(rest)
		["solve", .. as rest] => cmd_solve!(rest)
		["test", .. as rest] => cmd_test!(rest)
		["submit", .. as rest] => cmd_submit!(rest)
		_ => fail!(usage)
	}
}

# ----------------------------------------------------------------- commands

cmd_new! = |args| {
	day = day_arg!(args.first() ?? "")?
	year = year!({})
	dir = day_dir(day)
	path(dir).create_all!()?
	Stdout.line!("Day ${day.to_str()} (${year.to_str()}) → ${dir}/")?

	input = path("${dir}/input.txt")
	if input.exists!()? {
		Stdout.line!("  input.txt     already present")?
	} else {
		text = request!(year, "/day/${day.to_str()}/input", NoBody)?
		input.write_utf8!(text)?
		Stdout.line!("  input.txt     downloaded")?
	}

	solution = path("${dir}/Solution.roc")
	if !solution.exists!()? {
		page = request!(year, "/day/${day.to_str()}", NoBody)?
		p1 = match Html.articles(page).first() {
			Ok(article) => Html.example_answer(article) ?? p1_placeholder
			Err(_) => p1_placeholder
		}
		fill_template!(dir, "Solution.roc", year, day, p1)?
		fill_template!(dir, "main.roc", year, day, p1)?
		Stdout.line!("  Solution.roc  created (part 1 example answer: \"${p1}\" — verify against puzzle.md)")?
	}

	update_puzzle!(year, day)?
	Stdout.line!("\nNext: edit ${dir}/Solution.roc, then `mise run test ${day.to_str()}` / `mise run solve ${day.to_str()}`")
}

cmd_fetch! = |args| {
	day = day_arg!(args.first() ?? "")?
	year = year!({})
	_ = require_day!(day)?
	Stdout.line!("Day ${day.to_str()} (${year.to_str()})")?
	update_puzzle!(year, day)
}

cmd_solve! = |args| {
	{ day, rest } = split_day!(args)?
	dir = require_day!(day)?
	# A trailing non-flag argument is the input file, looked up in the day folder first.
	{ opts, file } = match rest.last() {
		Ok(last) if !last.starts_with("-") => {
			in_day = "${dir}/${last}"
			chosen = if path(in_day).exists!()? in_day else last
			{ opts: rest.drop_last(1), file: chosen }
		}
		_ => { opts: rest, file: "${dir}/input.txt" }
	}
	roc!(opts.concat(["${dir}/main.roc", file]))
}

cmd_test! = |args| {
	{ day, rest } = split_day!(args)?
	dir = require_day!(day)?
	roc!(["test"].concat(rest).concat(["${dir}/Solution.roc"]))
}

cmd_submit! = |args| {
	{ day, part, rest } = match args {
		[d, p, .. as extra] if is_part(p) => { day: day_arg!(d)?, part: p, rest: extra }
		[p, .. as extra] if is_part(p) => { day: day_arg!("")?, part: p, rest: extra }
		_ => return fail!("usage: mise run submit [day] <part 1|2> [answer]")
	}
	year = year!({})
	dir = require_day!(day)?

	answer = match rest {
		[given, ..] => given
		[] => {
			Stdout.line!("Running day ${day.to_str()} (--opt=speed)…")?
			output = Cmd.new("roc").args(["--opt=speed", "${dir}/main.roc", "${dir}/input.txt"].map(OsStr.from_str)).run!()?
			stdout = Str.from_utf8_lossy(output.stdout_bytes)
			match output.status {
				Exited(0) => {}
				_ => {
					Stderr.line!(stdout.concat(Str.from_utf8_lossy(output.stderr_bytes)))?
					return fail!("the solution failed")
				}
			}
			prefix = "Part ${part}: "
			match stdout.split_on("\n").find_first(|line| line.starts_with(prefix)) {
				Ok(line) => line.drop_prefix(prefix).trim()
				Err(NotFound) => return fail!("couldn't find '${prefix}…' in the output:\n${stdout}")
			}
		}
	}
	if answer.is_empty() or answer.contains("TODO") {
		return fail!("refusing to submit \"${answer}\"")
	}

	Stdout.line!("Submitting day ${day.to_str()} part ${part}: ${answer}")?
	page = request!(year, "/day/${day.to_str()}/answer", Form("level=${part}&answer=${form_encode(answer)}"))?
	message = Html.answer_message(page)
	Stdout.line!(message)?
	if part == "1" and message.starts_with("That's the right answer") {
		Stdout.line!("\nFetching part 2…")?
		update_puzzle!(year, day)?
	}
	Ok({})
}

# ------------------------------------------------------------ puzzle files

update_puzzle! = |year, day| {
	dir = day_dir(day)
	page = request!(year, "/day/${day.to_str()}", NoBody)?
	articles = Html.articles(page)
	first = match articles.first() {
		Ok(a) => a
		Err(_) => return fail!("couldn't find the puzzle text in the page")
	}

	markdown = Str.join_with(articles.map(Html.to_markdown), "\n")
	path("${dir}/puzzle.md").write_utf8!("<!-- https://adventofcode.com/${year.to_str()}/day/${day.to_str()} -->\n\n${markdown}")?
	Stdout.line!("  puzzle.md     ${Html.title(first)}")?

	example = path("${dir}/example.txt")
	example2 = path("${dir}/example2.txt")
	ex1 = Html.first_example(first)
	if !example.exists!()? {
		match ex1 {
			Ok(text) => {
				example.write_utf8!(text)?
				Stdout.line!("  example.txt   extracted")?
			}
			Err(NotFound) => {
				example.write_utf8!("")?
				Stdout.line!("  example.txt   NOT FOUND — paste it in manually")?
			}
		}
	}
	if !example2.exists!()? {
		example2.write_utf8!(example.read_utf8!()?)?
	}

	match articles.get(1) {
		Ok(part2) => {
			# Part 2 gets its own example only if it has a new one and example2.txt is untouched.
			match Html.first_example(part2) {
				Ok(ex2) if Ok(ex2) != ex1 and example2.read_utf8!()? == example.read_utf8!()? => {
					example2.write_utf8!(ex2)?
					Stdout.line!("  example2.txt  part 2 has its own example — extracted")?
				}
				_ => {}
			}
			solution = path("${dir}/Solution.roc")
			match Html.example_answer(part2) {
				Ok(answer) if solution.exists!()? => {
					text = solution.read_utf8!()?
					if text.contains(p2_placeholder) {
						solution.write_utf8!(enable_part2_test(text, answer))?
						Stdout.line!("  Solution.roc  part 2 example answer set to \"${answer}\" (verify against puzzle.md)")?
					}
				}
				_ => {}
			}
		}
		Err(_) => {}
	}
	Ok({})
}

## Uncomment the part 2 `expect` and put the example answer in it.
enable_part2_test : Str, Str -> Str
enable_part2_test = |text, answer| {
	quoted = "\"${p2_placeholder}\""
	lines = text.split_on("\n").map(|line|
		match line.split_first(quoted) {
			Ok({ before, .. }) => "${before.drop_prefix("# ")}\"${roc_escape(answer)}\""
			Err(NotFound) => line
		})
	Str.join_with(lines, "\n")
}

fill_template! = |dir, name, year, day, p1| {
	template = path("template/${name}").read_utf8!()?
	filled = template
		.replace_each("{{YEAR}}", year.to_str())
		.replace_each("{{DAY}}", pad2(day))
		.replace_each("{{DAY_NUM}}", day.to_str())
		.replace_each("{{P1_ANSWER}}", roc_escape(p1))
		.replace_each("{{P2_ANSWER}}", p2_placeholder)
	path("${dir}/${name}").write_utf8!(filled)
}

# --------------------------------------------------------------------- http

request! : I64, Str, [NoBody, Form(Str)] => Try(Str, _)
request! = |year, url_path, body| {
	session = (Env.var_str!("AOC_SESSION") ?? "").trim()
	if session.is_empty() {
		return fail!("AOC_SESSION is not set. Copy .env.example to .env and paste your session cookie.")
	}
	agent = match Env.var_str!("AOC_USER_AGENT") {
		Ok(ua) if !ua.trim().is_empty() => ua.trim()
		_ => "aoc-roc-scaffold (roc basic-cli)"
	}
	url = "https://adventofcode.com/${year.to_str()}${url_path}"
	base = Request.from_method(GET)
		.with_uri(url)
		.add_header("Cookie", "session=${session}")
		.add_header("User-Agent", agent)
		.with_timeout(TimeoutMilliseconds(30_000))
	req = match body {
		NoBody => base
		Form(form) =>
			base
				.with_method(POST)
				.add_header("Content-Type", "application/x-www-form-urlencoded")
				.with_body(form.to_utf8())
	}
	response = match Http.send!(req, {}) {
		Ok(r) => r
		Err(err) => return fail!("${url}: ${Str.inspect(err)}")
	}
	text = Str.from_utf8_lossy(response.body())
	status = response.status()
	if status == 200 {
		Ok(text)
	} else if status == 404 {
		fail!("${url}: not found — puzzle not unlocked yet?")
	} else if text.with_ascii_lowercased().contains("log in") {
		fail!("session cookie rejected — refresh AOC_SESSION in .env")
	} else {
		fail!("${url}: HTTP ${status.to_str()}: ${text.trim()}")
	}
}

form_encode : Str -> Str
form_encode = |s|
	s.to_utf8().fold("", |acc, byte| {
		is_plain = (byte >= 'a' and byte <= 'z') or (byte >= 'A' and byte <= 'Z') or (byte >= '0' and byte <= '9') or byte == '-' or byte == '.' or byte == '_'
		if is_plain {
			acc.concat(Str.from_utf8_lossy([byte]))
		} else {
			acc.concat("%${hex_digit(byte.div_floor_by(16))}${hex_digit(byte.mod_by(16))}")
		}
	})

hex_digit : U8 -> Str
hex_digit = |n| Str.from_utf8_lossy([if n < 10 '0' + n else 'A' + n - 10])

# ------------------------------------------------------------------ helpers

fail! = |msg| {
	Stderr.line!("error: ${msg}") ?? {}
	Err(Exit(1))
}

roc! = |args| {
	match Cmd.new("roc").args(args.map(OsStr.from_str)).call!() {
		Ok({}) => Ok({})
		Err(BadExitStatus(output)) =>
			match output.status {
				Exited(code) => Err(Exit(code))
				_ => Err(Exit(1))
			}
		Err(err) => fail!("couldn't run roc: ${Str.inspect(err)}")
	}
}

path : Str -> Path
path = |s| Path.unix(s)

day_dir : U64 -> Str
day_dir = |day| "days/${pad2(day)}"

pad2 : U64 -> Str
pad2 = |n| if n < 10 "0${n.to_str()}" else n.to_str()

is_part : Str -> Bool
is_part = |s| s == "1" or s == "2"

roc_escape : Str -> Str
roc_escape = |s| s.replace_each("\\", "\\\\").replace_each("\"", "\\\"").replace_each("$", "\\$")

today! = |{}| AocDate.from_unix_millis(Utc.now!().to_millis_since_epoch())

year! : {} => I64
year! = |{}|
	match Env.var_str!("AOC_YEAR") {
		Ok(y) => I64.from_str(y.trim()) ?? today!({}).year
		Err(_) => {
			now = today!({})
			if now.month == 12 now.year else now.year - 1
		}
	}

## Parse a day argument; an empty string means today's puzzle.
day_arg! : Str => Try(U64, _)
day_arg! = |arg|
	if arg.is_empty() {
		now = today!({})
		if now.month != 12 {
			fail!("it's not December — pass a day explicitly")
		} else {
			Ok(now.day.to_u64_wrap())
		}
	} else {
		match U64.from_str(arg) {
			Ok(d) if d >= 1 and d <= 25 => Ok(d)
			_ => fail!("day must be a number from 1 to 25, got \"${arg}\"")
		}
	}

split_day! = |args|
	match args {
		[first, .. as rest] if U64.from_str(first).is_ok() => Ok({ day: day_arg!(first)?, rest })
		_ => Ok({ day: day_arg!("")?, rest: args })
	}

require_day! = |day| {
	dir = day_dir(day)
	if path("${dir}/Solution.roc").exists!()? {
		Ok(dir)
	} else {
		fail!("day ${day.to_str()} isn't set up yet — run `mise run new ${day.to_str()}`")
	}
}

expect form_encode("1,2 x") == "1%2C2%20x"
expect pad2(3) == "03" and pad2(12) == "12"
expect roc_escape("a\"b$") == "a\\\"b\\$"
expect enable_part2_test("x\n# expect Solution.part2(example2) == \"${p2_placeholder}\"  (note)\ny", "42") == "x\nexpect Solution.part2(example2) == \"42\"\ny"
