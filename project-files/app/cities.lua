-- 可选的城市：省级行政区各一个代表点，另外单列深圳，再加一个「全国」。
-- 每一项给出该范围的经纬度框（lat0/lon0/lat1/lon1），地图和取数都按它来。
-- 名字只用中文：城市名是数据，不跟界面语言变，避免同一座城市两种写法对不上存档。
local M = {}

-- 顺序按常用程度：直辖市、深圳、沿海、内陆，最后是全国。
M.list = {
  { key = "shenzhen",   name = "深圳",     lat0 = 22.40, lon0 = 113.70, lat1 = 22.95, lon1 = 114.55 },
  { key = "beijing",    name = "北京",     lat0 = 39.45, lon0 = 115.55, lat1 = 41.10, lon1 = 117.55 },
  { key = "shanghai",   name = "上海",     lat0 = 30.65, lon0 = 120.80, lat1 = 31.90, lon1 = 122.10 },
  { key = "guangzhou",  name = "广州",     lat0 = 22.50, lon0 = 112.90, lat1 = 24.00, lon1 = 114.30 },
  { key = "hangzhou",   name = "杭州",     lat0 = 29.10, lon0 = 118.00, lat1 = 30.60, lon1 = 120.80 },
  { key = "nanjing",    name = "南京",     lat0 = 31.20, lon0 = 118.30, lat1 = 32.65, lon1 = 119.60 },
  { key = "wuhan",      name = "武汉",     lat0 = 29.95, lon0 = 113.65, lat1 = 31.40, lon1 = 115.10 },
  { key = "chengdu",    name = "成都",     lat0 = 30.05, lon0 = 103.00, lat1 = 31.45, lon1 = 104.90 },
  { key = "chongqing",  name = "重庆",     lat0 = 28.15, lon0 = 105.30, lat1 = 30.20, lon1 = 108.20 },
  { key = "xian",       name = "西安",     lat0 = 33.70, lon0 = 107.70, lat1 = 34.75, lon1 = 109.55 },
  { key = "changsha",   name = "长沙",     lat0 = 27.85, lon0 = 112.15, lat1 = 28.75, lon1 = 113.45 },
  { key = "zhengzhou",  name = "郑州",     lat0 = 34.20, lon0 = 112.70, lat1 = 35.15, lon1 = 114.15 },
  { key = "tianjin",    name = "天津",     lat0 = 38.55, lon0 = 116.70, lat1 = 40.25, lon1 = 118.05 },
  { key = "qingdao",    name = "青岛",     lat0 = 35.55, lon0 = 119.30, lat1 = 36.60, lon1 = 120.85 },
  { key = "shenyang",   name = "沈阳",     lat0 = 41.20, lon0 = 122.20, lat1 = 42.40, lon1 = 123.60 },
  { key = "harbin",     name = "哈尔滨",   lat0 = 44.40, lon0 = 125.70, lat1 = 46.10, lon1 = 127.60 },
  { key = "dalian",     name = "大连",     lat0 = 38.70, lon0 = 121.10, lat1 = 39.60, lon1 = 122.20 },
  { key = "xiamen",     name = "厦门",     lat0 = 24.30, lon0 = 117.80, lat1 = 24.90, lon1 = 118.40 },
  { key = "fuzhou",     name = "福州",     lat0 = 25.60, lon0 = 118.60, lat1 = 26.40, lon1 = 119.90 },
  { key = "nanchang",   name = "南昌",     lat0 = 28.30, lon0 = 115.40, lat1 = 29.10, lon1 = 116.30 },
  { key = "hefei",      name = "合肥",     lat0 = 31.40, lon0 = 116.80, lat1 = 32.10, lon1 = 117.70 },
  { key = "jinan",      name = "济南",     lat0 = 36.30, lon0 = 116.70, lat1 = 37.10, lon1 = 117.50 },
  { key = "shijiazhuang", name = "石家庄", lat0 = 37.60, lon0 = 113.90, lat1 = 38.60, lon1 = 114.90 },
  { key = "taiyuan",    name = "太原",     lat0 = 37.40, lon0 = 112.20, lat1 = 38.20, lon1 = 112.80 },
  { key = "hohhot",     name = "呼和浩特", lat0 = 40.40, lon0 = 111.20, lat1 = 41.20, lon1 = 112.40 },
  { key = "zhuhai",    name = "珠海",     lat0 = 21.80, lon0 = 113.00, lat1 = 22.60, lon1 = 114.00 },
  { key = "nanning",    name = "南宁",     lat0 = 22.40, lon0 = 107.90, lat1 = 23.20, lon1 = 108.80 },
  { key = "haikou",     name = "海口",     lat0 = 19.60, lon0 = 110.00, lat1 = 20.20, lon1 = 110.80 },
  { key = "kunming",    name = "昆明",     lat0 = 24.70, lon0 = 102.50, lat1 = 25.40, lon1 = 103.10 },
  { key = "guiyang",    name = "贵阳",     lat0 = 26.40, lon0 = 106.40, lat1 = 26.85, lon1 = 107.00 },
  { key = "lanzhou",    name = "兰州",     lat0 = 35.85, lon0 = 103.50, lat1 = 36.30, lon1 = 104.00 },
  { key = "xining",     name = "西宁",     lat0 = 36.30, lon0 = 101.50, lat1 = 36.90, lon1 = 102.10 },
  { key = "yinchuan",   name = "银川",     lat0 = 38.20, lon0 = 105.90, lat1 = 38.75, lon1 = 106.45 },
  { key = "urumqi",     name = "乌鲁木齐", lat0 = 43.40, lon0 = 86.80, lat1 = 44.30, lon1 = 87.90 },
  { key = "lhasa",      name = "拉萨",     lat0 = 29.30, lon0 = 90.70, lat1 = 30.10, lon1 = 91.50 },
  { key = "china",      name = "全国",     lat0 = 15.5,  lon0 = 72.0,  lat1 = 55.5,  lon1 = 136.5 },
}

M.default_key = "shanghai"

function M.get(key)
  for _, c in ipairs(M.list) do
    if c.key == key then return c end
  end
  return M.get(M.default_key)
end

function M.index_of(key)
  for i, c in ipairs(M.list) do
    if c.key == key then return i end
  end
  return 1
end

function M.exists(key)
  for _, c in ipairs(M.list) do
    if c.key == key then return true end
  end
  return false
end

return M
