local M = {}

function M.open()
  vim.schedule(function()
    if vim.bo.buftype ~= "" then return end
    local file = vim.api.nvim_buf_get_name(0)
    local dir = file ~= "" and (vim.fn.isdirectory(file) == 1 and file or vim.fs.dirname(file)) or vim.fn.getcwd()
    local root = vim.system({ "git", "-C", dir, "rev-parse", "--show-toplevel" }, { text = true }):wait()
    if root.code ~= 0 then return end
    if file ~= "" and vim.fn.isdirectory(file) == 0 then
      local status = vim.system({ "git", "-C", dir, "status", "--porcelain", "--", file }, { text = true }):wait()
      local tracked = vim.system({ "git", "-C", dir, "ls-files", "--error-unmatch", "--", file }, { text = true }):wait()
      if status.code == 0 and status.stdout == "" and tracked.code == 0 then
        vim.cmd("CodeDiff file HEAD")
        return
      end
    end
    vim.cmd("CodeDiff")
  end)
end

return M
