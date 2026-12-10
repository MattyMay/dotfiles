local map = vim.keymap.set
local opts = { noremap = true, silent = true }

-- Plugin-specific keymaps live in their specs under lua/plugins/.

-- Clear multicursors (Q adds one; <C-L>, the built-in clear, is tmux navigation)
map('n', '<leader>Q', function()
  vim.api.nvim_buf_clear_namespace(0, vim.api.nvim_create_namespace('nvim.multicursor'), 0, -1)
end, opts)

-- Leader guard: an unmapped <leader> sequence warns and is dropped instead of
-- running the keys after the leader as builtins ("\a" without LSP would enter
-- Insert mode). Nvim only runs this bare-<leader> map once the typed keys stop
-- matching a longer <leader> map (or after 'timeoutlen'), so keep reading
-- while they're still a prefix of one, and replay any exact match.
local function leader_guard(mode)
  return function()
    local lhss = {}
    for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do table.insert(lhss, m.lhsraw or m.lhs) end
    for _, m in ipairs(vim.api.nvim_buf_get_keymap(0, mode)) do table.insert(lhss, m.lhsraw or m.lhs) end
    local keys = vim.g.mapleader or '\\'
    while true do
      local ok, c = pcall(vim.fn.getcharstr)
      if not ok or c == vim.keycode('<Esc>') then return end
      keys = keys .. c
      local exact, prefix = false, false
      for _, lhs in ipairs(lhss) do
        if lhs == keys then
          exact = true
        elseif vim.startswith(lhs, keys) then
          prefix = true
        end
      end
      if exact then
        return vim.api.nvim_feedkeys(keys, 'm', false)
      elseif not prefix then
        -- Swallow the rest of the burst too ("\qf" fails at "q"; don't run "f").
        while vim.wait(250, function() return vim.fn.getchar(1) ~= 0 end, 10) do
          keys = keys .. vim.fn.getcharstr()
        end
        local typed = vim.fn.keytrans(keys:sub(#(vim.g.mapleader or '\\') + 1))
        return vim.notify('<leader>' .. typed .. ' is not mapped here', vim.log.levels.WARN)
      end
    end
  end
end
map('n', '<leader>', leader_guard('n'), opts)
map('x', '<leader>', leader_guard('x'), opts)

-- Terminal mode escape
map('t', '<Esc>', '<C-\\><C-n>', opts)

-- quickfix list navigation
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'qf',
  callback = function(event)
    local opts = { buffer = event.buf, silent = true }
    local init_bufnr = vim.fn.bufnr('#')
    
    vim.keymap.set('n', '<C-n>', function()
      if vim.fn.line('.') == vim.fn.line('$') then
        vim.notify('E553: No more items', vim.log.levels.ERROR)
        return
      end
      vim.cmd('wincmd p')
      local height = math.floor((vim.o.lines - vim.o.cmdheight - 
                     (vim.o.laststatus == 0 and 0 or 1) - 
                     (vim.o.tabline == '' and 0 or 1)) / 3 * 2 + 0.5) - 1
      if vim.fn.bufnr('%') ~= init_bufnr and vim.bo.filetype ~= 'qf' then
        vim.cmd(string.format('bd | wincmd p | cn | res %d', height))
      else
        vim.cmd('cn')
      end
      vim.cmd('normal! zz')
      if vim.bo.filetype ~= 'qf' then
        vim.cmd('wincmd p')
      end
    end, opts)

    vim.keymap.set('n', '<C-p>', function()
      if vim.fn.line('.') == 1 then
        vim.notify('E553: No more items', vim.log.levels.ERROR)
        return
      end
      vim.cmd('wincmd p')
      local height = math.floor((vim.o.lines - vim.o.cmdheight - 
                     (vim.o.laststatus == 0 and 0 or 1) - 
                     (vim.o.tabline == '' and 0 or 1)) / 3 * 2 + 0.5) - 1
      if vim.fn.bufnr('%') ~= init_bufnr and vim.bo.filetype ~= 'qf' then
        vim.cmd(string.format('bd | wincmd p | cN | res %d', height))
      else
        vim.cmd('cN')
      end
      vim.cmd('normal! zz')
      if vim.bo.filetype ~= 'qf' then
        vim.cmd('wincmd p')
      end
    end, opts)
  end,
})
