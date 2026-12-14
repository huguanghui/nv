local map = vim.keymap.set

-- escape：jk 退出插入模式并保存
map("i", "jk", "<ESC>:w<CR>", { silent = true })

-- buffers
map("n", "X", function()
  Snacks.bufdelete()
end, { desc = "Delete Buffer" })
map("n", "L", "<cmd>BufferLineCycleNext<CR>", { silent = true, desc = "Next buffer" })
map("n", "H", "<cmd>BufferLineCyclePrev<CR>", { silent = true, desc = "Prev buffer" })
map("n", "gl", vim.diagnostic.open_float, { desc = "Line diagnostics" })
map("n", ";p", '"0p', { silent = true, desc = "Paste from yank register" })
map("n", ";c", '"_c', { silent = true, desc = "Change to blackhole register" })
map("n", ";d", '"_d', { silent = true, desc = "Delete to blackhole register" })

-- 浮动终端：统一窗口参数（cmd/cwd 相同即为同一个终端实例）
local function float_terminal_opts(cwd)
  return {
    cwd = cwd,
    win = {
      style = "float",
      width = 0.85,
      height = 0.85,
      border = "rounded",
    },
  }
end

-- 在终端 buffer 里 LazyVim.root() 检测不到项目根（退化成 cwd），会导致每次都新建终端实例，
-- 这里记住最近一次在普通 buffer 中检测到的根目录，保证 <leader>ft 与 <C-/> 操作同一个终端
local cached_root = nil
local function terminal_root()
  if vim.bo.filetype ~= "snacks_terminal" then
    cached_root = LazyVim.root()
  end
  return cached_root or LazyVim.root()
end

-- 浮动终端：项目根目录（覆盖 LazyVim 默认的底部终端 <leader>ft）
map("n", "<leader>ft", function()
  Snacks.terminal(vim.o.shell, float_terminal_opts(terminal_root()))
end, { desc = "Floating Terminal (Root)" })

-- 浮动终端：当前工作目录（覆盖 LazyVim 默认的底部终端 <leader>fT）
map("n", "<leader>fT", function()
  Snacks.terminal(vim.o.shell, float_terminal_opts(vim.fn.getcwd()))
end, { desc = "Floating Terminal (CWD)" })

-- <C-/>：显示/隐藏浮动终端（项目根目录，与 <leader>ft 同一实例）
-- 焦点在终端内则隐藏，否则显示并聚焦；隐藏后 shell 进程仍存活
map({ "n", "t" }, "<c-/>", function()
  Snacks.terminal.focus(vim.o.shell, float_terminal_opts(terminal_root()))
end, { desc = "Toggle Floating Terminal (Root)" })

-- <C-_>：<C-/> 的同义键（终端内由 snacks 自行绑定为 hide）
map({ "n", "t" }, "<c-_>", function()
  Snacks.terminal.focus(vim.o.shell, float_terminal_opts(terminal_root()))
end, { desc = "which_key_ignore" })

-- 可视模式复制文件范围引用 (@path:start-end)
-- 用于粘贴到 Claude Code 等 AI 工具中引用代码块
map("v", "<leader>mc", function()
  local path = vim.fn.expand("%")
  if path == "" then
    vim.notify("没有文件名", vim.log.levels.WARN)
    return
  end
  -- 使用 line("v")/line(".") 获取当前可视选择范围
  -- ('< 和 '> 在 visual 回调中还未更新)
  local v_start = vim.fn.line("v")
  local v_end = vim.fn.line(".")
  local start_line, end_line = math.min(v_start, v_end), math.max(v_start, v_end)

  -- 转换为 git 仓库相对路径（复用 utils，含 cwd 回退逻辑）
  local utils = require("config.utils")
  path = utils.get_git_rel_path(vim.fn.expand("%:p")) or path

  local range_str = "@" .. path .. ":" .. start_line .. "-" .. end_line
  vim.fn.setreg("+", range_str)
  vim.notify("已复制: " .. range_str, vim.log.levels.INFO)
end, { desc = "Copy range ref" })

-- 普通模式复制文件路径引用 (@path)
-- 用于粘贴到 Claude Code 等 AI 工具中引用整个文件
map("n", "<leader>mp", function()
  local utils = require("config.utils")
  local full_path, is_dir = utils.get_context_path()
  if not full_path then
    vim.notify("没有文件名", vim.log.levels.WARN)
    return
  end
  local path = utils.get_git_rel_path(full_path) or full_path
  -- 目录节点补尾斜杠，与 neo-tree 内置 P 映射行为一致
  if is_dir and not path:match("/$") then
    path = path .. "/"
  end
  local ref = "@" .. path
  vim.fn.setreg("+", ref)
  vim.notify("已复制: " .. ref, vim.log.levels.INFO)
end, { desc = "Copy file path ref" })

require("which-key").add({
  mode = { "n", "v" },
  -- 为当前没有图标的分组/映射补上 Nerd Fonts v3 码点图标
  -- cod-tools U+EB6D：Misc 分组
  { "<leader>m", group = "Misc", icon = "\238\173\173 " },
  -- fa-language U+F1AB：翻译（i18n）
  { "<leader>i", group = "i18n", icon = "\239\134\171 " },
  -- cod-build U+EC5A：CMake 构建
  { "<leader>C", group = "CMake", icon = "\238\177\154 " },
  -- 顶层映射：Keywordprg（LazyVim 的 <leader>K），cod-book U+EAA4
  { "<leader>K", icon = "\238\170\164 " },
})
