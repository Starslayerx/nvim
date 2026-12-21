return {
  -- Sync direnv project environments into Neovim
  {
    "direnv/direnv.vim",
    event = { "BufReadPre", "BufNewFile" },
  },

  -- Git hunk workflow
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "" },
        topdelete = { text = "" },
        changedelete = { text = "▎" },
        untracked = { text = "▎" },
      },
      signcolumn = true,
      numhl = false,
      linehl = false,
      word_diff = false,
      current_line_blame = false,
      current_line_blame_opts = {
        delay = 300,
      },
      preview_config = {
        border = "rounded",
      },
      watch_gitdir = {
        follow_files = true,
      },
      on_attach = function(bufnr)
        local gitsigns = require("gitsigns")

        local function map(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
        end

        map("n", "<leader>gj", function()
          if vim.wo.diff then
            vim.cmd.normal({ "]c", bang = true })
            return
          end
          vim.schedule(gitsigns.next_hunk)
        end, "Next Hunk")

        map("n", "<leader>gk", function()
          if vim.wo.diff then
            vim.cmd.normal({ "[c", bang = true })
            return
          end
          vim.schedule(gitsigns.prev_hunk)
        end, "Prev Hunk")

        map("n", "<leader>gs", gitsigns.stage_hunk, "Stage Hunk")
        map("n", "<leader>gr", gitsigns.reset_hunk, "Reset Hunk")
        map("v", "<leader>gs", function()
          gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end, "Stage Hunk")
        map("v", "<leader>gr", function()
          gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
        end, "Reset Hunk")
        map("n", "<leader>gS", gitsigns.stage_buffer, "Stage Buffer")
        map("n", "<leader>gR", gitsigns.reset_buffer, "Reset Buffer")
        map("n", "<leader>gp", gitsigns.preview_hunk, "Preview Hunk")
        map("n", "<leader>gi", gitsigns.preview_hunk_inline, "Preview Hunk Inline")
        map("n", "<leader>gb", function()
          gitsigns.blame_line({ full = true })
        end, "Blame Line")
        map("n", "<leader>gd", gitsigns.diffthis, "Diff This")
        map("n", "<leader>gD", function()
          gitsigns.diffthis("~")
        end, "Diff This ~")
        map("n", "<leader>gq", gitsigns.setqflist, "Hunks To Quickfix")
        map("n", "<leader>gl", gitsigns.toggle_current_line_blame, "Toggle Line Blame")
        map("n", "<leader>gw", gitsigns.toggle_word_diff, "Toggle Word Diff")
        map({ "o", "x" }, "ih", gitsigns.select_hunk, "Select Hunk")
      end,
    },
  },

  -- Current word/reference highlighting
  {
    "RRethy/vim-illuminate",
    event = { "BufReadPost", "BufNewFile" },
    config = function()
      if vim.str_byteindx == nil and vim.str_byteindex ~= nil then
        vim.str_byteindx = function(str, encoding, index, strict_indexing)
          return vim.str_byteindex(str, encoding, index, strict_indexing)
        end
      end

      local function set_illuminate_highlights()
        vim.api.nvim_set_hl(0, "IlluminatedWordText", { bg = "#5b6372" })
        vim.api.nvim_set_hl(0, "IlluminatedWordRead", { bg = "#555d6b" })
        vim.api.nvim_set_hl(0, "IlluminatedWordWrite", { bg = "#66707f" })
      end

      set_illuminate_highlights()

      vim.api.nvim_create_autocmd("ColorScheme", {
        group = vim.api.nvim_create_augroup("IlluminateHighlights", { clear = true }),
        callback = set_illuminate_highlights,
      })

      require("illuminate").configure({
        providers = { "lsp", "treesitter", "regex" },
        delay = 120,
        under_cursor = true,
        min_count_to_highlight = 2,
        large_file_cutoff = 5000,
        disable_keymaps = true,
        modes_denylist = { "i" },
        filetypes_denylist = {
          "alpha",
          "checkhealth",
          "dap-repl",
          "dap-view",
          "dap-view-term",
          "fugitive",
          "help",
          "lazy",
          "mason",
          "neo-tree",
          "noice",
          "notify",
          "qf",
          "TelescopePrompt",
          "trouble",
        },
      })

      vim.keymap.set("n", "]r", function()
        require("illuminate").goto_next_reference(false)
      end, { silent = true, nowait = true, desc = "Next Reference" })

      vim.keymap.set("n", "[r", function()
        require("illuminate").goto_prev_reference(false)
      end, { silent = true, nowait = true, desc = "Prev Reference" })

      vim.keymap.set("n", "<leader>ch", function()
        local bufnr = vim.api.nvim_get_current_buf()
        local paused = vim.b[bufnr].illuminate_paused == true
        require("illuminate").toggle_buf()
        vim.b[bufnr].illuminate_paused = not paused
      end, { silent = true, desc = "Toggle References" })
    end,
  },

  -- Wildfire: 空格选择内容
  {
    "Starslayerx/wildfire.nvim",
    event = "VeryLazy",
    branch = "main",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    opts = {
      surrounds = {
        { "(", ")" },
        { "{", "}" },
        { "<", ">" },
        { "[", "]" },
        { '"', '"' },
        { "'", "'" },
        { "`", "`" },
      },
      keymaps = {
        init_selection = "<CR>", -- 回车开始/扩展选择
        node_incremental = "<CR>", -- 持续回车继续扩展
        node_decremental = "<BS>", -- 退格缩小选择
      },
      filetype_exclude = { "qf" }, -- 禁用的文件类型
    },
  },

  -- 快捷操作：选择后用符号包围
  {
    "kylechui/nvim-surround",
    version = "^3.0.0", -- Use for stability; omit to use `main` branch for the latest features
    event = "VeryLazy",
    config = function()
      require("nvim-surround").setup({
        -- Configuration here, or leave empty to use defaults
      })
    end,
  },

  -- Treesitter-aware split/join for function args, lists, dicts, etc.
  {
    "Wansmer/treesj",
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    keys = {
      {
        "<leader>j",
        "<cmd>TSJToggle<CR>",
        mode = "n",
        desc = "Split/Join Node",
      },
    },
    opts = {
      use_default_keymaps = false,
      max_join_length = 120,
      langs = {
        python = {
          argument_list = {
            split = {
              last_separator = true,
            },
          },
        },
      },
    },
  },

  -- Test runner
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      "nvim-neotest/nvim-nio",
      "antoinemadec/FixCursorHold.nvim",
      "nvim-neotest/neotest-python",
      "nvim-neotest/neotest-go",
      "marilari88/neotest-vitest",
      "mfussenegger/nvim-dap",
    },
    keys = {
      {
        "<leader>tn",
        function()
          require("neotest").run.run()
        end,
        desc = "Run Nearest",
      },
      {
        "<leader>tf",
        function()
          require("neotest").run.run(vim.fn.expand("%"))
        end,
        desc = "Run File",
      },
      {
        "<leader>ta",
        function()
          require("neotest").run.run(vim.uv.cwd())
        end,
        desc = "Run Project",
      },
      {
        "<leader>td",
        function()
          require("lazy").load({ plugins = { "nvim-dap-view" } })
          require("neotest").run.run({ strategy = "dap" })
        end,
        desc = "Debug Nearest",
      },
      {
        "<leader>ts",
        function()
          require("neotest").summary.toggle()
        end,
        desc = "Toggle Summary",
      },
      {
        "<leader>to",
        function()
          require("neotest").output.open({ enter = true, auto_close = true })
        end,
        desc = "Show Output",
      },
      {
        "<leader>tO",
        function()
          require("neotest").output_panel.toggle()
        end,
        desc = "Toggle Output Panel",
      },
      {
        "<leader>tw",
        function()
          require("neotest").watch.toggle(vim.fn.expand("%"))
        end,
        desc = "Watch File",
      },
      {
        "<leader>tS",
        function()
          require("neotest").run.stop()
        end,
        desc = "Stop",
      },
    },
    config = function()
      require("neotest").setup({
        adapters = {
          require("neotest-python")({
            dap = {
              justMyCode = false,
            },
            runner = "pytest",
          }),
          require("neotest-go")({
            experimental = {
              test_table = true,
            },
          }),
          require("neotest-vitest")({
            filter_dir = function(name)
              return name ~= "node_modules"
            end,
          }),
        },
        discovery = {
          enabled = true,
        },
        diagnostic = {
          enabled = true,
        },
        floating = {
          border = "rounded",
          max_height = 0.8,
          max_width = 0.8,
        },
        output = {
          enabled = true,
          open_on_run = false,
        },
        output_panel = {
          enabled = true,
          open = "botright split | resize 12",
        },
        quickfix = {
          enabled = false,
        },
        summary = {
          animated = false,
          mappings = {
            attach = "a",
            clear_marked = "M",
            clear_target = "T",
            debug = "d",
            debug_marked = "D",
            expand = { "<CR>", "<2-LeftMouse>" },
            expand_all = "e",
            jumpto = "i",
            mark = "m",
            next_failed = "J",
            output = "o",
            prev_failed = "K",
            run = "r",
            run_marked = "R",
            short = "O",
            stop = "u",
            target = "t",
            watch = "w",
          },
        },
        status = {
          enabled = true,
          signs = true,
          virtual_text = false,
        },
      })
    end,
  },

  -- Formatter 代码格式化
  {
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = { "ConformInfo" },
    keys = {
      {
        "<leader>F",
        function()
          require("conform").format({ async = true })
        end,
        mode = "n",
        desc = "Format buffer",
      },
      {
        "<leader>F",
        function()
          local start_pos = vim.fn.getpos("'<")
          local end_pos = vim.fn.getpos("'>")

          require("conform").format({
            async = true,
            range = {
              start = { start_pos[2], start_pos[3] - 1 },
              ["end"] = { end_pos[2], end_pos[3] - 1 },
            },
          })
        end,
        mode = "x",
        desc = "Format selection",
      },
    },
    opts = {
      format_on_save = function(bufnr)
        -- Keep save-time formatting limited to Markdown. All other filetypes
        -- are formatted explicitly with <leader>F.
        if vim.bo[bufnr].filetype ~= "markdown" then
          return nil
        end
        return { timeout_ms = 2000, lsp_format = "fallback" }
      end,
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        python = { "ruff_fix", "ruff_format" },
        ruby = { "rubocop" },
        javascript = { "prettier", stop_after_first = true },
        typescript = { "prettier", stop_after_first = true },
        javascriptreact = { "prettier", stop_after_first = true },
        typescriptreact = { "prettier", stop_after_first = true },
        html = { "djlint" },
        jinja = { "djlint" },
        htmldjango = { "djlint" },
        ["jinja.html"] = { "djlint" },
        css = { "prettier", stop_after_first = true },
        scss = { "prettier", stop_after_first = true },
        json = { "prettier", stop_after_first = true },
        markdown = { "prettier", stop_after_first = true },
        yaml = { "yamlfmt" },
        lua = { "stylua" },
        -- go 故意不在这里列出：留给 conform 的 lsp_format = "fallback"
        -- 走 gopls 的 documentFormatting，这样能用上 gopls 的 gofumpt
        -- 设置（纯 gofmt 会绕过它）。
        sh = { "shfmt" },
        dockerfile = { "dprint" },
        sql = { "sql_formatter" },
        toml = { "taplo" },
      },
      default_format_opts = {
        lsp_format = "fallback",
      },
      formatters = {
        ["clang-format"] = {
          prepend_args = {
            "--style={IndentWidth: 4, TabWidth: 4, UseTab: Never, AllowShortFunctionsOnASingleLine: Inline}",
          },
        },
        djlint = {
          prepend_args = function(_, ctx)
            -- Django 项目用 django profile，Jinja2 项目用 jinja profile；
            -- 普通 HTML 不传 profile，交给 djlint 自己根据项目配置判定。
            local profile = ({ htmldjango = "django", ["jinja.html"] = "jinja" })[ctx.buf and vim.bo[ctx.buf].filetype]
            local args = { "--indent=2" }
            if profile then
              table.insert(args, 1, "--profile=" .. profile)
            end
            return args
          end,
        },
        prettier = {
          -- Markdown 里只排版正文，代码块保持原样：prettier 默认会用内嵌语言
          -- （js/ts/css/json/html 等）重新格式化 fence 中的代码。
          prepend_args = function(_, ctx)
            local ft = ctx.buf and vim.bo[ctx.buf].filetype
            if ft == "markdown" or ft == "markdown.mdx" then
              return { "--embedded-language-formatting=off" }
            end
            return {}
          end,
        },
        ruff_fix = {
          append_args = {
            "--ignore",
            "F401", -- unused import
          },
        },
        shfmt = {
          append_args = { "-i", "2" },
        },
        stylua = {
          append_args = { "--indent-width", "2", "--indent-type", "Spaces" },
        },
        sql_formatter = {
          command = "sql-formatter",
          args = { "--language", "sql" }, -- 使用通用 SQL,最宽松的语法支持
        },
      },
    },
  },

  -- python pep8 风格缩进
  {
    "Vimjas/vim-python-pep8-indent",
    ft = "python",
    enabled = true,
  },

  -- 在左侧 signcolumn 显示 Vim 标记（m<字母> 设置）
  {
    "chentoast/marks.nvim",
    event = "BufReadPost",
    opts = {
      -- 保留原生 m / ' / ` 键位，只负责在左侧显示标记
      default_mappings = false,
    },
  },
}
