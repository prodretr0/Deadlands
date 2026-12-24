--!strict
-- Whether anyone at the eyes could see any of the points.
local Sight = {}

function Sight.visible(eyes: { Vector3 }, points: { Vector3 }, blocked: (Vector3, Vector3) -> boolean): boolean
	for _, eye in eyes do
		for _, point in points do
			if not blocked(eye, point) then return true end
		end
	end
	return false
end

return Sight
