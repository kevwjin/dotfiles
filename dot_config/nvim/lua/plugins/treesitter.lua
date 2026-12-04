return {
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  lazy = false,
  build = ':TSUpdate',
  dependencies = {
    { 'windwp/nvim-ts-autotag', opts = {} },
  },
  config = function()
    local treesitter = require('nvim-treesitter')
    treesitter.setup({})
    local languages = {
      'json', 'javascript', 'typescript', 'tsx', 'yaml', 'html', 'css',
      'markdown', 'markdown_inline', 'bash', 'lua', 'vim', 'dockerfile',
      'gitignore', 'python', 'java',
    }
    treesitter.install(languages)

    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('UserTreesitter', { clear = true }),
      callback = function(ev)
        local ft = vim.bo[ev.buf].filetype
        local lang = vim.treesitter.language.get_lang(ft)
        if not vim.tbl_contains(languages, lang) then
          return
        end
        if ft ~= 'python' then
          vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
        local opts = { buffer = ev.buf, silent = true }
        vim.keymap.set({ 'n', 'x' }, '<CR>', function()
          vim.treesitter.select('parent')
        end, opts)
        -- Restore the scope expansion mapping from the pre-migration config.
        vim.keymap.set('x', '<Tab>', function()
          local query = vim.treesitter.query.get(lang, 'locals')
          local parser = vim.treesitter.get_parser(ev.buf, lang)
          if not query then
            return
          end
          local root = parser:parse()[1]:root()
          local scopes = {}
          for id, node in query:iter_captures(root, ev.buf) do
            if query.captures[id] == 'local.scope' then
              scopes[table.concat({ node:range() }, ':')] = true
            end
          end
          -- Use native selection so <BS> can still undo each expansion.
          local previous
          while true do
            vim.treesitter.select('parent')
            local anchor = vim.fn.getpos('v')
            local cursor = vim.fn.getpos('.')
            local first, last = anchor, cursor
            if first[2] > last[2] or (first[2] == last[2] and first[3] > last[3]) then
              first, last = last, first
            end
            local line = vim.api.nvim_buf_get_lines(ev.buf, last[2] - 1, last[2], false)[1]
            local char = vim.fn.strcharpart(line:sub(last[3]), 0, 1)
            local range = { first[2] - 1, first[3] - 1, last[2] - 1, last[3] - 1 + #char }
            local key = table.concat(range, ':')
            if scopes[key] or key == previous then
              return
            end
            previous = key
          end
        end, opts)
        vim.keymap.set('x', '<BS>', function()
          vim.treesitter.select('child')
        end, opts)
      end,
    })
  end,
}
