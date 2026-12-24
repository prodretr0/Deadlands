-- Runs every module in Cases. During a playtest, on the server:
--   require(game.ServerStorage.UnitTest.RunUnitTest)()
local function show(value) return if type(value) == "string" then `"{value}"` else tostring(value) end
local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for key, value in a do if not same(value, b[key]) then return false end end
	for key in b do if a[key] == nil then return false end end
	return true
end
local expect = {
	equal = function(a, b) if a ~= b then error(`expected {show(b)}, got {show(a)}`, 2) end end,
	truthy = function(a) if not a then error(`expected something truthy, got {show(a)}`, 2) end end,
	falsy = function(a) if a then error(`expected something falsy, got {show(a)}`, 2) end end,
	near = function(a, b, margin) if math.abs(a - b) > (margin or 1e-4) then error(`expected about {b}, got {a}`, 2) end end,
	deepEqual = function(a, b) if not same(a, b) then error("tables differ", 2) end end,
}

return function()
	local passed, failures = 0, {}
	for _, case in script.Parent.Cases:GetChildren() do
		require(case)({
			expect = expect,
			test = function(name, run)
				local ok, problem = xpcall(run, debug.traceback)
				if ok then passed += 1 else table.insert(failures, `{case.Name} > {name}: {problem}`) end
			end,
		})
	end
	return { passed = passed, failed = #failures, failures = failures }
end
