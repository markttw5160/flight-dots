-- 地图与坐标换算。视图由「当前城市」决定：城市框占满画面，光点只画框内的。
-- 光点的像素位置先算成固定的底图坐标（500×300），再按布局缩放到屏幕，
-- 所以同一位置、同一视图算出来的像素是确定的，换方向、换机型都是同一张图。
local M = {}

-- 底图的逻辑尺寸：形状按这个比例设计，屏幕上是「等比缩放 + 居中」。
M.base_w, M.base_h = 500, 300

-- 城市的经纬框 → 底图坐标。视图就是「把 city 的框铺满底图」，所以光点在全图和城市视角下都用同一套换算。
function M.base(city)
  local lon0, lat0, lon1, lat1 = city.lon0, city.lat0, city.lon1, city.lat1
  return function(lat, lon)
    local x = (lon - lon0) / (lon1 - lon0) * M.base_w
    local y = (lat1 - lat) / (lat1 - lat0) * M.base_h
    return x, y
  end
end

-- 布局：把底图等比放进可用区域（扣掉外壳遮挡）并居中，返回区域与缩放比例。
function M.layout(ctx)
  local w, h = ctx.screen.width, ctx.screen.height
  local o = ctx.screen.occlusion
  local aw = math.max(1, w - o.left - o.right)
  local ah = math.max(1, h - o.top - o.bottom)
  local k = math.min(aw / M.base_w, ah / M.base_h)
  local fw = math.floor(M.base_w * k + 0.5)
  local fh = math.floor(M.base_h * k + 0.5)
  -- 只留一点呼吸空白（屏幕小时就少留），地图居中。
  local pad = math.min(8, aw // 40, ah // 40)
  return {
    x = o.left + (aw - fw) // 2,
    y = o.top + (ah - fh) // 2,
    w = fw,
    h = fh,
    k = fw / M.base_w,
    pad = pad,
  }
end

-- 经纬度 → 屏幕像素（浮点）。出了当前城市的框返回 nil，调用方直接丢掉。
function M.project(lat, lon, L, city)
  if lon < city.lon0 or lon > city.lon1 or lat < city.lat0 or lat > city.lat1 then return nil end
  local bx, by = M.base(city)(lat, lon)
  return L.x + bx * L.k, L.y + by * L.k
end

return M
