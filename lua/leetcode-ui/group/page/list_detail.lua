local cmd = require("leetcode.command")
local lists = require("leetcode.lists")
local problemlist = require("leetcode.cache.problemlist")

local Title = require("leetcode-ui.lines.title")
local Button = require("leetcode-ui.lines.button.menu")
local Buttons = require("leetcode-ui.group.buttons.menu")
local Page = require("leetcode-ui.group.page")

local footer = require("leetcode-ui.lines.footer")
local header = require("leetcode-ui.lines.menu-header")

---@param idx integer
---@return string|nil
local function shortcut_for(idx)
    if idx <= 9 then
        return tostring(idx)
    end
    local letter = string.byte("b") + (idx - 10)
    if letter <= string.byte("z") and string.char(letter) ~= "q" then
        return string.char(letter)
    end
    return nil
end

return function()
    local page = Page()
    local active_id = _Lc_state.active_list
    local spec = active_id and lists.get(active_id) or lists.get_all()[1]

    if not spec then
        page:insert(header)
        page:insert(Title({ "Menu", "Problems", "Study Lists" }, "Not Found"))
        page:insert(Buttons({
            Button("Back", {
                icon = "",
                sc = "q",
                on_press = function()
                    cmd.set_menu_page("lists")
                end,
            }),
        }))
        page:insert(footer)
        return page
    end

    local ok, questions = pcall(problemlist.get)
    if not ok then
        questions = {}
    end

    local prog = lists.progress(spec, questions)
    local all_label = ("All Problems (%d/%d)"):format(prog.solved, prog.total)
    local width = math.max(58, vim.api.nvim_strwidth(all_label) + 10)

    local cat_labels = {}
    for _, cat in ipairs(spec.categories or {}) do
        local cprog = prog.by_category[cat.slug] or { solved = 0, total = #(cat.ids or {}) }
        local label = ("%s (%d/%d)"):format(cat.name, cprog.solved, cprog.total)
        table.insert(cat_labels, { cat = cat, label = label })
        width = math.max(width, vim.api.nvim_strwidth(label) + 10)
    end

    page:insert(header)
    page:insert(Title({ "Menu", "Problems", "Study Lists" }, ("%s (%d/%d)"):format(spec.name, prog.solved, prog.total)))

    local items = {
        Button(all_label, {
            icon = "",
            sc = "a",
            width = width,
            on_press = function()
                cmd.study_list_problems(spec.id, {})
            end,
        }),
    }

    for idx, entry in ipairs(cat_labels) do
        table.insert(
            items,
            Button(entry.label, {
                icon = "󰉋",
                sc = shortcut_for(idx),
                width = width,
                on_press = function()
                    cmd.study_list_problems(spec.id, { category = { entry.cat.slug } })
                end,
            })
        )
    end

    table.insert(
        items,
        Button("Back", {
            icon = "",
            sc = "q",
            width = width,
            on_press = function()
                cmd.set_menu_page("lists")
            end,
        })
    )

    page:insert(Buttons(items))
    page:insert(footer)

    return page
end
