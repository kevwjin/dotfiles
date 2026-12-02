return {
  'Julian/lean.nvim',
  -- The nvim-0.11 tag requires 0.11.5; this machine runs 0.11.2.
  tag = 'nvim-0.10',
  dependencies = { 'neovim/nvim-lspconfig', 'nvim-lua/plenary.nvim' },
  event = { 'BufReadPre *.lean', 'BufNewFile *.lean' },
  opts = {
    mappings = true,
  },
}
