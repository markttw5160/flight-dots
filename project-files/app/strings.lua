-- 界面文字的标签：城市名是数据（中文），界面提示跟系统语言走。
-- 全局只有 zh / en 两份；当前语言不是中文时都退回英文。
local M = {}

local T = {
  zh = {
    pick_title = "选择城市",
    pick_note = "地图和光点只显示这座城市的范围，之后可以在设置里更换。",
    settings_title = "设置",
    settings_city = "城市",
    settings_change = "更换城市",
    settings_back = "返回地图",
    back = "返回",
    ok = "确定",
    hint_touch = "点按选择",
    hint_keys = "上下键选择 · OK 确定 · 返回键退出",
    saved = "已保存",
  },
  en = {
    pick_title = "Choose a city",
    pick_note = "The map shows flights around this city only. You can change it in Settings.",
    settings_title = "Settings",
    settings_city = "City",
    settings_change = "Change city",
    settings_back = "Back to map",
    back = "Back",
    ok = "OK",
    hint_touch = "Tap to choose",
    hint_keys = "Up/Down to choose · OK to confirm · Back to exit",
    saved = "Saved",
  },
}

local lang = "zh"

-- on_load 里调用一次：跟着设备语言，缺的退到英文。
function M.set_locale(locale)
  lang = (type(locale) == "string" and locale:match("^zh")) and "zh" or "en"
end

function M.t(key)
  local pack = T[lang] or T.en
  return pack[key] or T.en[key] or key
end

return M
