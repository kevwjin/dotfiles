local local_checkout = vim.fn.expand("~/workspace/01-projects/codediff.nvim")

return {
  "kevwjin/codediff.nvim",
  branch = "codex/selected-line-staging",
  -- Prefer a local checkout for development; otherwise install the fork with Lazy.
  dir = vim.fn.isdirectory(local_checkout) == 1 and local_checkout or nil,
  cmd = "CodeDiff",
  keys = {
    { "<leader>cd", "<cmd>CodeDiff<cr>", desc = "CodeDiff: repo status" },
    { "<leader>cp", "<cmd>CodeDiff pr<cr>", desc = "CodeDiff: pull request" },
    { "<leader>ch", "<cmd>CodeDiff history<cr>", desc = "CodeDiff: history" },
  },
  config = function()
    require("core.codediff_navigation").setup()
    require("core.codediff_quit").setup()

    require("codediff").setup({
      diff = { unified_staging = true },
      explorer = {
        hidden = true,
        initial_focus = "modified",
        focus_on_select = true,
        auto_open_on_cursor = true,
      },
      highlights = {
        line_insert = "#d2ffd1",
        line_delete = "#ffd1d2",
        char_insert = "#a5ffa5",
        char_delete = "#ffa5a5",
      },
      keymaps = {
        view = {
          -- Gitsigns owns hunk navigation, staging, and buffer-only reset.
          stage_hunk = false,
          unstage_hunk = false,
          discard_hunk = false,
          undo_reset = false,
          diff_get = false,
          diff_put = false,
          hunk_textobject = false,
          toggle_staged_view = false,
          next_hunk = false,
          prev_hunk = false,
          next_unstaged_file = "]F",
          prev_unstaged_file = "[F",
          toggle_explorer = "<leader>b",
          focus_explorer = "<leader>e",
        },
      },
    })
  end,
}
