-- 这一帧画什么：当前城市的浅底图（一遍极淡网点 + 一圈范围框 + 中心标）+ 航班光点。
-- 切换城市只换底图的框和取数范围；在「全国」视图下再多画一层简笔中国轮廓做参照。
-- 每次收到新位置就整帧重画，旧画面留下的残影就是尾迹。
-- 一帧的绘图指令有上限（1024 条），所以面用网点（g:pattern）、线用折线，不逐像素点。
local Geo = require("app.geo")
local China = require("app.china")

local M = {}
local INK, PAPER = 15, 0

-- China.shapes 里的一个形状换成屏幕点串。按布局缓存，同一尺寸下每帧复用。
local cache = { key = nil }

local function china_shapes(L)
  if cache.key == L.w .. "x" .. L.h then return cache.list end
  local city = { lat0 = China.LAT_MIN, lon0 = China.LON_MIN, lat1 = China.LAT_MAX, lon1 = China.LON_MAX }
  local base = Geo.base(city)
  local list = {}
  for _, text in ipairs(China.shapes) do
    local pts = {}
    for _, p in ipairs(China.points(text)) do
      local bx, by = base(p[2], p[1])
      pts[#pts + 1] = math.floor(L.x + bx * L.k + 0.5)
      pts[#pts + 1] = math.floor(L.y + by * L.k + 0.5)
    end
    if #pts >= 6 then list[#list + 1] = pts end
  end
  cache.key, cache.list = L.w .. "x" .. L.h, list
  return list
end

-- 高空：4×4 里点 4 个像素的稀疏点阵。
local function tall(g, x, y)
  g:rect(x + 1, y, 1, 1, { fill = true })
  g:rect(x, y + 1, 1, 1, { fill = true })
  g:rect(x + 2, y + 1, 1, 1, { fill = true })
  g:rect(x + 1, y + 2, 1, 1, { fill = true })
end

-- 中空：棋盘格，2 像素一格，1 像素一点。
local function mid(g, x, y)
  g:rect(x, y, 1, 1, { fill = true })
  g:rect(x + 2, y, 1, 1, { fill = true })
  g:rect(x + 1, y + 2, 1, 1, { fill = true })
  g:rect(x + 3, y + 2, 1, 1, { fill = true })
end

-- 一个光点，中心在 (px, py)：< 3000 实心，3000–8000 棋盘格，> 8000 稀疏点阵。
-- 没有高度信息时画空心方框，不当成低空飞机。
local function dot(g, px, py, alt, size)
  local half = size // 2
  local x, y = px - half, py - half
  if alt == nil then
    g:rect(x, y, size, size, { line_width = 1 })
  elseif alt < 3000 then
    g:rect(px - 3, py - 3, 6, 6, { fill = true })
  elseif alt < 8000 then
    mid(g, x, y)
  else
    tall(g, x, y)
  end
end

-- 当前视图的底：一层极淡网点（海）+ 范围框（细线，向内收一点留出呼吸）+ 中心十字。
local function backdrop(ctx, g, L, cfg, city)
  if g.pattern then
    g:pattern(0, 0, ctx.screen.width, ctx.screen.height, { kind = "dot", density = 8, color = INK })
  end

  -- 「全国」视图外加一层中国轮廓做参照，城市视图里没有它，画面更干净。
  if city.key == "china" then
    for _, pts in ipairs(china_shapes(L)) do
      g:polyline(pts, { line_width = 1 })
    end
  end

  -- 取数范围框：外框细线，再往里缩一段画一圈更细的线，读起来像范围而不是一个格子。
  local m = 6
  g:rect(L.x + m, L.y + m, L.w - 2 * m, L.h - 2 * m, { line_width = 1 })
  local k = math.max(10, math.floor(math.min(L.w, L.h) * 0.16 + 0.5))
  g:rect(L.x + m + k, L.y + m + k, L.w - 2 * (m + k), L.h - 2 * (m + k), { line_width = 1 })

  -- 中心十字：城市点就在画面正中。
  local cx, cy = math.floor(L.x + L.w / 2 + 0.5), math.floor(L.y + L.h / 2 + 0.5)
  g:rect(cx - 5, cy, 11, 1, { fill = true })
  g:rect(cx, cy - 5, 1, 11, { fill = true })
end

-- 全黑画面（config.night）：整屏墨色，范围框用纸色细线，光点是白点。
local function night_frame(g, planes, L, cfg, city)
  g:clear(INK)
  g:rect(L.x + 6, L.y + 6, L.w - 12, L.h - 12, { line_width = 1, color = PAPER })
  local n = 0
  for _, p in ipairs(planes) do
    local px, py = Geo.project(p.lat, p.lon, L, city)
    if px then
      local s0 = cfg.dot_size // 2
      g:rect(math.floor(px + 0.5) - s0, math.floor(py + 0.5) - s0, cfg.dot_size, cfg.dot_size,
        { fill = true, color = PAPER })
      n = n + 1
    end
    if n >= cfg.max_dots then break end
  end
  return n
end

-- 画一整帧，返回画了几个光点。state = { error = bool }。
function M.frame(ctx, g, cfg, planes, city, state)
  local L = Geo.layout(ctx)
  if cfg.night then return night_frame(g, planes, L, cfg, city) end

  g:clear(PAPER)
  backdrop(ctx, g, L, cfg, city)

  local n = 0
  for _, p in ipairs(planes) do
    local px, py = Geo.project(p.lat, p.lon, L, city)
    if px then
      dot(g, math.floor(px + 0.5), math.floor(py + 0.5), p.alt_baro, cfg.dot_size)
      n = n + 1
    end
    if n >= cfg.max_dots then break end
  end

  -- 出差错时只在左上角的空白处点一个 8×8 灰点；画面上的光点留着不动。
  if state.error and g.pattern then
    g:pattern(L.pad + 2, L.pad + 2, 8, 8, { kind = "dot", density = 60 })
  end
  return n
end

return M
