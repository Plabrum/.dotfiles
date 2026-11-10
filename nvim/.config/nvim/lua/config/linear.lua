-- Linear issues in the snacks picker: everything assigned to me in the active
-- cycle, straight from Linear's GraphQL API via `curl`. No plugin -- it rides on
-- the picker set up in `config.nav`, like the `gh` pickers in `config.git`.
--
-- Auth: a personal API key in `$LINEAR_API_KEY` (loaded by direnv, so nvim has
-- to be started from a shell inside that direnv'd directory). The key goes to
-- curl over stdin, never argv, so it doesn't show up in `ps`.
--
-- Read-only for now. In the picker:
--   <cr>     open the issue in the browser
--   <c-y>    yank the identifier (ENG-123)
--   <a-b>    yank Linear's suggested git branch name
--   <a-c>    toggle showing completed/canceled issues (hidden by default)

local API = "https://api.linear.app/graphql"

local QUERY = [[
query {
  viewer {
    assignedIssues(first: 100, filter: { cycle: { isActive: { eq: true } } }) {
      nodes {
        identifier
        title
        url
        branchName
        priority
        description
        state { name type }
        cycle { number name }
      }
    }
  }
}
]]

---@class linear.State
---@field name string
---@field type "triage"|"backlog"|"unstarted"|"started"|"completed"|"canceled"

---@class linear.Issue
---@field identifier string
---@field title string
---@field url string
---@field branchName string
---@field priority integer 0 none, 1 urgent, 2 high, 3 medium, 4 low
---@field description? string
---@field state linear.State
---@field cycle? { number: integer, name?: string }

-- Hidden unless toggled on with <a-c>.
local DONE = { completed = true, canceled = true }

-- Work in flight first, finished work last.
local STATE_ORDER = { started = 1, unstarted = 2, triage = 3, backlog = 4, completed = 5, canceled = 6 }

-- Indexed by Linear's priority number; 0 ("no priority") sorts after low.
local PRIORITY = {
	[0] = { "    ", "Comment" },
	[1] = { "urg ", "DiagnosticError" },
	[2] = { "high", "DiagnosticWarn" },
	[3] = { "med ", "DiagnosticInfo" },
	[4] = { "low ", "Comment" },
}

---@param a linear.Issue
---@param b linear.Issue
---@return boolean
local function by_state_then_priority(a, b)
	local sa, sb = STATE_ORDER[a.state.type] or 9, STATE_ORDER[b.state.type] or 9
	if sa ~= sb then
		return sa < sb
	end
	local pa, pb = a.priority == 0 and 5 or a.priority, b.priority == 0 and 5 or b.priority
	return pa < pb
end

---POST the query and hand the decoded issues to `on_done` on the main loop.
---@param on_done fun(issues: linear.Issue[]): nil
---@return nil
local function fetch(on_done)
	local key = vim.env.LINEAR_API_KEY
	if not key or key == "" then
		vim.notify("LINEAR_API_KEY is not set (direnv not loaded?)", vim.log.levels.ERROR)
		return
	end

	vim.system({
		"curl",
		"-sS",
		"--fail-with-body",
		"-X",
		"POST",
		API,
		"-H",
		"@-", -- headers (incl. the key) from stdin
		"--data-binary",
		vim.json.encode({ query = QUERY }),
	}, {
		stdin = ("Authorization: %s\nContent-Type: application/json\n"):format(key),
		text = true,
	}, function(res)
		vim.schedule(function()
			local ok, data = pcall(vim.json.decode, res.stdout or "", { luanil = { object = true, array = true } })
			if res.code ~= 0 or not ok or data.errors then
				local msg = ok and data.errors and data.errors[1].message or res.stderr or res.stdout
				vim.notify("Linear request failed: " .. tostring(msg), vim.log.levels.ERROR)
				return
			end
			on_done(data.data.viewer.assignedIssues.nodes)
		end)
	end)
end

---@param text string
---@param what string
---@return nil
local function yank(text, what)
	vim.fn.setreg("+", text)
	vim.notify(("Yanked %s: %s"):format(what, text))
end

---Show already-fetched (and sorted) issues in the picker. Done issues are
---filtered here rather than in the query, so <a-c> can toggle them without
---another round trip.
---@param nodes linear.Issue[]
---@param show_done boolean
---@return nil
local function open_picker(nodes, show_done)
	local shown = show_done and nodes
		or vim.tbl_filter(function(issue) ---@param issue linear.Issue
			return not DONE[issue.state.type]
		end, nodes)
	if #shown == 0 then
		vim.notify(("All %d of your Linear issues in the active cycle are done"):format(#nodes))
		return
	end

	local cycle = shown[1].cycle
	local items = vim.tbl_map(function(issue) ---@param issue linear.Issue
		return {
			text = issue.identifier .. " " .. issue.state.name .. " " .. issue.title,
			issue = issue,
			preview = {
				text = ("# %s %s\n\n_%s_\n\n%s"):format(
					issue.identifier,
					issue.title,
					issue.state.name,
					issue.description or "(no description)"
				),
				ft = "markdown",
				loc = false,
			},
		}
	end, shown)

	Snacks.picker({
		title = ("Linear: cycle %s%s%s"):format(
			cycle.number,
			cycle.name and (" -- " .. cycle.name) or "",
			show_done and " (incl. done)" or ""
		),
		items = items,
		preview = "preview",
		format = function(item)
			local issue = item.issue ---@type linear.Issue
			local prio = PRIORITY[issue.priority] or PRIORITY[0]
			return {
				{ ("%-9s"):format(issue.identifier), "Special" },
				{ prio[1] .. " ", prio[2] },
				{ ("%-13s"):format(issue.state.name), "Comment" },
				{ issue.title },
			}
		end,
		confirm = function(picker, item)
			picker:close()
			vim.ui.open(item.issue.url)
		end,
		actions = {
			linear_yank_id = function(_, item)
				yank(item.issue.identifier, "ID")
			end,
			linear_yank_branch = function(_, item)
				yank(item.issue.branchName, "branch")
			end,
			linear_toggle_done = function(picker)
				picker:close()
				open_picker(nodes, not show_done)
			end,
		},
		win = {
			input = {
				keys = {
					["<c-y>"] = { "linear_yank_id", mode = { "n", "i" } },
					["<a-b>"] = { "linear_yank_branch", mode = { "n", "i" } },
					["<a-c>"] = { "linear_toggle_done", mode = { "n", "i" } },
				},
			},
		},
	})
end

---Open the picker over my open issues in the active cycle.
---@return nil
local function issues()
	fetch(function(nodes)
		if #nodes == 0 then
			vim.notify("No Linear issues assigned to you in the active cycle")
			return
		end
		table.sort(nodes, by_state_then_priority)
		open_picker(nodes, false)
	end)
end

vim.keymap.set("n", "<leader>gl", issues, { desc = "[G]it: [L]inear issues (cycle)" })

return { issues = issues }
