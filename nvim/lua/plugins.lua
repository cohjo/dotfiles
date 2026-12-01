-- Conform's selection ranges end on the last selected byte (inclusive, as LSP expects),
-- but these CLI formatters read the end as exclusive. Move it past the last character.
-- `encoding` converts byte offset arguments (e.g. Prettier counts UTF-16 code units).
local function exclusive_range_args(name, encoding)
  return function(self, ctx)
    local range = vim.deepcopy(ctx.range)
    local row, col = range['end'][1], range['end'][2]
    local line = vim.api.nvim_buf_get_lines(ctx.buf, row - 1, row, true)[1]
    range['end'][2] = col < 0 and 0 or col >= #line and #line or col + vim.str_utf_end(line, col + 1) + 1
    local args = require('conform.formatters.' .. name).range_args(self, vim.tbl_extend('force', ctx, { range = range }))
    if not encoding then return args end
    local text = table.concat(vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, true), '\n')
    return vim.tbl_map(function(arg)
      return (arg:gsub('^(%-%-range%-%a+=)(%d+)$', function(flag, offset)
        return flag .. vim.str_utfindex(text:sub(1, tonumber(offset)), encoding)
      end))
    end, args)
  end
end

return {
  { 'folke/tokyonight.nvim', lazy = false, priority = 1000, config = function()
    require('tokyonight').setup({ style = 'night' })
    vim.cmd.colorscheme('tokyonight')
  end },
  { 'nvim-mini/mini.nvim', lazy = false, config = function()
    -- Reserve the desktop status line on the first frame; no later layout jump.
    vim.api.nvim_create_autocmd('InsertEnter', { once = true, callback = function()
      require('mini.pairs').setup()
    end })
    local ai_ready = false
    local function setup_ai()
      if not ai_ready then require('mini.ai').setup(); ai_ready = true end
    end
    -- Normal-mode g[/g] motions also need MiniAi before their first use.
    for _, key in ipairs({ 'g[', 'g]' }) do
      vim.keymap.set('n', key, function()
        local count = vim.v.count > 0 and tostring(vim.v.count) or ''
        setup_ai()
        vim.api.nvim_feedkeys(count .. key, 'mi', false)
      end, { desc = 'Move to text object boundary' })
    end
    vim.api.nvim_create_autocmd('ModeChanged', {
      pattern = { '*:no*', '*:v', '*:V', '*:\22' }, once = true,
      callback = setup_ai,
    })
    if not vim.g.mobile then require('mini.statusline').setup({ use_icons = false }) end
  end },
  { 'retran/meow.yarn.nvim', main = 'meow.yarn', lazy = true, cmd = 'MeowYarn',
    config = function(_, opts)
      require('meow.yarn').setup(opts)
      require('hierarchy_compat').setup()
    end,
    dependencies = { 'MunifTanjim/nui.nvim' },
    opts = {
      expand_depth = 1,
      window = { width = vim.g.mobile and 0.96 or 0.8 },
      hierarchies = {
        type_hierarchy = { icons = { class = 'C', struct = 'S', interface = 'I', default = '' } },
        call_hierarchy = { icons = { method = 'm', func = 'f', variable = 'v', default = '' } },
      },
      mappings = {
        preview_scroll_down = '<PageDown>', preview_scroll_up = '<PageUp>',
        toggle_select = 'm', clear_selection = 'M', send_to_quickfix = 'Q', quit = '<Esc>',
      },
      quickfix = { use_trouble = false },
    },
  },
  { 'folke/which-key.nvim', cond = not vim.g.mobile, event = 'VeryLazy', opts = {
    icons = { mappings = false, keys = {
      Up = 'Up', Down = 'Down', Left = 'Left', Right = 'Right', C = 'Ctrl+', M = 'Alt+', D = 'Cmd+', S = 'Shift+',
      CR = 'Enter', Esc = 'Esc', Tab = 'Tab', Space = 'Space', BS = 'Backspace', Del = 'Delete',
      ScrollWheelDown = 'WheelDown', ScrollWheelUp = 'WheelUp', NL = 'Enter',
      F1 = 'F1', F2 = 'F2', F3 = 'F3', F4 = 'F4', F5 = 'F5', F6 = 'F6',
      F7 = 'F7', F8 = 'F8', F9 = 'F9', F10 = 'F10', F11 = 'F11', F12 = 'F12',
    } },
  } },
  { 'lewis6991/gitsigns.nvim', event = 'VeryLazy', cmd = 'Gitsigns', opts = {
    current_line_blame = not vim.g.mobile,
    current_line_blame_opts = { delay = 300 },
  } },
  { 'saghen/blink.cmp', version = '1.*', event = 'InsertEnter', opts = {
    keymap = vim.g.mobile and {
      preset = 'default', ['<Tab>'] = { 'show', 'select_next', 'fallback' },
      ['<CR>'] = { 'select_and_accept', 'fallback' }, ['<Esc>'] = { function(cmp) cmp.hide(); return false end, 'fallback' },
    } or {
      preset = 'default',
      ['<CR>'] = { 'select_and_accept', 'fallback' },
      ['<Esc>'] = { function(cmp) cmp.hide(); return false end, 'fallback' },
    },
    completion = {
      accept = { resolve_timeout_ms = 500 },
      list = { selection = { preselect = true, auto_insert = false } },
      menu = { auto_show = not vim.g.mobile, max_height = vim.g.mobile and 6 or 10,
        draw = { columns = { { 'label', 'label_description', gap = 1 } } },
      },
      documentation = { auto_show = not vim.g.mobile },
    },
    fuzzy = { implementation = 'lua' },
    signature = { enabled = not vim.g.mobile },
  }, config = function(_, opts)
    require('blink.cmp').setup(opts)
    if pcall(require, 'blink.cmp.fuzzy.rust') then
      require('blink.cmp.fuzzy').set_implementation('rust')
    end
  end },
  { 'mason-org/mason.nvim', cmd = { 'Mason', 'MasonInstall', 'MasonUpdate', 'MasonLog', 'MasonUninstall', 'MasonUninstallAll' }, opts = {} },
  { 'WhoIsSethDaniel/mason-tool-installer.nvim',
    cmd = { 'MasonToolsInstall', 'MasonToolsInstallSync', 'MasonToolsUpdate', 'MasonToolsUpdateSync', 'MasonToolsClean' },
    dependencies = { 'mason-org/mason.nvim' },
    config = function()
      local tools = require('toolchain')
      require('mason-tool-installer').setup({
        ensure_installed = tools.packages(), auto_update = false,
        run_on_start = false, integrations = { ['mason-lspconfig'] = false },
      })
    end,
  },
  { 'neovim/nvim-lspconfig', event = { 'BufReadPre', 'BufNewFile' }, dependencies = {
    { 'b0o/SchemaStore.nvim', lazy = true },
  }, config = function()
    require('diagnostics').setup()
    local capabilities = require('completion_capabilities').get()
    -- Avoid macOS recursive file-watcher exhaustion on large workspaces.
    capabilities.workspace.didChangeWatchedFiles = { dynamicRegistration = false }
    vim.lsp.config('*', { capabilities = capabilities })
    -- Neovim 0.11 lacks this handler; current web servers request refreshes.
    if not vim.lsp.handlers['workspace/diagnostic/refresh'] then
      vim.lsp.handlers['workspace/diagnostic/refresh'] = function(_, _, ctx)
        vim.lsp.util._refresh('textDocument/diagnostic', { client_id = ctx.client_id, only_visible = true })
        return vim.NIL
      end
    end
    -- Ruff owns linting/actions/formatting; ty owns navigation and completion.
    vim.api.nvim_create_autocmd('LspAttach', { callback = function(ev)
      local client = vim.lsp.get_client_by_id(ev.data.client_id)
      if client and client.name == 'ruff' then client.server_capabilities.hoverProvider = false end
    end })
    -- A distinct Java workspace for every project, including projects with the same name.
    vim.lsp.config('jdtls', { cmd = function(dispatchers, config)
      local root = config.root_dir or vim.fn.getcwd()
      local workspace = vim.fn.stdpath('cache') .. '/jdtls/' .. vim.fn.sha256(root):sub(1, 16)
      local cmd = { 'jdtls', '-data', workspace }
      -- Prefer Homebrew's current JDK for the server; project JDKs stay independent.
      local candidates = {
        vim.env.JDTLS_JAVA_HOME and (vim.env.JDTLS_JAVA_HOME .. '/bin/java') or '',
        '/opt/homebrew/opt/openjdk/bin/java', '/usr/local/opt/openjdk/bin/java',
      }
      for _, java in ipairs(candidates) do
        if vim.fn.executable(java) == 1 then
          vim.list_extend(cmd, { '--java-executable', java })
          break
        end
      end
      return vim.lsp.rpc.start(cmd, dispatchers, { cwd = root, env = config.cmd_env })
    end })
    vim.lsp.config('ty', {
      settings = { ty = { completions = { autoImport = true } } },
    })
    vim.lsp.config('ts_ls', {
      init_options = {
        hostInfo = 'neovim',
        preferences = {
          includeCompletionsForModuleExports = true,
          includeCompletionsForImportStatements = true,
          includeCompletionsWithInsertText = true,
        },
      },
    })
    -- Lint ordinary TS/JS projects even before an Oxlint config is added.
    vim.lsp.config('oxlint', { root_dir = function(bufnr, on_dir)
      local file = vim.api.nvim_buf_get_name(bufnr)
      on_dir(vim.fs.root(file, { '.oxlintrc.json', '.oxlintrc.jsonc', 'oxlint.config.ts', 'package.json', 'tsconfig.json', '.git' }) or vim.fs.dirname(file))
    end })
    -- Load the schema catalog only when a JSON/YAML server actually starts.
    vim.lsp.config('jsonls', {
      before_init = function(_, config)
        config.settings.json.schemas = require('schemastore').json.schemas()
      end,
      settings = { json = { validate = { enable = true } } },
    })
    vim.lsp.config('yamlls', {
      before_init = function(_, config)
        config.settings.yaml.schemas = require('schemastore').yaml.schemas()
      end,
      settings = { yaml = {
        schemaStore = { enable = false, url = '' },
        validate = true, customTags = { '!reference sequence' },
      } },
    })
    vim.lsp.config('sqls', { root_markers = { '.sqls.yml', 'package.json', 'pyproject.toml', '.git' } })
    vim.lsp.config('lua_ls', { settings = { Lua = {
      runtime = { version = 'LuaJIT' }, diagnostics = { globals = { 'vim' } },
      completion = { autoRequire = true },
      workspace = { checkThirdParty = false }, telemetry = { enable = false },
    } } })
    local tools = require('toolchain')
    vim.lsp.enable(vim.tbl_keys(tools.servers))
    if not vim.g.mobile and vim.env.DOTFILES_BOOTSTRAP ~= '1' then
      local data_dir = vim.fn.stdpath('data') .. '/mason/packages/'
      for _, name in ipairs(tools.packages()) do
        if not vim.uv.fs_stat(data_dir .. name .. '/mason-receipt.json') then
          vim.defer_fn(function()
            require('mason-tool-installer').check_install(false)
          end, 1000)
          break
        end
      end
    end
  end },
  { 'stevearc/conform.nvim', event = 'BufWritePre', cmd = 'ConformInfo', opts = {
    formatters_by_ft = {
      python = { 'ruff_format' }, lua = { 'stylua' },
      javascript = { 'prettier' }, javascriptreact = { 'prettier' },
      typescript = { 'prettier' }, typescriptreact = { 'prettier' },
      html = { 'prettier' }, css = { 'prettier' }, scss = { 'prettier' },
      json = { 'prettier' }, jsonc = { 'prettier' }, yaml = { 'prettier' },
      ['yaml.docker-compose'] = { 'prettier' }, less = { 'prettier' },
      markdown = { 'prettier' }, graphql = { 'prettier' },
      sh = { 'shfmt' }, bash = { 'shfmt' },
      -- SQL dialects differ: use sql-formatter explicitly with project options.
      -- SQL format-on-save is intentionally disabled below.
      sql = { 'sql_formatter' },
    },
    formatters = {
      stylua = { range_args = exclusive_range_args('stylua') },
      ruff_format = { range_args = exclusive_range_args('ruff_format') },
      prettier = { range_args = exclusive_range_args('prettier', 'utf-16') },
    },
    format_on_save = function(buf)
      if vim.g.disable_autoformat or vim.b[buf].disable_autoformat or vim.bo[buf].filetype == 'sql' then return end
      return { timeout_ms = 3000, lsp_format = 'fallback' }
    end,
  } },
  { 'nvim-treesitter/nvim-treesitter', branch = 'master', event = { 'BufReadPost', 'BufNewFile' },
    cmd = { 'TSInstall', 'TSInstallSync', 'TSUpdate', 'TSUpdateSync' }, build = ':TSUpdate', config = function()
    local parsers = require('toolchain').parsers
    local parser_dir = vim.fn.stdpath('data') .. '/lazy/nvim-treesitter/parser/'
    local missing_parsers = false
    for _, lang in ipairs(parsers) do
      if not vim.uv.fs_stat(parser_dir .. lang .. '.so') and not vim.treesitter.language.add(lang) then
        missing_parsers = true
        break
      end
    end
    require('nvim-treesitter.configs').setup({
      ensure_installed = missing_parsers and parsers or {},
      highlight = { enable = true },
      incremental_selection = { enable = true, keymaps = { init_selection = '<C-Space>', node_incremental = '<C-Space>', node_decremental = '<BS>' } },
    })
  end },
  { 'nvim-treesitter/nvim-treesitter-context', cond = not vim.g.mobile, event = 'VeryLazy',
    opts = { max_lines = 3, multiline_threshold = 1, trim_scope = 'outer' },
  },
}
