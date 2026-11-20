-- 文件类型专用配置

-- Ruby 使用社区惯例的 2 空格缩进；indentexpr 由 Neovim 原生 Ruby indent 提供。
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("RubyIndent", { clear = true }),
  pattern = "ruby",
  callback = function(args)
    vim.bo[args.buf].expandtab = true
    vim.bo[args.buf].tabstop = 2
    vim.bo[args.buf].shiftwidth = 2
    vim.bo[args.buf].softtabstop = 2
  end,
})

-- Go 没有 goimports 二进制时，用 gopls 的 source.organizeImports 代码动作
-- 补上「自动增删 import」：gopls 的 documentFormatting 只做排版，不碰 import。
local function go_organize_imports(bufnr)
  if #vim.lsp.get_clients({ bufnr = bufnr, name = "gopls" }) == 0 then
    return
  end

  local params = {
    textDocument = vim.lsp.util.make_text_document_params(bufnr),
    range = {
      start = { line = 0, character = 0 },
      ["end"] = { line = vim.api.nvim_buf_line_count(bufnr) - 1, character = 0 },
    },
    context = { only = { "source.organizeImports" }, diagnostics = {} },
  }

  local responses = vim.lsp.buf_request_sync(bufnr, "textDocument/codeAction", params, 1500) or {}
  for _, response in pairs(responses) do
    for _, action in ipairs(response.result or {}) do
      if action.edit then
        vim.lsp.util.apply_workspace_edit(action.edit, "utf-8")
      end
      if action.command then
        vim.lsp.buf.execute_command(action.command)
      end
    end
  end
end

-- Go 按 gofmt 惯例使用硬 Tab：expandtab 打开时手敲缩进会写空格，
-- 保存/格式化后整块 diff 变脏，所以单独覆盖为 noexpandtab。
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("GoIndent", { clear = true }),
  pattern = "go",
  callback = function(args)
    vim.bo[args.buf].expandtab = false
    vim.bo[args.buf].tabstop = 4
    vim.bo[args.buf].shiftwidth = 4
    vim.bo[args.buf].softtabstop = 0

    vim.keymap.set("n", "<leader>Fi", function()
      go_organize_imports(args.buf)
    end, { buffer = args.buf, desc = "Organize Imports (gopls)" })

    -- gopls 的 hints 设置包含 parameterNames，会给每个实参标上形参名；
    -- 内置函数/可变参数会显示成 `fmt.Println(a...: "x")` 这种噪音，
    -- 所以默认不开，需要时自己用 <leader>Fh 开关（只影响当前 buffer）。
    vim.keymap.set("n", "<leader>Fh", function()
      local enabled = vim.lsp.inlay_hint.is_enabled({ bufnr = args.buf })
      vim.lsp.inlay_hint.enable(not enabled, { bufnr = args.buf })
      vim.notify("Inlay hints " .. (enabled and "off" or "on"))
    end, { buffer = args.buf, desc = "Toggle Inlay Hints" })
  end,
})

-- 模板引擎由项目 .envrc 的 NVIM_TEMPLATE_ENGINE 决定（direnv 导出的环境变量被 nvim 继承）：
--   django → htmldjango   friendly-snippets 的 html + djangohtml 片段，djlint --profile=django
--   jinja2 → jinja.html  复合 filetype：只挂 friendly-snippets 的 html 片段，djlint --profile=jinja
-- 未设置或值不识别时默认 jinja2。
-- 两种都用 html parser：htmldjango parser 在混合 HTML/Jinja2 时高亮不稳定。
local template_engines = {
  django = "htmldjango",
  jinja2 = "jinja.html",
  jinja = "jinja.html",
}
local default_engine = "jinja2"

vim.treesitter.language.register("html", "htmldjango")
vim.treesitter.language.register("html", "jinja.html")

-- 纯 Jinja2 扩展名的文件固定按 Jinja2 处理
vim.filetype.add({
  extension = {
    jinja = "jinja.html",
    jinja2 = "jinja.html",
    j2 = "jinja.html",
  },
})

-- 前 50 行里是否有模板语法（避免大文件全量读取）
local function has_template_syntax(bufnr)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 50, false)
  local content = table.concat(lines, "\n")
  return content:match("{{") or content:match("{%%") or content:match("{#")
end

-- 项目里声明的模板引擎：优先读项目根的 .envrc，其次看已注入的环境变量。
-- direnv.vim 在 VimEnter 后才异步 export 环境变量，BufRead 时 vim.env 里往往
-- 还没有 NVIM_TEMPLATE_ENGINE，所以不能只依赖环境变量。
local function project_engine(path)
  local envrc = vim.fs.find(".envrc", { path = vim.fs.dirname(path), upward = true })[1]
  if envrc then
    for _, line in ipairs(vim.fn.readfile(envrc, "", 200)) do
      local value = line:match("^%s*export%s+NVIM_TEMPLATE_ENGINE=([%w_]+)")
        or line:match("^%s*NVIM_TEMPLATE_ENGINE=([%w_]+)")
      if value then
        return value:lower(), envrc
      end
    end
  end

  local from_env = (vim.env.NVIM_TEMPLATE_ENGINE or ""):lower()
  if from_env ~= "" then
    return from_env, nil
  end

  return nil, nil
end

-- 返回模板文件的 filetype；nil 表示保持默认 html
local function template_filetype(bufnr)
  local path = vim.api.nvim_buf_get_name(bufnr)
  if path == "" or not path:lower():match("%.html$") then
    return nil
  end

  if not (path:match("/templates/") or has_template_syntax(bufnr)) then
    return nil
  end

  local engine = project_engine(path)
  local ft = engine and template_engines[engine]

  if not ft then
    if engine then
      vim.notify_once(
        string.format(
          "NVIM_TEMPLATE_ENGINE=%q 不识别（可用：django / jinja2），已按 %s 处理",
          engine,
          default_engine
        ),
        vim.log.levels.WARN
      )
    end
    ft = template_engines[default_engine]
  end

  return ft
end

local function apply_template_filetype(bufnr)
  local ft = template_filetype(bufnr)
  if ft and vim.bo[bufnr].filetype ~= ft then
    vim.bo[bufnr].filetype = ft
  end
end

vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  pattern = "*.html",
  callback = function(args)
    apply_template_filetype(args.buf)
  end,
})

-- direnv.vim 注入环境变量之后重新校正一次，改 .envrc 后 :DirenvExport 也能生效
vim.api.nvim_create_autocmd("User", {
  pattern = "DirenvLoaded",
  callback = function()
    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(bufnr) then
        apply_template_filetype(bufnr)
      end
    end
  end,
})

-- HTML/Jinja 模板使用与 djLint 格式化器一致的 2 空格缩进
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "html", "jinja", "jinja.html", "htmldjango" },
  callback = function(args)
    vim.bo[args.buf].expandtab = true
    vim.bo[args.buf].tabstop = 2
    vim.bo[args.buf].shiftwidth = 2
    vim.bo[args.buf].softtabstop = 2
  end,
})

-- 模板文件类型配置（Django 与 Jinja2 的 {# #} 注释语法相同）
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "htmldjango", "jinja.html" },
  callback = function(args)
    -- 设置注释格式（用于 gcc 等注释命令）
    vim.bo.commentstring = "{# %s #}"
    -- 禁用彩虹括号（html parser 在遇到模板语法时会打断，导致括号匹配混乱）
    vim.b[args.buf].rainbow_delimiters = { enabled = false }
  end,
})

-- Jinja2 模板键映射：在 {|} 中输入 % 或 # 时自动补全
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "html", "jinja", "jinja.html", "htmldjango" },
  callback = function()
    -- 处理 % 键：{|} -> {% | %}
    vim.keymap.set("i", "%", function()
      local col = vim.api.nvim_win_get_cursor(0)[2]
      local line = vim.api.nvim_get_current_line()
      local prev_char = line:sub(col, col)
      local next_char = line:sub(col + 1, col + 1)

      if prev_char == "{" and next_char == "}" then
        -- 插入 "% " 删除 "}" 插入 " %}" 然后光标左移3次到中间
        vim.api.nvim_feedkeys(
          vim.api.nvim_replace_termcodes("% <Del> %}<Left><Left><Left>", true, false, true),
          "n",
          false
        )
        return ""
      end
      return "%"
    end, { buffer = true, expr = true })

    -- 处理 # 键：{|} -> {# | #}
    vim.keymap.set("i", "#", function()
      local col = vim.api.nvim_win_get_cursor(0)[2]
      local line = vim.api.nvim_get_current_line()
      local prev_char = line:sub(col, col)
      local next_char = line:sub(col + 1, col + 1)

      if prev_char == "{" and next_char == "}" then
        vim.api.nvim_feedkeys(
          vim.api.nvim_replace_termcodes("# <Del> #}<Left><Left><Left>", true, false, true),
          "n",
          false
        )
        return ""
      end
      return "#"
    end, { buffer = true, expr = true })
  end,
})

-- Markdown 长文跳到末尾后居中显示，避免光标贴在状态栏上方。
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(args)
    vim.keymap.set("n", "G", "Gzz", {
      buffer = args.buf,
      silent = true,
      desc = "Go to end and center",
    })
  end,
})
