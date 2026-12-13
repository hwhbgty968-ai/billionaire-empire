--!strict
--[[
	GridMath.luau
	Pure math utilities for grid snapping, rotation normalization,
	plot boundary checks, and 2D/3D AABB collision checks.
]]

local GridMath = {}

function GridMath.Snap(value: number, step: number): number
	if step <= 0 then
		return value
	end
	return math.floor((value / step) + 0.5) * step
end

function GridMath.NormalizeRotation(rotY: number): number
	local snapped = math.floor((rotY / 90) + 0.5) * 90
	local normalized = snapped % 360
	if normalized < 0 then
		normalized += 360
	end
	return normalized
end

function GridMath.GetRotatedFootprint(sizeX: number, sizeZ: number, rotY: number): (number, number)
	local norm = GridMath.NormalizeRotation(rotY)
	if norm == 90 or norm == 270 then
		return sizeZ, sizeX
	end
	return sizeX, sizeZ
end

function GridMath.IsInsidePlotBounds(
	localX: number,
	localY: number,
	localZ: number,
	sizeX: number,
	sizeY: number,
	sizeZ: number,
	rotY: number,
	plotSizeX: number,
	plotSizeZ: number,
	maxHeight: number
): boolean
	local effX, effZ = GridMath.GetRotatedFootprint(sizeX, sizeZ, rotY)
	local halfPlotX = plotSizeX / 2
	local halfPlotZ = plotSizeZ / 2
	local halfItemX = effX / 2
	local halfItemZ = effZ / 2
	local epsilon = 0.05

	if (localX - halfItemX) < (-halfPlotX - epsilon) or (localX + halfItemX) > (halfPlotX + epsilon) then
		return false
	end
	if (localZ - halfItemZ) < (-halfPlotZ - epsilon) or (localZ + halfItemZ) > (halfPlotZ + epsilon) then
		return false
	end
	if localY < -epsilon or (localY + sizeY) > (maxHeight + epsilon) then
		return false
	end

	return true
end

function GridMath.BoxesOverlap(
	ax: number,
	ay: number,
	az: number,
	asx: number,
	asy: number,
	asz: number,
	bx: number,
	by: number,
	bz: number,
	bsx: number,
	bsy: number,
	bsz: number
): boolean
	local margin = 0.08 -- allow flush wall-to-wall / tile-to-tile adjacency
	local overlapX = math.abs(ax - bx) < ((asx + bsx) / 2 - margin)
	local overlapZ = math.abs(az - bz) < ((asz + bsz) / 2 - margin)
	-- Y is base elevation (bottom of item)
	local aTop = ay + asy
	local bTop = by + bsy
	local overlapY = (ay < bTop - margin) and (bTop > ay + margin) and (by < aTop - margin)
	return overlapX and overlapY and overlapZ
end

return GridMath
