return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  config = function()
    local gitsigns = require('gitsigns')
    gitsigns.setup({
      signcolumn = true,
      signs_staged_enable = true,
      diff_opts = {
        algorithm = "histogram",
        indent_heuristic = true,
        linematch = 60,
      },
    })

    vim.keymap.set('n', ']h', function()
      gitsigns.nav_hunk('next', { target = 'unstaged' })
    end, { desc = 'Next unstaged hunk' })
    vim.keymap.set('n', '[h', function()
      gitsigns.nav_hunk('prev', { target = 'unstaged' })
    end, { desc = 'Prev unstaged hunk' })

    vim.keymap.set('n', ']H', function()
      gitsigns.nav_hunk('next', { target = 'staged' })
    end, { desc = 'Next staged hunk' })
    vim.keymap.set('n', '[H', function()
      gitsigns.nav_hunk('prev', { target = 'staged' })
    end, { desc = 'Prev staged hunk' })
    vim.keymap.set('n', '<leader>hp', gitsigns.preview_hunk, { desc = 'Preview hunk' })
    vim.keymap.set('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'Stage hunk' })
    vim.keymap.set('v', '<leader>hs', function()
      gitsigns.stage_hunk({ vim.fn.line('.'), vim.fn.line('v') })
    end, { desc = 'Stage selected lines' })
    vim.keymap.set('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'Reset hunk' })
    vim.keymap.set('v', '<leader>hr', function()
      gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') })
    end, { desc = 'Reset selected lines' })
  end,
}
