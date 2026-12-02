--!strict
-- 季節イベントの期間（日本時間の日付で自動的に切り替わる）

local Season = {}

-- 日本時間の今日（daysAhead 日後）の月・日
function Season.TodayJST(daysAhead: number?): (number, number)
	local t = os.date("!*t", math.floor(workspace:GetServerTimeNow()) + 9 * 3600 + (daysAhead or 0) * 86400) :: any
	return t.month, t.day
end

-- その月・日が季節の期間に入っているか
function Season.IsActiveOn(season: string, month: number, day: number): boolean
	-- 冬のイベント：12月1日〜1月7日
	if season == "winter" then
		return month == 12 or (month == 1 and day <= 7)
	end
	-- お正月：1月1日〜1月7日（冬の期間の中に重なる）
	if season == "newyear" then
		return month == 1 and day <= 7
	end
	-- クリスマス：12月24日〜25日（冬の期間の中に重なる）
	if season == "christmas" then
		return month == 12 and (day == 24 or day == 25)
	end
	-- 初売り：1月1日〜3日（お正月の中）
	if season == "hatsuuri" then
		return month == 1 and day <= 3
	end
	-- バレンタイン：2月1日〜14日
	if season == "valentine" then
		return month == 2 and day <= 14
	end
	-- 春（ひなまつり〜ホワイトデー）：3月1日〜14日
	if season == "spring" then
		return month == 3 and day <= 14
	end
	-- 大みそか：12月31日
	if season == "omisoka" then
		return month == 12 and day == 31
	end
	return false
end

function Season.IsActive(season: string?): boolean
	if season == nil then
		return true
	end
	local month, day = Season.TodayJST()
	return Season.IsActiveOn(season, month, day)
end

-- 明日（日本時間）が季節の期間に入っているか
function Season.IsActiveTomorrow(season: string): boolean
	local month, day = Season.TodayJST(1)
	return Season.IsActiveOn(season, month, day)
end

return Season
