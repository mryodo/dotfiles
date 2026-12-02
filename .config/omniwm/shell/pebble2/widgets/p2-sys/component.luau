-- Holder for provider.sh, which publishes Focus/DND state as `ctx.data.vars.dnd` for the bar.
return { views = { none = function() return ui.box{ w = 0, h = 0 } end } }
