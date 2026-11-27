--!strict
-- Per-game 2-5 step Studio Play-mode smoke tour manifest.
-- Customize stations and expected state assertions for each 1-Week MVP.

export type TourStep = {
	id: string,
	description: string,
	stationId: string?,
	navigationTarget: Vector3?,
	waitSec: number,
}

local QaTour = {}

QaTour.STEPS = {
	{
		id = "spawn_idle",
		description = "Verify spawn state and zero startup console errors",
		stationId = nil,
		navigationTarget = nil,
		waitSec = 1.0,
	},
} :: { TourStep }

return QaTour
