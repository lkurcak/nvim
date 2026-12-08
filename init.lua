vim.loader.enable()

local gh = function(repo)
    return 'https://github.com/' .. repo
end

local cb = function(repo)
    return 'https://codeberg.org/' .. repo
end

-- Basic settings --

vim.g.mapleader = ' '
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.smartcase = true
vim.opt.ignorecase = true
vim.opt.scrolloff = 10
vim.opt.swapfile = false
vim.opt.fileformats = "unix"
vim.opt.autoread = true
vim.opt.diffopt:append('vertical')
vim.opt.splitright = true
vim.opt.switchbuf:append('vsplit')
vim.api.nvim_create_autocmd('FileChangedShell', {
    pattern = '*',
    callback = function()
        vim.v.fcs_choice = 'reload'
    end,
})
vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter' }, {
    pattern = '*',
    command = "if mode() != 'c' | checktime | endif",
})
if vim.fn.executable('nu') == 1 then
    vim.opt.shell = 'nu'
end

vim.g.markdown_fenced_languages = {
    "ts=typescript"
}

vim.api.nvim_create_user_command('FixLineEndings', function()
    vim.opt_local.fileformat = 'unix'
    vim.cmd([[%s/\r//ge]])
    vim.cmd([[%s/\s\+$//e]])
    vim.cmd('write')
    print('Converted to unix line endings and trimmed trailing whitespace')
end, { desc = 'Convert file to unix (LF) line endings and trim trailing whitespace' })

vim.api.nvim_create_user_command('FixLineEndingsRepo', function(opts)
    -- Resolve the target directory: argument > git root > cwd
    local target = opts.args ~= '' and opts.args or nil
    if not target then
        local git_root = vim.fn.systemlist('git rev-parse --show-toplevel')[1]
        target = (vim.v.shell_error == 0 and git_root ~= '') and git_root or vim.fn.getcwd()
    end
    target = vim.fn.fnamemodify(target, ':p'):gsub('[/\\]$', '')

    -- List tracked files under target
    local files = vim.fn.systemlist('git -C ' ..
        vim.fn.shellescape(target) .. ' ls-files -- ' .. vim.fn.shellescape(target))
    if vim.v.shell_error ~= 0 then
        vim.notify('FixLineEndingsRepo: git ls-files failed', vim.log.levels.ERROR)
        return
    end

    local git_root = vim.fn.systemlist('git -C ' .. vim.fn.shellescape(target) .. ' rev-parse --show-toplevel')[1]
    local changed, skipped, errors = 0, 0, 0

    for _, rel in ipairs(files) do
        -- git ls-files returns paths relative to the repo root; make them absolute
        local abs = git_root .. '/' .. rel

        -- Check if the file actually contains CR bytes before opening it in nvim
        local raw = io.open(abs, 'rb')
        if not raw then
            errors = errors + 1
        else
            local content = raw:read('*a')
            raw:close()
            if content:find('\r') or content:find(' \n') or content:find('\t\n') or content:find(' $') or content:find('\t$') then
                -- Open in a scratch buffer, fix, write, wipe
                local ok, err = pcall(function()
                    local buf = vim.fn.bufadd(abs)
                    vim.fn.bufload(buf)
                    vim.bo[buf].fileformat = 'unix'
                    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
                    for i, line in ipairs(lines) do
                        lines[i] = line:gsub('\r', ''):gsub('%s+$', '')
                    end
                    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
                    vim.api.nvim_buf_call(buf, function() vim.cmd('write') end)
                    vim.cmd('bwipeout ' .. buf)
                end)
                if ok then
                    changed = changed + 1
                else
                    vim.notify('FixLineEndingsRepo: error on ' .. rel .. ': ' .. tostring(err), vim.log.levels.WARN)
                    errors = errors + 1
                end
            else
                skipped = skipped + 1
            end
        end
    end

    vim.notify(
        string.format('FixLineEndingsRepo done — changed: %d, already clean: %d, errors: %d', changed, skipped, errors),
        errors > 0 and vim.log.levels.WARN or vim.log.levels.INFO
    )
end, {
    desc = 'Fix line endings (CRLF -> LF) and trim trailing whitespace for all git-tracked files in a repo/directory',
    nargs = '?',
    complete = 'dir',
})

-- Project tasks --

local project_task_rules = {
    {
        name = 'Rust',
        marker = 'Cargo.toml',
        executable = 'cargo',
        commands = {
            build = { 'cargo', 'build' },
            run = { 'cargo', 'run' },
        },
    },
}

local project_task_terminal = {
    buffer = nil,
    window = nil,
    job = nil,
    rule = nil,
    root = nil,
}

local function find_project_task()
    if project_task_terminal.buffer == vim.api.nvim_get_current_buf()
        and project_task_terminal.rule
        and project_task_terminal.root
    then
        return project_task_terminal.rule, project_task_terminal.root
    end

    local buffer_name = vim.api.nvim_buf_get_name(0)
    local start = vim.fn.getcwd()

    if vim.bo.buftype == '' and buffer_name ~= '' then
        start = vim.fs.dirname(buffer_name)
    end

    for _, rule in ipairs(project_task_rules) do
        local root = vim.fs.root(start, rule.marker)
        if root then
            return rule, root
        end
    end
end

local function save_current_file()
    if not vim.bo.modified then
        return true
    end

    if vim.api.nvim_buf_get_name(0) == '' then
        vim.notify('Project task: cannot save an unnamed buffer', vim.log.levels.ERROR)
        return false
    end

    local ok, err = pcall(vim.cmd.update)
    if not ok then
        vim.notify('Project task: could not save the current file: ' .. tostring(err), vim.log.levels.ERROR)
        return false
    end

    return true
end

local function open_project_task_terminal()
    local old_buffer = project_task_terminal.buffer
    local reusable_window = project_task_terminal.window
        and vim.api.nvim_win_is_valid(project_task_terminal.window)
        and old_buffer
        and vim.api.nvim_buf_is_valid(old_buffer)
        and vim.api.nvim_win_get_buf(project_task_terminal.window) == old_buffer

    if reusable_window then
        vim.api.nvim_set_current_win(project_task_terminal.window)
    else
        local height = math.max(15, math.floor(vim.o.lines * 0.5))
        vim.cmd('botright ' .. height .. 'new')
        project_task_terminal.window = vim.api.nvim_get_current_win()
    end

    local buffer = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_win_set_buf(project_task_terminal.window, buffer)
    project_task_terminal.buffer = buffer

    if old_buffer and old_buffer ~= buffer and vim.api.nvim_buf_is_valid(old_buffer) then
        vim.api.nvim_buf_delete(old_buffer, { force = true })
    end

    return buffer
end

local function run_project_task(task, args)
    local rule, root = find_project_task()
    if not rule then
        vim.notify('Project task: no supported project found (expected Cargo.toml)', vim.log.levels.ERROR)
        return
    end

    if vim.fn.executable(rule.executable) ~= 1 then
        vim.notify(
            string.format('Project task: `%s` is not available in Neovim\'s PATH', rule.executable),
            vim.log.levels.ERROR
        )
        return
    end

    if not save_current_file() then
        return
    end

    local previous_job = project_task_terminal.job
    if previous_job and vim.fn.jobwait({ previous_job }, 0)[1] == -1 then
        project_task_terminal.job = nil
        vim.fn.jobstop(previous_job)
    end

    local command = vim.list_extend(vim.deepcopy(rule.commands[task]), args)
    local buffer = open_project_task_terminal()
    project_task_terminal.rule = rule
    project_task_terminal.root = root
    local job
    job = vim.fn.jobstart(command, {
        cwd = root,
        term = true,
        on_exit = function(_, exit_code)
            if project_task_terminal.job ~= job then
                return
            end

            project_task_terminal.job = nil
            if exit_code ~= 0 then
                vim.notify(
                    string.format('%s %s exited with code %d', rule.name, task, exit_code),
                    vim.log.levels.WARN
                )
            end
        end,
    })

    if job <= 0 then
        vim.api.nvim_buf_delete(buffer, { force = true })
        project_task_terminal.buffer = nil
        project_task_terminal.job = nil
        vim.notify('Project task: failed to start ' .. table.concat(command, ' '), vim.log.levels.ERROR)
        return
    end

    project_task_terminal.job = job
    vim.cmd.startinsert()
end

vim.api.nvim_create_user_command('Build', function(opts)
    run_project_task('build', opts.fargs)
end, {
    desc = 'Build the project in a reusable terminal',
    nargs = '*',
})

vim.api.nvim_create_user_command('Run', function(opts)
    run_project_task('run', opts.fargs)
end, {
    desc = 'Run the project in a reusable terminal',
    nargs = '*',
})

-- Basic key bindings --

-- Free keys: <C-a> <C-x> <C-t> <C-n> (<C-N> - on chromebook this one opens a new window, not recommended)

-- Write every modified buffer, like :wall. Oil applies the edits of all its buffers in a
-- single write and refuses a second one while the first is in progress, so :wall fails
-- after moving a file between two oil buffers. Here oil is saved once, for all of them.
local function save_all()
    local oil_modified = false
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        local buftype = vim.bo[buf].buftype
        if vim.bo[buf].modified and (buftype == '' or buftype == 'acwrite') then
            if vim.bo[buf].filetype == 'oil' then
                oil_modified = true
            else
                local ok, err = pcall(vim.api.nvim_buf_call, buf, function() vim.cmd.update() end)
                if not ok then
                    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ':~:.')
                    local message = tostring(err):match('E%d+:.*') or tostring(err)
                    vim.notify(string.format('Save all: %s: %s', name ~= '' and name or '[No Name]', message),
                        vim.log.levels.ERROR)
                end
            end
        end
    end
    if oil_modified then
        require('oil').save()
    end
end

-- Neovim reads <C-S> as <C-s>, so save all is Ctrl+Shift+S (<C-S-s>). Terminals with the kitty
-- keyboard protocol (Ghostty, kitty, WezTerm, foot) send it; others send Ctrl+S, which saves.
vim.keymap.set('n', '<C-s>', '<Cmd>w<CR>', { silent = true, desc = 'Save' })
vim.keymap.set('i', '<C-s>', '<Esc><Cmd>w<CR>', { silent = true, desc = 'Save' })
vim.keymap.set({ 'n', 'i' }, '<C-S-s>', function()
    vim.cmd.stopinsert()
    save_all()
end, { desc = 'Save all' })
vim.keymap.set('n', '<C-a>', '', { noremap = true, silent = true })                 -- Noop
vim.keymap.set('n', '<C-x>', '', { noremap = true, silent = true })                 -- Noop
-- Show diagnostics' messages at the end of their line: of several on one line, the most severe,
-- which also picks the sign. Neovim's [d and ]d jump between diagnostics; show the one jumped
-- to in full, in a float.
vim.diagnostic.config({
    virtual_text = true,
    severity_sort = true,
    jump = {
        on_jump = function(diagnostic, bufnr)
            if diagnostic then
                vim.diagnostic.open_float({ bufnr = bufnr, scope = 'cursor', focus = false })
            end
        end,
    },
})
vim.keymap.set('n', '<C-z>', '<Cmd>u<CR>', { noremap = true, silent = true })
vim.keymap.set('n', '<C-y>', '<Cmd>redo<CR>', { noremap = true, silent = true })
vim.keymap.set('n', 'u', '<Nop>', { noremap = true, silent = true })
vim.keymap.set('n', 'L', '<Cmd>Gvdiffsplit<CR>', { noremap = true, silent = true })
vim.keymap.set("n", "-", "<CMD>Oil<CR>", { desc = "Open parent directory" })
vim.keymap.set("n", "<C-g>", "<CMD>0Git<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<space>a", "<C-a>", { noremap = true, silent = true })
vim.keymap.set("n", "<space>x", "<C-x>", { noremap = true, silent = true })
vim.keymap.set({ 'n', 'v' }, '<leader>y', '"+y', { desc = 'Yank to system clipboard' })
vim.keymap.set({ 'n', 'v' }, '<leader>p', '"+p', { desc = 'Paste from system clipboard' })
vim.keymap.set({ 'n', 'v' }, '<leader>P', '"+P', { desc = 'Paste from system clipboard (before cursor)' })


-- Plugins --
vim.api.nvim_create_autocmd('PackChanged', {
    group = vim.api.nvim_create_augroup('PackHooks', { clear = true }),
    callback = function(ev)
        local name, kind = ev.data.spec.name, ev.data.kind

        if name == 'nvim-treesitter' and (kind == 'install' or kind == 'update') then
            if not ev.data.active then
                vim.cmd.packadd('nvim-treesitter')
            end

            vim.cmd('TSUpdate')
        end
    end,
})

vim.pack.add({
    gh('tpope/vim-abolish'),

    -- Reload changed files
    gh('djoshea/vim-autoread'),

    -- Git integration
    gh('tpope/vim-fugitive'),
    gh('akinsho/git-conflict.nvim'),

    -- Shared dependencies
    gh('nvim-lua/plenary.nvim'),
    gh('nvim-mini/mini.icons'),

    -- Color scheme
    { src = gh('catppuccin/nvim'),    name = 'catppuccin' },

    -- Leap
    cb('andyg/leap.nvim'),

    -- Searching for files, etc
    gh('nvim-telescope/telescope.nvim'),

    -- LSP support
    gh('neovim/nvim-lspconfig'),

    -- Treesitter for nice syntax highlighting
    gh('nvim-treesitter/nvim-treesitter'),

    -- Delete buffers (terminals deleted without prompt)
    gh('ojroques/nvim-bufdel'),

    -- Better error/diagnostics UI
    gh('folke/trouble.nvim'),

    -- Keep branching undo history
    gh('mbbill/undotree'),

    -- Show info about rust crates in `Cargo.toml`
    { src = gh('saecki/crates.nvim'), version = vim.version.range('*') },

    -- Oil
    gh('stevearc/oil.nvim'),

    -- Faster (disables stuff for big files)
    gh('pteroctopus/faster.nvim'),

    -- t-lang (the besT-lang)
    gh('lkurcak/t-lang.nvim'),
}, {
    confirm = false,
    load = true,
})

-- Plugin configuration --
require('catppuccin').setup({
    term_colors = true,
    transparent_background = false,
    flavour = 'macchiato',
    -- flavour = 'mocha',
    -- with black background
    color_overrides = {
        -- Color overrides by pkazmier
        -- https://github.com/catppuccin/nvim/discussions/323#discussioncomment-8653291
        macchiato = {
            rosewater = "#F5B8AB",
            flamingo = "#F29D9D",
            pink = "#AD6FF7",
            mauve = "#FF8F40",
            red = "#E66767",
            maroon = "#EB788B",
            peach = "#FAB770",
            yellow = "#FACA64",
            green = "#70CF67",
            teal = "#4CD4BD",
            sky = "#61BDFF",
            sapphire = "#4BA8FA",
            blue = "#00BFFF",
            lavender = "#00BBCC",
            text = "#C1C9E6",
            subtext1 = "#A3AAC2",
            subtext0 = "#8E94AB",
            overlay2 = "#7D8296",
            overlay1 = "#676B80",
            overlay0 = "#464957",
            surface2 = "#3A3D4A",
            surface1 = "#2F313D",
            surface0 = "#1D1E29",
            --base = "#0b0b12",
            base = '#000000',
            mantle = "#11111a",
            crust = "#191926",
        },
        mocha = {
            base = '#000000',
            --mantle = '#000000',
            --crust = '#000000',
        },
    },
})
vim.api.nvim_command('colorscheme catppuccin')

require('mini.icons').setup()
-- Serve plugins that ask for nvim-web-devicons (telescope) from mini.icons
require('mini.icons').mock_nvim_web_devicons()

require('trouble').setup({
    win = { position = 'right' },
})

require('crates').setup()

-- Git conflict: co/ct/cb/c0 choose ours/theirs/both/none, ]x/[x jump between conflicts
require('git-conflict').setup()

-- Treesitter: nvim-treesitter installs parsers and their queries, and Neovim highlights with
-- them once told to start. Building a parser takes the tree-sitter CLI and a C compiler
-- (`:checkhealth nvim-treesitter`); installing a parser that is already there does nothing.
if vim.fn.executable('tree-sitter') == 1 then
    require('nvim-treesitter').install({
        'bash', 'css', 'diff', 'fish', 'git_config', 'git_rebase', 'gitattributes', 'gitcommit',
        'gitignore', 'go', 'gomod', 'html', 'javascript', 'json', 'ocaml', 'rust', 'toml', 'tsx',
        'typescript', 'yaml',
    })
end
vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('TreesitterHighlight', { clear = true }),
    callback = function(ev)
        -- A filetype without a parser keeps its regex syntax highlighting.
        pcall(vim.treesitter.start, ev.buf)
    end,
})

-- Delete buffers (terminals deleted without prompt)
require('bufdel').setup({
    next = 'tabs',
})
vim.keymap.set('n', '<C-e>', '<Cmd>BufDel<CR>', { noremap = true, silent = true })

-- Configure LSPs

-- Rust
vim.lsp.config('rust_analyzer', {
    settings = {
        ['rust-analyzer'] = {
            check = { command = 'clippy' },
            hover = {
                memoryLayout = {
                    niches = true,
                },
            },
            diagnostics = {
                enable = true,
                experimental = {
                    enable = true,
                },
            },
            cargo = {
                features = "all",
            },
            inlayHints = {
                bindingModeHints = { enabled = true },
                closureCaptureHints = { enabled = true },
                closureReturnTypeHints = { enable = 'always' },
                maxLength = 100,
            },
        },
    },
})
vim.lsp.enable('rust_analyzer')

-- OCaml
vim.lsp.config('ocamllsp', {})
vim.lsp.enable('ocamllsp')

-- Go
vim.lsp.config('gopls', {
    settings = {
        gopls = {
            analyses = {
                unusedparams = true,
            },
            staticcheck = true,
            gofumpt = true,
        },
    },
})
vim.lsp.enable('gopls')

-- Typescript (Deno)
vim.lsp.config('denols', {
    filetypes = { "javascript", "javascriptreact", "javascript.jsx", "typescript", "typescriptreact", "typescript.tsx", "json", "jsonc", "yaml", "svelte" },
    root_markers = { "deno.json", "deno.jsonc", ".git" },
    init_options = {
        unstable = { "fmt-component" },
    },
})
vim.lsp.enable('denols')

-- HTML (see? it's a real language)
vim.lsp.config('html', {})
vim.lsp.enable('html')

-- TOML
vim.lsp.config('taplo', {})
vim.lsp.enable('taplo')

-- Lua
vim.lsp.config('lua_ls', {
    settings = {
        Lua = {
            completion = {
                callSnippet = 'Replace'
            },
            diagnostics = {
                -- Get the language server to recognize the `vim` global
                globals = { 'vim' },
            },
        }
    }
})
vim.lsp.enable('lua_ls')

-- Inlay hints
vim.lsp.inlay_hint.enable()

-- Completion: in a buffer with a language server, suggestions from it show as you type (set up
-- on LspAttach, below). Nothing is selected until you pick it, and the selected item's
-- documentation shows beside the menu.
vim.opt.completeopt = { 'menuone', 'noselect', 'popup' }

-- Tab and Shift+Tab move through the menu, and Enter accepts the selected item. Without a menu,
-- Tab and Shift+Tab keep Neovim's meaning: jump within a snippet, or insert a tab.
vim.keymap.set('i', '<Tab>', function()
    if vim.fn.pumvisible() == 1 then
        return '<C-n>'
    elseif vim.snippet.active({ direction = 1 }) then
        return '<Cmd>lua vim.snippet.jump(1)<CR>'
    end
    return '<Tab>'
end, { expr = true, desc = 'Next completion item' })
vim.keymap.set('i', '<S-Tab>', function()
    if vim.fn.pumvisible() == 1 then
        return '<C-p>'
    elseif vim.snippet.active({ direction = -1 }) then
        return '<Cmd>lua vim.snippet.jump(-1)<CR>'
    end
    return '<S-Tab>'
end, { expr = true, desc = 'Previous completion item' })
vim.keymap.set('i', '<CR>', function()
    if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ 'selected' }).selected ~= -1 then
        return '<C-y>'
    end
    return '<CR>'
end, { expr = true, desc = 'Accept the selected completion item' })

-- Leap
vim.keymap.set({ 'n', 'x', 'o' }, 's', '<Plug>(leap)')
vim.keymap.set('n', 'S', '<Plug>(leap-from-window)')

-- Highly recommended: define a preview filter to reduce visual noise
-- and the blinking effect after the first keypress (see
-- `:h leap.opts.preview`).
-- For example, skip preview if the first character of the match is
-- whitespace or is in the middle of an alphabetic word:
--require('leap').opts.preview = function (ch0, ch1, ch2)
--  return not (
--    ch1:match('%s')
--    or (ch0:match('%a') and ch1:match('%a') and ch2:match('%a'))
--  )
--end

-- Define equivalence classes for brackets and quotes, in addition to
-- the default whitespace group:
require('leap').opts.equivalence_classes = { ' \t\r\n', '([{', ')]}', '\'"`' }

-- Use the traversal keys to repeat the previous motion without
-- explicitly invoking Leap (`:h leap-traversal`):
do
    local clever = require('leap.user').with_traversal_keys
    vim.keymap.set({ 'n', 'x', 'o' }, '<CR>', function()
        require('leap').leap({ ['repeat'] = true, opts = clever('<CR>', '<BS>') })
    end, { desc = 'Repeat leap forward' })
    vim.keymap.set({ 'n', 'x', 'o' }, '<BS>', function()
        require('leap').leap({ ['repeat'] = true, opts = clever('<BS>', '<CR>'), backward = true })
    end, { desc = 'Repeat leap backward' })

    -- Keep Enter's own meaning in quickfix and location lists, and in the command-line window.
    local group = vim.api.nvim_create_augroup('LeapKeepEnter', { clear = true })
    local function keep_enter(ev)
        vim.keymap.set('n', '<CR>', '<CR>', { buffer = ev.buf })
    end
    vim.api.nvim_create_autocmd('FileType', { group = group, pattern = 'qf', callback = keep_enter })
    vim.api.nvim_create_autocmd('CmdwinEnter', { group = group, callback = keep_enter })
end

-- Automatic paste after remote yank operations:
vim.api.nvim_create_autocmd('User', {
    pattern = 'RemoteOperationDone',
    group = vim.api.nvim_create_augroup('LeapRemote', {}),
    callback = function(event)
        if vim.v.operator == 'y' and event.data.register == '"' then
            vim.cmd('normal! p')
        end
    end,
})

vim.keymap.set({ 'n', 'x', 'o' }, 'gs', function()
    require('leap.remote').action()
end)

do
    -- Return an argument table for `leap()`, tailored for f/t-motions.
    local function as_ft(key_specific_args)
        local common_args = {
            inputlen = 1,
            inclusive = true,
            -- To limit search scope to the current line:
            -- pattern = function (pat) return '\\%.l'..pat end,
            opts = {
                labels = '',                                             -- force autojump
                safe_labels = vim.fn.mode(1):match '[no]' and '' or nil, -- [1]
            },
        }
        return vim.tbl_deep_extend('keep', common_args, key_specific_args)
    end

    local clever = require('leap.user').with_traversal_keys -- [2]
    local clever_f = clever('f', 'F')
    local clever_t = clever('t', 'T')

    for key, key_specific_args in pairs {
        f = { opts = clever_f, },
        F = { backward = true, opts = clever_f },
        t = { offset = -1, opts = clever_t },
        T = { backward = true, offset = 1, opts = clever_t },
    } do
        vim.keymap.set({ 'n', 'x', 'o' }, key, function()
            require('leap').leap(as_ft(key_specific_args))
        end)
    end
end

-- Terminals: each key goes to its own terminal, opened the first time and kept running in
-- the background while you're elsewhere.
local terminals = {}
local function goto_terminal(index)
    local buf = terminals[index]
    if buf and vim.api.nvim_buf_is_valid(buf) then
        vim.api.nvim_set_current_buf(buf)
    else
        vim.cmd.terminal()
        terminals[index] = vim.api.nvim_get_current_buf()
        vim.bo.bufhidden = 'hide'
    end
end
vim.keymap.set('n', '<C-j>', function() goto_terminal(1) end, { desc = 'Terminal 1' })
vim.keymap.set('n', '<C-k>', function() goto_terminal(2) end, { desc = 'Terminal 2' })
vim.keymap.set('n', '<C-l>', function() goto_terminal(3) end, { desc = 'Terminal 3' })

-- Oil
require("oil").setup({
    use_default_keymaps = false,
    keymaps = {
        ["g?"] = { "actions.show_help", mode = "n" },
        ["<CR>"] = "actions.select",
        -- ["<C-s>"] = { "actions.select", opts = { vertical = true } },
        -- ["<C-h>"] = { "actions.select", opts = { horizontal = true } },
        ["<C-t>"] = { "actions.select", opts = { tab = true } },
        -- ["<C-p>"] = "actions.preview",
        ["<C-c>"] = { "actions.close", mode = "n" },
        ["<C-l>"] = "actions.refresh",
        ["-"] = { "actions.parent", mode = "n" },
        ["_"] = { "actions.open_cwd", mode = "n" },
        ["`"] = { "actions.cd", mode = "n" },
        ["~"] = { "actions.cd", opts = { scope = "tab" }, mode = "n" },
        ["gs"] = { "actions.change_sort", mode = "n" },
        ["gx"] = "actions.open_external",
        ["g."] = { "actions.toggle_hidden", mode = "n" },
        ["g\\"] = { "actions.toggle_trash", mode = "n" },
    },
    view_options = {
        show_hidden = true,
    },
})

-- Faster
require('faster').setup()

-- Telescope
local telescope = require("telescope")
local actions = require("telescope.actions")
local action_state = require("telescope.actions.state")

local always_search_hidden_dirs = { ".github" }

-- Return search_dirs relative to cwd so rg outputs relative paths.
-- This fixes fuzzy matching (the ordinal) so it doesn't match
-- against the absolute path prefix.
local function telescope_search_dirs(cwd)
    local search_dirs = { "." }
    for _, dir in ipairs(always_search_hidden_dirs) do
        local stat = vim.uv.fs_stat(cwd .. '/' .. dir)
        if stat and stat.type == 'directory' then
            search_dirs[#search_dirs + 1] = dir
        end
    end
    return search_dirs
end

local function current_cwd()
    return vim.fs.normalize(vim.uv.cwd())
end

telescope.setup({
    defaults = {
        path_display = { "truncate" },
        file_ignore_patterns = {
            "node_modules/",
            "target/",
            "%.git/",
            "%.DS_Store",
            "Cargo%.lock",
            "package%-lock%.json",
            "yarn%.lock",
            "%.bin$",
            "%.png$",
            "%.glb$",
        },
    },
    pickers = {
        find_files = {
            prompt_prefix = "🔍 ",
            find_command = { "rg", "--files", "--ignore", "--no-follow" },
        },
        live_grep = {
            prompt_prefix = "🔍 ",
            additional_args = function()
                return { "--ignore", "--no-follow" }
            end,
        },
    },
})

local showing_all = {}

-- Holds the actual toggle functions so attach_mappings can reference them at runtime.
local toggles = {}

local function make_toggle(builtin_fn, normal_args, all_args)
    return function(prompt_bufnr)
        local current_line = action_state.get_current_line()
        actions.close(prompt_bufnr)
        showing_all[builtin_fn] = not showing_all[builtin_fn]

        local args
        if showing_all[builtin_fn] then
            args = vim.deepcopy(all_args)
            args.prompt_prefix = "🔍 [ALL] "
        else
            local cwd = current_cwd()
            args = vim.deepcopy(normal_args)
            args.cwd = cwd
            args.search_dirs = telescope_search_dirs(cwd)
        end
        args.default_text = current_line
        args.attach_mappings = function(_, map)
            map({ "i", "n" }, "<C-a>", toggles[builtin_fn])
            return true
        end

        require('telescope.builtin')[builtin_fn](args)
    end
end

toggles.find_files = make_toggle(
    "find_files",
    { find_command = { "rg", "--files", "--ignore", "--no-follow" } },
    { find_command = { "rg", "--files", "--no-ignore", "--hidden", "--no-follow" } }
)

toggles.live_grep = make_toggle(
    "live_grep",
    { additional_args = function() return { "--ignore", "--no-follow" } end },
    { additional_args = function() return { "--no-ignore", "--hidden", "--no-follow" } end }
)

showing_all["find_files"] = false
showing_all["live_grep"] = false

local telescopeBuiltin = require('telescope.builtin')

vim.keymap.set('n', '<C-p>', function()
    showing_all["find_files"] = false
    local cwd = current_cwd()
    require('telescope.builtin').find_files({
        cwd = cwd,
        search_dirs = telescope_search_dirs(cwd),
        attach_mappings = function(_, map)
            map({ "i", "n" }, "<C-a>", toggles.find_files)
            return true
        end
    })
end, {})

vim.keymap.set('n', '<C-f>', function()
    showing_all["live_grep"] = false
    local cwd = current_cwd()
    require('telescope.builtin').live_grep({
        cwd = cwd,
        search_dirs = telescope_search_dirs(cwd),
        attach_mappings = function(_, map)
            map({ "i", "n" }, "<C-a>", toggles.live_grep)
            return true
        end
    })
end, {})
vim.keymap.set('n', '<C-b>', telescopeBuiltin.buffers, {})

-- Undotree
vim.keymap.set('n', 'u', vim.cmd.UndotreeToggle, { noremap = true, silent = true })

-- Trouble (this needs to be configured, just tested how it works)
vim.keymap.set('n', 'M', function()
    -- Toggle the last Trouble list, or the diagnostics if none was opened yet
    local trouble = require('trouble.api')
    trouble.toggle(trouble.last_mode and 'last' or 'diagnostics')
end)
vim.keymap.set('n', '<leader>xw', function() require('trouble').toggle('diagnostics') end)
vim.keymap.set('n', '<leader>xd', function()
    require('trouble').toggle({ mode = 'diagnostics', filter = { buf = 0 } })
end)
vim.keymap.set('n', '<leader>xq', function() require('trouble').toggle('quickfix') end)
vim.keymap.set('n', '<leader>xl', function() require('trouble').toggle('loclist') end)
vim.keymap.set('n', 'gR', function() require('trouble').toggle('lsp_references') end)

-- Use LspAttach autocommand to only map the following keys
-- after the language server attaches to the current buffer
vim.api.nvim_create_autocmd('LspAttach', {
    group = vim.api.nvim_create_augroup('UserLspConfig', {}),
    callback = function(ev)
        -- Buffer local mappings.
        -- See `:help vim.lsp.*` for documentation on any of the below functions
        local opts = { buffer = ev.buf }
        vim.keymap.set('n', 'gD', vim.lsp.buf.declaration, opts)
        vim.keymap.set('n', 'gd', vim.lsp.buf.definition, opts)
        vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
        vim.keymap.set('n', 'gi', vim.lsp.buf.implementation, opts)
        vim.keymap.set('n', '<space>wa', vim.lsp.buf.add_workspace_folder, opts)
        vim.keymap.set('n', '<space>wr', vim.lsp.buf.remove_workspace_folder, opts)
        vim.keymap.set('n', '<space>wl', function()
            print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
        end, opts)
        vim.keymap.set('n', '<space>D', vim.lsp.buf.type_definition, opts)
        vim.keymap.set('n', '<C-r>', vim.lsp.buf.rename, opts)
        vim.keymap.set({ 'n', 'v' }, '<C-a>', vim.lsp.buf.code_action, opts)
        -- nowait: run at once instead of waiting 'timeoutlen' for Neovim's grn/gra/grr/gri/grt/grx,
        -- which this shadows in LSP buffers (rename, code action etc. have their own keys here)
        vim.keymap.set('n', 'gr', vim.lsp.buf.references, { buffer = ev.buf, nowait = true })
        vim.keymap.set('n', '<A-f>', function()
            vim.lsp.buf.format { async = true }
        end, opts)
        vim.keymap.set('n', '<C-A-f>', function()
            vim.lsp.buf.format { async = true }
        end, opts)

        -- Complete as you type, from the server alone: Neovim made it the buffer's 'omnifunc'.
        -- autotrigger asks the server again as you type when its last answer was partial, as
        -- rust-analyzer's often is; without it, names would be missing from the menu.
        -- Accepting an item also applies what comes with it, such as an import or a snippet.
        local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
        if client:supports_method('textDocument/completion') then
            vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
            vim.bo[ev.buf].complete = 'o'
            vim.bo[ev.buf].autocomplete = true
        end
    end,
})

-- Make sure Fugitive doesn't override your "s" mapping
vim.api.nvim_create_autocmd("FileType", {
    pattern = "fugitive",
    callback = function()
        vim.keymap.del("n", "s", { buffer = true })
        vim.keymap.del("x", "s", { buffer = true })
    end,
})

-- Create parent folders and save file
vim.api.nvim_create_user_command("MkdirWrite", function()
  local dir = vim.fn.expand("%:p:h")
  vim.fn.mkdir(dir, "p")
  vim.cmd("write")
end, {})

