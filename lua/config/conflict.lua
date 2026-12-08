-- Merge conflicts: highlight the conflicts Git writes into a file, and resolve them.
--
-- In a buffer with conflicts, co, ct, cb and c0 keep ours, theirs, both or neither of the
-- conflict under the cursor, or of every conflict in a visual selection; ]x and [x jump to the
-- next and previous conflict. The keys are there only while the buffer has conflicts.

local M = {}

local api = vim.api
local ns = api.nvim_create_namespace('config.conflict')

-- Whether a line is a conflict marker of seven `mark` characters, as Git writes them.
local function is_marker(line, mark)
    return line:sub(1, 7) == mark:rep(7) and line:sub(8, 8) ~= mark
end

--- The conflicts in a buffer, each with the 0-based rows of its markers. `base` is there only in
--- the diff3 style, which also writes the common ancestor.
--- @return { start: integer, base?: integer, middle: integer, finish: integer }[]
local function find(buf)
    local conflicts, current = {}, nil
    for i, line in ipairs(api.nvim_buf_get_lines(buf, 0, -1, false)) do
        local row = i - 1
        if is_marker(line, '<') then
            current = { start = row }
        elseif current and not current.middle and not current.base and is_marker(line, '|') then
            current.base = row
        elseif current and not current.middle and line:find('^=======%s*$') then
            current.middle = row
        elseif current and current.middle and is_marker(line, '>') then
            current.finish = row
            conflicts[#conflicts + 1] = current
            current = nil
        end
    end
    return conflicts
end

-- Highlight rows `first` to `last` across the window, and label the marker on row `marker`.
local function highlight(buf, first, last, group, marker, label)
    -- Up to the start of the next row (`strict = false` allows it after the last), so that the
    -- last row's end of line is covered too
    api.nvim_buf_set_extmark(buf, ns, first, 0, {
        end_row = last + 1,
        end_col = 0,
        strict = false,
        hl_group = group,
        hl_eol = true,
    })
    api.nvim_buf_set_extmark(buf, ns, marker, 0, {
        virt_text = { { '   ' .. label, 'Comment' } },
        hl_mode = 'combine',
    })
end

-- Keep `side` of the conflict under the cursor, or of each conflict in the visual selection.
local function resolve(side)
    local buf = api.nvim_get_current_buf()
    local first, last = vim.fn.line('.') - 1, vim.fn.line('.') - 1
    if vim.fn.mode():find('^[vV\22]') then
        first = math.min(first, vim.fn.line('v') - 1)
        last = math.max(last, vim.fn.line('v') - 1)
        api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
    end

    local chosen = vim.tbl_filter(function(c)
        return c.start <= last and c.finish >= first
    end, find(buf))
    if #chosen == 0 then
        vim.notify('No conflict here', vim.log.levels.WARN)
        return
    end

    -- From the bottom up, so that the rows of the conflicts above stay put
    for i = #chosen, 1, -1 do
        local c = chosen[i]
        local lines = api.nvim_buf_get_lines(buf, c.start, c.finish + 1, false)
        local ours = vim.list_slice(lines, 2, (c.base or c.middle) - c.start)
        local theirs = vim.list_slice(lines, c.middle - c.start + 2, c.finish - c.start)
        local kept = ({
            ours = ours,
            theirs = theirs,
            both = vim.list_extend(vim.list_extend({}, ours), theirs),
            none = {},
        })[side]
        api.nvim_buf_set_lines(buf, c.start, c.finish + 1, false, kept)
    end

    local row = math.min(chosen[1].start + 1, api.nvim_buf_line_count(buf))
    api.nvim_win_set_cursor(0, { row, 0 })
    M.refresh(buf)
end

-- Jump to the start of the next (`direction` 1) or previous (-1) conflict, wrapping around.
local function jump(direction)
    local conflicts = find(0)
    if #conflicts == 0 then
        return
    end
    local row = vim.fn.line('.') - 1
    for _ = 1, vim.v.count1 do
        local target = direction > 0 and conflicts[1] or conflicts[#conflicts]
        for i = 1, #conflicts do
            local c = conflicts[direction > 0 and i or #conflicts + 1 - i]
            if (direction > 0 and c.start > row) or (direction < 0 and c.start < row) then
                target = c
                break
            end
        end
        row = target.start
    end
    vim.cmd("normal! m'")
    api.nvim_win_set_cursor(0, { row + 1, 0 })
end

-- The keys a buffer has while it has conflicts: key, modes, action, description
local keys = {
    { 'co', { 'n', 'x' }, function() resolve('ours') end, 'Conflict: keep ours' },
    { 'ct', { 'n', 'x' }, function() resolve('theirs') end, 'Conflict: keep theirs' },
    { 'cb', { 'n', 'x' }, function() resolve('both') end, 'Conflict: keep both' },
    { 'c0', { 'n', 'x' }, function() resolve('none') end, 'Conflict: keep neither' },
    { ']x', { 'n' }, function() jump(1) end, 'Next conflict' },
    { '[x', { 'n' }, function() jump(-1) end, 'Previous conflict' },
}

local function set_keys(buf, on)
    for _, key in ipairs(keys) do
        local lhs, modes, action, desc = unpack(key)
        for _, mode in ipairs(modes) do
            if on then
                vim.keymap.set(mode, lhs, action, { buffer = buf, desc = desc })
            else
                pcall(vim.keymap.del, mode, lhs, { buffer = buf })
            end
        end
    end
end

--- Highlight a buffer's conflicts, and give it the keys while it has any. `b:conflicts` says
--- whether it has some; it stays set, to false, once they're resolved, so that an undo brings
--- them back highlighted.
function M.refresh(buf)
    local conflicts = find(buf)
    api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for _, c in ipairs(conflicts) do
        highlight(buf, c.start, (c.base or c.middle) - 1, 'ConflictOurs', c.start, 'ours (co)')
        if c.base then
            highlight(buf, c.base, c.middle - 1, 'ConflictBase', c.base, 'base')
        end
        highlight(buf, c.middle + 1, c.finish, 'ConflictTheirs', c.finish, 'theirs (ct)')
    end

    local has_conflicts = #conflicts > 0
    if has_conflicts ~= (vim.b[buf].conflicts == true) then
        vim.b[buf].conflicts = has_conflicts
        set_keys(buf, has_conflicts)
    end
    return conflicts
end

local function set_highlights()
    api.nvim_set_hl(0, 'ConflictOurs', { link = 'DiffText', default = true })
    api.nvim_set_hl(0, 'ConflictBase', { link = 'DiffDelete', default = true })
    api.nvim_set_hl(0, 'ConflictTheirs', { link = 'DiffAdd', default = true })
end

function M.setup()
    set_highlights()
    local group = api.nvim_create_augroup('config.conflict', { clear = true })
    api.nvim_create_autocmd('ColorScheme', { group = group, callback = set_highlights })

    -- Look for conflicts when a file is read, or read again after it changed on disk. Searching
    -- first is quicker in the many files without any.
    api.nvim_create_autocmd({ 'BufReadPost', 'FileChangedShellPost' }, {
        group = group,
        callback = function(ev)
            if vim.bo[ev.buf].buftype ~= '' then
                return
            end
            local found = api.nvim_buf_call(ev.buf, function()
                return vim.fn.search([[^<<<<<<<\%([^<]\|$\)]], 'nw') > 0
            end)
            if found or vim.b[ev.buf].conflicts ~= nil then
                M.refresh(ev.buf)
            end
        end,
    })

    -- In a buffer that has had conflicts, follow its edits: resolving one by hand clears its
    -- highlight, and undoing a resolution brings it back.
    api.nvim_create_autocmd({ 'TextChanged', 'InsertLeave' }, {
        group = group,
        callback = function(ev)
            if vim.b[ev.buf].conflicts ~= nil then
                M.refresh(ev.buf)
            end
        end,
    })
end

return M
