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
    local letter = string.byte("a") + (idx - 10)
    if letter <= string.byte("z") and string.char(letter) ~= "q" then
        return string.char(letter)
    end
    return nil
end

return function()
    local page = Page()
    local ok, questions = pcall(problemlist.get)
    if not ok then
        questions = {}
    end

    local all_lists = lists.get_all()
    local width = 58
    for _, spec in ipairs(all_lists) do
        local label = ("%s (%d/%d)"):format(spec.name, 999, 999)
        width = math.max(width, vim.api.nvim_strwidth(label) + 10)
    end

    page:insert(header)
    page:insert(Title({ "Menu", "Problems" }, "Study Lists"))

    local items = {}
    for idx, spec in ipairs(all_lists) do
        local prog = lists.progress(spec, questions)
        local label = ("%s (%d/%d)"):format(spec.name, prog.solved, prog.total)
        table.insert(
            items,
            Button(label, {
                icon = spec.icon or "󱉟",
                sc = shortcut_for(idx),
                width = width,
                expandable = true,
                on_press = function()
                    cmd.study_list_menu(spec.id)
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
                cmd.set_menu_page("problems")
            end,
        })
    )

    page:insert(Buttons(items))
    page:insert(footer)

    return page
end
