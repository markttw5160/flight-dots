-- 选城市页和设置页。都用 ctx.ui 界面库：控件每帧重新声明，焦点和命中由库负责。
-- 选城市是分页列表（一页 6 条，翻页而不滚动）；设置页只有一块信息和两个按钮。
-- 没有 ui 能力的设备仍能画地图，只是进不了这两屏（地图上也不会画齿轮入口）。
local Cities = require("app.cities")
local Strings = require("app.strings")

local M = {}
local ui, S, F
local page = 1                  -- 选城市页的当前页
local ready = false

local PER_PAGE = 6              -- 每页行数：按内容定，不按屏幕凑

function M.load(ctx)
  S = {
    xs = 4, sm = 8, md = 16, lg = 24,
    margin = 16, radius = 8, radius_lg = 16,
    line = 2, hit = 44,
  }
  F = {
    title = ctx.fonts:size(30),
    body = ctx.fonts:size(24),
    small = ctx.fonts:size(20),
  }
  S.control = math.max(S.hit, F.body.line_height + 2 * S.sm)
  if ctx.ui then
    ui = ctx.ui:create()
    ready = true
  end
end

function M.ready() return ready end

-- 一行的样子：城市名在左；选中反白，焦点描边。
local function draw_city_row(g, r, item, st)
  local ink = 15
  if st.selected then
    g:rect(r.x, r.y + S.xs, r.w, r.h - 2 * S.xs, { fill = true, radius = S.radius })
    ink = 0
  elseif st.focused then
    g:rect(r.x, r.y + S.xs, r.w, r.h - 2 * S.xs, { radius = S.radius, line_width = S.line })
  end
  g:text(r.x + S.md, r.y + r.h // 2, item.name, { font = F.body, color = ink, valign = "middle" })
end

-- 打开选城市页：翻到当前城市所在的那一页。
function M.set_page_for(key)
  page = (Cities.index_of(key) - 1) // PER_PAGE + 1
end

-- 选城市页。
function M.draw(ctx, g, opts)
  if not ready then
    g:clear()
    local W, H = g:size()
    g:text_box(0, H // 2 - 20, W, 40, Strings.t("pick_title"),
      { font = F.title, align = "center", valign = "middle" })
    return
  end
  local W, H = g:size()
  local row_h = S.control + 2 * S.xs
  local pages = math.max(1, (#Cities.list + PER_PAGE - 1) // PER_PAGE)
  if page > pages then page = pages end

  ui:begin_frame(g)
  ui:column("pick", { x = 0, y = 0, w = W, h = H, padding = S.margin, gap = S.lg, children = {
    { kind = "label", id = "title", text = Strings.t("pick_title"), font = F.title, bold = true, h = "fit" },
    { kind = "list", id = "cities", h = PER_PAGE * row_h, row_h = row_h, count = #Cities.list,
      page = page, selected = Cities.index_of(opts.current or Cities.default_key),
      draw = function(gg, r, i, st) draw_city_row(gg, r, Cities.list[i], st) end },
    { kind = "pager", id = "pg", h = S.control, page = page, pages = pages },
    { kind = "label", id = "hint", text = Strings.t(ctx.input.pointer and "hint_touch" or "hint_keys"),
      font = F.small, h = "fit" },
  } })
  ui:end_frame()
end

-- 设置页：标题 + 当前城市 + 换城市 / 回地图。
function M.settings_draw(ctx, g, opts)
  if not ready then return end
  local W, H = g:size()
  ui:begin_frame(g)
  ui:column("set", { x = 0, y = 0, w = W, h = H, padding = S.margin, gap = S.lg, children = {
    { kind = "label", id = "title", text = Strings.t("settings_title"), font = F.title, bold = true, h = "fit" },
    { kind = "column", border = true, radius = S.radius_lg, padding = { S.md, S.md }, gap = S.xs, children = {
      { kind = "label", id = "city_label", text = Strings.t("settings_city"), font = F.small, h = "fit" },
      { kind = "label", id = "city_name", text = Cities.get(opts.current).name, font = F.body, bold = true, h = "fit" },
    } },
    { kind = "button", id = "change", text = Strings.t("settings_change"), h = S.control,
      radius = S.radius, emphasis = true },
    { kind = "spacer" },
    { kind = "button", id = "close", text = Strings.t("settings_back"), h = S.control, radius = S.radius },
  } })
  ui:end_frame()
end

-- 选城市页的输入。返回 id, action, 值：
--   "city" 选了某座城市（值 = key）；"back" 返回键；"none" 事件已被界面库用掉。
function M.input(ctx, ev)
  if not ready then return nil, "back" end
  local id, action, v = ui:handle_event(ev)
  if action == "change" and id == "pg" then
    page = v
    ctx:invalidate("full")            -- 翻页换整页内容，全刷
    return id, "none"
  end
  if action == "activate" and id == "cities" then
    return id, "city", Cities.list[v].key
  end
  if action then return id, "none" end
  if ev.type == "key" and ev.phase == "up" and ev.key == "back" then
    return nil, "back"
  end
  return nil, "none"
end

-- 设置页的输入：change 换城市、close 回地图、back 回地图。
function M.settings_input(ctx, ev)
  if not ready then return nil, "back" end
  local id, action = ui:handle_event(ev)
  if action == "activate" and id == "change" then return id, "city" end
  if action == "activate" and id == "close" then return id, "map" end
  if action then return id, "none" end
  if ev.type == "key" and ev.phase == "up" and ev.key == "back" then return nil, "back" end
  return nil, "none"
end

return M
