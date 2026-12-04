-- Show tabs when there is another editing or review tab to return to.
vim.opt.showtabline = 1

-- disable mouse
  -- (cannot highlight path on status bar when mouse enabled)
vim.opt.mouse = ''
-- Replace Neovim's default statusline before adding our custom fields.
-- Show full path of the current file.
vim.opt.statusline = '%F '
-- display a warning if 'paste' is set
vim.opt.statusline:append('%#error#%{&paste?"[paste]":""}%*')
-- left/right separator
vim.opt.statusline:append('%=')
-- column number
vim.opt.statusline:append('%c')
