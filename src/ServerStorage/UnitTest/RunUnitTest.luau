-- Runs the cases in ServerStorage.UnitTest.Cases. A case module returns function(t), using t.test(name, fn) and t.expect.
-- Usage: require(ServerStorage.UnitTest.RunUnitTest)(filter), on the server during a playtest.
local expect = {}
function expect.equal(actual, expected)
	if actual ~= expected then error(`expected {expected}, got {actual}`, 2) end
end
function expect.near(actual, expected, tolerance)
	if type(actual) ~= "number" or not (math.abs(actual - expected) <= tolerance) then error(`expected {expected} within {tolerance}, got {actual}`, 2) end
end
function expect.truthy(value)
	if not value then error(`expected truthy, got {value}`, 2) end
end
function expect.falsy(value)
	if value then error(`expected falsy, got {value}`, 2) end
end

return function(filter: string?)
	local result = { passed = 0, failed = 0, failures = {} }
	for _, module in script.Parent.Cases:GetChildren() do
		if filter and not string.find(module.Name, filter, 1, true) then continue end
		local ok, message = pcall(function()
			(require(module) :: any)({
				expect = expect,
				test = function(name, fn)
					local passed, why = pcall(fn)
					if passed then
						result.passed += 1
					else
						result.failed += 1
						table.insert(result.failures, `{module.Name} > {name}: {why}`)
					end
				end,
			})
		end)
		if not ok then
			result.failed += 1
			table.insert(result.failures, `{module.Name}: {message}`)
		end
	end
	return result
end
