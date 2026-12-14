-- 地图右下角的小齿轮：地图这一屏唯一的可点区域，点它进设置。
-- 只画一个小图标，不写文字，不压地图内容；纸色圆垫底，在网点上也看得清。
local M = {}

-- 角标位置按屏幕短边算，不随地图缩放。它和 index.lua 的命中判断共用这一份。
function M.box(ctx)
  local o = ctx.screen.occlusion
  local w, h = ctx.screen.width, ctx.screen.height
  local size = math.min(56, math.min(w, h) // 8)
  local pad = 6
  return {
    x = w - o.right - pad - size,
    y = h - o.bottom - pad - size,
    w = size,
    h = size,
  }
end

function M.draw(ctx, g)
  local r = M.box(ctx)
  local cx, cy = r.x + r.w // 2, r.y + r.h // 2
  local rad = math.min(r.w, r.h) // 2 - 4
  g:circle(cx, cy, rad + 3, { fill = true, color = 0 })
  g:circle(cx, cy, rad, { line_width = 2 })
  for i = 0, 7 do
    local a = i * math.pi / 4
    g:line(cx + math.floor(math.cos(a) * rad + 0.5), cy + math.floor(math.sin(a) * rad + 0.5),
      cx + math.floor(math.cos(a) * (rad + 4) + 0.5), cy + math.floor(math.sin(a) * (rad + 4) + 0.5),
      { line_width = 2 })
  end
  g:circle(cx, cy, math.max(2, rad // 3), { line_width = 2 })
end

return M
