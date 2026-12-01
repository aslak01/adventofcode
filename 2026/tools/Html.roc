## Just enough HTML handling for adventofcode.com puzzle pages.
## Pure functions only, so it's all covered by the `expect`s at the bottom.

Html := [].{
	## Every `<article class="day-desc">` on the page: one per unlocked part.
	articles : Str -> List(Str)
	articles = |page| between_all(page, "<article class=\"day-desc\">", "</article>")

	## The puzzle title, e.g. "Day 1: Secret Entrance".
	title : Str -> Str
	title = |article|
		match between_all(article, "<h2", "</h2>").first() {
			Ok(h2) => clean_heading(after_first(h2, ">"))
			Err(_) => ""
		}

	## The first `<pre><code>` block, which is the example input.
	first_example : Str -> Try(Str, [NotFound])
	first_example = |article|
		match between_all(article, "<pre><code>", "</code></pre>").first() {
			Ok(block) => Ok(unescape(strip_tags(block)))
			Err(_) => Err(NotFound)
		}

	## The example's answer: almost always the last highlighted `<code><em>` in a part.
	example_answer : Str -> Try(Str, [NotFound])
	example_answer = |article|
		match between_all(normalize_code_em(article), "<code><em>", "</em></code>").last() {
			Ok(answer) => Ok(unescape(strip_tags(answer)).trim())
			Err(_) => Err(NotFound)
		}

	## The answer page's message, e.g. "That's the right answer! …".
	answer_message : Str -> Str
	answer_message = |page| {
		body = match between_all(page, "<article><p>", "</p></article>").first() {
			Ok(p) => p
			Err(_) => page
		}
		text = collapse_whitespace(unescape(strip_tags(body)))
		before_any(text, [" [Return to", " If you're stuck"])
	}

	## Convert a puzzle article to readable Markdown.
	to_markdown : Str -> Str
	to_markdown = |article| {
		s0 = replace_between(article, "<h2", "</h2>", |h| "\n## ${clean_heading(after_first(h, ">"))}\n")
		s1 = replace_between(s0, "<pre><code>", "</code></pre>", |c| "\n```\n${strip_tags(c).trim_end()}\n```\n")
		s2 = replace_between(normalize_code_em(s1), "<code><em>", "</em></code>", |c| "**`${strip_tags(c)}`**")
		s3 = replace_between(s2, "<code>", "</code>", |c| "`${strip_tags(c)}`")
		s4 = replace_between(s3, "<em", "</em>", |e| "**${after_first(e, ">")}**")
		s5 = replace_between(s4, "<a ", "</a>", link_to_markdown)
		s6 = s5
			.replace_each("<li>", "- ")
			.replace_each("</li>", "\n")
			.replace_each("</p>", "\n\n")
			.replace_each("</ul>", "\n\n")
		out = unescape(strip_tags(s6))
		"${collapse_blank_lines(out).trim()}\n"
	}

	## Remove every `<…>` tag, keeping the text between them.
	strip_tags : Str -> Str
	strip_tags = |s| {
		var $out = ""
		var $rest = s
		var $done = False
		while !$done {
			match $rest.split_first("<") {
				Ok({ before, after }) => {
					$out = $out.concat(before)
					$rest = match after.split_first(">") {
						Ok(tag) => tag.after
						Err(NotFound) => ""
					}
				}
				Err(NotFound) => {
					$out = $out.concat($rest)
					$done = True
				}
			}
		}
		$out
	}

	unescape : Str -> Str
	unescape = |s|
		s
			.replace_each("&lt;", "<")
			.replace_each("&gt;", ">")
			.replace_each("&quot;", "\"")
			.replace_each("&#39;", "'")
			.replace_each("&#x27;", "'")
			.replace_each("&amp;", "&")
}

# ------------------------------------------------------------------ helpers

## Every substring that sits between `open` and the next `close`.
between_all : Str, Str, Str -> List(Str)
between_all = |s, open, close| {
	var $found = []
	var $rest = s
	var $done = False
	while !$done {
		match $rest.split_first(open) {
			Ok(o) =>
				match o.after.split_first(close) {
					Ok(c) => {
						$found = $found.append(c.before)
						$rest = c.after
					}
					Err(NotFound) => {
						$done = True
					}
				}
			Err(NotFound) => {
				$done = True
			}
		}
	}
	$found
}

## Replace every `open … close` with `f(…)`.
replace_between : Str, Str, Str, (Str -> Str) -> Str
replace_between = |s, open, close, f| {
	var $out = ""
	var $rest = s
	var $done = False
	while !$done {
		match $rest.split_first(open) {
			Ok(o) =>
				match o.after.split_first(close) {
					Ok(c) => {
						$out = $out.concat(o.before).concat(f(c.before))
						$rest = c.after
					}
					Err(NotFound) => {
						$out = $out.concat($rest)
						$done = True
					}
				}
			Err(NotFound) => {
				$out = $out.concat($rest)
				$done = True
			}
		}
	}
	$out
}

after_first : Str, Str -> Str
after_first = |s, sep|
	match s.split_first(sep) {
		Ok({ after, .. }) => after
		Err(NotFound) => s
	}

before_any : Str, List(Str) -> Str
before_any = |s, seps|
	seps.fold(s, |acc, sep|
		match acc.split_first(sep) {
			Ok({ before, .. }) => before
			Err(NotFound) => acc
		})

normalize_code_em : Str -> Str
normalize_code_em = |s| s.replace_each("<em><code>", "<code><em>").replace_each("</code></em>", "</em></code>")

clean_heading : Str -> Str
clean_heading = |h| Html.unescape(Html.strip_tags(h)).trim().drop_prefix("---").drop_suffix("---").trim()

link_to_markdown : Str -> Str
link_to_markdown = |a| {
	text = after_first(a, ">")
	match between_all(a, "href=\"", "\"").first() {
		Ok(href) => "[${text}](${href})"
		Err(_) => text
	}
}

collapse_blank_lines : Str -> Str
collapse_blank_lines = |s| {
	var $out = s
	while $out.contains("\n\n\n") {
		$out = $out.replace_each("\n\n\n", "\n\n")
	}
	$out
}

collapse_whitespace : Str -> Str
collapse_whitespace = |s| {
	var $out = s.replace_each("\n", " ")
	while $out.contains("  ") {
		$out = $out.replace_each("  ", " ")
	}
	$out.trim()
}

# -------------------------------------------------------------------- tests

sample_page =
	\\<main><article class="day-desc"><h2>--- Day 1: Mock &amp; Elves ---</h2><p>Count the <em>lines</em>, see <a href="/2026/about">about</a>.</p><p>For example:</p>
	\\<pre><code>a &lt; b
	\\<em>c</em>
	\\</code></pre><p>Here there are <code><em>2</em></code> lines. Not <code>1</code>.</p></article>
	\\<article class="day-desc"><h2 id="part2">--- Part Two ---</h2><p>Now:</p><pre><code>x
	\\</code></pre><p>Answer is <em><code>99</code></em>.</p></article></main>

expect Html.articles(sample_page).len() == 2
expect Html.articles("<p>nothing</p>").len() == 0
expect Html.articles(sample_page).map(Html.title) == ["Day 1: Mock & Elves", "Part Two"]
expect Html.articles(sample_page).map(Html.first_example) == [Ok("a < b\nc\n"), Ok("x\n")]
expect Html.articles(sample_page).map(Html.example_answer) == [Ok("2"), Ok("99")]
expect Html.first_example("<p>no example</p>") == Err(NotFound)
expect Html.strip_tags("a<b>c</b>d<br/>") == "acd"
expect Html.unescape("&amp;lt;") == "&lt;"

expect {
	md = Html.articles(sample_page).map(Html.to_markdown)
	md == [
		"## Day 1: Mock & Elves\nCount the **lines**, see [about](/2026/about).\n\nFor example:\n\n```\na < b\nc\n```\nHere there are **`2`** lines. Not `1`.\n",
		"## Part Two\nNow:\n\n```\nx\n```\nAnswer is **`99`**.\n",
	]
}

expect Html.answer_message("<main><article><p>That's the  right answer!\nYou are one gold star closer. [Return to Day 1]</p></article></main>") == "That's the right answer! You are one gold star closer."
expect Html.answer_message("<article><p>That's not the right answer. If you're stuck, try the subreddit.</p></article>") == "That's not the right answer."
