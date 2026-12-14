-- OpenSky states/all 的取数与解析。
-- 按当前城市的经纬框取一次（不是全球），只留位置和高度决定光点画在哪、画多密；
-- 呼号、航向都丢弃。一次只有一个请求在飞；失败或 429 都不清空已有画面，等下一个周期再试。
local Config = require("app.config")

local M = {}

-- 取数框：比城市框略大一点（bounds_pad），贴着边框的飞机不会画到一半。
function M.bbox(city)
  local pad = Config.bounds_pad
  return {
    lamin = string.format("%.3f", city.lat0 - pad),
    lomin = string.format("%.3f", city.lon0 - pad),
    lamax = string.format("%.3f", city.lat1 + pad),
    lomax = string.format("%.3f", city.lon1 + pad),
  }
end

function M.url(city)
  local b = M.bbox(city)
  return Config.states_url
    .. "?lamin=" .. b.lamin .. "&lomin=" .. b.lomin
    .. "&lamax=" .. b.lamax .. "&lomax=" .. b.lomax
end

-- states 是数组的数组，按字段下标取；长度不够、位置为 null、贴地飞行的行都丢掉。
local function row_to_plane(row)
  if type(row) ~= "table" then return nil end
  local lon, lat = row[6], row[5]
  if type(lat) ~= "number" or type(lon) ~= "number" then return nil end
  if lat ~= lat or lon ~= lon then return nil end          -- NaN 防护
  if lat < -90 or lat > 90 or lon < -180 or lon > 180 then return nil end
  if row[8] == true then return nil end                   -- 地面上的不算「上空的航班」
  local alt = row[13]                                     -- geo_altitude（米）
  if type(alt) ~= "number" or alt ~= alt then alt = row[7] end   -- 退到 baro_altitude
  if type(alt) ~= "number" or alt ~= alt then alt = nil end
  return { lat = lat, lon = lon, alt_baro = alt }
end

-- 解析响应正文：格式不对返回 nil（调用方按出错处理），有效但空返回空表。
function M.parse(json, body)
  if type(body) ~= "string" or body == "" then return nil end
  local data = json:decode(body)
  if type(data) ~= "table" or type(data.states) ~= "table" then return nil end
  local out = {}
  for _, row in ipairs(data.states) do
    local p = row_to_plane(row)
    if p then out[#out + 1] = p end
  end
  return out
end

return M
