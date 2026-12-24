--!strict
-- The only way anyone loses health. Server only: clients never report damage or kills.
-- Guns, grenades and bots queue hits here, and they are applied after the simulation step.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Rules = require(script.Parent:WaitForChild("CombatRules"))

local Damage = {}
Damage.CREDIT_TIME = 10 -- a hit this recent still earns the kill, even if the victim resets or leaves
Damage.ASSIST_DAMAGE = 25

type Hit = { root: BasePart, attacker: number, amount: number, source: string, head: boolean }
type Record = { amount: number, at: number, source: string, head: boolean }

local queue: { Hit } = {}
-- Not a weak table: Luau can drop weak entries for instances that still exist, which would lose kills.
local history: { [BasePart]: { [number]: Record } } = {}

local function add(player: Player?, name: string)
	if player then player:SetAttribute(name, ((player:GetAttribute(name) or 0) :: number) + 1) end
end

function Damage.deal(root: BasePart, attacker: number, amount: number, source: string, head: boolean?)
	if not RunService:IsServer() then return end
	if amount ~= amount or amount <= 0 or amount == math.huge then return end
	table.insert(queue, { root = root, attacker = attacker, amount = amount, source = source, head = head == true })
end

function Damage.record(root: BasePart, attacker: number, amount: number, source: string, head: boolean, now: number)
	local records = history[root]
	if not records then
		records = {}
		history[root] = records
		-- kept briefly, because a leaver's character can be gone before their last hit is scored
		root.Destroying:Once(function() task.delay(5, function() history[root] = nil end) end)
	end
	local old = records[attacker]
	-- damage from long ago does not count toward an assist
	local before = if old and now - old.at <= Damage.CREDIT_TIME then old.amount else 0
	records[attacker] = { amount = before + amount, at = now, source = source, head = head }
end

-- Works out who earned a kill. selfId is left out, so nobody is credited for hurting themselves.
function Damage.credit(root: BasePart, selfId: number, now: number): (number?, Record?, { number })
	local killer: number?, best: Record?, assists = nil, nil, {}
	for attacker, record in history[root] or {} :: any do
		if attacker == selfId or now - record.at > Damage.CREDIT_TIME then continue end
		if best == nil or record.at > best.at then killer, best = attacker, record end
	end
	for attacker, record in history[root] or {} :: any do
		if attacker == selfId or attacker == killer or now - record.at > Damage.CREDIT_TIME then continue end
		if record.amount >= Damage.ASSIST_DAMAGE then table.insert(assists, attacker) end
	end
	return killer, best, assists
end

function Damage.lastAttacker(root: BasePart, now: number): (number?, number?)
	local killer, record = Damage.credit(root, 0, now)
	return killer, record and record.at
end

function Damage.forget(root: BasePart)
	history[root] = nil
end

function Damage.flush(now: number)
	if #queue == 0 then return end
	local hits = queue
	queue = {}
	for _, hit in hits do
		local model = hit.root.Parent
		local humanoid = model and model:FindFirstChildOfClass("Humanoid")
		if not model or not humanoid or humanoid.Health <= 0 then continue end
		if now < ((hit.root:GetAttribute("ProtectedUntil") or 0) :: number) then continue end

		local amount = hit.amount
		local shield = if humanoid:GetAttribute("Shielded") then (humanoid:GetAttribute("ShieldHP") or 0) :: number else 0
		local through, left = Rules.absorb(shield, amount)
		if through < amount then humanoid:SetAttribute("ShieldHP", left) end
		local before = humanoid.Health
		if through > 0 then humanoid:TakeDamage(through) end -- a ForceField (god mode) still blocks this
		local dealt = (amount - through) + math.max(before - humanoid.Health, 0)
		if dealt <= 0 then continue end
		Damage.record(hit.root, hit.attacker, dealt, hit.source, hit.head, now)

		-- Feedback goes on the Player, which is never predicted, so it cannot cause a rollback.
		local attacker = Players:GetPlayerByUserId(hit.attacker)
		local victim = Players:GetPlayerFromCharacter(model :: Model)
		if attacker ~= victim then
			add(attacker, "HitCount")
			if hit.head then add(attacker, "HeadCount") end
		end
		if victim then
			local from = attacker and attacker.Character and attacker.Character:FindFirstChild("HumanoidRootPart")
			if not from then
				local bots = workspace:FindFirstChild("Bots")
				for _, bot in if bots then bots:GetChildren() else {} do
					if bot:GetAttribute("BotId") == hit.attacker then from = bot:FindFirstChild("HumanoidRootPart") end
				end
			end
			victim:SetAttribute("HurtFrom", if from then (from :: BasePart).Position else hit.root.Position)
			add(victim, "HurtCount")
		end
	end
end

return Damage
