local M = {}

-- Curated daily essentials, not usage tracking. The full live mapping list is Space ?.
M.daily = {
  { ' f', 'Space f', 'Files', 'Find a file by name' },
  { ' b', 'Space b', 'Files', 'Switch open buffers' },
  { ' /', 'Space /', 'Files', 'Search text across the project' },
  { 'H', 'Shift h', 'Files', 'Previous buffer' },
  { 'L', 'Shift l', 'Files', 'Next buffer' },
  { ' w', 'Space w', 'Files', 'Save file' },
  { ' x', 'Space x', 'Files', 'Close buffer' },
  { 'gd', 'gd', 'Code', 'Go to definition' },
  { 'gr', 'gr', 'Code', 'Find references' },
  { 'gi', 'gi', 'Code', 'Go to implementation' },
  { 'K', 'K', 'Code', 'Show documentation' },
  { ' s', 'Space s', 'Code', 'Find a symbol in this file' },
  { ' S', 'Space S', 'Code', 'Search symbols across the project' },
  { ' A', 'Space A', 'Code', 'Structural AST search (ast-grep)' },
  { ' j', 'Space j', 'Code', 'Back through navigation history' },
  { ' k', 'Space k', 'Code', 'Forward through navigation history' },
  { ' ci', 'Space ci', 'Code', 'Who calls this function?' },
  { ' co', 'Space co', 'Code', 'What does this function call?' },
  { ' rn', 'Space rn', 'Change', 'Rename symbol across files' },
  { ' ca', 'Space ca', 'Change', 'Code actions and suggested fixes' },
  { ' F', 'Space F', 'Change', 'Format file (or selection)' },
  { ' d', 'Space d', 'Problems', 'Explain diagnostic at cursor' },
  { ']d', ']d', 'Problems', 'Next diagnostic' },
  { '[d', '[d', 'Problems', 'Previous diagnostic' },
  { 'w', 'w / b', 'Motion', 'Next word (b goes back)' },
  { '%', '%', 'Motion', 'Jump to matching bracket' },
  { '*', '*', 'Search', 'Search for word under cursor' },
  { 'n', 'n / N', 'Search', 'Next match (N goes back)' },
  { 'ciw', 'ciw', 'Edit', 'Change the word under cursor' },
  { 'ci"', 'ci"', 'Edit', 'Change text inside double quotes' },
  { 'gcc', 'Cmd+/ · Alt+/ · gcc', 'Edit', 'Toggle comment on current line' },
  { 'yy', 'yy', 'Edit', 'Copy line' },
  { 'p', 'p', 'Edit', 'Paste after cursor or line' },
  { 'u', 'u', 'Edit', 'Undo' },
  { '<Cmd>redo<CR>', ':redo', 'Edit', 'Redo without Ctrl' },
  { ' gs', 'Space gs', 'Git', 'Browse all changed files (Git status)' },
  { ' gS', 'Space gS', 'Git', 'Review committed branch / agent changes' },
  { ' gy', 'Space gy', 'Git', 'Copy file:line reference for AI prompts' },
  { ' gd', 'Space gd', 'Git', 'Browse unstaged diffs by hunk' },
  { ' gD', 'Space gD', 'Git', 'Browse staged diffs by hunk' },
  { ' gb', 'Space gb', 'Git', 'Show full Git blame for current line' },
  { ' tb', 'Space tb', 'Git', 'Toggle inline Git blame' },
  { ' hp', 'Space hp', 'Git', 'Preview changed hunk' },
  { '<Esc>', 'Esc', 'Help', 'Close popup and clear search highlighting' },
  { ' ?', 'Space ?', 'Help', 'Search every normal-mode mapping' },
}

if vim.g.mobile then
  vim.list_extend(M.daily, {
    { ' a', 'Space a', 'Files', 'Save as (filename prompt)' },
    { ' qq', 'Space q q', 'Exit', 'Quit current window safely' },
    { ' qs', 'Space q s', 'Exit', 'Save and quit current window' },
    { ' qa', 'Space q a', 'Exit', 'Quit all windows safely' },
    { ' qw', 'Space q w', 'Exit', 'Save all and quit' },
    { ' z', 'Space z', 'Mobile', 'Page down' },
    { ' u', 'Space u', 'Mobile', 'Page up' },
    { ' n', 'Space n', 'Mobile', 'Toggle line numbers' },
    { ' tf', 'Space tf', 'Mobile', 'Toggle format on save for this buffer' },
  })
end

function M.show_daily()
  local items = {}
  for _, entry in ipairs(M.daily) do
    table.insert(items, {
      keys = entry[1],
      text = string.format('%-11s  %-8s  %s', entry[2], entry[3], entry[4]),
    })
  end
  require('features').pick().start({ source = {
    name = 'Daily keys · type to search · Enter runs · Esc closes',
    items = items,
    choose = function(item)
      local keys = vim.api.nvim_replace_termcodes(item.keys, true, true, true)
      vim.schedule(function() vim.api.nvim_input(keys) end)
    end,
  } })
end

return M
