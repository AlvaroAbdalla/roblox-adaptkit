-- Recipe: Turn particle effects down on slow devices
-- Use when: a game looks good but runs badly on older phones
-- Put in: StarterPlayerScripts, as a LocalScript
-- Tried on: Studio, as a PC

-- Give any ParticleEmitter the tag "AdaptiveEffect" in Studio. Its Rate in
-- Studio is used at full quality and lowered from there.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AdaptKit = require(ReplicatedStorage:WaitForChild("AdaptKit"))

local TAG = "AdaptiveEffect"

local quality = AdaptKit.Quality.new({ levels = { 0.1, 0.4, 1 } })
local fullRates: { [ParticleEmitter]: number } = {}

local function add(emitter: Instance)
	if emitter:IsA("ParticleEmitter") and not fullRates[emitter] then
		fullRates[emitter] = emitter.Rate
		emitter.Rate *= quality:get()
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(emitter)
	fullRates[emitter] = nil
end)
for _, emitter in CollectionService:GetTagged(TAG) do
	add(emitter)
end

quality:observe(function(amount)
	for emitter, fullRate in fullRates do
		emitter.Rate = fullRate * amount
	end
end)
quality:start()
