return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  config = function()
    local gitsigns = require('gitsigns')
    gitsigns.setup({
      attach_to_untracked = true,
      signcolumn = true,
      signs_staged_enable = true,
      word_diff = true,
      preview_config = {
        border = "single",
      },
      diff_opts = {
        internal = true,
        algorithm = "histogram",
        indent_heuristic = true,
        linematch = 60,
      },
    })

    local function apply_diff_highlights()
      if vim.g.colors_name ~= 'PaperColor' or vim.o.background ~= 'light' then
        return
      end

      -- Background-only highlights preserve the syntax foreground colors.
      vim.api.nvim_set_hl(0, 'GitSignsAddPreview', { bg = "#d0ffd0" })
      vim.api.nvim_set_hl(0, 'GitSignsDeletePreview', { bg = "#f9e0e8" })
      vim.api.nvim_set_hl(0, 'GitSignsDeleteVirtLn', { bg = "#f9e0e8" })

      local colors = {
        Add = "#b7e7a5",
        Delete = "#f3b7cb",
        Change = "#ffe29a",
      }
      for kind, bg in pairs(colors) do
        vim.api.nvim_set_hl(0, 'GitSigns' .. kind .. 'Inline', { bg = bg })
        vim.api.nvim_set_hl(0, 'GitSigns' .. kind .. 'LnInline', { bg = bg })
      end
      vim.api.nvim_set_hl(0, 'GitSignsDeleteVirtLnInLine', { bg = colors.Delete })
    end

    apply_diff_highlights()
    vim.api.nvim_create_autocmd('ColorScheme', {
      group = vim.api.nvim_create_augroup('PaperColorGitsigns', { clear = true }),
      callback = apply_diff_highlights,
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
    vim.keymap.set('n', '<leader>hp', function()
      local filetype = vim.bo.filetype
      gitsigns.preview_hunk()

      -- Neovim 0.11 cannot capture source highlights in Gitsigns previews.
      -- Use the language's Vim syntax as a fallback in the floating buffer.
      if vim.fn.has('nvim-0.12') == 0 and filetype ~= '' then
        for _, win in ipairs(vim.api.nvim_list_wins()) do
          if vim.w[win].gitsigns_preview == 'hunk' then
            vim.bo[vim.api.nvim_win_get_buf(win)].syntax = filetype
          end
        end
      end
    end, { desc = 'Preview hunk' })
    vim.keymap.set('n', '<leader>hi', gitsigns.preview_hunk_inline, { desc = 'Preview hunk inline' })
    vim.keymap.set('n', '<leader>hs', gitsigns.stage_hunk, { desc = 'Stage hunk' })
    vim.keymap.set('v', '<leader>hs', function()
      local range = { vim.fn.line('.'), vim.fn.line('v') }
      local view = vim.fn.winsaveview()
      -- Gitsigns uses an operator for repeat support; leave Visual mode first
      -- so it does not move the cursor to the beginning of the selection.
      vim.cmd.normal({ vim.api.nvim_replace_termcodes('<Esc>', true, false, true), bang = true })
      gitsigns.stage_hunk(range)
      vim.fn.winrestview(view)
    end, { desc = 'Stage selected lines' })
    vim.keymap.set('n', '<leader>hr', gitsigns.reset_hunk, { desc = 'Reset hunk' })
    vim.keymap.set('v', '<leader>hr', function()
      gitsigns.reset_hunk({ vim.fn.line('.'), vim.fn.line('v') })
    end, { desc = 'Reset selected lines' })
  end,
}
