--!strict
-- Token bucket: allows short bursts, then a steady rate. One limiter per remote.
local RateLimiter = {}
RateLimiter.__index = RateLimiter

export type RateLimiter = typeof(setmetatable({} :: {
	rate: number, burst: number, clock: () -> number, buckets: { [any]: { tokens: number, at: number } },
}, RateLimiter))

function RateLimiter.new(rate: number, burst: number, clock: (() -> number)?): RateLimiter
	return setmetatable({ rate = rate, burst = burst, clock = clock or os.clock, buckets = {} }, RateLimiter)
end

function RateLimiter.allow(self: RateLimiter, key: any): boolean
	local now = self.clock()
	local bucket = self.buckets[key]
	if not bucket then
		bucket = { tokens = self.burst, at = now }
		self.buckets[key] = bucket
	end
	bucket.tokens = math.min(self.burst, bucket.tokens + (now - bucket.at) * self.rate)
	bucket.at = now
	if bucket.tokens < 1 then return false end
	bucket.tokens -= 1
	return true
end

function RateLimiter.forget(self: RateLimiter, key: any)
	self.buckets[key] = nil
end

return RateLimiter
