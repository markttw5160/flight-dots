-- 所有常量集中在这里，改行为只改这个文件。
local Config = {}

-- ---- 视窗 ----
-- 地图范围写在 app/geo.lua 里（要完整框住中国），这里只控制地图显示的比例。
-- bounds_pad：取数框在地图范围外多留的度数，免得贴着边框的飞机在图上缺头少尾。
Config.bounds_pad = 0.4

-- ---- 刷新节奏 ----
Config.refresh_sec = 180         -- 刷新间隔（秒），要求 120–300 之间
Config.wifi_hold_ms = 300000     -- 最后一个请求结束后 Wi-Fi 再保持 5 分钟

-- ---- 视觉 ----
Config.dot_size = 4              -- 光点边长（3–4 像素）
Config.max_dots = 40             -- 全国范围同时最多画几个光点
Config.night = false             -- 夜间模式：底图全黑、光点为白点

-- ---- 联网 ----
Config.states_url = "https://opensky-network.org/api/states/all"
Config.request_timeout_ms = 30000

return Config
