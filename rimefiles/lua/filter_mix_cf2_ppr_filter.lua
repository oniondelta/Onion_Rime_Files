--- @@ mix_cf2_ppr_filter
--[[
（bopomo_onion_double_mixin 系列）
合併 charset_filter2 和 punct_preedit_revise_filter，兩個 lua filter 太耗效能。
punct 下，附加 preedit 後面 prompt 缺漏之標示。
另修正 ascii_punct 下，分號(;)和冒號(:)無法變半形問題。
--]]

----------------------------------------------------------------------------------------

local drop_cand = require("filter_cand/drop_cand")
local change_preedit = require("filter_cand/change_preedit")
local change_comment = require("filter_cand/change_comment")

----------------------------------------------------------------------------------------
-- local M={}

-- local function init(env)
-- -- function M.init(env)
-- end

-- local function fini(env)
-- function M.fini(env)
-- end

--- 「tags_match」和 shcema 中的「tags:」建議擇其一使用。
local function tags_match(seg, env)
-- function M.tags_match(seg, env)
  local engine = env.engine
  local context = engine.context
  -- --- 以下「c_input」「c_f2_s」「o_ascii_punct」「seg_punct」為全域，會透到其他 lua 濾鏡，但此處限定 seg 範圍判別，因此其他 lua filter 不能使用，會判別錯誤。
  -- c_input = context.input
  -- c_f2_s = context:get_option("character_range_bhjm")
  -- o_ascii_punct = context:get_option("ascii_punct")
  local seg_abc = seg:has_tag("abc")
  local seg_reverse = seg:has_tag("reverse2_lookup")
  seg_punct = seg:has_tag("punct")
  return seg_abc or seg_punct or seg_reverse
  -- return seg_abc or seg_punct
  -- return seg_punct
end

local function filter(inp, env)
-- function M.func(inp, env)
  local engine = env.engine
  local context = engine.context
  local c_input = context.input
  -- local caret_pos = context.caret_pos
  -- local comp = context.composition
  -- local seg = comp:back()
  -- local promp = comp:get_prompt()  -- 都為""空碼？
  -- local start = context:get_preedit().sel_start
  -- local _end = context:get_preedit().sel_end
  local c_f2_s = context:get_option("character_range_bhjm")
  local o_ascii_punct = context:get_option("ascii_punct")
  -- local c_preedit = context:get_preedit()
  -- local c_preedit_text = string.gsub(c_preedit.text, "‸", "") or "xxxxxxx"  -- 末尾"‸"佔4個字元：string.sub(c_preedit_text, 1, -4)

  if not seg_punct then
  -- if seg_reverse or seg_reverse then
    local tran = c_f2_s and Translation(drop_cand, inp, "᰼᰼") or inp
    for cand in tran:iter() do
      yield(cand)
    end
  -- if seg_punct then
  else
    --- c_input == "`" 等同於 string.match(c_input, "^`$")。
    local check_ap = o_ascii_punct and (c_input == "'" or string.match(c_input, "[^=']'$"))
    -- local check_1 = c_input == "`" or string.match(c_input, "[^=`]`$")
    local check_3 = o_ascii_punct and (c_input == ";" or string.match(c_input, "[^=];$"))
    local check_4 = o_ascii_punct and (c_input == ";;" or string.match(c_input, "[^=];;$"))
    local check_5 = string.match(c_input, "=./$")
    for cand in inp:iter() do
      local cand_text = cand.text
      yield(check_ap and Candidate("simp_apostrophe", cand.start, cand._end, "'", "〔半角〕") or
            --- 下一項改用「commit:」+「opencc 標註〔半角〕」實現。
            -- check_1 and Candidate("simp_apostrophe", cand.start, cand._end, "`", "〔半角〕") or  -- 防止 seg_abc(中文)誤按「`」後上屏，且同時可連續「``」輸出。
            --- 下一項改用「'/」鍵位。
            -- check_1 and cand_text == "`" and change_preedit(cand, cand.preedit .. "\t《特殊功能集》▶") or
            check_3 and cand_text == "；" and Candidate("simp_semicolon", cand.start, cand._end, ";", "〔半角〕") or
            check_4 and cand_text == "：" and Candidate("simp_colon", cand.start, cand._end, ":", "〔半角〕") or
            check_5 and cand_text == "\t" and change_comment(cand, "〔Tab製表符〕") or
            cand
           )
    end
  end

end

-- return { func = filter }
return { func = filter, tags_match = tags_match }
-- return { init = init, func = filter }
-- return { init = init, func = filter, tags_match = tags_match }
-- return M