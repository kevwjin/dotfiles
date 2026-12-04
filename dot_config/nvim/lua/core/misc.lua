-- map leader key for telescope key mappings
-- * leader mapping must be before require statement
vim.g.mapleader = ','

-- border on all floats (applies globally including plugin floats)
vim.o.winborder = 'single'

-- remove netrw banner
vim.g.netrw_banner = 0

-- enable gutter
vim.opt.signcolumn = 'yes'
-- draw vertical line at 100th column
vim.opt.colorcolumn = '100'
-- set block cursor in all modes
vim.cmd([[set guicursor=a:block"]])

-- set line numbers
vim.opt.number = true
vim.opt.relativenumber = true

-- disable search highlighting
vim.opt.hlsearch = false
-- ignore case when lower-cased search
vim.opt.ignorecase = true
-- case-sensitive when mix-cased search
vim.opt.smartcase = true

-- set line wrapping
-- vim.wo.wrap = false
vim.wo.linebreak = true
vim.wo.breakindent = true
vim.wo.breakindentopt = 'shift:2'
-- remap j and k to move through wrapped lines
vim.keymap.set('n', 'k', "v:count == 0 ? 'gk' : 'k'",
 { expr = true, silent = true })
vim.keymap.set('n', 'j', "v:count == 0 ? 'gj' : 'j'",
 { expr = true, silent = true })

-- set tab options
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.softtabstop = 2
vim.opt.expandtab = true
vim.opt.autoindent = true
-- set JSON indentation to 4 spaces
-- vim.cmd([[
--   autocmd FileType json setlocal shiftwidth=4 tabstop=4
-- ]])

-- set C indentation to 4 spaces
vim.cmd([[
  autocmd FileType c setlocal shiftwidth=4 tabstop=4 softtabstop=4
]])

-- trim trailing whitespace (keeps paragraph motions working)
vim.api.nvim_create_autocmd('BufWritePre', {
  pattern = '*',
  callback = function()
    local view = vim.fn.winsaveview()
    vim.cmd([[keeppatterns %s/\s\+$//e]])
    vim.fn.winrestview(view)
  end,
})

-- disable automatic comments on newline
vim.cmd([[autocmd FileType * set formatoptions-=ro]])

-- allow copy and paste to and from nvim
-- Explicitly opt in over SSH: unnamedplus disables automatic OSC 52 detection.
if vim.env.SSH_CONNECTION or vim.env.SSH_TTY then
  vim.g.clipboard = 'osc52'
end
vim.opt.clipboard = "unnamedplus"

-- disable swap files
vim.opt.swapfile = false
-- safe undo history
vim.opt.undofile = true

-- diff options: histogram algorithm + indent heuristic + intra-line matching
vim.opt.diffopt:append({
  "algorithm:histogram",
  "indent-heuristic",
  "linematch:60",
})

-- scroll top of paragraph to top of viewport (preserve cursor position)
vim.keymap.set('n', '<leader>zt', function()
  local view = vim.fn.winsaveview()
  vim.cmd('keepjumps normal! {')
  local top_line = vim.fn.line('.')
  if top_line > 1 then
    top_line = top_line + 1
  end
  view.topline = top_line
  vim.fn.winrestview(view)
end, { desc = 'Scroll top of paragraph to top of viewport' })
