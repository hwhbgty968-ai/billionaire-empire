--!strict
--[[
	NewsService.luau
	Lightweight in-memory AVERON News & Market Feed.
	Records truthful headlines generated strictly by actual server events:
	World Events, ASX earnings/swings, dividend distributions, and rival business activity.
]]

export type NewsItem = {
	Id: string,
	Category: string, -- "Market" | "World" | "Business" | "City"
	Headline: string,
	Summary: string,
	Timestamp: number,
}

local NewsService = {}

local MAX_HEADLINES = 20
local _headlines: { NewsItem } = {}
local _seq = 0

function NewsService.Publish(category: string, headline: string, summary: string)
	_seq += 1
	local item: NewsItem = {
		Id = "NEWS_" .. tostring(_seq),
		Category = category,
		Headline = string.sub(headline, 1, 96),
		Summary = string.sub(summary, 1, 200),
		Timestamp = os.time(),
	}
	table.insert(_headlines, 1, item)
	while #_headlines > MAX_HEADLINES do
		table.remove(_headlines)
	end
end

function NewsService.GetFeed(): { NewsItem }
	local out: { NewsItem } = {}
	for i, item in ipairs(_headlines) do
		out[i] = item
	end
	return out
end

function NewsService.Init()
	if #_headlines == 0 then
		NewsService.Publish(
			"City",
			"AVERON Stock Exchange Opens for Trading",
			"10 leading AVERON companies across 6 sectors are live on the ASX. All trades use fictional in-game currency."
		)
	end
end

return NewsService
