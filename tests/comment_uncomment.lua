-- Run from the repository root:
-- nvim --headless -u NONE -i NONE -l tests/comment_uncomment.lua
vim.opt.runtimepath:prepend(vim.env.PLUGIN_PATH or ".")
local single_comment = require("SingleComment")

vim.keymap.set("n", "gcc", single_comment.SingleComment, { expr = true })
vim.keymap.set("v", "gcc", single_comment.Comment, {})

local failures = 0
local function test(name, before, command, expected, filetype, commentstring)
	vim.cmd("enew!")
	vim.bo.filetype = filetype or "lua"
	vim.bo.commentstring = commentstring or "-- %s"
	vim.api.nvim_buf_set_lines(0, 0, -1, false, before)
	vim.api.nvim_win_set_cursor(0, { 1, 0 })
	local keys = vim.api.nvim_replace_termcodes(command, true, false, true)
	vim.api.nvim_feedkeys(keys, "xt", false)

	local actual = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	if not vim.deep_equal(actual, expected) then
		failures = failures + 1
		print(("FAIL %s: expected %s, got %s"):format(
			name,
			vim.inspect(expected),
			vim.inspect(actual)
		))
	else
		print("PASS " .. name)
	end
end

test(
	"uncomment individually indented lines",
	{ "  -- local a = 1", "    -- print(a)" },
	"Vjgcc",
	{ "  local a = 1", "    print(a)" }
)
test(
	"compact line comment",
	{ "  --foo()" },
	"gcc",
	{ "  foo()" }
)
test(
	"uncomment different tab indents",
	{ "\t-- foo()", "\t\t-- bar()" },
	"Vjgcc",
	{ "\tfoo()", "\t\tbar()" }
)
test(
	"uncomment through a normal-mode count",
	{ "  -- foo()", "    -- bar()" },
	"2gcc",
	{ "  foo()", "    bar()" }
)
test(
	"uncomment compact Python comment",
	{ "    #foo()" },
	"gcc",
	{ "    foo()" },
	"python",
	"# %s"
)
test(
	"comment at shallowest indentation",
	{ "  foo()", "    bar()" },
	"Vjgcc",
	{ "  -- foo()", "  --   bar()" }
)
test(
	"uncomment shallowest indentation",
	{ "  -- foo()", "  --   bar()" },
	"Vjgcc",
	{ "  foo()", "    bar()" }
)
test(
	"comment mixed commented and uncommented lines",
	{ "  -- foo()", "    bar()" },
	"Vjgcc",
	{ "  -- -- foo()", "  --   bar()" }
)
test("empty line comment", { "  --" }, "gcc", { "" })
test(
	"uncomment a CSS line with a closing delimiter",
	{ "  /* color: blue; */" },
	"gcc",
	{ "  color: blue;" },
	"css",
	"/* %s */"
)

if failures > 0 then
	vim.cmd("cquit " .. failures)
else
	vim.cmd("qa!")
end
