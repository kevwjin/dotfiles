return {
  'Julian/lean.nvim',
  branch = 'main',
  event = { 'BufReadPre *.lean', 'BufNewFile *.lean' },
  init = function()
    vim.g.lean_config = {
      mappings = true,
      infoview = {
        orientation = 'horizontal',
        horizontal_position = 'bottom',
      },
    }
  end,
}
