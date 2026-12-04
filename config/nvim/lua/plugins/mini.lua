vim.pack.add({
  { src = "https://github.com/echasnovski/mini.surround" },
  { src = "https://github.com/echasnovski/mini.icons" },
  { src = "https://github.com/echasnovski/mini.align" },
  { src = "https://github.com/echasnovski/mini.statusline" },
})

require("mini.surround").setup()
require("mini.icons").setup()
require("mini.align").setup()

-- statusline
local MiniStatusline = require("mini.statusline")

-- Progressively shortens the path so it fits into max_len, keeping it as
-- long as possible: directories are replaced (from the front, left to right)
-- by their first letter (plus "." if hidden) only as long as the path is
-- still too long. The filename is always kept in full.
-- Example: ~/.config/nvim/lua/plugins/mini.lua (35 chars)
--   max_len 45 -> unchanged
--   max_len 30 -> ~/.c/nvim/lua/plugins/mini.lua
--   max_len 25 -> ~/.c/n/l/plugins/mini.lua
--   max_len 20 -> ~/.c/n/l/p/mini.lua
local function shorten_path(path, max_len)
  max_len = max_len or 40
  if #path <= max_len then
    return path
  end

  local leading_slash = path:sub(1, 1) == "/" and "/" or ""

  local parts = {}
  for segment in path:gmatch("[^/\\]+") do
    table.insert(parts, segment)
  end

  if #parts == 0 then
    return path
  end

  local function abbrev(p)
    if p:sub(1, 1) == "." and #p > 1 then
      return "." .. p:sub(2, 2)
    end
    return p:sub(1, 1)
  end

  local needed = #path - max_len -- characters that still have to be freed
  local saved = 0

  local result = {}
  for i, part in ipairs(parts) do
    local is_filename = i == #parts
    local a = abbrev(part)
    if not is_filename and #a < #part and saved < needed then
      table.insert(result, a)
      saved = saved + (#part - #a)
    else
      table.insert(result, part)
    end
  end

  return leading_slash .. table.concat(result, "/")
end

-- Buffer path for the statusline: relative to the current working directory
-- when possible (e.g. "lua/plugins/mini.lua"), ~ / absolute as fallback,
-- then shortened to fit max_len. Empty string for nameless buffers.
local function display_path(bufname, max_len)
  if bufname == '' then
    return ''
  end
  local cwd = vim.fn.fnamemodify(vim.fn.getcwd(), ':p'):gsub('/+$', '') -- dir: no trailing slash
  local abs = vim.fn.fnamemodify(bufname, ':p')
  local display
  if abs:sub(1, #cwd + 1) == cwd .. '/' then
    display = vim.fn.fnamemodify(bufname, ':.')
  else
    display = vim.fn.fnamemodify(bufname, ':~')
  end
  return shorten_path(display, max_len)
end

local statusline = function()
  local mode, mode_hl = MiniStatusline.section_mode({ trunc_width = 75 })
  -- window < 80 cols => section_git returns '' (git disappears entirely)
  local git           = MiniStatusline.section_git({ trunc_width = 75 })
  local diff          = MiniStatusline.section_diff({ trunc_width = 75 })
  local fileinfo      = MiniStatusline.section_fileinfo({ trunc_width = 100 })
  -- local location      = MiniStatusline.section_location({ trunc_width = 1000 })
  local location      = '%l│%2v (%P)'

  local tab_icon = "󰌒 "
  local width = vim.bo.tabstop
  if vim.bo.expandtab then
    tab_icon = "󱁐 "
    width = vim.bo.shiftwidth
  end
  local indent = tab_icon .. width

  -- Same width heuristic as all other sections (is_truncated): the filename
  -- budget shrinks in discrete steps as the window gets narrower, and
  -- shorten_path then trims only as many leading segments as needed.
  -- First threshold kept in sync with section_git's trunc_width.
  local MAX_LEN_STEPS = { { 120, 35 }, { 100, 28 }, { 80, 22 }, { 60, 16 } }
  local max_len = 60 -- default: full path fits
  for _, step in ipairs(MAX_LEN_STEPS) do
    if MiniStatusline.is_truncated(step[1]) then
      max_len = step[2]
    end
  end

  local filename = display_path(vim.api.nvim_buf_get_name(0), max_len)

  return MiniStatusline.combine_groups({
    { hl = mode_hl,                 strings = { mode } },
    { hl = 'MiniStatuslineDevinfo', strings = { git, diff } },
    '%<', -- Mark general truncate point
    { hl = 'MiniStatuslineFilename', strings = { filename } },
    '%=', -- End left alignment
    { hl = 'MiniStatuslineFileinfo', strings = { indent } },
    { hl = 'MiniStatuslineFileinfo', strings = { fileinfo } },
    { hl = 'MiniStatuslineFileinfo', strings = { location } },
  })
end

MiniStatusline.setup({
  content = {
    active = statusline,
    inactive = function()
      -- Same workdir-relative path, right aligned (mini.statusline default
      -- layout); no shortening steps, a generous budget is enough.
      return '%#MiniStatuslineInactive#' .. display_path(vim.api.nvim_buf_get_name(0), 60) .. '%='
    end,
  },
  use_icons = true
})
