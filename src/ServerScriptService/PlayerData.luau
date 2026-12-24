--!strict
-- Saves settings, loadout and lifetime stats.
-- Stats are saved as additions to what is stored, so a failed load can never wipe progress.
-- Each batch has an ID, so a save that is retried is never counted twice.
local HttpService = game:GetService("HttpService")

local PlayerData = {}
PlayerData.__index = PlayerData
PlayerData.VERSION = 1
local TRIES = 4

local STATS = { "XP", "Kills", "Deaths", "Assists", "Wins", "Losses", "Matches" }
local MAX = 1e12

export type Data = { version: number, stats: { [string]: number }, settings: { [string]: number }, loadout: { [string]: number }, batch: string? }

local function count(value: any): number
	if type(value) ~= "number" or value ~= value then return 0 end
	return math.clamp(math.floor(value), 0, MAX)
end

local function numbers(source: any): { [string]: number }
	local clean = {}
	if type(source) == "table" then
		for key, value in source do
			if type(key) == "string" and type(value) == "number" and value == value and math.abs(value) < MAX then clean[key] = value end
		end
	end
	return clean
end

-- Turns anything read from the store into a complete, valid record.
function PlayerData.clean(raw: any): Data
	local source = if type(raw) == "table" then raw else {}
	local stored = if type(source.stats) == "table" then source.stats else {}
	local stats = {}
	for _, name in STATS do stats[name] = count(stored[name]) end
	return {
		version = PlayerData.VERSION, stats = stats, settings = numbers(source.settings), loadout = numbers(source.loadout),
		batch = if type(source.batch) == "string" then source.batch else nil,
	}
end

-- Returns the new record, or nil if there is nothing safe to write.
function PlayerData.merge(raw: any, batch: any): Data?
	if type(raw) == "table" and type(raw.version) == "number" and raw.version > PlayerData.VERSION then
		return nil -- written by a newer version of the game: leave it alone
	end
	local data = PlayerData.clean(raw)
	if data.batch == batch.id then return nil end -- already saved
	for name, amount in batch.stats do data.stats[name] = count(data.stats[name] + amount) end
	for key, value in batch.settings do data.settings[key] = value end
	for key, value in batch.loadout do data.loadout[key] = value end
	data.batch = batch.id
	return data
end

-- store needs GetAsync and UpdateAsync. wait is replaced in tests.
function PlayerData.new(store: any, wait: ((number) -> ())?)
	return setmetatable({ store = store, wait = wait or task.wait, sessions = {} :: { [number]: any } }, PlayerData)
end

local function emptyBatch()
	return { id = HttpService:GenerateGUID(false), stats = {}, settings = {}, loadout = {}, dirty = false }
end

function PlayerData.key(userId: number): string
	return "Player_" .. userId -- the user ID in the key lets Roblox handle deletion requests
end

function PlayerData.attempt(self: any, work: () -> any): (boolean, any)
	local ok, result
	for try = 1, TRIES do
		ok, result = pcall(work)
		if ok then return true, result end
		if try < TRIES then self.wait(2 ^ (try - 1)) end
	end
	return false, result
end

-- Always returns usable data. The second value is false if the store could not be read.
function PlayerData.load(self: any, userId: number): (Data, boolean)
	local session = self.sessions[userId]
	if not session then
		session = { batch = emptyBatch() }
		self.sessions[userId] = session
	end
	local ok, raw = self:attempt(function() return self.store:GetAsync(PlayerData.key(userId)) end)
	if not ok then warn(`[PlayerData] load failed for a player: {raw}`) end
	return PlayerData.clean(if ok then raw else nil), ok
end

function PlayerData.add(self: any, userId: number, stat: string, amount: number)
	local session = self.sessions[userId]
	if not session or not table.find(STATS, stat) or count(amount) == 0 then return end
	session.batch.stats[stat] = (session.batch.stats[stat] or 0) + count(amount)
	session.batch.dirty = true
end

function PlayerData.set(self: any, userId: number, section: string, name: string, value: number)
	local session = self.sessions[userId]
	if not session or (section ~= "settings" and section ~= "loadout") then return end
	session.batch[section][name] = value
	session.batch.dirty = true
end

function PlayerData.save(self: any, userId: number): boolean
	local session = self.sessions[userId]
	if not session then return true end
	while session.saving do self.wait(0.1) end
	-- a batch that failed before goes first, with its old ID
	local waiting = {}
	if session.failed then table.insert(waiting, session.failed) end
	if session.batch.dirty then
		table.insert(waiting, session.batch)
		session.batch = emptyBatch()
	end
	if #waiting == 0 then return true end
	session.saving = true
	session.failed = nil
	local good = true
	for i, batch in waiting do
		local ok, problem = self:attempt(function()
			return self.store:UpdateAsync(PlayerData.key(userId), function(old)
				local data = PlayerData.merge(old, batch)
				if data == nil then return nil end
				return data, { userId }
			end)
		end)
		if not ok then
			warn(`[PlayerData] save failed and will be retried: {problem}`)
			good = false
			session.failed = batch
			-- keep anything after it for the next try
			local later = waiting[i + 1]
			if later then
				for name, amount in later.stats do session.batch.stats[name] = (session.batch.stats[name] or 0) + amount end
				for _, section in { "settings", "loadout" } do
					for key, value in later[section] do
						if session.batch[section][key] == nil then session.batch[section][key] = value end
					end
				end
				session.batch.dirty = true
			end
			break
		end
	end
	session.saving = false
	return good
end

function PlayerData.release(self: any, userId: number): boolean
	local good = self:save(userId)
	self.sessions[userId] = nil
	return good
end

-- Saves everyone at the same time, for server shutdown.
function PlayerData.flush(self: any)
	local left = 0
	for userId in table.clone(self.sessions) do
		left += 1
		task.spawn(function()
			pcall(self.save, self, userId)
			left -= 1
		end)
	end
	while left > 0 do task.wait(0.1) end
end

-- An in-memory stand-in, so Studio tests can never touch live player data.
function PlayerData.memoryStore()
	local values = {}
	return {
		values = values,
		GetAsync = function(_, key) return values[key] end,
		UpdateAsync = function(_, key, change)
			local new = change(values[key])
			if new ~= nil then values[key] = new end
			return values[key]
		end,
	}
end

return PlayerData
