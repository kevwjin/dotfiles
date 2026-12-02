return {
  'andymass/vim-matchup',
  event = { 'BufReadPre', 'BufNewFile' },
  init = function()
    -- Enable matchparen offscreen popup indicator
    vim.g.matchup_matchparen_offscreen = { method = 'popup' }
  end,
}
