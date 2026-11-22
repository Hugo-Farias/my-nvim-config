local M = {}

-- function M.set_colorscheme(color) ---@param color string
--   if not color then
--     return nil
--   end
--
--   vim.cmd.colorscheme(color)
--   -- vim.o.background = "dark"
--
--   -- vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
--   -- vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none" })
--   -- vim.api.nvim_set_hl(0, "RainbowDelimiterGreen", { fg = "#00b3b3" }) -- teal
--   -- vim.api.nvim_set_hl(0, "RainbowDelimiterViolet", { fg = "#91e18a" }) -- pink
--
--   vim.api.nvim_set_hl(0, "LineNr", { fg = "#E6E6E6" })
--   vim.api.nvim_set_hl(0, "LineNrAbove", { fg = "#666666" })
--   vim.api.nvim_set_hl(0, "LineNrBelow", { fg = "#666666" })
-- end

function M.close_all_splits()
  -- vim.api.nvim_feedkeys("q", "n", false)
  vim.api.nvim_feedkeys("", "n", false)
  vim.cmd("wincmd h")
  vim.cmd("wincmd k")
  vim.cmd("wincmd o")
  vim.cmd("silent! close")
  vim.api.nvim_feedkeys("zH", "n", false)
end

-- Change location to git root if found, otherwise to file's location
function M.smart_change_dir()
  local file = vim.api.nvim_buf_get_name(0)
  if vim.fn.filereadable(file) ~= 1 then
    return
  end

  local dir = vim.fn.fnamemodify(file, ":h")
  local git_root = nil

  while dir ~= "" and dir ~= "/" do
    if vim.fn.isdirectory(dir .. "/.git") == 1 then
      git_root = dir
      break
    end

    -- Go one level up
    local parent = vim.fn.fnamemodify(dir, ":h")
    if parent == dir then
      break
    end
    dir = parent
  end

  if git_root then
    vim.cmd.lcd(git_root)
  else
    -- fallback to file's directory
    vim.cmd.lcd(vim.fn.fnamemodify(file, ":h"))
  end
end

-- Get the session's directory path
function M.session_name(path)
  local session_dir = vim.fn.stdpath("data") .. "\\sessions\\"
  -- local session_name = path:gsub("[:/\\]", "%%") .. ".vim"
  local session_name = path:gsub("/", "\\") .. ".vim"
  return session_dir .. session_name
end

function M.set_is_project()
  -- If git folder is found recursevely set isProject variable to true
  local cwd = vim.fn.getcwd()
  local git_dir = cwd .. "/.git"

  if vim.loop.fs_stat(git_dir) then
    IsProject = true
  end

  return cwd
end

-- Save session in nvim-data/session with name based on the current working directory
function M.smart_save_session()
  if not IsProject then
    return
  end

  local session_name = M.session_name(vim.fs.basename(vim.uv.cwd()))

  vim.cmd("mksession! " .. vim.fn.fnameescape(session_name))
end

-- Command to diff current buffer with saved file on disk
function M.diff_saved()
  local file = vim.fn.expand("%:p")
  local type = vim.bo.filetype
  local diff = vim.wo.diff

  if diff then
    vim.cmd("wincmd o")
    return
  end

  vim.cmd("vert new")
  vim.cmd("read " .. file)
  vim.cmd("0d_") -- Removed empty first line

  vim.cmd("setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile")
  vim.cmd("setlocal readonly nomodifiable")
  vim.cmd("set filetype=" .. type)
  vim.cmd("diffthis")

  vim.cmd("wincmd p")
  vim.cmd("diffthis")
  vim.cmd("wincmd H")
  -- vim.cmd("wincmd |")
end

function M.load_session(item)
  local ok = pcall(function()
    vim.cmd("source " .. vim.fn.fnameescape(item._path))
  end)

  if not ok then
    -- vim.notify(err, vim.log.levels.ERROR)

    vim.ui.select({ "Delete session", "Keep session" }, {
      prompt = "Failed to load session. Delete it?",
    }, function(choice)
      if choice == "Delete session" then
        vim.fn.delete(item._path)
        vim.notify("Session deleted: " .. item.file)
      end
    end)

    return
  end

  IsProject = true
  -- M.smart_change_dir()
  vim.defer_fn(function()
    vim.cmd.e({ bang = true })
  end, 300)
end

function M.load_previous_session()
  local session_dir = vim.fn.stdpath("data") .. "/sessions/"
  local files = vim.fn.glob(session_dir .. "*.vim", false, true)
  if #files == 0 then
    return
  end
  table.sort(files, function(a, b)
    return vim.loop.fs_stat(a).mtime.sec > vim.loop.fs_stat(b).mtime.sec
  end)
  local last_session = files[1]
  if last_session then
    -- TODO: finish this, load session with module load_session
    print("✔️ last_session ==>", last_session)
    vim.cmd("silent! source " .. vim.fn.fnameescape(last_session))
    IsProject = true
  end
end

return M
