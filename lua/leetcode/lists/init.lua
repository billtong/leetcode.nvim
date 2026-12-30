local config = require("leetcode.config")
local log = require("leetcode.logger")

---@class lc.StudyCategory
---@field slug string
---@field name string
---@field ids (string|integer)[]

---@class lc.StudyList
---@field id string
---@field name string
---@field description? string
---@field icon? string
---@field order? integer
---@field categories lc.StudyCategory[]

---@class lc.StudyProgress
---@field solved integer
---@field total integer
---@field by_category table<string, { solved: integer, total: integer }>

---@class lc.Lists
local Lists = {}

---@type lc.StudyList[]|nil
local builtin_cache = nil

---@return lc.StudyList[]
local function load_builtins()
    if builtin_cache then
        return builtin_cache
    end

    local loaded = {}
    local seen = {}
    local files = vim.api.nvim_get_runtime_file("lua/leetcode/lists/data/*.lua", true)

    for _, file in ipairs(files) do
        local name = vim.fn.fnamemodify(file, ":t:r")
        if not seen[name] then
            seen[name] = true
            local ok, spec = pcall(require, "leetcode.lists.data." .. name)
            if ok and type(spec) == "table" and spec.id and spec.name and spec.categories then
                table.insert(loaded, spec)
            else
                log.warn(("Failed to load study list `%s`"):format(name))
            end
        end
    end

    builtin_cache = loaded
    return builtin_cache
end

---@return lc.StudyList[]
function Lists.get_all()
    local by_id = {}
    local result = {}

    local function register(spec)
        if type(spec) ~= "table" or not spec.id or not spec.name or not spec.categories then
            return
        end
        if by_id[spec.id] then
            for i, existing in ipairs(result) do
                if existing.id == spec.id then
                    result[i] = spec
                    break
                end
            end
        else
            table.insert(result, spec)
        end
        by_id[spec.id] = spec
    end

    for _, spec in ipairs(load_builtins()) do
        register(spec)
    end

    local user_lists = config.user and config.user.lists or {}
    for _, spec in ipairs(user_lists) do
        register(spec)
    end

    table.sort(result, function(a, b)
        local oa = a.order or math.huge
        local ob = b.order or math.huge
        if oa ~= ob then
            return oa < ob
        end
        return a.name < b.name
    end)

    return result
end

---@param id string
---@return lc.StudyList|nil
function Lists.get(id)
    for _, spec in ipairs(Lists.get_all()) do
        if spec.id == id then
            return spec
        end
    end
end

---@param list lc.StudyList
---@return string[]
function Lists.category_slugs(list)
    local slugs = {}
    for _, cat in ipairs(list.categories or {}) do
        table.insert(slugs, cat.slug)
    end
    return slugs
end

---@param problemlist lc.cache.Question[]
---@return table<string, lc.cache.Question>
local function index_by_frontend_id(problemlist)
    local idx = {}
    for _, q in ipairs(problemlist or {}) do
        if q.frontend_id ~= nil then
            idx[tostring(q.frontend_id)] = q
        end
    end
    return idx
end

---@param list lc.StudyList
---@param problemlist lc.cache.Question[]
---@param category_slug? string|string[]
---@return lc.cache.Question[]
function Lists.resolve(list, problemlist, category_slug)
    local by_fid = index_by_frontend_id(problemlist)
    local filter = nil
    if type(category_slug) == "string" and category_slug ~= "" then
        filter = { category_slug }
    elseif type(category_slug) == "table" and not vim.tbl_isempty(category_slug) then
        filter = category_slug
    end

    local result = {}
    local seen = {}

    for _, cat in ipairs(list.categories or {}) do
        if not filter or vim.tbl_contains(filter, cat.slug) then
            for _, raw_id in ipairs(cat.ids or {}) do
                local fid = tostring(raw_id)
                local q = by_fid[fid]
                if q and not seen[fid] then
                    seen[fid] = true
                    local item = vim.tbl_extend("force", {}, q, {
                        _category = cat.name,
                        _category_slug = cat.slug,
                    })
                    table.insert(result, item)
                end
            end
        end
    end

    return result
end

---@param list lc.StudyList
---@param problemlist lc.cache.Question[]
---@return lc.StudyProgress
function Lists.progress(list, problemlist)
    local by_fid = index_by_frontend_id(problemlist)
    local total_solved = 0
    local total_count = 0
    local by_category = {}

    for _, cat in ipairs(list.categories or {}) do
        local cat_solved = 0
        local cat_total = #(cat.ids or {})
        for _, raw_id in ipairs(cat.ids or {}) do
            local q = by_fid[tostring(raw_id)]
            if q and q.status == "ac" then
                cat_solved = cat_solved + 1
            end
        end
        by_category[cat.slug] = { solved = cat_solved, total = cat_total }
        total_solved = total_solved + cat_solved
        total_count = total_count + cat_total
    end

    return {
        solved = total_solved,
        total = total_count,
        by_category = by_category,
    }
end

return Lists
