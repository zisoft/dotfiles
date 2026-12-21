-- tmux shortcuts
rex.bind("ctrl+b>c", "client.tab.new")
rex.bind("ctrl+b>shift+5", "pane.split.right")
rex.bind("ctrl+b>shift+2", "pane.split.down")
rex.bind("ctrl+b>n", "client.tab.next")
rex.bind("ctrl+b>p", "client.tab.previous")
rex.bind("ctrl+b>shift+4", "session.rename")
rex.bind("ctrl+b>shift+n", "session.new")
rex.bind("ctrl+b>s", "session.switch")

-- misc shortcuts
rex.bind("ctrl+shift+,", "client.tab.rename")


-- navigation between panes
local function is_vim(ctx)
  local proc = rex.block.call('com.superlogical.terminal', 'process', { block_id = ctx.block_id })
  local fg = proc and proc.foreground
  if not fg then
    return false
  end
  -- `name` is not always the executable's name, so check `argv0` too
  for _, s in ipairs({ fg.name or '', (fg.argv0 or ''):match('[^/]*$') }) do
    if s:match('^n?vim') or s:match('^ssh$') then
      return true
    end
  end
  return false
end

for key, direction in pairs({ h = 'left', j = 'down', k = 'up', l = 'right' }) do
  rex.bind('ctrl+' .. key, function(ctx)
    if is_vim(ctx) then
      return false
    end
    rex.session.focus_direction({ direction = direction })
    return true
  end)
end

rex.action({
  name = 'smart_splits_resize',
  title = 'Smart Splits: Resize Pane',
  run = function(ctx, args)
    if is_vim(ctx) then
      rex.client.queue('pane.send_key', { key = args.key })
    else
      rex.client.queue('pane.resize', { direction = args.direction, amount = 3 })
    end
  end,
})

for key, direction in pairs({ h = 'left', j = 'down', k = 'up', l = 'right' }) do
  rex.bind('ctrl+alt+' .. key, 'smart_splits_resize', { key = 'ctrl+alt+' .. key, direction = direction })
end

