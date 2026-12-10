-- Swallowing keystrokes: for when typed keys must be dropped instead of run
-- (e.g. the rest of a failed <leader> sequence). Shows the warning right away,
-- turns the cursor the error color while eating, and eats keys until the user
-- pauses or presses <Esc>, so every caller looks and behaves the same.
local M = {}

-- How long a pause (ms) ends the burst being eaten.
M.quiet_ms = 250

local function echo(msg, history)
  vim.api.nvim_echo({ { msg, 'WarningMsg' } }, history, {})
  -- Redraw, and put the cursor back in the window: after an echo it's left at
  -- the end of the message while we wait for keys.
  vim.api.nvim__redraw({ cursor = true, flush = true })
end

--- Eat the burst of keys being typed, warning while it happens.
---@param msg string|fun(eaten: string): string  the warning; a function is
---  re-rendered with the raw keys eaten so far as each one arrives
---@return string eaten  the raw keys eaten
function M.burst(msg)
  local render = type(msg) == 'function' and msg or function() return msg end
  local eaten = ''

  local err = vim.api.nvim_get_hl(0, { name = 'DiagnosticError', link = false }).fg
  vim.api.nvim_set_hl(0, 'SwallowCursor', { bg = err or 'Red' })
  local guicursor = vim.o.guicursor
  vim.o.guicursor = 'a:block-SwallowCursor'
  echo(render(eaten), false)

  pcall(function()
    local esc = vim.keycode('<Esc>')
    while vim.wait(M.quiet_ms, function() return vim.fn.getchar(1) ~= 0 end, 10) do
      local c = vim.fn.getcharstr()
      if c == esc then
        -- <Esc> ends swallowing now, then does its usual thing (e.g. leave
        -- Visual mode). "i": ahead of keys already typed after it.
        vim.api.nvim_feedkeys(c, 'mi', false)
        break
      end
      eaten = eaten .. c
      echo(render(eaten), false)
    end
  end)

  vim.o.guicursor = guicursor
  echo(render(eaten), true) -- final text, kept in :messages
  return eaten
end

return M
