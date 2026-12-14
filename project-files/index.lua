-- 航班光点：桌面摆件。平时只画当前城市的航班光点，没有呼号、没有高度、没有航线。
-- 第一次打开先选城市；之后在地图上点一下角标（或按 OK / 上下键）进入设置换城市。
-- 每个周期按当前城市的经纬框取一次数，整帧重画；残影就是尾迹。
-- 失败或 429 时画面不动，只在左上角点一个灰点，下一个周期成功就清掉。
local Config = require("app.config")
local Cities = require("app.cities")
local OpenSky = require("app.opensky")
local Render = require("app.render")
local Keys = require("app.keys")
local Strings = require("app.strings")
local Picker = require("app.picker")

local planes = {}            -- 最近一次成功取到的飞机（失败或换城市时清空，免得图上留着别的城市的点）
local error_state = false
local fetching = false
local timer                  -- 下一次刷新的定时器
local job                    -- 在飞的请求
local retry_in = 0           -- 请求发不出去时逐次加长的重试间隔

local city_key = nil         -- 当前城市；nil 表示还没选过
local screen = "map"         -- "map" | "settings" | "picker"
local pick_from = "map"      -- 从哪一屏进的选城市，返回时回哪儿

local function camera()
  return Cities.get(city_key)
end

local function schedule(ctx, sec)
  if timer then timer:cancel() end
  timer = ctx:after(sec * 1000, fetch)
end

local function set_error(ctx)
  if not error_state then
    error_state = true
    ctx:invalidate()
  end
end

-- 先把下一周期排上，再动画面：任何一次完成都保证之后还会再取。
function fetch(ctx)
  if fetching then return end
  fetching = true
  job = ctx.net:request({
    url = OpenSky.url(camera()),
    timeout_ms = Config.request_timeout_ms,
  }, function(c, res)
    fetching = false
    job = nil
    retry_in = 0
    schedule(c, Config.refresh_sec)
    if res.ok and res.status == 200 then
      local list = OpenSky.parse(c.json, res.body)
      if list then
        planes = list
        error_state = false
        c:invalidate()
        return
      end
    end
    -- 429、断网、正文不对：都不清屏，只在左上角留一个灰点。
    set_error(c)
  end)

  if not job then
    -- 请求没发出去（例如上一个请求还没释放）：过一会儿再试，不按秒轰炸服务器。
    fetching = false
    retry_in = math.min(retry_in + 15, 60)
    set_error(ctx)
    schedule(ctx, retry_in)
  end
end

-- 换城市：清空旧点、马上按新范围取一次，并记住选择。
local function choose_city(ctx, key)
  if city_key == key then return end
  city_key = key
  planes = {}
  error_state = false
  ctx.state.city = key
  ctx:save_state()
  if job then job:cancel() job = nil fetching = false end
  if timer then timer:cancel() timer = nil end
  fetch(ctx)
end

-- 存档只放画面需要的几项，开机直接装回：一打开就是上次的城市和画面。
local function restore(ctx, saved)
  if type(saved) ~= "table" then return end
  if type(saved.city) == "string" and Cities.exists(saved.city) then city_key = saved.city end
  if type(saved.planes) == "table" then
    local list = {}
    for i = 1, math.min(#saved.planes, 64) do
      local p = saved.planes[i]
      if type(p) == "table" and type(p.lat) == "number" and type(p.lon) == "number" then
        list[#list + 1] = {
          lat = p.lat,
          lon = p.lon,
          alt_baro = type(p.alt_baro) == "number" and p.alt_baro or nil,
        }
      end
    end
    planes = list
  end
  if type(saved.error) == "boolean" then error_state = saved.error end
end

function on_load(ctx)
  Strings.set_locale(ctx.i18n and ctx.i18n.locale)
  Picker.load(ctx)
  restore(ctx, ctx.state)
  -- 第一次打开：先选城市，选完才开始联网。
  screen = city_key and "map" or "picker"
  ctx.net:keep_wifi(Config.wifi_hold_ms)
  if city_key then
    Picker.set_page_for(city_key)
    fetch(ctx)
  end
end

function on_draw(ctx, g)
  if screen == "map" then
    Render.frame(ctx, g, Config, planes, camera(), { error = error_state })
    -- 只有触摸机型才需要那个小齿轮；按键机型用 OK 进设置。
    if ctx.ui then Keys.draw(ctx, g) end
  elseif screen == "picker" then
    Picker.draw(ctx, g, { from = pick_from, current = city_key })
  else
    Picker.settings_draw(ctx, g, { current = city_key })
  end
end

-- 返回键：在选城市或设置里回上一屏并返回 true；在地图这一层返回 false，交给系统退出应用。
local function back(ctx)
  if screen == "map" then return false end
  if screen == "picker" and pick_from == "settings" then
    screen = "settings"
  elseif screen == "picker" then
    -- 首次使用还没选过城市，没有可以退回去的地方，就停在选择页。
    if city_key then screen = "map" end
  else
    screen = "map"
  end
  ctx:invalidate("full")
  return true
end

function on_input(ctx, ev)
  if screen == "picker" then
    local id, action, v = Picker.input(ctx, ev)
    if action == "city" then
      choose_city(ctx, v)
      screen = "map"
      ctx:invalidate("full")
      return true
    end
    if action == "back" then return back(ctx) end
    return id ~= nil
  end

  if screen == "settings" then
    local id, action = Picker.settings_input(ctx, ev)
    if action == "back" then return back(ctx) end
    if action == "city" then
      pick_from = "settings"
      Picker.set_page_for(city_key or Cities.default_key)
      screen = "picker"
      ctx:invalidate("full")
      return true
    end
    if action == "map" then
      screen = "map"
      ctx:invalidate("full")
      return true
    end
    return id ~= nil
  end

  -- 地图：只接一个进设置的入口（按键用 OK / 上下，触摸点右下角的小齿轮），其余交给系统。
  if ev.type == "key" then
    if ev.phase ~= "up" then return true end
    if ev.key == "back" then return back(ctx) end
    if ev.key == "ok" or ev.key == "up" or ev.key == "down" then
      pick_from = "settings"
      screen = "settings"
      ctx:invalidate("full")
    end
    return true
  end

  if ev.phase == "up" and (ev.gesture == "tap" or ev.gesture == "double_tap") then
    local r = Keys.box(ctx)
    if ev.x >= r.x and ev.x < r.x + r.w and ev.y >= r.y and ev.y < r.y + r.h then
      pick_from = "settings"
      screen = "settings"
      ctx:invalidate("full")
      return true
    end
  end
  return true
end

function on_leave(ctx)
  if timer then timer:cancel() timer = nil end
  if job then job:cancel() job = nil end
  ctx.state.city = city_key
  ctx.state.planes = planes
  ctx.state.error = error_state
  ctx:save_state()
  -- 刚存完就关掉，别让自动全刷在退出前来闪一下。
  ctx:defer_full_refresh(4000)
end
