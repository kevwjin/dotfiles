local M = {}

local function in_review_pane()
  local lifecycle = package.loaded["codediff.ui.lifecycle"]
  local session = lifecycle and lifecycle.get_session(vim.api.nvim_get_current_tabpage())
  if not session then return false end
  local win = vim.api.nvim_get_current_win()
  for _, side in ipairs({ "original", "modified", "result" }) do
    if session[side .. "_win"] == win then return true end
  end
  local panel = session.panel and session.panel.view
  return panel and (panel.winid == win or panel.split and panel.split.winid == win) or false
end

function M.quit(force)
  if not in_review_pane() then
    vim.cmd("quit" .. (force and "!" or ""))
    return
  end
  -- Check the whole review before closing any windows, including exploration
  -- buffers. Keep shared buffers alive when closing the tab.
  if not force then
    local buffers = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      buffers[vim.api.nvim_win_get_buf(win)] = true
    end
    local lifecycle = require("codediff.ui.lifecycle")
    local session = lifecycle.get_session(vim.api.nvim_get_current_tabpage())
    for _, side in ipairs({ "original", "modified", "result" }) do
      local buf = session[side .. "_bufnr"]
      if buf then buffers[buf] = true end
    end
    for buf in pairs(buffers) do
      if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].modified then
        vim.api.nvim_echo({ { "No write since last change (add ! to override)", "ErrorMsg" } }, true, {})
        return
      end
    end
  end
  if #vim.api.nvim_list_tabpages() == 1 then
    vim.cmd("qall" .. (force and "!" or ""))
  else
    vim.cmd("tabclose" .. (force and "!" or ""))
  end
end

function M.abbreviation(command)
  if vim.fn.getcmdtype() == ":" and vim.fn.getcmdline() == command and in_review_pane() then
    return "CodeDiffQuit"
  end
  return command
end

function M.setup()
  vim.api.nvim_create_user_command("CodeDiffQuit", function(opts) M.quit(opts.bang) end, { bang = true })
  for _, command in ipairs({ "q", "qu", "qui", "quit" }) do
    vim.cmd(("cnoreabbrev <expr> %s v:lua.require'core.codediff_quit'.abbreviation('%s')"):format(command, command))
  end
end

return M
