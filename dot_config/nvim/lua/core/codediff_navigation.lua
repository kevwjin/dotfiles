local M = {}
local snapshots = setmetatable({}, { __mode = "k" })
local restoring = false
local pending = false
local sides = { "original", "modified", "result" }

local function current_session()
  local lifecycle = package.loaded["codediff.ui.lifecycle"]
  return lifecycle and lifecycle.get_session(vim.api.nvim_get_current_tabpage())
end

local function managed(session, win)
  for _, side in ipairs(sides) do if session[side .. "_win"] == win then return true end end
  local panel = session.panel and session.panel.view
  return panel and (panel.winid == win or panel.split and panel.split.winid == win)
    or vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "leaninfo"
end

local function matches(session, saved)
  for side, pane in pairs(saved.panes) do
    if session[side .. "_win"] ~= pane.win or session[side .. "_bufnr"] ~= pane.buf then return false end
  end
  return session.layout == saved.layout
end

local function capture(session)
  if restoring or not session or session.refresh and session.refresh.loading then return end
  local saved = snapshots[session]
  if saved and not matches(session, saved) then snapshots[session] = nil; saved = nil end
  if saved and saved.exploring then return end
  if saved then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if not saved.windows[win] and not managed(session, win)
        and vim.api.nvim_win_get_config(win).relative == "" then
        saved.exploring = true
        return
      end
    end
  end
  local panes = {}
  for _, side in ipairs(sides) do
    local win, buf = session[side .. "_win"], session[side .. "_bufnr"]
    if win and vim.api.nvim_win_is_valid(win)
      and not (side == "original" and win == session.modified_win) then
      if vim.api.nvim_win_get_buf(win) ~= buf then return end
      panes[side] = {
        win = win, buf = buf, view = vim.api.nvim_win_call(win, vim.fn.winsaveview),
        scrollbind = vim.wo[win].scrollbind, cursorbind = vim.wo[win].cursorbind,
        width = vim.api.nvim_win_get_width(win), height = vim.api.nvim_win_get_height(win),
      }
    end
  end
  if not next(panes) then return end
  local windows = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do windows[win] = true end
  snapshots[session] = { panes = panes, windows = windows, layout = session.layout }
end

local function reconcile()
  local session = current_session()
  if restoring or not session then return end
  if session.refresh and session.refresh.loading then return end
  local saved = snapshots[session]
  if not saved or not matches(session, saved) then
    snapshots[session] = nil
    capture(session)
    return
  end
  local was_exploring = saved.exploring
  saved.exploring = false
  do
    for _, pane in pairs(saved.panes) do
      if vim.api.nvim_win_is_valid(pane.win) and vim.api.nvim_win_get_buf(pane.win) ~= pane.buf then
        saved.exploring = true
      end
    end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if not saved.windows[win] and not managed(session, win)
        and vim.api.nvim_win_get_config(win).relative == "" then saved.exploring = true end
    end
  end
  if saved.exploring then
    for _, pane in pairs(saved.panes) do
      if vim.api.nvim_win_is_valid(pane.win) then
        vim.wo[pane.win].scrollbind = false
        vim.wo[pane.win].cursorbind = false
      end
    end
  else
    if was_exploring then
      for _, pane in pairs(saved.panes) do
        if vim.api.nvim_win_is_valid(pane.win) then
          vim.wo[pane.win].scrollbind = pane.scrollbind
          vim.wo[pane.win].cursorbind = pane.cursorbind
        end
      end
    end
    capture(session)
  end
end

local function preserve_edits(buf)
  if vim.bo[buf].modified then vim.bo[buf].bufhidden = "hide" end
end

function M.return_to_review()
  local session = current_session()
  if not session then
    vim.notify("No CodeDiff review in this tab", vim.log.levels.WARN)
    return
  end
  reconcile()
  local saved = snapshots[session]
  if not saved or not matches(session, saved) then
    vim.notify("No saved review position", vim.log.levels.WARN)
    return
  end
  for _, pane in pairs(saved.panes) do
    if not vim.api.nvim_win_is_valid(pane.win) or not vim.api.nvim_buf_is_valid(pane.buf) then
      vim.notify("A review pane or buffer has been closed", vim.log.levels.WARN)
      return
    end
  end
  restoring = true
  local ok, err = pcall(function()
    for _, pane in pairs(saved.panes) do
      preserve_edits(vim.api.nvim_win_get_buf(pane.win))
      vim.wo[pane.win].scrollbind = false
      vim.wo[pane.win].cursorbind = false
      vim.api.nvim_win_set_buf(pane.win, pane.buf)
    end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if not saved.windows[win] and not managed(session, win)
        and vim.api.nvim_win_get_config(win).relative == "" then
        preserve_edits(vim.api.nvim_win_get_buf(win))
        vim.api.nvim_win_call(win, function() vim.cmd("hide close") end)
      end
    end
    for _, pane in pairs(saved.panes) do
      vim.api.nvim_win_set_width(pane.win, pane.width)
      vim.api.nvim_win_set_height(pane.win, pane.height)
    end
    local target = session.modified_win or session.original_win
    vim.api.nvim_set_current_win(target)
    for _, pane in pairs(saved.panes) do
      vim.api.nvim_win_call(pane.win, function() vim.fn.winrestview(pane.view) end)
    end
    for _, pane in pairs(saved.panes) do
      vim.wo[pane.win].scrollbind = pane.scrollbind
      vim.wo[pane.win].cursorbind = pane.cursorbind
    end
    saved.exploring = false
  end)
  restoring = false
  if not ok then vim.notify(tostring(err), vim.log.levels.WARN) end
end

-- Only keyboard navigation skips the removed pane. Redirecting WinEnter would
-- also interrupt CodeDiff's renderer, which legitimately visits both windows.
function M.navigate_window(key, count)
  local lifecycle = package.loaded["codediff.ui.lifecycle"]
  local session = lifecycle and lifecycle.get_session(vim.api.nvim_get_current_tabpage())
  local removed = session and session.original_win
  if vim.api.nvim_win_get_config(0).relative ~= "" or not session or session.merge or session.layout == "inline" or removed == session.modified_win
    or not removed or not vim.api.nvim_win_is_valid(removed)
    or not session.modified_win or not vim.api.nvim_win_is_valid(session.modified_win) then
    local keys = (count > 0 and tostring(count) or "") .. "<C-w>" .. key
    vim.cmd.normal({ args = { vim.api.nvim_replace_termcodes(keys, true, false, true) }, bang = true })
    return
  end
  local origin = vim.api.nvim_get_current_win()
  local target = origin
  if key == "h" or key == "j" or key == "k" or key == "l" then
    for _ = 1, math.max(1, count) do
      local next_win = vim.api.nvim_win_call(target, function()
        return vim.fn.win_getid(vim.fn.winnr(key))
      end)
      if next_win == removed then
        local beyond = vim.api.nvim_win_call(removed, function()
          return vim.fn.win_getid(vim.fn.winnr(key))
        end)
        -- A full-width bottom split can point upward at the removed pane.
        -- In that case its working-file peer is the useful destination.
        next_win = beyond ~= removed and beyond or session.modified_win
      end
      if next_win == target then break end
      target = next_win
    end
  elseif key == "p" then
    target = vim.fn.win_getid(vim.fn.winnr("#"))
    if target == removed or target == 0 then target = session.modified_win end
  else
    local windows = {}
    for number = 1, vim.fn.winnr("$") do
      local win = vim.fn.win_getid(number)
      if win ~= removed and vim.api.nvim_win_get_config(win).relative == "" then
        windows[#windows + 1] = win
      end
    end
    if #windows == 0 then return end
    if key == "t" then target = windows[1]
    elseif key == "b" then target = windows[#windows]
    elseif count > 0 then target = windows[math.min(count, #windows)]
    else
      local index
      for i, win in ipairs(windows) do if win == origin then index = i break end end
      local step = key == "W" and -1 or 1
      index = index or (step == 1 and 0 or 1)
      target = windows[(index - 1 + step) % #windows + 1]
    end
  end
  if target and vim.api.nvim_win_is_valid(target) and target ~= origin then
    vim.api.nvim_set_current_win(target)
  end
end

local function setup_window_navigation()
  local aliases = {
    h = { "h", "<C-h>", "<Left>" }, j = { "j", "<C-j>", "<Down>" },
    k = { "k", "<C-k>", "<Up>" }, l = { "l", "<C-l>", "<Right>" },
    w = { "w", "<C-w>" }, W = { "W" }, p = { "p", "<C-p>" },
    t = { "t", "<C-t>" }, b = { "b", "<C-b>" },
  }
  for key, suffixes in pairs(aliases) do
    for _, suffix in ipairs(suffixes) do
      vim.keymap.set("n", "<C-w>" .. suffix, function()
        M.navigate_window(key, vim.v.count)
      end, { desc = "Navigate splits (skip CodeDiff removed pane)" })
    end
  end
end

function M.setup()
  setup_window_navigation()
  local group = vim.api.nvim_create_augroup("CodeDiffReturnNavigation", { clear = true })
  vim.api.nvim_create_autocmd({ "BufLeave", "WinLeave", "WinNewPre" }, {
    group = group,
    callback = function()
      local session = current_session()
      if session then capture(session) end
    end,
  })
  vim.api.nvim_create_autocmd({ "BufEnter", "BufWinEnter", "WinEnter", "WinNew" }, {
    group = group,
    callback = function()
      if restoring or pending then return end
      pending = true
      vim.schedule(function() pending = false; reconcile() end)
    end,
  })
  vim.keymap.set("n", "<leader>cr", M.return_to_review, { desc = "CodeDiff: restore review" })
end

return M
