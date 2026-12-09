--!strict
-- 工房の見本の「NEW」のまとまりを1つの文字列にする。工房を開いたときにセーブの seenTemplates に覚え、
-- 新しい見本が増えて文字列が変わったら、画面左の「工房」ボタンに🆕を出す（サーバーとクライアントで同じ計算）

local Templates = require(script.Parent:WaitForChild("Templates"))

local TemplateNews = {}

function TemplateNews.Key(): string
	local names = {}
	for _, template in Templates :: any do
		if type(template) == "table" and template.new then
			table.insert(names, template.name)
		end
	end
	table.sort(names)
	return table.concat(names, "/")
end

return TemplateNews
