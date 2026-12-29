-- Headless Roblox DataModel & 20-Player Simulation Runtime for Lune
-- Owned exclusively by qa-lead ("MALAM DI GEDUNG FIKOM")
-- Uses @lune/fs, @lune/luau, @lune/serde so unmodified Roblox Luau production scripts
-- run deterministically in headless tests without Roblox Studio.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")

local MockRoblox = {}

-- Weak-key registry mapping mock values to their Roblox typeof() name
local typeofRegistry = setmetatable({}, { __mode = "k" })

local function registerTypeof(obj: any, typeName: string): any
	typeofRegistry[obj] = typeName
	return obj
end

local function robloxTypeof(value: any): string
	local mapped = typeofRegistry[value]
	if mapped ~= nil then
		return mapped
	end
	if type(value) == "table" then
		local mt = getmetatable(value)
		if type(mt) == "table" and type(mt.__typeof) == "string" then
			return mt.__typeof
		end
	end
	return typeof(value)
end

-- ============================================================================
-- Vector2
-- ============================================================================
local Vector2 = {}
local Vector2MT = { __typeof = "Vector2" }

function Vector2.new(x: number?, y: number?)
	local vx = x or 0
	local vy = y or 0
	local self = setmetatable({
		X = vx,
		Y = vy,
	}, Vector2MT)
	return registerTypeof(self, "Vector2")
end

function Vector2MT:__index(key: string)
	if key == "x" then
		return self.X
	elseif key == "y" then
		return self.Y
	elseif key == "Magnitude" or key == "magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y)
	elseif key == "Unit" or key == "unit" then
		local mag = math.sqrt(self.X * self.X + self.Y * self.Y)
		if mag > 1e-9 then
			return Vector2.new(self.X / mag, self.Y / mag)
		end
		return Vector2.new(0, 0)
	elseif key == "Dot" then
		return function(a, b)
			return a.X * b.X + a.Y * b.Y
		end
	elseif key == "Cross" then
		return function(a, b)
			return a.X * b.Y - a.Y * b.X
		end
	elseif key == "Lerp" then
		return function(a, goal, alpha: number)
			return Vector2.new(a.X + (goal.X - a.X) * alpha, a.Y + (goal.Y - a.Y) * alpha)
		end
	end
	return nil
end

function Vector2MT.__add(a, b)
	return Vector2.new(a.X + b.X, a.Y + b.Y)
end

function Vector2MT.__sub(a, b)
	return Vector2.new(a.X - b.X, a.Y - b.Y)
end

function Vector2MT.__mul(a, b)
	if type(a) == "number" then
		return Vector2.new(a * b.X, a * b.Y)
	elseif type(b) == "number" then
		return Vector2.new(a.X * b, a.Y * b)
	end
	return Vector2.new(a.X * b.X, a.Y * b.Y)
end

function Vector2MT.__div(a, b)
	if type(b) == "number" then
		return Vector2.new(a.X / b, a.Y / b)
	end
	return Vector2.new(a.X / b.X, a.Y / b.Y)
end

function Vector2MT.__unm(a)
	return Vector2.new(-a.X, -a.Y)
end

function Vector2MT.__eq(a, b)
	return robloxTypeof(a) == "Vector2"
		and robloxTypeof(b) == "Vector2"
		and a.X == b.X
		and a.Y == b.Y
end

function Vector2MT:__tostring()
	return string.format("%g, %g", self.X, self.Y)
end

Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)
Vector2.xAxis = Vector2.new(1, 0)
Vector2.yAxis = Vector2.new(0, 1)

-- ============================================================================
-- Vector3
-- ============================================================================
local Vector3 = {}
local Vector3MT = { __typeof = "Vector3" }

function Vector3.new(x: number?, y: number?, z: number?)
	local self = setmetatable({
		X = x or 0,
		Y = y or 0,
		Z = z or 0,
	}, Vector3MT)
	return registerTypeof(self, "Vector3")
end

function Vector3MT:__index(key: string)
	if key == "x" then
		return self.X
	elseif key == "y" then
		return self.Y
	elseif key == "z" then
		return self.Z
	elseif key == "Magnitude" or key == "magnitude" then
		return math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
	elseif key == "Unit" or key == "unit" then
		local mag = math.sqrt(self.X * self.X + self.Y * self.Y + self.Z * self.Z)
		if mag > 1e-9 then
			return Vector3.new(self.X / mag, self.Y / mag, self.Z / mag)
		end
		return Vector3.new(0, 0, 0)
	elseif key == "Dot" then
		return function(a, b)
			return a.X * b.X + a.Y * b.Y + a.Z * b.Z
		end
	elseif key == "Cross" then
		return function(a, b)
			return Vector3.new(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
		end
	elseif key == "Lerp" then
		return function(a, goal, alpha: number)
			return Vector3.new(
				a.X + (goal.X - a.X) * alpha,
				a.Y + (goal.Y - a.Y) * alpha,
				a.Z + (goal.Z - a.Z) * alpha
			)
		end
	elseif key == "FuzzyEq" then
		return function(a, b, eps: number?)
			local e = eps or 1e-5
			return math.abs(a.X - b.X) <= e
				and math.abs(a.Y - b.Y) <= e
				and math.abs(a.Z - b.Z) <= e
		end
	elseif key == "Abs" then
		return function(a)
			return Vector3.new(math.abs(a.X), math.abs(a.Y), math.abs(a.Z))
		end
	elseif key == "Min" then
		return function(a, ...)
			local rx, ry, rz = a.X, a.Y, a.Z
			for i = 1, select("#", ...) do
				local v = select(i, ...)
				rx = math.min(rx, v.X)
				ry = math.min(ry, v.Y)
				rz = math.min(rz, v.Z)
			end
			return Vector3.new(rx, ry, rz)
		end
	elseif key == "Max" then
		return function(a, ...)
			local rx, ry, rz = a.X, a.Y, a.Z
			for i = 1, select("#", ...) do
				local v = select(i, ...)
				rx = math.max(rx, v.X)
				ry = math.max(ry, v.Y)
				rz = math.max(rz, v.Z)
			end
			return Vector3.new(rx, ry, rz)
		end
	elseif key == "Angle" then
		return function(a, b, axis)
			local denom = a.Magnitude * b.Magnitude
			if denom <= 1e-9 then
				return 0
			end
			local c = math.clamp(a:Dot(b) / denom, -1, 1)
			local ang = math.acos(c)
			if axis ~= nil then
				if a:Cross(b):Dot(axis) < 0 then
					ang = -ang
				end
			end
			return ang
		end
	end
	return nil
end

function Vector3MT.__add(a, b)
	return Vector3.new(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end

function Vector3MT.__sub(a, b)
	return Vector3.new(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end

function Vector3MT.__mul(a, b)
	if type(a) == "number" then
		return Vector3.new(a * b.X, a * b.Y, a * b.Z)
	elseif type(b) == "number" then
		return Vector3.new(a.X * b, a.Y * b, a.Z * b)
	end
	return Vector3.new(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end

function Vector3MT.__div(a, b)
	if type(b) == "number" then
		return Vector3.new(a.X / b, a.Y / b, a.Z / b)
	end
	return Vector3.new(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end

function Vector3MT.__unm(a)
	return Vector3.new(-a.X, -a.Y, -a.Z)
end

function Vector3MT.__eq(a, b)
	return robloxTypeof(a) == "Vector3"
		and robloxTypeof(b) == "Vector3"
		and a.X == b.X
		and a.Y == b.Y
		and a.Z == b.Z
end

function Vector3MT:__tostring()
	return string.format("%g, %g, %g", self.X, self.Y, self.Z)
end

Vector3.zero = Vector3.new(0, 0, 0)
Vector3.one = Vector3.new(1, 1, 1)
Vector3.xAxis = Vector3.new(1, 0, 0)
Vector3.yAxis = Vector3.new(0, 1, 0)
Vector3.zAxis = Vector3.new(0, 0, 1)

-- ============================================================================
-- CFrame (Full 3D Position + 3x3 Rotation Matrix)
-- ============================================================================
local CFrame = {}
local CFrameMT = { __typeof = "CFrame" }

local function makeCFrame(
	x: number,
	y: number,
	z: number,
	r00: number,
	r01: number,
	r02: number,
	r10: number,
	r11: number,
	r12: number,
	r20: number,
	r21: number,
	r22: number
)
	local self = setmetatable({
		X = x,
		Y = y,
		Z = z,
		r00 = r00,
		r01 = r01,
		r02 = r02,
		r10 = r10,
		r11 = r11,
		r12 = r12,
		r20 = r20,
		r21 = r21,
		r22 = r22,
	}, CFrameMT)
	return registerTypeof(self, "CFrame")
end

function CFrame.lookAt(at, lookAtPos, upVec)
	local up = upVec or Vector3.yAxis
	local forward = (lookAtPos - at)
	if forward.Magnitude <= 1e-9 then
		return makeCFrame(at.X, at.Y, at.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end
	local zAxis = (-forward).Unit
	local xAxis = up:Cross(zAxis)
	if xAxis.Magnitude <= 1e-9 then
		xAxis = Vector3.xAxis
	else
		xAxis = xAxis.Unit
	end
	local yAxis = zAxis:Cross(xAxis).Unit
	return makeCFrame(
		at.X,
		at.Y,
		at.Z,
		xAxis.X,
		yAxis.X,
		zAxis.X,
		xAxis.Y,
		yAxis.Y,
		zAxis.Y,
		xAxis.Z,
		yAxis.Z,
		zAxis.Z
	)
end

function CFrame.lookAlong(at, direction, upVec)
	return CFrame.lookAt(at, at + direction, upVec)
end

function CFrame.new(...)
	local n = select("#", ...)
	if n == 0 then
		return makeCFrame(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 1 then
		local pos = select(1, ...)
		return makeCFrame(pos.X, pos.Y, pos.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 2 then
		local pos, target = select(1, ...), select(2, ...)
		return CFrame.lookAt(pos, target)
	elseif n == 3 then
		local x, y, z = ...
		return makeCFrame(x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	elseif n == 7 then
		local x, y, z, qx, qy, qz, qw = ...
		local r00 = 1 - 2 * (qy * qy + qz * qz)
		local r01 = 2 * (qx * qy - qz * qw)
		local r02 = 2 * (qx * qz + qy * qw)
		local r10 = 2 * (qx * qy + qz * qw)
		local r11 = 1 - 2 * (qx * qx + qz * qz)
		local r12 = 2 * (qy * qz - qx * qw)
		local r20 = 2 * (qx * qz - qy * qw)
		local r21 = 2 * (qy * qz + qx * qw)
		local r22 = 1 - 2 * (qx * qx + qy * qy)
		return makeCFrame(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
	elseif n >= 12 then
		local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = ...
		return makeCFrame(x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22)
	end
	return makeCFrame(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end

function CFrame.fromEulerAnglesXYZ(rx: number, ry: number, rz: number)
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	local r00 = cy * cz
	local r01 = -cy * sz
	local r02 = sy
	local r10 = sx * sy * cz + cx * sz
	local r11 = -sx * sy * sz + cx * cz
	local r12 = -sx * cy
	local r20 = -cx * sy * cz + sx * sz
	local r21 = cx * sy * sz + sx * cz
	local r22 = cx * cy
	return makeCFrame(0, 0, 0, r00, r01, r02, r10, r11, r12, r20, r21, r22)
end

CFrame.Angles = CFrame.fromEulerAnglesXYZ

function CFrame.fromEulerAnglesYXZ(rx: number, ry: number, rz: number)
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	local r00 = cy * cz + sy * sx * sz
	local r01 = cz * sy * sx - cy * sz
	local r02 = cx * sy
	local r10 = cx * sz
	local r11 = cx * cz
	local r12 = -sx
	local r20 = cy * sx * sz - cz * sy
	local r21 = sy * sz + cy * cz * sx
	local r22 = cy * cx
	return makeCFrame(0, 0, 0, r00, r01, r02, r10, r11, r12, r20, r21, r22)
end

CFrame.fromOrientation = CFrame.fromEulerAnglesYXZ

function CFrame.fromAxisAngle(v, r: number)
	local axis = v.Unit
	local c = math.cos(r)
	local s = math.sin(r)
	local t = 1 - c
	local x, y, z = axis.X, axis.Y, axis.Z
	return makeCFrame(
		0,
		0,
		0,
		t * x * x + c,
		t * x * y - s * z,
		t * x * z + s * y,
		t * x * y + s * z,
		t * y * y + c,
		t * y * z - s * x,
		t * x * z - s * y,
		t * y * z + s * x,
		t * z * z + c
	)
end

function CFrame.fromMatrix(pos, vX, vY, vZ)
	local z = vZ or vX:Cross(vY).Unit
	return makeCFrame(pos.X, pos.Y, pos.Z, vX.X, vY.X, z.X, vX.Y, vY.Y, z.Y, vX.Z, vY.Z, z.Z)
end

function CFrameMT:__index(key: string)
	if key == "Position" or key == "p" then
		return Vector3.new(self.X, self.Y, self.Z)
	elseif key == "LookVector" then
		return Vector3.new(-self.r02, -self.r12, -self.r22)
	elseif key == "RightVector" or key == "XVector" then
		return Vector3.new(self.r00, self.r10, self.r20)
	elseif key == "UpVector" or key == "YVector" then
		return Vector3.new(self.r01, self.r11, self.r21)
	elseif key == "ZVector" then
		return Vector3.new(self.r02, self.r12, self.r22)
	elseif key == "Rotation" then
		return makeCFrame(
			0,
			0,
			0,
			self.r00,
			self.r01,
			self.r02,
			self.r10,
			self.r11,
			self.r12,
			self.r20,
			self.r21,
			self.r22
		)
	elseif key == "Inverse" then
		return function(cf)
			-- Transpose rotation + negate rotated translation
			local ix = -(cf.r00 * cf.X + cf.r10 * cf.Y + cf.r20 * cf.Z)
			local iy = -(cf.r01 * cf.X + cf.r11 * cf.Y + cf.r21 * cf.Z)
			local iz = -(cf.r02 * cf.X + cf.r12 * cf.Y + cf.r22 * cf.Z)
			return makeCFrame(
				ix,
				iy,
				iz,
				cf.r00,
				cf.r10,
				cf.r20,
				cf.r01,
				cf.r11,
				cf.r21,
				cf.r02,
				cf.r12,
				cf.r22
			)
		end
	elseif key == "ToWorldSpace" then
		return function(a, b)
			return a * b
		end
	elseif key == "ToObjectSpace" then
		return function(a, b)
			return a:Inverse() * b
		end
	elseif key == "PointToWorldSpace" then
		return function(a, v)
			return a * v
		end
	elseif key == "PointToObjectSpace" then
		return function(a, v)
			local dx, dy, dz = v.X - a.X, v.Y - a.Y, v.Z - a.Z
			return Vector3.new(
				a.r00 * dx + a.r10 * dy + a.r20 * dz,
				a.r01 * dx + a.r11 * dy + a.r21 * dz,
				a.r02 * dx + a.r12 * dy + a.r22 * dz
			)
		end
	elseif key == "VectorToWorldSpace" then
		return function(a, v)
			return Vector3.new(
				a.r00 * v.X + a.r01 * v.Y + a.r02 * v.Z,
				a.r10 * v.X + a.r11 * v.Y + a.r12 * v.Z,
				a.r20 * v.X + a.r21 * v.Y + a.r22 * v.Z
			)
		end
	elseif key == "VectorToObjectSpace" then
		return function(a, v)
			return Vector3.new(
				a.r00 * v.X + a.r10 * v.Y + a.r20 * v.Z,
				a.r01 * v.X + a.r11 * v.Y + a.r21 * v.Z,
				a.r02 * v.X + a.r12 * v.Y + a.r22 * v.Z
			)
		end
	elseif key == "Lerp" then
		return function(a, goal, alpha: number)
			local pos = a.Position:Lerp(goal.Position, alpha)
			local right = a.RightVector:Lerp(goal.RightVector, alpha)
			local up = a.UpVector:Lerp(goal.UpVector, alpha)
			if right.Magnitude <= 1e-6 then
				right = goal.RightVector
			else
				right = right.Unit
			end
			if up.Magnitude <= 1e-6 then
				up = goal.UpVector
			else
				up = up.Unit
			end
			local z = right:Cross(up)
			if z.Magnitude <= 1e-6 then
				z = goal.ZVector
			else
				z = z.Unit
			end
			up = z:Cross(right).Unit
			return CFrame.fromMatrix(pos, right, up, z)
		end
	elseif key == "GetComponents" or key == "components" then
		return function(a)
			return a.X, a.Y, a.Z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22
		end
	elseif key == "ToEulerAnglesXYZ" then
		return function(a)
			local ry = math.asin(math.clamp(a.r02, -1, 1))
			local rx = math.atan2(-a.r12, a.r22)
			local rz = math.atan2(-a.r01, a.r00)
			return rx, ry, rz
		end
	elseif key == "ToEulerAnglesYXZ" or key == "ToOrientation" then
		return function(a)
			local rx = math.asin(math.clamp(-a.r12, -1, 1))
			local ry = math.atan2(a.r02, a.r22)
			local rz = math.atan2(a.r10, a.r11)
			return rx, ry, rz
		end
	end
	return nil
end

function CFrameMT.__mul(a, b)
	if robloxTypeof(b) == "Vector3" then
		return Vector3.new(
			a.X + a.r00 * b.X + a.r01 * b.Y + a.r02 * b.Z,
			a.Y + a.r10 * b.X + a.r11 * b.Y + a.r12 * b.Z,
			a.Z + a.r20 * b.X + a.r21 * b.Y + a.r22 * b.Z
		)
	end
	local nx = a.X + a.r00 * b.X + a.r01 * b.Y + a.r02 * b.Z
	local ny = a.Y + a.r10 * b.X + a.r11 * b.Y + a.r12 * b.Z
	local nz = a.Z + a.r20 * b.X + a.r21 * b.Y + a.r22 * b.Z
	return makeCFrame(
		nx,
		ny,
		nz,
		a.r00 * b.r00 + a.r01 * b.r10 + a.r02 * b.r20,
		a.r00 * b.r01 + a.r01 * b.r11 + a.r02 * b.r21,
		a.r00 * b.r02 + a.r01 * b.r12 + a.r02 * b.r22,
		a.r10 * b.r00 + a.r11 * b.r10 + a.r12 * b.r20,
		a.r10 * b.r01 + a.r11 * b.r11 + a.r12 * b.r21,
		a.r10 * b.r02 + a.r11 * b.r12 + a.r12 * b.r22,
		a.r20 * b.r00 + a.r21 * b.r10 + a.r22 * b.r20,
		a.r20 * b.r01 + a.r21 * b.r11 + a.r22 * b.r21,
		a.r20 * b.r02 + a.r21 * b.r12 + a.r22 * b.r22
	)
end

function CFrameMT.__add(a, v)
	return makeCFrame(
		a.X + v.X,
		a.Y + v.Y,
		a.Z + v.Z,
		a.r00,
		a.r01,
		a.r02,
		a.r10,
		a.r11,
		a.r12,
		a.r20,
		a.r21,
		a.r22
	)
end

function CFrameMT.__sub(a, v)
	return makeCFrame(
		a.X - v.X,
		a.Y - v.Y,
		a.Z - v.Z,
		a.r00,
		a.r01,
		a.r02,
		a.r10,
		a.r11,
		a.r12,
		a.r20,
		a.r21,
		a.r22
	)
end

function CFrameMT.__eq(a, b)
	return robloxTypeof(a) == "CFrame"
		and robloxTypeof(b) == "CFrame"
		and math.abs(a.X - b.X) <= 1e-6
		and math.abs(a.Y - b.Y) <= 1e-6
		and math.abs(a.Z - b.Z) <= 1e-6
		and math.abs(a.r00 - b.r00) <= 1e-6
		and math.abs(a.r11 - b.r11) <= 1e-6
		and math.abs(a.r22 - b.r22) <= 1e-6
end

function CFrameMT:__tostring()
	return string.format("%g, %g, %g", self.X, self.Y, self.Z)
end

CFrame.identity = CFrame.new()

-- ============================================================================
-- Color3 & BrickColor
-- ============================================================================
local Color3 = {}
local Color3MT = { __typeof = "Color3" }

function Color3.new(r: number?, g: number?, b: number?)
	local self = setmetatable({
		R = r or 0,
		G = g or 0,
		B = b or 0,
	}, Color3MT)
	return registerTypeof(self, "Color3")
end

function Color3.fromRGB(r: number?, g: number?, b: number?)
	return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255)
end

function Color3.fromHSV(h: number, s: number, v: number)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p = v * (1 - s)
	local q = v * (1 - f * s)
	local t = v * (1 - (1 - f) * s)
	local m = i % 6
	if m == 0 then
		return Color3.new(v, t, p)
	elseif m == 1 then
		return Color3.new(q, v, p)
	elseif m == 2 then
		return Color3.new(p, v, t)
	elseif m == 3 then
		return Color3.new(p, q, v)
	elseif m == 4 then
		return Color3.new(t, p, v)
	end
	return Color3.new(v, p, q)
end

function Color3.fromHex(hex: string)
	local cleaned = string.gsub(hex, "^#", "")
	if #cleaned == 3 then
		local r = tonumber(string.sub(cleaned, 1, 1) .. string.sub(cleaned, 1, 1), 16) or 0
		local g = tonumber(string.sub(cleaned, 2, 2) .. string.sub(cleaned, 2, 2), 16) or 0
		local b = tonumber(string.sub(cleaned, 3, 3) .. string.sub(cleaned, 3, 3), 16) or 0
		return Color3.fromRGB(r, g, b)
	end
	local r = tonumber(string.sub(cleaned, 1, 2), 16) or 0
	local g = tonumber(string.sub(cleaned, 3, 4), 16) or 0
	local b = tonumber(string.sub(cleaned, 5, 6), 16) or 0
	return Color3.fromRGB(r, g, b)
end

function Color3MT:__index(key: string)
	if key == "r" then
		return self.R
	elseif key == "g" then
		return self.G
	elseif key == "b" then
		return self.B
	elseif key == "Lerp" then
		return function(a, goal, alpha: number)
			return Color3.new(
				a.R + (goal.R - a.R) * alpha,
				a.G + (goal.G - a.G) * alpha,
				a.B + (goal.B - a.B) * alpha
			)
		end
	elseif key == "ToHex" then
		return function(a)
			local r = math.clamp(math.floor(a.R * 255 + 0.5), 0, 255)
			local g = math.clamp(math.floor(a.G * 255 + 0.5), 0, 255)
			local b = math.clamp(math.floor(a.B * 255 + 0.5), 0, 255)
			return string.format("%02x%02x%02x", r, g, b)
		end
	elseif key == "ToHSV" then
		return function(a)
			local maxC = math.max(a.R, a.G, a.B)
			local minC = math.min(a.R, a.G, a.B)
			local d = maxC - minC
			local h = 0
			local s = if maxC == 0 then 0 else d / maxC
			local v = maxC
			if d > 1e-9 then
				if maxC == a.R then
					h = ((a.G - a.B) / d) % 6
				elseif maxC == a.G then
					h = (a.B - a.R) / d + 2
				else
					h = (a.R - a.G) / d + 4
				end
				h = h / 6
			end
			return h, s, v
		end
	end
	return nil
end

function Color3MT.__eq(a, b)
	return robloxTypeof(a) == "Color3"
		and robloxTypeof(b) == "Color3"
		and math.abs(a.R - b.R) <= 1e-5
		and math.abs(a.G - b.G) <= 1e-5
		and math.abs(a.B - b.B) <= 1e-5
end

function Color3MT:__tostring()
	return string.format("%g, %g, %g", self.R, self.G, self.B)
end

local BrickColor = {}
local BrickColorMT = { __typeof = "BrickColor" }

function BrickColor.new(val: any)
	local col = Color3.fromRGB(163, 162, 165)
	local name = "Medium stone grey"
	if robloxTypeof(val) == "Color3" then
		col = val
		name = "Custom"
	elseif type(val) == "string" then
		name = val
		local lower = string.lower(val)
		if lower == "white" then
			col = Color3.new(1, 1, 1)
		elseif lower == "black" or lower == "really black" then
			col = Color3.new(0.07, 0.07, 0.07)
		elseif lower == "bright red" or lower == "really red" or lower == "crimson" then
			col = Color3.fromRGB(196, 40, 28)
		elseif lower == "bright green" or lower == "lime green" then
			col = Color3.fromRGB(75, 151, 75)
		elseif lower == "bright blue" then
			col = Color3.fromRGB(13, 105, 172)
		elseif lower == "bright yellow" then
			col = Color3.fromRGB(245, 205, 48)
		end
	end
	local self = setmetatable({
		Name = name,
		Number = 194,
		Color = col,
		r = col.R,
		g = col.G,
		b = col.B,
	}, BrickColorMT)
	return registerTypeof(self, "BrickColor")
end

function BrickColor.White()
	return BrickColor.new("White")
end
function BrickColor.Black()
	return BrickColor.new("Black")
end
function BrickColor.Red()
	return BrickColor.new("Bright red")
end
function BrickColor.Green()
	return BrickColor.new("Bright green")
end
function BrickColor.Blue()
	return BrickColor.new("Bright blue")
end
function BrickColor.Yellow()
	return BrickColor.new("Bright yellow")
end
function BrickColor.Gray()
	return BrickColor.new("Medium stone grey")
end
function BrickColor.DarkGray()
	return BrickColor.new("Dark stone grey")
end
function BrickColor.random()
	return BrickColor.new("Medium stone grey")
end

-- ============================================================================
-- UDim, UDim2, Rect, Sequences, Ranges, TweenInfo, Ray, Params, Random, DateTime
-- ============================================================================
local UDim = {}
local UDimMT = { __typeof = "UDim" }

function UDim.new(scale: number?, offset: number?)
	local self = setmetatable({
		Scale = scale or 0,
		Offset = offset or 0,
	}, UDimMT)
	return registerTypeof(self, "UDim")
end

function UDimMT.__add(a, b)
	return UDim.new(a.Scale + b.Scale, a.Offset + b.Offset)
end

function UDimMT.__sub(a, b)
	return UDim.new(a.Scale - b.Scale, a.Offset - b.Offset)
end

function UDimMT.__eq(a, b)
	return robloxTypeof(a) == "UDim"
		and robloxTypeof(b) == "UDim"
		and a.Scale == b.Scale
		and a.Offset == b.Offset
end

local UDim2 = {}
local UDim2MT = { __typeof = "UDim2" }

function UDim2.new(a: any?, b: any?, c: number?, d: number?)
	local ux, uy
	if robloxTypeof(a) == "UDim" and robloxTypeof(b) == "UDim" then
		ux = a
		uy = b
	else
		ux = UDim.new(a or 0, b or 0)
		uy = UDim.new(c or 0, d or 0)
	end
	local self = setmetatable({
		X = ux,
		Y = uy,
		Width = ux,
		Height = uy,
	}, UDim2MT)
	return registerTypeof(self, "UDim2")
end

function UDim2.fromScale(xs: number?, ys: number?)
	return UDim2.new(xs or 0, 0, ys or 0, 0)
end

function UDim2.fromOffset(xo: number?, yo: number?)
	return UDim2.new(0, xo or 0, 0, yo or 0)
end

function UDim2MT:__index(key: string)
	if key == "Lerp" then
		return function(a, goal, alpha: number)
			return UDim2.new(
				a.X.Scale + (goal.X.Scale - a.X.Scale) * alpha,
				a.X.Offset + (goal.X.Offset - a.X.Offset) * alpha,
				a.Y.Scale + (goal.Y.Scale - a.Y.Scale) * alpha,
				a.Y.Offset + (goal.Y.Offset - a.Y.Offset) * alpha
			)
		end
	end
	return nil
end

function UDim2MT.__add(a, b)
	return UDim2.new(a.X + b.X, a.Y + b.Y)
end

function UDim2MT.__sub(a, b)
	return UDim2.new(a.X - b.X, a.Y - b.Y)
end

function UDim2MT.__eq(a, b)
	return robloxTypeof(a) == "UDim2" and robloxTypeof(b) == "UDim2" and a.X == b.X and a.Y == b.Y
end

local Rect = {
	new = function(a: any?, b: any?, c: number?, d: number?)
		if robloxTypeof(a) == "Vector2" and robloxTypeof(b) == "Vector2" then
			return registerTypeof(
				{ Min = a, Max = b, Width = b.X - a.X, Height = b.Y - a.Y },
				"Rect"
			)
		end
		local minV = Vector2.new(a or 0, b or 0)
		local maxV = Vector2.new(c or 0, d or 0)
		return registerTypeof(
			{ Min = minV, Max = maxV, Width = maxV.X - minV.X, Height = maxV.Y - minV.Y },
			"Rect"
		)
	end,
}

local NumberRange = {
	new = function(minVal: number, maxVal: number?)
		return registerTypeof(
			{ Min = minVal, Max = if maxVal ~= nil then maxVal else minVal },
			"NumberRange"
		)
	end,
}

local NumberSequenceKeypoint = {
	new = function(t: number, v: number, e: number?)
		return registerTypeof({ Time = t, Value = v, Envelope = e or 0 }, "NumberSequenceKeypoint")
	end,
}

local NumberSequence = {
	new = function(a: any, b: number?)
		local kps
		if type(a) == "table" and robloxTypeof(a) ~= "NumberSequenceKeypoint" then
			kps = a
		elseif type(a) == "number" then
			local v2 = if b ~= nil then b else a
			kps = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, v2) }
		else
			kps = { NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 0) }
		end
		return registerTypeof({ Keypoints = kps }, "NumberSequence")
	end,
}

local ColorSequenceKeypoint = {
	new = function(t: number, c: any)
		return registerTypeof({ Time = t, Value = c }, "ColorSequenceKeypoint")
	end,
}

local ColorSequence = {
	new = function(a: any, b: any?)
		local kps
		if robloxTypeof(a) == "Color3" then
			local c2 = if b ~= nil then b else a
			kps = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, c2) }
		elseif type(a) == "table" then
			kps = a
		else
			local w = Color3.new(1, 1, 1)
			kps = { ColorSequenceKeypoint.new(0, w), ColorSequenceKeypoint.new(1, w) }
		end
		return registerTypeof({ Keypoints = kps }, "ColorSequence")
	end,
}

local Ray = {
	new = function(origin, direction)
		return registerTypeof({
			Origin = origin,
			Direction = direction,
			Unit = { Origin = origin, Direction = direction.Unit },
		}, "Ray")
	end,
}

local Region3 = {
	new = function(minV, maxV)
		local size = maxV - minV
		local center = (minV + maxV) * 0.5
		return registerTypeof({ CFrame = CFrame.new(center), Size = size }, "Region3")
	end,
}

local PhysicalProperties = {
	new = function(
		density: any?,
		friction: number?,
		elasticity: number?,
		frictionWeight: number?,
		elasticityWeight: number?
	)
		return registerTypeof({
			Density = if type(density) == "number" then density else 0.7,
			Friction = friction or 0.3,
			Elasticity = elasticity or 0.5,
			FrictionWeight = frictionWeight or 1,
			ElasticityWeight = elasticityWeight or 1,
		}, "PhysicalProperties")
	end,
}

-- ============================================================================
-- Dynamic Enum System
-- ============================================================================
local Enum = {}
local enumTypesCache: { [string]: any } = {}

local function getOrCreateEnumType(typeName: string)
	local existing = enumTypesCache[typeName]
	if existing then
		return existing
	end
	local itemsMap: { [string]: any } = {}
	local itemsList: { any } = {}
	local nextValue = 0

	local enumTypeObj = {}
	local function getOrCreateItem(itemName: string, explicitVal: number?)
		local found = itemsMap[itemName]
		if found then
			return found
		end
		local val = if explicitVal ~= nil then explicitVal else nextValue
		nextValue = math.max(nextValue, val + 1)
		local item = registerTypeof(
			setmetatable({
				Name = itemName,
				Value = val,
				EnumType = enumTypeObj,
				IsA = function(_, cls: string)
					return cls == "EnumItem" or cls == typeName
				end,
			}, {
				__typeof = "EnumItem",
				__tostring = function(s)
					return string.format("Enum.%s.%s", typeName, s.Name)
				end,
			}),
			"EnumItem"
		)
		itemsMap[itemName] = item
		table.insert(itemsList, item)
		return item
	end

	setmetatable(enumTypeObj, {
		__typeof = "Enum",
		__index = function(_, key: string)
			if key == "GetEnumItems" then
				return function()
					return table.clone(itemsList)
				end
			elseif key == "FromName" then
				return function(n: string)
					return getOrCreateItem(n)
				end
			elseif key == "FromValue" then
				return function(v: number)
					for _, it in itemsList do
						if it.Value == v then
							return it
						end
					end
					return getOrCreateItem("Value_" .. tostring(v), v)
				end
			end
			return getOrCreateItem(key)
		end,
		__tostring = function()
			return "Enum." .. typeName
		end,
	})

	registerTypeof(enumTypeObj, "Enum")
	enumTypesCache[typeName] = enumTypeObj
	return enumTypeObj
end

setmetatable(Enum, {
	__typeof = "Enums",
	__index = function(_, key: string)
		if key == "GetEnums" then
			return function()
				local list = {}
				for _, et in enumTypesCache do
					table.insert(list, et)
				end
				return list
			end
		end
		return getOrCreateEnumType(key)
	end,
})
registerTypeof(Enum, "Enums")

-- Pre-seed common Roblox Enums so GetEnumItems() has expected entries
local PRE_SEEDED_ENUMS: { [string]: { string } } = {
	Material = {
		"Plastic",
		"SmoothPlastic",
		"Neon",
		"Wood",
		"WoodPlanks",
		"Marble",
		"Granite",
		"Brick",
		"Pebble",
		"Cobblestone",
		"Concrete",
		"CorrodedMetal",
		"DiamondPlate",
		"Foil",
		"Metal",
		"Grass",
		"Sand",
		"Fabric",
		"Glass",
		"Slate",
		"Asphalt",
		"Basalt",
		"CeramicTiles",
		"Carpet",
		"Plaster",
		"Rubber",
	},
	PartType = { "Ball", "Block", "Cylinder", "Wedge", "CornerWedge" },
	NormalId = { "Right", "Top", "Back", "Left", "Bottom", "Front" },
	RaycastFilterType = { "Exclude", "Include", "Blacklist", "Whitelist" },
	PathStatus = {
		"Success",
		"NoPath",
		"ClosestNoPath",
		"ClosestOutOfRange",
		"FailStartNotEmpty",
		"FailFinishNotEmpty",
	},
	PathWaypointAction = { "Walk", "Jump", "Custom" },
	EasingStyle = {
		"Linear",
		"Sine",
		"Back",
		"Quad",
		"Quart",
		"Quint",
		"Bounce",
		"Elastic",
		"Exponential",
		"Circular",
		"Cubic",
	},
	EasingDirection = { "In", "Out", "InOut" },
	PlaybackState = { "Begin", "Delayed", "Playing", "Paused", "Completed", "Cancelled" },
	HumanoidStateType = { "Running", "Jumping", "Freefall", "Seated", "Dead", "Physics", "None" },
	KeyCode = {
		"E",
		"F",
		"C",
		"LeftShift",
		"RightShift",
		"LeftControl",
		"Space",
		"Tab",
		"Escape",
		"One",
		"Two",
		"Three",
		"Four",
		"Q",
		"R",
		"ButtonX",
		"ButtonY",
		"ButtonA",
		"ButtonB",
	},
	UserInputType = {
		"MouseButton1",
		"MouseButton2",
		"MouseMovement",
		"Touch",
		"Keyboard",
		"Gamepad1",
	},
	UserInputState = { "Begin", "Change", "End", "Cancel", "None" },
	Font = {
		"Legacy",
		"Arial",
		"ArialBold",
		"SourceSans",
		"SourceSansBold",
		"SourceSansSemibold",
		"SourceSansItalic",
		"Gotham",
		"GothamMedium",
		"GothamSemibold",
		"GothamBold",
		"GothamBlack",
		"Code",
		"RobotoMono",
		"Oswald",
		"Michroma",
		"SpecialElite",
	},
	SurfaceGuiSizingMode = { "FixedSize", "PixelsPerStud" },
	RollOffMode = { "Inverse", "Linear", "LinearSquare", "InverseTapered" },
	Technology = { "Legacy", "Voxel", "Compatibility", "ShadowMap", "Future" },
	ZIndexBehavior = { "Global", "Sibling" },
	ProximityPromptExclusivity = { "OnePerButton", "OneGlobally", "AlwaysShow" },
	ProximityPromptStyle = { "Default", "Custom" },
}

for enumName, items in PRE_SEEDED_ENUMS do
	local et = Enum[enumName]
	for _, itemName in items do
		local _ = et[itemName]
	end
end

local TweenInfo = {
	new = function(
		tweenTime: number?,
		easingStyle: any?,
		easingDirection: any?,
		repeatCount: number?,
		reverses: boolean?,
		delayTime: number?
	)
		return registerTypeof({
			Time = if tweenTime ~= nil then tweenTime else 1.0,
			EasingStyle = easingStyle or Enum.EasingStyle.Quad,
			EasingDirection = easingDirection or Enum.EasingDirection.Out,
			RepeatCount = repeatCount or 0,
			Reverses = reverses == true,
			DelayTime = delayTime or 0,
		}, "TweenInfo")
	end,
}

local RaycastParams = {
	new = function()
		local p
		p = registerTypeof({
			FilterDescendantsInstances = {},
			FilterType = Enum.RaycastFilterType.Exclude,
			IgnoreWater = false,
			RespectCanCollide = false,
			CollisionGroup = "Default",
			BruteForceAllSlow = false,
			AddToFilter = function(self, instances: any)
				if type(instances) == "table" and robloxTypeof(instances) ~= "Instance" then
					for _, inst in instances do
						table.insert(self.FilterDescendantsInstances, inst)
					end
				elseif instances ~= nil then
					table.insert(self.FilterDescendantsInstances, instances)
				end
			end,
		}, "RaycastParams")
		return p
	end,
}

local OverlapParams = {
	new = function()
		local p
		p = registerTypeof({
			FilterDescendantsInstances = {},
			FilterType = Enum.RaycastFilterType.Exclude,
			MaxParts = 0,
			RespectCanCollide = false,
			CollisionGroup = "Default",
			AddToFilter = function(self, instances: any)
				if type(instances) == "table" and robloxTypeof(instances) ~= "Instance" then
					for _, inst in instances do
						table.insert(self.FilterDescendantsInstances, inst)
					end
				elseif instances ~= nil then
					table.insert(self.FilterDescendantsInstances, instances)
				end
			end,
		}, "OverlapParams")
		return p
	end,
}

local RandomClass = {}
function RandomClass.new(seed: number?)
	local state = math.floor(math.abs(seed or 13379001)) % 2147483647
	if state == 0 then
		state = 13379001
	end
	local function nextRaw(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
	local obj = {}
	function obj:NextNumber(minVal: number?, maxVal: number?): number
		local u = nextRaw()
		if minVal ~= nil and maxVal ~= nil then
			return minVal + u * (maxVal - minVal)
		end
		return u
	end
	function obj:NextInteger(minVal: number, maxVal: number): number
		if maxVal <= minVal then
			return minVal
		end
		local u = nextRaw()
		return minVal + math.floor(u * (maxVal - minVal + 1))
	end
	function obj:NextUnitVector()
		local theta = nextRaw() * math.pi * 2
		local z = nextRaw() * 2 - 1
		local r = math.sqrt(math.max(0, 1 - z * z))
		return Vector3.new(r * math.cos(theta), r * math.sin(theta), z)
	end
	function obj:Shuffle(tbl: { any })
		for i = #tbl, 2, -1 do
			local j = self:NextInteger(1, i)
			tbl[i], tbl[j] = tbl[j], tbl[i]
		end
	end
	function obj:Clone()
		return RandomClass.new(state)
	end
	return registerTypeof(obj, "Random")
end

local FontClass = {
	new = function(family: string?, weight: any?, style: any?)
		return registerTypeof({
			Family = family or "rbxasset://fonts/families/GothamSSm.json",
			Weight = weight or Enum.FontWeight.Regular,
			Style = style or Enum.FontStyle.Normal,
		}, "Font")
	end,
	fromEnum = function(fontEnum: any)
		return registerTypeof({
			Family = tostring(fontEnum),
			Weight = Enum.FontWeight.Regular,
			Style = Enum.FontStyle.Normal,
		}, "Font")
	end,
	fromName = function(name: string, weight: any?, style: any?)
		return registerTypeof({
			Family = name,
			Weight = weight or Enum.FontWeight.Regular,
			Style = style or Enum.FontStyle.Normal,
		}, "Font")
	end,
	fromId = function(id: number, weight: any?, style: any?)
		return registerTypeof({
			Family = "rbxassetid://" .. tostring(id),
			Weight = weight or Enum.FontWeight.Regular,
			Style = style or Enum.FontStyle.Normal,
		}, "Font")
	end,
}

-- ============================================================================
-- Roblox Class Inheritance Hierarchy (for Instance:IsA)
-- ============================================================================
local CLASS_SUPER: { [string]: string } = {
	PVInstance = "Instance",
	BasePart = "PVInstance",
	FormFactorPart = "BasePart",
	Part = "FormFactorPart",
	WedgePart = "FormFactorPart",
	CornerWedgePart = "BasePart",
	TrussPart = "BasePart",
	SpawnLocation = "Part",
	Seat = "Part",
	VehicleSeat = "BasePart",
	TriangleMeshPart = "BasePart",
	MeshPart = "TriangleMeshPart",
	PartOperation = "TriangleMeshPart",
	UnionOperation = "PartOperation",
	Model = "PVInstance",
	WorldRoot = "Model",
	Workspace = "WorldRoot",
	Camera = "PVInstance",
	DataModel = "Instance",
	LuaSourceContainer = "Instance",
	BaseScript = "LuaSourceContainer",
	Script = "BaseScript",
	LocalScript = "BaseScript",
	ModuleScript = "LuaSourceContainer",
	BaseRemoteEvent = "Instance",
	RemoteEvent = "BaseRemoteEvent",
	UnreliableRemoteEvent = "BaseRemoteEvent",
	RemoteFunction = "Instance",
	BindableEvent = "Instance",
	BindableFunction = "Instance",
	GuiBase = "Instance",
	GuiBase2d = "GuiBase",
	LayerCollector = "GuiBase2d",
	ScreenGui = "LayerCollector",
	SurfaceGui = "LayerCollector",
	BillboardGui = "LayerCollector",
	GuiObject = "GuiBase2d",
	Frame = "GuiObject",
	ScrollingFrame = "GuiObject",
	CanvasGroup = "GuiObject",
	ViewportFrame = "GuiObject",
	TextLabel = "GuiObject",
	TextBox = "GuiObject",
	ImageLabel = "GuiObject",
	GuiButton = "GuiObject",
	TextButton = "GuiButton",
	ImageButton = "GuiButton",
	UIBase = "Instance",
	UIComponent = "UIBase",
	UICorner = "UIComponent",
	UIStroke = "UIComponent",
	UIPadding = "UIComponent",
	UIGradient = "UIComponent",
	UIScale = "UIComponent",
	UIAspectRatioConstraint = "UIComponent",
	UISizeConstraint = "UIComponent",
	UITextSizeConstraint = "UIComponent",
	UILayout = "UIComponent",
	UIGridStyleLayout = "UILayout",
	UIListLayout = "UIGridStyleLayout",
	UIGridLayout = "UIGridStyleLayout",
	UIPageLayout = "UIGridStyleLayout",
	UITableLayout = "UIGridStyleLayout",
	Light = "Instance",
	PointLight = "Light",
	SpotLight = "Light",
	SurfaceLight = "Light",
	Sound = "Instance",
	SoundGroup = "Instance",
	SoundEffect = "Instance",
	PitchShiftSoundEffect = "SoundEffect",
	ReverbSoundEffect = "SoundEffect",
	DistortionSoundEffect = "SoundEffect",
	EqualizerSoundEffect = "SoundEffect",
	EchoSoundEffect = "SoundEffect",
	ChorusSoundEffect = "SoundEffect",
	CompressorSoundEffect = "SoundEffect",
	PostEffect = "Instance",
	BloomEffect = "PostEffect",
	BlurEffect = "PostEffect",
	ColorCorrectionEffect = "PostEffect",
	DepthOfFieldEffect = "PostEffect",
	SunRaysEffect = "PostEffect",
	Atmosphere = "Instance",
	Sky = "Instance",
	ValueBase = "Instance",
	StringValue = "ValueBase",
	IntValue = "ValueBase",
	NumberValue = "ValueBase",
	BoolValue = "ValueBase",
	ObjectValue = "ValueBase",
	Vector3Value = "ValueBase",
	CFrameValue = "ValueBase",
	Color3Value = "ValueBase",
	BrickColorValue = "ValueBase",
}

local function classIsA(className: string, targetClass: string): boolean
	if targetClass == "Instance" or className == targetClass then
		return true
	end
	local cur: string? = CLASS_SUPER[className]
	while cur ~= nil do
		if cur == targetClass then
			return true
		end
		cur = CLASS_SUPER[cur]
	end
	return false
end

-- ============================================================================
-- Payload Byte Estimator (Roblox Wire-Framed Interned Keys + Raw Uninterned)
-- ============================================================================
local function estimateWirePayloadBytes(
	val: any,
	visited: { [any]: boolean },
	seenKeys: { [string]: boolean },
	depth: number
): number
	if depth > 10 then
		return 1
	end
	local t = robloxTypeof(val)
	if val == nil or t == "boolean" then
		return 1
	elseif t == "number" then
		local n = val :: number
		if n == math.floor(n) and n >= 0 and n <= 255 then
			return 2
		end
		return 5
	elseif t == "string" then
		return 2 + #val
	elseif t == "buffer" then
		return 2 + buffer.len(val)
	elseif t == "Vector2" then
		return 9
	elseif t == "Vector3" then
		return 13
	elseif t == "Color3" then
		return 7
	elseif t == "CFrame" then
		return 25
	elseif t == "UDim2" then
		return 16
	elseif t == "Instance" then
		return 5
	elseif t == "EnumItem" then
		return 2
	elseif type(val) == "table" then
		if visited[val] then
			return 2
		end
		visited[val] = true
		local total = 2
		for k, v in pairs(val) do
			if type(k) == "number" then
				total += 1
			elseif type(k) == "string" then
				if seenKeys[k] then
					total += 1
				else
					seenKeys[k] = true
					total += 2 + #k
				end
			else
				total += estimateWirePayloadBytes(k, visited, seenKeys, depth + 1)
			end
			total += estimateWirePayloadBytes(v, visited, seenKeys, depth + 1)
		end
		return total
	end
	return 4
end

local function estimateRawPayloadBytes(val: any, depth: number?): number
	local d = depth or 0
	if d > 8 then
		return 2
	end
	local t = robloxTypeof(val)
	if val == nil or t == "boolean" then
		return 1
	elseif t == "number" then
		return 8
	elseif t == "string" then
		return 2 + #val
	elseif t == "buffer" then
		return 2 + buffer.len(val)
	elseif t == "Vector2" then
		return 8
	elseif t == "Vector3" or t == "Color3" then
		return 12
	elseif t == "CFrame" then
		return 20
	elseif t == "UDim2" then
		return 16
	elseif t == "Instance" or t == "EnumItem" then
		return 4
	elseif type(val) == "table" then
		local total = 3
		for k, v in pairs(val) do
			total += estimateRawPayloadBytes(k, d + 1) + estimateRawPayloadBytes(v, d + 1)
		end
		return total
	end
	return 4
end

local function estimateVariadicBytes(...): (number, number)
	local wireTotal = 4 -- Roblox remote packet header + remote id
	local rawTotal = 4
	local visited: { [any]: boolean } = {}
	local seenKeys: { [string]: boolean } = {}
	for i = 1, select("#", ...) do
		local arg = select(i, ...)
		wireTotal += estimateWirePayloadBytes(arg, visited, seenKeys, 0)
		rawTotal += estimateRawPayloadBytes(arg, 0)
	end
	return wireTotal, rawTotal
end

-- ============================================================================
-- MockRoblox Runtime Constructor
-- ============================================================================
function MockRoblox.new(options: { [string]: any }?)
	local opts = options or {}
	local runtime = {}
	runtime.clock = 0.0
	runtime.baseEpoch = 1767000000
	runtime.guidCounter = 0
	runtime.errors = {} :: { string }
	runtime.warnings = {} :: { string }
	runtime.logs = {} :: { string }
	runtime.soundLog = {} :: { { soundId: string, name: string, time: number, parent: string } }
	runtime.kicks = {} :: { [any]: string }
	runtime.quiet = opts.quiet ~= false

	-- Network telemetry counters (wire-framed interned bytes + raw uninterned bytes)
	runtime.networkStats = {
		totalServerEgressBytes = 0,
		totalRawServerEgressBytes = 0,
		totalClientToServerBytes = 0,
		totalServerPackets = 0,
		totalClientPackets = 0,
		perClientEgressBytes = {} :: { [any]: number },
		perClientRawEgressBytes = {} :: { [any]: number },
		remoteBytes = {} :: { [string]: number },
		remotePackets = {} :: { [string]: number },
	}

	-- Coroutine -> simulated client Player owner (nil == Server context)
	runtime.coroutinePlayer = setmetatable({}, { __mode = "k" })
	runtime.defaultLocalPlayer = nil :: any

	-- Separate ModuleScript caches for Server VM vs each simulated Client VM
	runtime.serverModuleCache = {}
	runtime.clientModuleCaches = setmetatable({}, { __mode = "k" })

	-- Scheduler queues
	runtime.sleepingThreads = {} :: {
		{
			wakeAt: number,
			thread: thread,
			args: { any }?,
			startClock: number,
			cancelled: boolean,
		}
	}
	runtime.deferredQueue = {} :: { { thread: thread, args: { any }, cancelled: boolean } }
	runtime.cancelledThreads = setmetatable({}, { __mode = "k" })
	runtime.activeTweens = {} :: { any }
	runtime.renderStepBindings = {} :: { { name: string, priority: number, fn: (number) -> () } }
	runtime.dataStores = {} :: { [string]: { [string]: any } }

	-- Instance internal state map: proxy -> state
	local instanceStates = setmetatable({}, { __mode = "k" })
	runtime._instanceStates = instanceStates

	-- Tag registry for CollectionService: tag -> { [instanceProxy]: true }
	local tagBuckets: { [string]: { [any]: boolean } } = {}
	local tagAddedSignals: { [string]: any } = {}
	local tagRemovedSignals: { [string]: any } = {}

	local function getCurrentPlayer(): any
		local running = coroutine.running()
		if running ~= nil then
			local owner = runtime.coroutinePlayer[running]
			if owner ~= nil then
				return owner
			end
		end
		return runtime.defaultLocalPlayer
	end

	function runtime:RecordError(context: string, err: any)
		local msg = string.format("[%s @ t=%.2fs] %s", context, self.clock, tostring(err))
		table.insert(self.errors, msg)
		if not self.quiet then
			warn("[MockRoblox Error] " .. msg)
		end
	end

	function runtime:SpawnWithOwner(ownerPlayer: any, fnOrThread: any, ...)
		local co: thread
		if type(fnOrThread) == "thread" then
			co = fnOrThread
		else
			local fn = fnOrThread
			co = coroutine.create(function(...)
				return fn(...)
			end)
		end
		if ownerPlayer ~= nil then
			self.coroutinePlayer[co] = ownerPlayer
		end
		local ok, err = coroutine.resume(co, ...)
		if not ok then
			self:RecordError("Coroutine", debug.traceback(co, tostring(err)))
		end
		return co
	end

	-- ========================================================================
	-- Signal Factory
	-- ========================================================================
	local function createSignal(signalName: string?, clientFiltered: boolean?)
		local listeners: { { fn: (...any) -> (), connected: boolean, once: boolean, ownerPlayer: any } } =
			{}
		local waiters: { thread } = {}
		local sig = {}

		local function connectInternal(fn: (...any) -> (), isOnce: boolean)
			assert(type(fn) == "function", "Signal:Connect expects a function")
			local entry = {
				fn = fn,
				connected = true,
				once = isOnce,
				ownerPlayer = getCurrentPlayer(),
			}
			table.insert(listeners, entry)
			local conn = {
				Connected = true,
			}
			function conn:Disconnect()
				if not entry.connected then
					return
				end
				entry.connected = false
				self.Connected = false
			end
			conn.disconnect = conn.Disconnect
			return registerTypeof(conn, "RBXScriptConnection")
		end

		function sig:Connect(fn: (...any) -> ())
			return connectInternal(fn, false)
		end
		sig.connect = sig.Connect
		sig.ConnectParallel = sig.Connect

		function sig:Once(fn: (...any) -> ())
			return connectInternal(fn, true)
		end

		function sig:Wait()
			local co = coroutine.running()
			if co ~= nil and coroutine.isyieldable() then
				table.insert(waiters, co)
				return coroutine.yield()
			end
			return nil
		end
		sig.wait = sig.Wait

		function sig:Fire(...)
			local snapshot = table.clone(listeners)
			local currentWaiters = table.clone(waiters)
			table.clear(waiters)

			-- Clean disconnected entries lazily
			local alive = {}
			for _, item in listeners do
				if item.connected then
					table.insert(alive, item)
				end
			end
			listeners = alive

			for _, item in snapshot do
				if item.connected then
					if item.once then
						item.connected = false
					end
					runtime:SpawnWithOwner(item.ownerPlayer, item.fn, ...)
				end
			end
			for _, co in currentWaiters do
				if not runtime.cancelledThreads[co] and coroutine.status(co) == "suspended" then
					local ok, err = coroutine.resume(co, ...)
					if not ok then
						runtime:RecordError(
							signalName or "Signal:Wait",
							debug.traceback(co, tostring(err))
						)
					end
				end
			end
		end

		if clientFiltered then
			function sig:FireForClient(targetPlayer: any, ...)
				local snapshot = table.clone(listeners)
				for _, item in snapshot do
					if
						item.connected
						and (item.ownerPlayer == targetPlayer or item.ownerPlayer == nil)
					then
						if item.once then
							item.connected = false
						end
						runtime:SpawnWithOwner(item.ownerPlayer or targetPlayer, item.fn, ...)
					end
				end
			end
		end

		function sig:DisconnectAll()
			for _, item in listeners do
				item.connected = false
			end
			table.clear(listeners)
			table.clear(waiters)
		end

		return registerTypeof(
			setmetatable(sig, {
				__typeof = "RBXScriptSignal",
				__tostring = function()
					return "Signal " .. (signalName or "RBXScriptSignal")
				end,
			}),
			"RBXScriptSignal"
		)
	end

	runtime.createSignal = createSignal

	-- ========================================================================
	-- Task Scheduler & Virtual Clock
	-- ========================================================================
	local taskLib = {}

	function taskLib.spawn(fnOrThread: any, ...)
		return runtime:SpawnWithOwner(getCurrentPlayer(), fnOrThread, ...)
	end

	function taskLib.defer(fnOrThread: any, ...)
		local owner = getCurrentPlayer()
		local co: thread
		if type(fnOrThread) == "thread" then
			co = fnOrThread
		else
			local fn = fnOrThread
			co = coroutine.create(function(...)
				return fn(...)
			end)
		end
		if owner ~= nil then
			runtime.coroutinePlayer[co] = owner
		end
		table.insert(runtime.deferredQueue, {
			thread = co,
			args = table.pack(...),
			cancelled = false,
		})
		return co
	end

	function taskLib.delay(duration: number?, fnOrThread: any, ...)
		local owner = getCurrentPlayer()
		local co: thread
		if type(fnOrThread) == "thread" then
			co = fnOrThread
		else
			local fn = fnOrThread
			co = coroutine.create(function(...)
				return fn(...)
			end)
		end
		if owner ~= nil then
			runtime.coroutinePlayer[co] = owner
		end
		table.insert(runtime.sleepingThreads, {
			wakeAt = runtime.clock + math.max(0, duration or 0),
			thread = co,
			args = table.pack(...),
			startClock = runtime.clock,
			cancelled = false,
		})
		return co
	end

	function taskLib.wait(duration: number?): (number, number)
		local dt = math.max(0, duration or 0)
		local co = coroutine.running()
		if co ~= nil and coroutine.isyieldable() then
			table.insert(runtime.sleepingThreads, {
				wakeAt = runtime.clock + dt,
				thread = co,
				args = nil,
				startClock = runtime.clock,
				cancelled = false,
			})
			return coroutine.yield()
		end
		-- Top-level main thread fallback: advance simulation directly
		local stepDt = if dt > 0 then dt else (1 / 60)
		runtime:Step(stepDt)
		return stepDt, runtime.clock
	end

	function taskLib.cancel(co: thread)
		runtime.cancelledThreads[co] = true
		for _, item in runtime.deferredQueue do
			if item.thread == co then
				item.cancelled = true
			end
		end
		for _, item in runtime.sleepingThreads do
			if item.thread == co then
				item.cancelled = true
			end
		end
		if coroutine.status(co) == "suspended" then
			pcall(coroutine.close, co)
		end
	end

	function taskLib.synchronize() end
	function taskLib.desynchronize() end

	runtime.task = taskLib

	function runtime:FlushDeferred()
		local guard = 0
		while #self.deferredQueue > 0 and guard < 500 do
			guard += 1
			local batch = table.clone(self.deferredQueue)
			table.clear(self.deferredQueue)
			for _, item in batch do
				if not item.cancelled and not self.cancelledThreads[item.thread] then
					if coroutine.status(item.thread) == "suspended" then
						local ok, err =
							coroutine.resume(item.thread, table.unpack(item.args, 1, item.args.n))
						if not ok then
							self:RecordError(
								"task.defer",
								debug.traceback(item.thread, tostring(err))
							)
						end
					end
				end
			end
		end
	end

	-- ========================================================================
	-- Instance Factory & Hierarchy Engine
	-- ========================================================================
	local createInstance: (className: string, parent: any?) -> any

	local function setParentInternal(inst: any, newParent: any?)
		local st = instanceStates[inst]
		if not st or st.destroyed then
			return
		end
		local oldParent = st.parent
		if oldParent == newParent then
			return
		end
		if newParent ~= nil then
			assert(instanceStates[newParent] ~= nil, "Parent must be an Instance or nil")
			assert(newParent ~= inst, "Attempt to set Instance as its own parent")
		end

		if oldParent ~= nil then
			local oldSt = instanceStates[oldParent]
			if oldSt then
				for i, child in ipairs(oldSt.children) do
					if child == inst then
						table.remove(oldSt.children, i)
						break
					end
				end
				oldSt.signals.ChildRemoved:Fire(inst)
				local anc = oldParent
				while anc ~= nil do
					local ancSt = instanceStates[anc]
					if not ancSt then
						break
					end
					ancSt.signals.DescendantRemoving:Fire(inst)
					anc = ancSt.parent
				end
			end
		end

		st.parent = newParent

		if newParent ~= nil then
			local newSt = instanceStates[newParent]
			table.insert(newSt.children, inst)
			newSt.signals.ChildAdded:Fire(inst)
			local anc = newParent
			while anc ~= nil do
				local ancSt = instanceStates[anc]
				if not ancSt then
					break
				end
				ancSt.signals.DescendantAdded:Fire(inst)
				anc = ancSt.parent
			end
		end

		st.signals.AncestryChanged:Fire(inst, newParent)
		if st.propSignals.Parent then
			st.propSignals.Parent:Fire()
		end
		st.signals.Changed:Fire("Parent")
	end

	local InstanceMethods: { [string]: (self: any, ...any) -> ...any } = {}

	function InstanceMethods:IsA(targetClass: string): boolean
		local st = instanceStates[self]
		return st ~= nil and classIsA(st.className, targetClass)
	end

	function InstanceMethods:GetChildren(): { any }
		local st = instanceStates[self]
		return if st then table.clone(st.children) else {}
	end

	function InstanceMethods:GetDescendants(): { any }
		local result = {}
		local function walk(node: any)
			local st = instanceStates[node]
			if not st then
				return
			end
			for _, child in ipairs(st.children) do
				table.insert(result, child)
				walk(child)
			end
		end
		walk(self)
		return result
	end

	function InstanceMethods:FindFirstChild(name: string, recursive: boolean?): any
		local st = instanceStates[self]
		if not st then
			return nil
		end
		for _, child in ipairs(st.children) do
			local cst = instanceStates[child]
			if cst and cst.props.Name == name then
				return child
			end
		end
		if recursive then
			for _, child in ipairs(st.children) do
				local found = child:FindFirstChild(name, true)
				if found ~= nil then
					return found
				end
			end
		end
		return nil
	end

	function InstanceMethods:FindFirstChildOfClass(targetClass: string): any
		local st = instanceStates[self]
		if not st then
			return nil
		end
		for _, child in ipairs(st.children) do
			local cst = instanceStates[child]
			if cst and cst.className == targetClass then
				return child
			end
		end
		return nil
	end

	function InstanceMethods:FindFirstChildWhichIsA(targetClass: string, recursive: boolean?): any
		local st = instanceStates[self]
		if not st then
			return nil
		end
		for _, child in ipairs(st.children) do
			if child:IsA(targetClass) then
				return child
			end
		end
		if recursive then
			for _, child in ipairs(st.children) do
				local found = child:FindFirstChildWhichIsA(targetClass, true)
				if found ~= nil then
					return found
				end
			end
		end
		return nil
	end

	function InstanceMethods:FindFirstAncestor(name: string): any
		local cur = instanceStates[self] and instanceStates[self].parent or nil
		while cur ~= nil do
			local cst = instanceStates[cur]
			if cst and cst.props.Name == name then
				return cur
			end
			cur = cst and cst.parent or nil
		end
		return nil
	end

	function InstanceMethods:FindFirstAncestorOfClass(targetClass: string): any
		local cur = instanceStates[self] and instanceStates[self].parent or nil
		while cur ~= nil do
			local cst = instanceStates[cur]
			if cst and cst.className == targetClass then
				return cur
			end
			cur = cst and cst.parent or nil
		end
		return nil
	end

	function InstanceMethods:FindFirstAncestorWhichIsA(targetClass: string): any
		local cur = instanceStates[self] and instanceStates[self].parent or nil
		while cur ~= nil do
			if cur:IsA(targetClass) then
				return cur
			end
			local cst = instanceStates[cur]
			cur = cst and cst.parent or nil
		end
		return nil
	end

	function InstanceMethods:WaitForChild(name: string, timeOut: number?): any
		local existing = self:FindFirstChild(name)
		if existing ~= nil then
			return existing
		end
		local co = coroutine.running()
		if co ~= nil and coroutine.isyieldable() then
			local resolved = false
			local conn
			conn = self.ChildAdded:Connect(function(child)
				if not resolved and child.Name == name then
					resolved = true
					conn:Disconnect()
					if coroutine.status(co) == "suspended" then
						local ok, err = coroutine.resume(co, child)
						if not ok then
							runtime:RecordError("WaitForChild", debug.traceback(co, tostring(err)))
						end
					end
				end
			end)
			if timeOut ~= nil then
				taskLib.delay(timeOut, function()
					if not resolved then
						resolved = true
						conn:Disconnect()
						if coroutine.status(co) == "suspended" then
							coroutine.resume(co, nil)
						end
					end
				end)
			end
			return coroutine.yield()
		end
		return nil
	end

	function InstanceMethods:IsDescendantOf(ancestor: any): boolean
		if ancestor == nil then
			return false
		end
		local cur = instanceStates[self] and instanceStates[self].parent or nil
		while cur ~= nil do
			if cur == ancestor then
				return true
			end
			local cst = instanceStates[cur]
			cur = cst and cst.parent or nil
		end
		return false
	end

	function InstanceMethods:IsAncestorOf(descendant: any): boolean
		if descendant == nil or robloxTypeof(descendant) ~= "Instance" then
			return false
		end
		return descendant:IsDescendantOf(self)
	end

	function InstanceMethods:GetFullName(): string
		local parts = {}
		local cur: any = self
		while cur ~= nil and cur ~= runtime.game do
			local cst = instanceStates[cur]
			if not cst then
				break
			end
			table.insert(parts, 1, tostring(cst.props.Name))
			cur = cst.parent
		end
		if #parts == 0 then
			local st = instanceStates[self]
			return st and st.props.Name or "Instance"
		end
		return table.concat(parts, ".")
	end

	function InstanceMethods:SetAttribute(attrName: string, attrVal: any)
		local st = instanceStates[self]
		if not st then
			return
		end
		local prev = st.attributes[attrName]
		st.attributes[attrName] = attrVal
		if prev ~= attrVal then
			if st.attrSignals[attrName] then
				st.attrSignals[attrName]:Fire()
			end
			st.signals.AttributeChanged:Fire(attrName)
		end
	end

	function InstanceMethods:GetAttribute(attrName: string): any
		local st = instanceStates[self]
		return if st then st.attributes[attrName] else nil
	end

	function InstanceMethods:GetAttributes(): { [string]: any }
		local st = instanceStates[self]
		return if st then table.clone(st.attributes) else {}
	end

	function InstanceMethods:GetAttributeChangedSignal(attrName: string)
		local st = instanceStates[self]
		if not st.attrSignals[attrName] then
			st.attrSignals[attrName] = createSignal("AttributeChanged:" .. attrName)
		end
		return st.attrSignals[attrName]
	end

	function InstanceMethods:GetPropertyChangedSignal(propName: string)
		local st = instanceStates[self]
		if not st.propSignals[propName] then
			st.propSignals[propName] = createSignal("PropertyChanged:" .. propName)
		end
		return st.propSignals[propName]
	end

	function InstanceMethods:AddTag(tag: string)
		local st = instanceStates[self]
		if not st or st.destroyed or st.tags[tag] then
			return
		end
		st.tags[tag] = true
		if not tagBuckets[tag] then
			tagBuckets[tag] = {}
		end
		tagBuckets[tag][self] = true
		if tagAddedSignals[tag] then
			tagAddedSignals[tag]:Fire(self)
		end
	end

	function InstanceMethods:RemoveTag(tag: string)
		local st = instanceStates[self]
		if not st or not st.tags[tag] then
			return
		end
		st.tags[tag] = nil
		if tagBuckets[tag] then
			tagBuckets[tag][self] = nil
		end
		if tagRemovedSignals[tag] then
			tagRemovedSignals[tag]:Fire(self)
		end
	end

	function InstanceMethods:HasTag(tag: string): boolean
		local st = instanceStates[self]
		return st ~= nil and st.tags[tag] == true
	end

	function InstanceMethods:GetTags(): { string }
		local st = instanceStates[self]
		if not st then
			return {}
		end
		local list = {}
		for tag in pairs(st.tags) do
			table.insert(list, tag)
		end
		table.sort(list)
		return list
	end

	function InstanceMethods:ClearAllChildren()
		local st = instanceStates[self]
		if not st then
			return
		end
		local children = table.clone(st.children)
		for _, child in ipairs(children) do
			child:Destroy()
		end
	end

	function InstanceMethods:Destroy()
		local st = instanceStates[self]
		if not st or st.destroyed then
			return
		end
		st.signals.Destroying:Fire()
		-- Remove tags & notify CollectionService removal listeners
		local tags = self:GetTags()
		for _, tag in ipairs(tags) do
			self:RemoveTag(tag)
		end
		setParentInternal(self, nil)
		st.destroyed = true
		local children = table.clone(st.children)
		for _, child in ipairs(children) do
			child:Destroy()
		end
		for _, sig in pairs(st.signals) do
			sig:DisconnectAll()
		end
		for _, sig in pairs(st.propSignals) do
			sig:DisconnectAll()
		end
		for _, sig in pairs(st.attrSignals) do
			sig:DisconnectAll()
		end
	end
	InstanceMethods.destroy = InstanceMethods.Destroy
	InstanceMethods.Remove = InstanceMethods.Destroy

	function InstanceMethods:Clone()
		local st = instanceStates[self]
		if not st or st.props.Archivable == false then
			return nil
		end
		local clonedMap: { [any]: any } = {}
		local function cloneRecursive(src: any): any?
			local sst = instanceStates[src]
			if not sst or sst.props.Archivable == false then
				return nil
			end
			local copy = createInstance(sst.className, nil)
			clonedMap[src] = copy
			local cst = instanceStates[copy]
			for k, v in pairs(sst.props) do
				cst.props[k] = v
			end
			for k, v in pairs(sst.attributes) do
				cst.attributes[k] = v
			end
			for tag in pairs(sst.tags) do
				copy:AddTag(tag)
			end
			cst.__filePath = sst.__filePath
			for _, child in ipairs(sst.children) do
				local childCopy = cloneRecursive(child)
				if childCopy ~= nil then
					setParentInternal(childCopy, copy)
				end
			end
			return copy
		end
		local rootCopy = cloneRecursive(self)
		-- Remap internal ObjectValue / PrimaryPart references inside cloned subtree
		for oldInst, newInst in pairs(clonedMap) do
			local nst = instanceStates[newInst]
			if nst then
				if nst.props.PrimaryPart and clonedMap[nst.props.PrimaryPart] then
					nst.props.PrimaryPart = clonedMap[nst.props.PrimaryPart]
				end
				if
					nst.className == "ObjectValue"
					and nst.props.Value
					and clonedMap[nst.props.Value]
				then
					nst.props.Value = clonedMap[nst.props.Value]
				end
			end
		end
		return rootCopy
	end

	-- Class-specific Instance construction
	local InstanceMT = { __typeof = "Instance" }

	function InstanceMT:__index(key: string)
		local st = instanceStates[self]
		if not st then
			return nil
		end
		if key == "Parent" then
			return st.parent
		elseif key == "ClassName" then
			return st.className
		elseif key == "__filePath" then
			return st.__filePath
		end

		-- Signals on this instance
		local sig = st.signals[key]
		if sig ~= nil then
			return sig
		end

		-- Class-specific methods
		local customMethod = st.methods[key]
		if customMethod ~= nil then
			return customMethod
		end

		-- Base Instance methods
		local baseMethod = InstanceMethods[key]
		if baseMethod ~= nil then
			return baseMethod
		end

		-- Properties on this instance
		local propVal = st.props[key]
		if propVal ~= nil then
			return propVal
		end

		-- Dynamic Players.LocalPlayer resolution!
		if st.className == "Players" and key == "LocalPlayer" then
			return getCurrentPlayer()
		end
		if st.className == "Workspace" and key == "DistributedGameTime" then
			return runtime.clock
		end

		-- Child lookup by Name (standard Roblox dot-indexing behavior)
		for _, child in ipairs(st.children) do
			local cst = instanceStates[child]
			if cst and cst.props.Name == key then
				return child
			end
		end

		return nil
	end

	function InstanceMT:__newindex(key: string, val: any)
		local st = instanceStates[self]
		if not st then
			return
		end
		if key == "Parent" then
			setParentInternal(self, val)
			return
		elseif key == "__filePath" then
			st.__filePath = val
			return
		elseif key == "OnServerInvoke" or key == "OnClientInvoke" or key == "OnInvoke" then
			st.props[key] = val
			return
		end

		-- BasePart CFrame / Position / Orientation synchronization
		if classIsA(st.className, "BasePart") then
			if key == "Position" and robloxTypeof(val) == "Vector3" then
				local oldCF = st.props.CFrame or CFrame.identity
				st.props.Position = val
				st.props.CFrame = oldCF.Rotation + val
			elseif key == "CFrame" and robloxTypeof(val) == "CFrame" then
				st.props.CFrame = val
				st.props.Position = val.Position
				local rx, ry, rz = val:ToOrientation()
				st.props.Orientation = Vector3.new(math.deg(rx), math.deg(ry), math.deg(rz))
			elseif key == "Orientation" and robloxTypeof(val) == "Vector3" then
				st.props.Orientation = val
				local pos = st.props.Position or Vector3.zero
				st.props.CFrame = CFrame.fromOrientation(
					math.rad(val.X),
					math.rad(val.Y),
					math.rad(val.Z)
				) + pos
			elseif key == "BrickColor" and robloxTypeof(val) == "BrickColor" then
				st.props.BrickColor = val
				st.props.Color = val.Color
			elseif key == "Color" and robloxTypeof(val) == "Color3" then
				st.props.Color = val
				st.props.BrickColor = BrickColor.new(val)
			else
				st.props[key] = val
			end
		elseif st.className == "Humanoid" and key == "Health" then
			local maxH = st.props.MaxHealth or 100
			local prevHealth = st.props.Health or 100
			local clamped = math.clamp(tonumber(val) or 0, 0, maxH)
			st.props.Health = clamped
			if clamped ~= prevHealth then
				st.signals.HealthChanged:Fire(clamped)
				if prevHealth > 0 and clamped <= 0 then
					st.props._state = Enum.HumanoidStateType.Dead
					st.signals.Died:Fire()
				end
			end
		else
			st.props[key] = val
		end

		if st.propSignals[key] then
			st.propSignals[key]:Fire()
		end
		if classIsA(st.className, "ValueBase") and key == "Value" then
			st.signals.Changed:Fire(val)
		else
			st.signals.Changed:Fire(key)
		end
	end

	function InstanceMT:__tostring()
		local st = instanceStates[self]
		return if st then tostring(st.props.Name) else "Instance"
	end

	createInstance = function(className: string, parent: any?)
		local proxy = setmetatable({}, InstanceMT)
		registerTypeof(proxy, "Instance")

		local st = {
			className = className,
			parent = nil :: any,
			children = {} :: { any },
			props = {
				Name = className,
				Archivable = true,
			} :: { [string]: any },
			attributes = {} :: { [string]: any },
			tags = {} :: { [string]: boolean },
			signals = {
				Changed = createSignal(className .. ".Changed"),
				ChildAdded = createSignal(className .. ".ChildAdded"),
				ChildRemoved = createSignal(className .. ".ChildRemoved"),
				DescendantAdded = createSignal(className .. ".DescendantAdded"),
				DescendantRemoving = createSignal(className .. ".DescendantRemoving"),
				AncestryChanged = createSignal(className .. ".AncestryChanged"),
				AttributeChanged = createSignal(className .. ".AttributeChanged"),
				Destroying = createSignal(className .. ".Destroying"),
			} :: { [string]: any },
			propSignals = {} :: { [string]: any },
			attrSignals = {} :: { [string]: any },
			methods = {} :: { [string]: any },
			destroyed = false,
			__filePath = nil :: string?,
		}
		instanceStates[proxy] = st

		-- Populate class-specific defaults, signals, and methods
		if classIsA(className, "BasePart") then
			st.props.Size = Vector3.new(4, 1, 2)
			st.props.Position = Vector3.zero
			st.props.CFrame = CFrame.identity
			st.props.Orientation = Vector3.zero
			st.props.Color = Color3.fromRGB(163, 162, 165)
			st.props.BrickColor = BrickColor.new("Medium stone grey")
			st.props.Material = Enum.Material.Plastic
			st.props.Transparency = 0
			st.props.Reflectance = 0
			st.props.Anchored = false
			st.props.CanCollide = true
			st.props.CanQuery = true
			st.props.CanTouch = true
			st.props.CastShadow = true
			st.props.Massless = false
			st.props.Shape = Enum.PartType.Block
			st.props.AssemblyLinearVelocity = Vector3.zero
			st.props.AssemblyAngularVelocity = Vector3.zero
			st.signals.Touched = createSignal("Touched")
			st.signals.TouchEnded = createSignal("TouchEnded")
			st.methods.GetPivot = function(self)
				return self.CFrame
			end
			st.methods.PivotTo = function(self, cf)
				self.CFrame = cf
			end
			st.methods.GetTouchingParts = function()
				return {}
			end
			st.methods.ApplyImpulse = function() end
			if className == "SpawnLocation" then
				st.props.Enabled = true
				st.props.Neutral = true
				st.props.AllowTeamChangeOnTouch = false
				st.props.Duration = 0
			end
		elseif classIsA(className, "Model") then
			st.props.WorldPivot = CFrame.identity
			st.props._scale = 1
			st.methods.GetPivot = function(self)
				local pp = instanceStates[self].props.PrimaryPart
				if pp ~= nil and instanceStates[pp] ~= nil then
					return pp.CFrame
				end
				for _, desc in ipairs(self:GetDescendants()) do
					if desc:IsA("BasePart") then
						return desc.CFrame
					end
				end
				return instanceStates[self].props.WorldPivot or CFrame.identity
			end
			st.methods.PivotTo = function(self, targetCF)
				local currentPivot = self:GetPivot()
				local delta = targetCF * currentPivot:Inverse()
				for _, desc in ipairs(self:GetDescendants()) do
					if desc:IsA("BasePart") then
						desc.CFrame = delta * desc.CFrame
					end
				end
				instanceStates[self].props.WorldPivot = targetCF
			end
			st.methods.MoveTo = function(self, pos)
				local piv = self:GetPivot()
				self:PivotTo(piv.Rotation + pos)
			end
			st.methods.GetBoundingBox = function(self)
				local minV = Vector3.new(math.huge, math.huge, math.huge)
				local maxV = Vector3.new(-math.huge, -math.huge, -math.huge)
				local count = 0
				for _, desc in ipairs(self:GetDescendants()) do
					if desc:IsA("BasePart") then
						count += 1
						local half = desc.Size * 0.5
						local p = desc.Position
						minV = minV:Min(p - half)
						maxV = maxV:Max(p + half)
					end
				end
				if count == 0 then
					return self:GetPivot(), Vector3.zero
				end
				return CFrame.new((minV + maxV) * 0.5), (maxV - minV)
			end
			st.methods.GetExtentsSize = function(self)
				local _, size = self:GetBoundingBox()
				return size
			end
			st.methods.ScaleTo = function(self, newScale: number)
				instanceStates[self].props._scale = newScale
			end
			st.methods.GetScale = function(self)
				return instanceStates[self].props._scale or 1
			end
		elseif className == "Camera" then
			st.props.CFrame = CFrame.new(0, 10, 20)
			st.props.Focus = CFrame.identity
			st.props.FieldOfView = 70
			st.props.CameraType = Enum.CameraType.Custom
			st.props.ViewportSize = Vector2.new(1920, 1080)
			st.methods.WorldToViewportPoint = function(self, worldPos)
				local rel = self.CFrame:PointToObjectSpace(worldPos)
				local onScreen = rel.Z < 0
				return Vector3.new(960 + rel.X * 20, 540 - rel.Y * 20, -rel.Z), onScreen
			end
			st.methods.WorldToScreenPoint = st.methods.WorldToViewportPoint
		elseif classIsA(className, "LuaSourceContainer") then
			st.props.Source = ""
			if classIsA(className, "BaseScript") then
				st.props.Enabled = true
				st.props.Disabled = false
			end
		elseif classIsA(className, "BaseRemoteEvent") then
			st.signals.OnServerEvent = createSignal(className .. ".OnServerEvent", false)
			st.signals.OnClientEvent = createSignal(className .. ".OnClientEvent", true)
			st.methods.FireServer = function(self, ...)
				local sender = getCurrentPlayer()
				assert(
					sender ~= nil,
					"RemoteEvent:FireServer must be called from a Client context with LocalPlayer"
				)
				local bytes, _ = estimateVariadicBytes(...)
				runtime.networkStats.totalClientToServerBytes += bytes
				runtime.networkStats.totalClientPackets += 1
				runtime.networkStats.remoteBytes[self.Name] = (
					runtime.networkStats.remoteBytes[self.Name] or 0
				) + bytes
				runtime.networkStats.remotePackets[self.Name] = (
					runtime.networkStats.remotePackets[self.Name] or 0
				) + 1
				-- Ensure server handler executes with nil LocalPlayer (Server context!)
				local prevDefault = runtime.defaultLocalPlayer
				local running = coroutine.running()
				local prevCoOwner = if running then runtime.coroutinePlayer[running] else nil
				if running then
					runtime.coroutinePlayer[running] = nil
				end
				runtime.defaultLocalPlayer = nil
				st.signals.OnServerEvent:Fire(sender, ...)
				if running then
					runtime.coroutinePlayer[running] = prevCoOwner
				end
				runtime.defaultLocalPlayer = prevDefault
			end
			st.methods.FireClient = function(self, targetPlayer, ...)
				assert(targetPlayer ~= nil, "RemoteEvent:FireClient requires a target Player")
				local bytes, rawBytes = estimateVariadicBytes(...)
				runtime.networkStats.totalServerEgressBytes += bytes
				runtime.networkStats.totalRawServerEgressBytes += rawBytes
				runtime.networkStats.totalServerPackets += 1
				runtime.networkStats.perClientEgressBytes[targetPlayer] = (
					runtime.networkStats.perClientEgressBytes[targetPlayer] or 0
				) + bytes
				runtime.networkStats.perClientRawEgressBytes[targetPlayer] = (
					runtime.networkStats.perClientRawEgressBytes[targetPlayer] or 0
				) + rawBytes
				runtime.networkStats.remoteBytes[self.Name] = (
					runtime.networkStats.remoteBytes[self.Name] or 0
				) + bytes
				runtime.networkStats.remotePackets[self.Name] = (
					runtime.networkStats.remotePackets[self.Name] or 0
				) + 1
				st.signals.OnClientEvent:FireForClient(targetPlayer, ...)
			end
			st.methods.FireAllClients = function(self, ...)
				local players = runtime.Players:GetPlayers()
				local bytes, rawBytes = estimateVariadicBytes(...)
				local count = math.max(1, #players)
				runtime.networkStats.totalServerEgressBytes += bytes * #players
				runtime.networkStats.totalRawServerEgressBytes += rawBytes * #players
				runtime.networkStats.totalServerPackets += count
				runtime.networkStats.remoteBytes[self.Name] = (
					runtime.networkStats.remoteBytes[self.Name] or 0
				) + bytes * #players
				runtime.networkStats.remotePackets[self.Name] = (
					runtime.networkStats.remotePackets[self.Name] or 0
				) + count
				for _, plr in ipairs(players) do
					runtime.networkStats.perClientEgressBytes[plr] = (
						runtime.networkStats.perClientEgressBytes[plr] or 0
					) + bytes
					runtime.networkStats.perClientRawEgressBytes[plr] = (
						runtime.networkStats.perClientRawEgressBytes[plr] or 0
					) + rawBytes
				end
				st.signals.OnClientEvent:Fire(...)
			end
		elseif className == "RemoteFunction" then
			st.methods.InvokeServer = function(self, ...)
				local sender = getCurrentPlayer()
				assert(sender ~= nil, "RemoteFunction:InvokeServer requires a Client LocalPlayer")
				local cb = st.props.OnServerInvoke
				if type(cb) == "function" then
					local running = coroutine.running()
					local prev = if running then runtime.coroutinePlayer[running] else nil
					if running then
						runtime.coroutinePlayer[running] = nil
					end
					local results = table.pack(cb(sender, ...))
					if running then
						runtime.coroutinePlayer[running] = prev
					end
					return table.unpack(results, 1, results.n)
				end
				return nil
			end
			st.methods.InvokeClient = function(self, targetPlayer, ...)
				local cb = st.props.OnClientInvoke
				if type(cb) == "function" then
					local running = coroutine.running()
					local prev = if running then runtime.coroutinePlayer[running] else nil
					if running then
						runtime.coroutinePlayer[running] = targetPlayer
					end
					local results = table.pack(cb(...))
					if running then
						runtime.coroutinePlayer[running] = prev
					end
					return table.unpack(results, 1, results.n)
				end
				return nil
			end
		elseif className == "BindableEvent" then
			local ev = createSignal("BindableEvent.Event")
			st.signals.Event = ev
			st.methods.Fire = function(_, ...)
				ev:Fire(...)
			end
		elseif className == "BindableFunction" then
			st.methods.Invoke = function(_, ...)
				local cb = st.props.OnInvoke
				if type(cb) == "function" then
					return cb(...)
				end
				return nil
			end
		elseif className == "Humanoid" then
			st.props.Health = 100
			st.props.MaxHealth = 100
			st.props.WalkSpeed = 16
			st.props.JumpPower = 50
			st.props.JumpHeight = 7.2
			st.props.HipHeight = 2
			st.props.AutoRotate = true
			st.props.MoveDirection = Vector3.zero
			st.props.FloorMaterial = Enum.Material.Plastic
			st.props.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			st.props._state = Enum.HumanoidStateType.Running
			st.signals.Died = createSignal("Humanoid.Died")
			st.signals.HealthChanged = createSignal("Humanoid.HealthChanged")
			st.signals.Running = createSignal("Humanoid.Running")
			st.signals.StateChanged = createSignal("Humanoid.StateChanged")
			st.signals.MoveToFinished = createSignal("Humanoid.MoveToFinished")
			st.methods.TakeDamage = function(self, amount: number)
				local char = self.Parent
				if char and char:FindFirstChildOfClass("ForceField") then
					return
				end
				self.Health = math.max(0, self.Health - math.max(0, amount))
			end
			st.methods.MoveTo = function(self, location, _part)
				local char = self.Parent
				if char and char:IsA("Model") then
					char:MoveTo(location)
				end
				st.signals.MoveToFinished:Fire(true)
			end
			st.methods.Move = function(self, moveDir)
				self.MoveDirection = moveDir
			end
			st.methods.GetState = function()
				return st.props._state
			end
			st.methods.ChangeState = function(_, newState)
				local old = st.props._state
				st.props._state = newState
				st.signals.StateChanged:Fire(old, newState)
			end
			st.methods.LoadAnimation = function(_, _anim)
				local track = {
					IsPlaying = false,
					Length = 1.0,
					Looped = false,
					Speed = 1.0,
					Stopped = createSignal("AnimationTrack.Stopped"),
					Ended = createSignal("AnimationTrack.Ended"),
					Play = function(t)
						t.IsPlaying = true
					end,
					Stop = function(t)
						t.IsPlaying = false
						t.Stopped:Fire()
					end,
					AdjustSpeed = function(t, s: number)
						t.Speed = s
					end,
				}
				return track
			end
			st.methods.EquipTool = function(self, tool)
				if tool and self.Parent then
					tool.Parent = self.Parent
				end
			end
			st.methods.UnequipTools = function() end
		elseif className == "ProximityPrompt" then
			st.props.ActionText = "Interact"
			st.props.ObjectText = ""
			st.props.HoldDuration = 0
			st.props.MaxActivationDistance = 10
			st.props.Enabled = true
			st.props.RequiresLineOfSight = true
			st.props.KeyboardKeyCode = Enum.KeyCode.E
			st.props.GamepadKeyCode = Enum.KeyCode.ButtonX
			st.props.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
			st.props.Style = Enum.ProximityPromptStyle.Default
			st.props.UIOffset = Vector2.zero
			st.signals.Triggered = createSignal("ProximityPrompt.Triggered")
			st.signals.PromptButtonHoldBegan = createSignal("ProximityPrompt.PromptButtonHoldBegan")
			st.signals.PromptButtonHoldEnded = createSignal("ProximityPrompt.PromptButtonHoldEnded")
			st.signals.PromptShown = createSignal("ProximityPrompt.PromptShown")
			st.signals.PromptHidden = createSignal("ProximityPrompt.PromptHidden")
		elseif className == "Sound" then
			st.props.SoundId = ""
			st.props.Volume = 0.5
			st.props.PlaybackSpeed = 1
			st.props.Pitch = 1
			st.props.Looped = false
			st.props.Playing = false
			st.props.IsPlaying = false
			st.props.IsLoaded = true
			st.props.TimePosition = 0
			st.props.TimeLength = 4
			st.props.RollOffMaxDistance = 100
			st.props.RollOffMinDistance = 10
			st.props.RollOffMode = Enum.RollOffMode.Inverse
			st.signals.Ended = createSignal("Sound.Ended")
			st.signals.Stopped = createSignal("Sound.Stopped")
			st.signals.Played = createSignal("Sound.Played")
			st.signals.Loaded = createSignal("Sound.Loaded")
			st.methods.Play = function(self)
				st.props.Playing = true
				st.props.IsPlaying = true
				table.insert(runtime.soundLog, {
					soundId = tostring(st.props.SoundId),
					name = tostring(st.props.Name),
					time = runtime.clock,
					parent = if st.parent then st.parent:GetFullName() else "nil",
				})
				st.signals.Played:Fire(st.props.SoundId)
			end
			st.methods.Stop = function()
				st.props.Playing = false
				st.props.IsPlaying = false
				st.signals.Stopped:Fire(st.props.SoundId)
			end
			st.methods.Pause = function()
				st.props.Playing = false
				st.props.IsPlaying = false
			end
			st.methods.Resume = function()
				st.props.Playing = true
				st.props.IsPlaying = true
			end
		elseif classIsA(className, "Light") then
			st.props.Brightness = 1
			st.props.Color = Color3.new(1, 1, 1)
			st.props.Enabled = true
			st.props.Range = 16
			st.props.Shadows = false
			if className == "SpotLight" or className == "SurfaceLight" then
				st.props.Angle = 90
				st.props.Face = Enum.NormalId.Front
			end
		elseif classIsA(className, "LayerCollector") then
			st.props.Enabled = true
			st.props.ResetOnSpawn = true
			st.props.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			if className == "ScreenGui" then
				st.props.IgnoreGuiInset = false
				st.props.DisplayOrder = 0
			elseif className == "SurfaceGui" then
				st.props.Face = Enum.NormalId.Front
				st.props.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				st.props.PixelsPerStud = 50
				st.props.CanvasSize = Vector2.new(800, 600)
				st.props.AlwaysOnTop = false
				st.props.LightInfluence = 0
			elseif className == "BillboardGui" then
				st.props.Size = UDim2.fromOffset(120, 40)
				st.props.StudsOffset = Vector3.zero
				st.props.MaxDistance = 60
				st.props.AlwaysOnTop = false
			end
		elseif classIsA(className, "GuiObject") then
			st.props.Visible = true
			st.props.Position = UDim2.new()
			st.props.Size = UDim2.fromOffset(100, 100)
			st.props.AnchorPoint = Vector2.zero
			st.props.BackgroundColor3 = Color3.new(1, 1, 1)
			st.props.BackgroundTransparency = 0
			st.props.BorderSizePixel = 0
			st.props.LayoutOrder = 0
			st.props.ZIndex = 1
			st.props.Active = false
			st.props.ClipsDescendants = false
			st.props.Rotation = 0
			st.props.AutomaticSize = Enum.AutomaticSize.None
			st.props.AbsolutePosition = Vector2.zero
			st.props.AbsoluteSize = Vector2.new(100, 100)
			st.signals.InputBegan = createSignal("GuiObject.InputBegan")
			st.signals.InputEnded = createSignal("GuiObject.InputEnded")
			st.signals.MouseEnter = createSignal("GuiObject.MouseEnter")
			st.signals.MouseLeave = createSignal("GuiObject.MouseLeave")
			if className == "TextLabel" or className == "TextButton" or className == "TextBox" then
				st.props.Text = ""
				st.props.TextColor3 = Color3.new(1, 1, 1)
				st.props.TextSize = 14
				st.props.TextScaled = false
				st.props.TextWrapped = false
				st.props.TextTransparency = 0
				st.props.TextStrokeTransparency = 1
				st.props.TextXAlignment = Enum.TextXAlignment.Center
				st.props.TextYAlignment = Enum.TextYAlignment.Center
				st.props.RichText = false
				st.props.Font = Enum.Font.Gotham
			end
			if className == "ImageLabel" or className == "ImageButton" then
				st.props.Image = ""
				st.props.ImageColor3 = Color3.new(1, 1, 1)
				st.props.ImageTransparency = 0
				st.props.ScaleType = Enum.ScaleType.Stretch
			end
			if classIsA(className, "GuiButton") then
				st.props.AutoButtonColor = true
				st.signals.Activated = createSignal("GuiButton.Activated")
				st.signals.MouseButton1Click = createSignal("GuiButton.MouseButton1Click")
				st.signals.MouseButton1Down = createSignal("GuiButton.MouseButton1Down")
				st.signals.MouseButton1Up = createSignal("GuiButton.MouseButton1Up")
			end
			if className == "TextBox" then
				st.props.PlaceholderText = ""
				st.props.ClearTextOnFocus = true
				st.signals.FocusLost = createSignal("TextBox.FocusLost")
				st.signals.Focused = createSignal("TextBox.Focused")
			end
			if className == "ScrollingFrame" then
				st.props.CanvasSize = UDim2.fromScale(0, 2)
				st.props.CanvasPosition = Vector2.zero
				st.props.ScrollBarThickness = 6
			end
			if className == "CanvasGroup" then
				st.props.GroupTransparency = 0
				st.props.GroupColor3 = Color3.new(1, 1, 1)
			end
		elseif classIsA(className, "ValueBase") then
			if className == "StringValue" then
				st.props.Value = ""
			elseif className == "IntValue" or className == "NumberValue" then
				st.props.Value = 0
			elseif className == "BoolValue" then
				st.props.Value = false
			elseif className == "Vector3Value" then
				st.props.Value = Vector3.zero
			elseif className == "CFrameValue" then
				st.props.Value = CFrame.identity
			elseif className == "Color3Value" then
				st.props.Value = Color3.new(0, 0, 0)
			else
				st.props.Value = nil
			end
		elseif className == "Highlight" then
			st.props.Enabled = true
			st.props.FillColor = Color3.fromRGB(255, 0, 0)
			st.props.FillTransparency = 0.5
			st.props.OutlineColor = Color3.new(1, 1, 1)
			st.props.OutlineTransparency = 0
		elseif className == "Atmosphere" then
			st.props.Density = 0.35
			st.props.Offset = 0
			st.props.Color = Color3.fromRGB(20, 24, 32)
			st.props.Decay = Color3.fromRGB(10, 12, 18)
			st.props.Glare = 0
			st.props.Haze = 2
		elseif className == "ColorCorrectionEffect" then
			st.props.Enabled = true
			st.props.Brightness = 0
			st.props.Contrast = 0
			st.props.Saturation = 0
			st.props.TintColor = Color3.new(1, 1, 1)
		elseif className == "BloomEffect" then
			st.props.Enabled = true
			st.props.Intensity = 0.4
			st.props.Size = 24
			st.props.Threshold = 0.95
		elseif className == "DepthOfFieldEffect" then
			st.props.Enabled = true
			st.props.FarIntensity = 0.2
			st.props.FocusDistance = 25
			st.props.InFocusRadius = 20
			st.props.NearIntensity = 0.1
		elseif className == "Attachment" then
			st.props.Position = Vector3.zero
			st.props.CFrame = CFrame.identity
			st.props.WorldPosition = Vector3.zero
			st.props.WorldCFrame = CFrame.identity
		end

		if parent ~= nil then
			setParentInternal(proxy, parent)
		end
		return proxy
	end

	runtime.Instance = {
		new = function(className: string, parent: any?)
			return createInstance(className, parent)
		end,
		fromExisting = function(existing: any)
			return existing:Clone()
		end,
	}

	-- ========================================================================
	-- DataModel (`game`) & Core Services Setup
	-- ========================================================================
	local game = createInstance("DataModel", nil)
	local gameSt = instanceStates[game]
	gameSt.props.Name = "MalamDiGedungFikom"
	gameSt.props.PlaceId = 2026122900
	gameSt.props.GameId = 20261229
	gameSt.props.JobId = "fikom-headless-20p-sim"
	gameSt.props.CreatorId = 1
	runtime.game = game

	local services: { [string]: any } = {}

	local function registerService(serviceName: string, inst: any)
		instanceStates[inst].props.Name = serviceName
		setParentInternal(inst, game)
		services[serviceName] = inst
		runtime[serviceName] = inst
		return inst
	end

	-- Workspace (with 3D OBB Raycast & Spatial Queries!)
	local workspace = registerService("Workspace", createInstance("Workspace", nil))
	local wsSt = instanceStates[workspace]
	wsSt.props.Gravity = 196.2
	local currentCam = createInstance("Camera", workspace)
	currentCam.Name = "Camera"
	wsSt.props.CurrentCamera = currentCam
	runtime.workspace = workspace

	local function isFilteredOut(part: any, filterList: { any }?, filterType: any?): boolean
		if not filterList or #filterList == 0 then
			return false
		end
		local matches = false
		for _, item in ipairs(filterList) do
			if item ~= nil and (part == item or part:IsDescendantOf(item)) then
				matches = true
				break
			end
		end
		local isInclude = filterType == Enum.RaycastFilterType.Include
			or filterType == Enum.RaycastFilterType.Whitelist
		if isInclude then
			return not matches
		end
		return matches
	end

	wsSt.methods.Raycast = function(self, origin, direction, params)
		local dirLen = direction.Magnitude
		if dirLen <= 1e-9 then
			return nil
		end
		local unitDir = direction / dirLen
		local filterList = params and params.FilterDescendantsInstances or nil
		local filterType = params and params.FilterType or Enum.RaycastFilterType.Exclude
		local respectCanCollide = params and params.RespectCanCollide == true

		local bestT = dirLen
		local bestPart = nil
		local bestNormal = Vector3.yAxis

		for _, desc in ipairs(self:GetDescendants()) do
			if desc:IsA("BasePart") then
				if
					desc.CanQuery ~= false and (not respectCanCollide or desc.CanCollide ~= false)
				then
					if not isFilteredOut(desc, filterList, filterType) then
						local cf = desc.CFrame
						local half = desc.Size * 0.5
						local localOrig = cf:PointToObjectSpace(origin)
						local localDir = cf:VectorToObjectSpace(unitDir)

						local tMin = 0.0
						local tMax = bestT
						local hitAxis = 0
						local hitSign = 1
						local valid = true

						local axes = {
							{ o = localOrig.X, d = localDir.X, h = half.X, idx = 1 },
							{ o = localOrig.Y, d = localDir.Y, h = half.Y, idx = 2 },
							{ o = localOrig.Z, d = localDir.Z, h = half.Z, idx = 3 },
						}

						for _, ax in ipairs(axes) do
							if math.abs(ax.d) < 1e-9 then
								if ax.o < -ax.h or ax.o > ax.h then
									valid = false
									break
								end
							else
								local invD = 1.0 / ax.d
								local t1 = (-ax.h - ax.o) * invD
								local t2 = (ax.h - ax.o) * invD
								local sgn = -1
								if t1 > t2 then
									t1, t2 = t2, t1
									sgn = 1
								end
								if t1 > tMin then
									tMin = t1
									hitAxis = ax.idx
									hitSign = sgn
								end
								if t2 < tMax then
									tMax = t2
								end
								if tMin > tMax then
									valid = false
									break
								end
							end
						end

						if valid and tMin >= 0 and tMin <= bestT then
							bestT = tMin
							bestPart = desc
							local localN = if hitAxis == 1
								then Vector3.new(hitSign, 0, 0)
								elseif hitAxis == 2 then Vector3.new(0, hitSign, 0)
								else Vector3.new(0, 0, hitSign)
							bestNormal = cf:VectorToWorldSpace(localN)
						end
					end
				end
			end
		end

		if bestPart ~= nil then
			local hitPos = origin + unitDir * bestT
			return registerTypeof({
				Instance = bestPart,
				Position = hitPos,
				Normal = bestNormal,
				Distance = bestT,
				Material = bestPart.Material,
			}, "RaycastResult")
		end
		return nil
	end

	wsSt.methods.GetPartBoundsInRadius = function(self, center, radius: number, params)
		local filterList = params and params.FilterDescendantsInstances or nil
		local filterType = params and params.FilterType or Enum.RaycastFilterType.Exclude
		local maxParts = params and params.MaxParts or 0
		local respectCanCollide = params and params.RespectCanCollide == true
		local results = {}
		for _, desc in ipairs(self:GetDescendants()) do
			if desc:IsA("BasePart") and desc.CanQuery ~= false then
				if not respectCanCollide or desc.CanCollide ~= false then
					if not isFilteredOut(desc, filterList, filterType) then
						local approxR = desc.Size.Magnitude * 0.5
						if (desc.Position - center).Magnitude <= (radius + approxR) then
							table.insert(results, desc)
							if maxParts > 0 and #results >= maxParts then
								break
							end
						end
					end
				end
			end
		end
		return results
	end

	wsSt.methods.GetPartBoundsInBox = function(self, boxCF, boxSize, params)
		local filterList = params and params.FilterDescendantsInstances or nil
		local filterType = params and params.FilterType or Enum.RaycastFilterType.Exclude
		local maxParts = params and params.MaxParts or 0
		local half = boxSize * 0.5
		local results = {}
		for _, desc in ipairs(self:GetDescendants()) do
			if desc:IsA("BasePart") and desc.CanQuery ~= false then
				if not isFilteredOut(desc, filterList, filterType) then
					local rel = boxCF:PointToObjectSpace(desc.Position)
					local pHalf = desc.Size * 0.5
					if
						math.abs(rel.X) <= (half.X + pHalf.X)
						and math.abs(rel.Y) <= (half.Y + pHalf.Y)
						and math.abs(rel.Z) <= (half.Z + pHalf.Z)
					then
						table.insert(results, desc)
						if maxParts > 0 and #results >= maxParts then
							break
						end
					end
				end
			end
		end
		return results
	end

	wsSt.methods.GetPartsInPart = function(self, part, params)
		return self:GetPartBoundsInBox(part.CFrame, part.Size, params)
	end

	wsSt.methods.GetServerTimeNow = function()
		return runtime.baseEpoch + runtime.clock
	end

	-- Players Service
	local Players = registerService("Players", createInstance("Players", nil))
	local plrsSt = instanceStates[Players]
	plrsSt.props.MaxPlayers = 20
	plrsSt.props.PreferredPlayers = 20
	plrsSt.props.RespawnTime = 5
	plrsSt.props.CharacterAutoLoads = true
	plrsSt.signals.PlayerAdded = createSignal("Players.PlayerAdded")
	plrsSt.signals.PlayerRemoving = createSignal("Players.PlayerRemoving")
	plrsSt.methods.GetPlayers = function(self)
		local list = {}
		for _, child in ipairs(self:GetChildren()) do
			if child.ClassName == "Player" then
				table.insert(list, child)
			end
		end
		return list
	end
	plrsSt.methods.GetPlayerByUserId = function(self, userId: number)
		for _, plr in ipairs(self:GetPlayers()) do
			if plr.UserId == userId then
				return plr
			end
		end
		return nil
	end
	plrsSt.methods.GetPlayerFromCharacter = function(self, characterModel)
		if characterModel == nil then
			return nil
		end
		for _, plr in ipairs(self:GetPlayers()) do
			if plr.Character == characterModel then
				return plr
			end
		end
		return nil
	end

	-- Standard Container Services
	registerService("ReplicatedStorage", createInstance("ReplicatedStorage", nil))
	registerService("ReplicatedFirst", createInstance("ReplicatedFirst", nil))
	registerService("ServerScriptService", createInstance("ServerScriptService", nil))
	registerService("ServerStorage", createInstance("ServerStorage", nil))
	registerService("StarterGui", createInstance("StarterGui", nil))
	registerService("StarterPack", createInstance("StarterPack", nil))
	local StarterPlayer = registerService("StarterPlayer", createInstance("StarterPlayer", nil))
	local sps = createInstance("StarterPlayerScripts", StarterPlayer)
	sps.Name = "StarterPlayerScripts"
	local scs = createInstance("StarterCharacterScripts", StarterPlayer)
	scs.Name = "StarterCharacterScripts"

	-- Lighting
	local Lighting = registerService("Lighting", createInstance("Lighting", nil))
	local lightSt = instanceStates[Lighting]
	lightSt.props.Ambient = Color3.new(0.02, 0.025, 0.035)
	lightSt.props.OutdoorAmbient = Color3.new(0.03, 0.035, 0.05)
	lightSt.props.Brightness = 0.35
	lightSt.props.ClockTime = 23.75
	lightSt.props.FogStart = 0
	lightSt.props.FogEnd = 150
	lightSt.props.FogColor = Color3.new(0.01, 0.01, 0.015)
	lightSt.props.GlobalShadows = true
	lightSt.props.ExposureCompensation = 0
	lightSt.props.Technology = Enum.Technology.Future

	-- SoundService
	local SoundService = registerService("SoundService", createInstance("SoundService", nil))
	local ssSt = instanceStates[SoundService]
	ssSt.props.AmbientReverb = Enum.ReverbType.Auditorium
	ssSt.props.DistanceFactor = 3.33
	ssSt.props.DopplerScale = 1.0
	ssSt.props.RolloffScale = 1.15
	ssSt.methods.PlayLocalSound = function(_, snd)
		if snd and snd.Play then
			snd:Play()
		end
	end

	-- CollectionService
	local CollectionService =
		registerService("CollectionService", createInstance("CollectionService", nil))
	local csSt = instanceStates[CollectionService]
	csSt.methods.AddTag = function(_, inst, tag: string)
		if inst and robloxTypeof(inst) == "Instance" then
			inst:AddTag(tag)
		end
	end
	csSt.methods.RemoveTag = function(_, inst, tag: string)
		if inst and robloxTypeof(inst) == "Instance" then
			inst:RemoveTag(tag)
		end
	end
	csSt.methods.HasTag = function(_, inst, tag: string): boolean
		if inst and robloxTypeof(inst) == "Instance" then
			return inst:HasTag(tag)
		end
		return false
	end
	csSt.methods.GetTags = function(_, inst): { string }
		if inst and robloxTypeof(inst) == "Instance" then
			return inst:GetTags()
		end
		return {}
	end
	csSt.methods.GetTagged = function(_, tag: string): { any }
		local bucket = tagBuckets[tag]
		if not bucket then
			return {}
		end
		local list = {}
		for inst in pairs(bucket) do
			local ist = instanceStates[inst]
			if ist and not ist.destroyed then
				table.insert(list, inst)
			end
		end
		table.sort(list, function(a, b)
			return a.Name < b.Name
		end)
		return list
	end
	csSt.methods.GetInstanceAddedSignal = function(_, tag: string)
		if not tagAddedSignals[tag] then
			tagAddedSignals[tag] = createSignal("TagAdded:" .. tag)
		end
		return tagAddedSignals[tag]
	end
	csSt.methods.GetInstanceRemovedSignal = function(_, tag: string)
		if not tagRemovedSignals[tag] then
			tagRemovedSignals[tag] = createSignal("TagRemoved:" .. tag)
		end
		return tagRemovedSignals[tag]
	end

	-- RunService
	local RunService = registerService("RunService", createInstance("RunService", nil))
	local rsSt = instanceStates[RunService]
	rsSt.signals.Heartbeat = createSignal("RunService.Heartbeat")
	rsSt.signals.Stepped = createSignal("RunService.Stepped")
	rsSt.signals.RenderStepped = createSignal("RunService.RenderStepped")
	rsSt.signals.PreSimulation = createSignal("RunService.PreSimulation")
	rsSt.signals.PostSimulation = createSignal("RunService.PostSimulation")
	rsSt.signals.PreRender = createSignal("RunService.PreRender")
	rsSt.signals.PreAnimation = createSignal("RunService.PreAnimation")
	rsSt.methods.IsServer = function()
		return getCurrentPlayer() == nil
	end
	rsSt.methods.IsClient = function()
		return getCurrentPlayer() ~= nil
	end
	rsSt.methods.IsStudio = function()
		return true
	end
	rsSt.methods.IsRunning = function()
		return true
	end
	rsSt.methods.IsRunMode = function()
		return true
	end
	rsSt.methods.BindToRenderStep = function(_, name: string, priority: number, fn: (number) -> ())
		table.insert(runtime.renderStepBindings, { name = name, priority = priority, fn = fn })
		table.sort(runtime.renderStepBindings, function(a, b)
			return a.priority < b.priority
		end)
	end
	rsSt.methods.UnbindFromRenderStep = function(_, name: string)
		for i = #runtime.renderStepBindings, 1, -1 do
			if runtime.renderStepBindings[i].name == name then
				table.remove(runtime.renderStepBindings, i)
			end
		end
	end

	-- PathfindingService
	local PathfindingService =
		registerService("PathfindingService", createInstance("PathfindingService", nil))
	instanceStates[PathfindingService].methods.CreatePath = function(_, _agentParams)
		local pathObj = createInstance("Path", nil)
		local pst = instanceStates[pathObj]
		pst.props.Status = Enum.PathStatus.NoPath
		pst.signals.Blocked = createSignal("Path.Blocked")
		pst.signals.Unblocked = createSignal("Path.Unblocked")
		local waypoints = {}

		pst.methods.ComputeAsync = function(_, startPos, finishPos)
			table.clear(waypoints)
			if robloxTypeof(startPos) ~= "Vector3" or robloxTypeof(finishPos) ~= "Vector3" then
				pst.props.Status = Enum.PathStatus.NoPath
				return
			end
			local diff = finishPos - startPos
			local dist = diff.Magnitude
			local steps = math.max(1, math.ceil(dist / 8))
			for i = 0, steps do
				local alpha = i / steps
				table.insert(waypoints, {
					Position = startPos:Lerp(finishPos, alpha),
					Action = Enum.PathWaypointAction.Walk,
					Label = "Walk",
				})
			end
			pst.props.Status = Enum.PathStatus.Success
		end

		pst.methods.GetWaypoints = function()
			return table.clone(waypoints)
		end

		return pathObj
	end

	-- TweenService
	local TweenService = registerService("TweenService", createInstance("TweenService", nil))
	local tsSt = instanceStates[TweenService]
	tsSt.methods.Create = function(_, targetInst, tweenInfo, goalProps)
		local tween = createInstance("Tween", nil)
		local tst = instanceStates[tween]
		tst.props.Instance = targetInst
		tst.props.TweenInfo = tweenInfo or TweenInfo.new(0.5)
		tst.props.PlaybackState = Enum.PlaybackState.Begin
		tst.signals.Completed = createSignal("Tween.Completed")

		local record = {
			tween = tween,
			target = targetInst,
			duration = math.max(0, (tweenInfo and tweenInfo.Time) or 0.5),
			elapsed = 0,
			startProps = {} :: { [string]: any },
			goalProps = table.clone(goalProps or {}),
			active = false,
		}

		tst.methods.Play = function()
			if record.duration <= 0 then
				for k, v in pairs(record.goalProps) do
					targetInst[k] = v
				end
				tst.props.PlaybackState = Enum.PlaybackState.Completed
				tst.signals.Completed:Fire(Enum.PlaybackState.Completed)
				return
			end
			record.elapsed = 0
			record.startProps = {}
			for k in pairs(record.goalProps) do
				record.startProps[k] = targetInst[k]
			end
			record.active = true
			tst.props.PlaybackState = Enum.PlaybackState.Playing
			table.insert(runtime.activeTweens, record)
		end

		tst.methods.Cancel = function()
			record.active = false
			tst.props.PlaybackState = Enum.PlaybackState.Cancelled
			tst.signals.Completed:Fire(Enum.PlaybackState.Cancelled)
		end

		tst.methods.Pause = function()
			record.active = false
			tst.props.PlaybackState = Enum.PlaybackState.Paused
		end

		return tween
	end
	tsSt.methods.GetValue = function(_, alpha: number)
		return math.clamp(alpha, 0, 1)
	end

	-- ProximityPromptService
	local ProximityPromptService =
		registerService("ProximityPromptService", createInstance("ProximityPromptService", nil))
	local ppsSt = instanceStates[ProximityPromptService]
	ppsSt.props.Enabled = true
	ppsSt.props.MaxPromptsVisible = 16
	ppsSt.signals.PromptTriggered = createSignal("ProximityPromptService.PromptTriggered")
	ppsSt.signals.PromptButtonHoldBegan =
		createSignal("ProximityPromptService.PromptButtonHoldBegan")
	ppsSt.signals.PromptButtonHoldEnded =
		createSignal("ProximityPromptService.PromptButtonHoldEnded")
	ppsSt.signals.PromptShown = createSignal("ProximityPromptService.PromptShown")
	ppsSt.signals.PromptHidden = createSignal("ProximityPromptService.PromptHidden")

	-- HttpService
	local HttpService = registerService("HttpService", createInstance("HttpService", nil))
	local httpSt = instanceStates[HttpService]
	httpSt.methods.GenerateGUID = function(_, wrapInCurlyBraces: boolean?)
		runtime.guidCounter += 1
		local c = runtime.guidCounter
		local uuid = string.format("f1c0%04x-2026-4000-8000-%012x", c % 65536, c)
		if wrapInCurlyBraces == false then
			return uuid
		end
		return "{" .. uuid .. "}"
	end
	httpSt.methods.JSONEncode = function(_, data: any): string
		return serde.encode("json", data)
	end
	httpSt.methods.JSONDecode = function(_, jsonStr: string): any
		return serde.decode("json", jsonStr)
	end

	-- Debris
	local Debris = registerService("Debris", createInstance("Debris", nil))
	instanceStates[Debris].methods.AddItem = function(_, item: any, lifetime: number?)
		if item ~= nil and robloxTypeof(item) == "Instance" then
			taskLib.delay(lifetime or 10, function()
				local ist = instanceStates[item]
				if ist and not ist.destroyed then
					item:Destroy()
				end
			end)
		end
	end

	-- UserInputService & ContextActionService
	local UserInputService =
		registerService("UserInputService", createInstance("UserInputService", nil))
	local uisSt = instanceStates[UserInputService]
	uisSt.props.TouchEnabled = false
	uisSt.props.KeyboardEnabled = true
	uisSt.props.MouseEnabled = true
	uisSt.props.GamepadEnabled = false
	uisSt.props.MouseBehavior = Enum.MouseBehavior.Default
	uisSt.props.MouseIconEnabled = true
	uisSt.signals.InputBegan = createSignal("UserInputService.InputBegan")
	uisSt.signals.InputEnded = createSignal("UserInputService.InputEnded")
	uisSt.signals.InputChanged = createSignal("UserInputService.InputChanged")
	uisSt.signals.WindowFocusReleased = createSignal("UserInputService.WindowFocusReleased")
	uisSt.signals.WindowFocused = createSignal("UserInputService.WindowFocused")
	local heldKeys: { [any]: boolean } = {}
	uisSt.methods.IsKeyDown = function(_, keyCode)
		return heldKeys[keyCode] == true
	end
	uisSt.methods.GetMouseLocation = function()
		return Vector2.new(960, 540)
	end
	uisSt.methods.GetFocusedTextBox = function()
		return nil
	end
	uisSt.methods.GetMouseDelta = function()
		return Vector2.zero
	end

	local ContextActionService =
		registerService("ContextActionService", createInstance("ContextActionService", nil))
	local casSt = instanceStates[ContextActionService]
	local boundActions: { [string]: any } = {}
	casSt.methods.BindAction = function(
		_,
		actionName: string,
		fn: any,
		_createTouchButton: boolean?,
		...
	)
		boundActions[actionName] = { fn = fn, keys = { ... } }
	end
	casSt.methods.BindActionAtPriority = function(
		_,
		actionName: string,
		fn: any,
		_createTouchButton: boolean?,
		_prio: number?,
		...
	)
		boundActions[actionName] = { fn = fn, keys = { ... } }
	end
	casSt.methods.UnbindAction = function(_, actionName: string)
		boundActions[actionName] = nil
	end
	casSt.methods.GetButton = function()
		return nil
	end
	casSt.methods.SetTitle = function() end
	casSt.methods.SetPosition = function() end

	-- DataStoreService (in-memory mock)
	local DataStoreService =
		registerService("DataStoreService", createInstance("DataStoreService", nil))
	local dsSt = instanceStates[DataStoreService]
	local function getStore(name: string, scope: string?)
		local key = name .. "::" .. (scope or "global")
		if not runtime.dataStores[key] then
			runtime.dataStores[key] = {}
		end
		local bucket = runtime.dataStores[key]
		return {
			GetAsync = function(_, k: string)
				return bucket[k]
			end,
			SetAsync = function(_, k: string, v: any)
				bucket[k] = v
				return "v1"
			end,
			UpdateAsync = function(_, k: string, transformFn: (any) -> any)
				local updated = transformFn(bucket[k])
				if updated ~= nil then
					bucket[k] = updated
				end
				return bucket[k]
			end,
			IncrementAsync = function(_, k: string, delta: number?)
				bucket[k] = (tonumber(bucket[k]) or 0) + (delta or 1)
				return bucket[k]
			end,
			RemoveAsync = function(_, k: string)
				local old = bucket[k]
				bucket[k] = nil
				return old
			end,
		}
	end
	dsSt.methods.GetDataStore = function(_, name: string, scope: string?)
		return getStore(name, scope)
	end
	dsSt.methods.GetOrderedDataStore = function(_, name: string, scope: string?)
		return getStore("ordered_" .. name, scope)
	end

	-- Extra common services
	registerService("Teams", createInstance("Teams", nil))
	registerService("TextChatService", createInstance("TextChatService", nil))
	local GuiService = registerService("GuiService", createInstance("GuiService", nil))
	instanceStates[GuiService].methods.GetGuiInset = function()
		return Vector2.new(0, 36), Vector2.zero
	end
	registerService("BadgeService", createInstance("BadgeService", nil))
	registerService("MarketplaceService", createInstance("MarketplaceService", nil))

	-- VoiceChatService (optional spatial mic-noise hook for v1.1.0)
	local VoiceChatService =
		registerService("VoiceChatService", createInstance("VoiceChatService", nil))
	runtime.voiceEnabledUsers = {} :: { [number]: boolean }
	instanceStates[VoiceChatService].methods.IsVoiceEnabledForUserIdAsync = function(
		_,
		userId: number
	): boolean
		local explicit = runtime.voiceEnabledUsers[userId]
		if explicit ~= nil then
			return explicit
		end
		return true
	end
	function runtime:SetVoiceEnabled(userId: number, enabled: boolean)
		self.voiceEnabledUsers[userId] = enabled
	end

	-- game:GetService / FindService
	gameSt.methods.GetService = function(_, serviceName: string)
		if services[serviceName] then
			return services[serviceName]
		end
		local created = registerService(serviceName, createInstance(serviceName, nil))
		return created
	end
	gameSt.methods.FindService = function(_, serviceName: string)
		return services[serviceName]
	end
	gameSt.methods.IsLoaded = function()
		return true
	end
	gameSt.signals.Loaded = createSignal("DataModel.Loaded")
	gameSt.methods.BindToClose = function() end

	-- ========================================================================
	-- Custom Environment & Instance-Aware require(ModuleScript)
	-- ========================================================================
	local sharedGlobalTable = {}
	local gGlobalTable = {}

	local DateTimeLib = {}
	local function makeDateTime(unixMillis: number)
		return registerTypeof({
			UnixTimestamp = math.floor(unixMillis / 1000),
			UnixTimestampMillis = math.floor(unixMillis),
			ToIsoDate = function()
				return "2026-12-29T23:45:00Z"
			end,
			FormatUniversalTime = function()
				return "2026-12-29 23:45:00"
			end,
			FormatLocalTime = function()
				return "2026-12-29 23:45:00"
			end,
		}, "DateTime")
	end
	function DateTimeLib.now()
		return makeDateTime((runtime.baseEpoch + runtime.clock) * 1000)
	end
	function DateTimeLib.fromUnixTimestamp(sec: number)
		return makeDateTime(sec * 1000)
	end
	function DateTimeLib.fromUnixTimestampMillis(ms: number)
		return makeDateTime(ms)
	end

	local virtualOs = setmetatable({
		clock = function()
			return runtime.clock
		end,
		time = function(t: any?)
			if t ~= nil then
				return os.time(t)
			end
			return runtime.baseEpoch + math.floor(runtime.clock)
		end,
		date = os.date,
		difftime = os.difftime,
	}, { __index = os })

	function runtime:BuildScriptEnv(scriptInstance: any, ownerPlayer: any?)
		local env = {
			-- Standard Luau globals
			assert = assert,
			error = error,
			getmetatable = getmetatable,
			ipairs = ipairs,
			newproxy = newproxy,
			next = next,
			pairs = pairs,
			pcall = pcall,
			rawequal = rawequal,
			rawget = rawget,
			rawlen = rawlen,
			rawset = rawset,
			select = select,
			setmetatable = setmetatable,
			tonumber = tonumber,
			tostring = tostring,
			type = type,
			typeof = robloxTypeof,
			unpack = unpack or table.unpack,
			xpcall = xpcall,
			_VERSION = _VERSION,
			_G = gGlobalTable,
			shared = sharedGlobalTable,
			bit32 = bit32,
			buffer = buffer,
			coroutine = coroutine,
			debug = debug,
			math = math,
			os = virtualOs,
			string = string,
			table = table,
			utf8 = utf8,
			vector = vector,

			-- Logging (quiet-aware so 20P loops stay crisp)
			print = function(...)
				local parts = {}
				for i = 1, select("#", ...) do
					table.insert(parts, tostring(select(i, ...)))
				end
				local line = table.concat(parts, "\t")
				table.insert(runtime.logs, line)
				if not runtime.quiet then
					print(line)
				end
			end,
			warn = function(...)
				local parts = {}
				for i = 1, select("#", ...) do
					table.insert(parts, tostring(select(i, ...)))
				end
				local line = table.concat(parts, "\t")
				table.insert(runtime.warnings, line)
				if not runtime.quiet then
					warn(line)
				end
			end,

			-- Roblox Engine Globals
			game = game,
			Game = game,
			workspace = workspace,
			Workspace = workspace,
			script = scriptInstance,
			Instance = runtime.Instance,
			Vector2 = Vector2,
			Vector3 = Vector3,
			CFrame = CFrame,
			Color3 = Color3,
			BrickColor = BrickColor,
			UDim = UDim,
			UDim2 = UDim2,
			Rect = Rect,
			NumberRange = NumberRange,
			NumberSequence = NumberSequence,
			NumberSequenceKeypoint = NumberSequenceKeypoint,
			ColorSequence = ColorSequence,
			ColorSequenceKeypoint = ColorSequenceKeypoint,
			Ray = Ray,
			Region3 = Region3,
			PhysicalProperties = PhysicalProperties,
			TweenInfo = TweenInfo,
			RaycastParams = RaycastParams,
			OverlapParams = OverlapParams,
			Random = RandomClass,
			DateTime = DateTimeLib,
			Font = FontClass,
			Enum = Enum,
			task = taskLib,
			wait = taskLib.wait,
			delay = taskLib.delay,
			spawn = taskLib.spawn,
			tick = function()
				return runtime.baseEpoch + runtime.clock
			end,
			time = function()
				return runtime.clock
			end,
			elapsedTime = function()
				return runtime.clock
			end,
			require = function(target: any)
				local activeOwner = getCurrentPlayer()
				if activeOwner == nil then
					activeOwner = ownerPlayer
				end
				return runtime:RequireModule(target, activeOwner)
			end,
		}
		return env
	end

	local LOADING_SENTINEL = {}
	local NIL_RESULT_SENTINEL = {}

	function runtime:RequireModule(moduleInstance: any, ownerPlayer: any?)
		assert(
			robloxTypeof(moduleInstance) == "Instance"
				and moduleInstance.ClassName == "ModuleScript",
			"Attempted to call require with invalid argument(s): expected ModuleScript Instance, got "
				.. tostring(moduleInstance)
		)
		local cacheTable = self.serverModuleCache
		if ownerPlayer ~= nil then
			if not self.clientModuleCaches[ownerPlayer] then
				self.clientModuleCaches[ownerPlayer] = {}
			end
			cacheTable = self.clientModuleCaches[ownerPlayer]
		end

		local cached = cacheTable[moduleInstance]
		if cached == LOADING_SENTINEL then
			error("Circular require detected while loading " .. moduleInstance:GetFullName())
		elseif cached == NIL_RESULT_SENTINEL then
			return nil
		elseif cached ~= nil then
			return cached
		end

		cacheTable[moduleInstance] = LOADING_SENTINEL
		local st = instanceStates[moduleInstance]
		local source = st.props.Source or ""
		local debugName = "@" .. (st.__filePath or moduleInstance:GetFullName())

		local bytecode = luau.compile(source)
		local env = self:BuildScriptEnv(moduleInstance, ownerPlayer)
		local chunk = luau.load(bytecode, {
			debugName = debugName,
			environment = env,
			injectGlobals = false,
		})

		local running = coroutine.running()
		local prevOwner = if running then self.coroutinePlayer[running] else nil
		if running and ownerPlayer ~= nil then
			self.coroutinePlayer[running] = ownerPlayer
		end

		local ok, result = xpcall(chunk, function(e)
			return debug.traceback(tostring(e), 2)
		end)

		if running then
			self.coroutinePlayer[running] = prevOwner
		end

		if not ok then
			cacheTable[moduleInstance] = nil
			self:RecordError("require(" .. moduleInstance:GetFullName() .. ")", result)
			error(result, 2)
		end

		if result == nil then
			cacheTable[moduleInstance] = NIL_RESULT_SENTINEL
		else
			cacheTable[moduleInstance] = result
		end
		return result
	end

	function runtime:ExecuteScript(scriptInstance: any, ownerPlayer: any?)
		local st = instanceStates[scriptInstance]
		if not st or st.props.Disabled == true or st.props.Enabled == false then
			return nil
		end
		local source = st.props.Source or ""
		local debugName = "@" .. (st.__filePath or scriptInstance:GetFullName())
		local bytecode = luau.compile(source)
		local env = self:BuildScriptEnv(scriptInstance, ownerPlayer)
		local chunk = luau.load(bytecode, {
			debugName = debugName,
			environment = env,
			injectGlobals = false,
		})
		return self:SpawnWithOwner(ownerPlayer, chunk)
	end

	-- ========================================================================
	-- Rojo Project & Model (.model.json / .rbxmx / .meta.json) Loader
	-- ========================================================================
	local COLOR_PROPS = {
		Color = true,
		Color3 = true,
		Ambient = true,
		OutdoorAmbient = true,
		FogColor = true,
		BackgroundColor3 = true,
		BorderColor3 = true,
		TextColor3 = true,
		TextStrokeColor3 = true,
		ImageColor3 = true,
		TintColor = true,
		FillColor = true,
		OutlineColor = true,
		Decay = true,
		GroupColor3 = true,
	}

	local VEC3_PROPS = {
		Size = true,
		Position = true,
		Orientation = true,
		StudsOffset = true,
		AssemblyLinearVelocity = true,
		AssemblyAngularVelocity = true,
	}

	local function decodeRojoPropertyValue(inst: any, propName: string, rawVal: any): any
		-- Unwrap Rojo explicit typed property wrapper e.g. { Color3 = [r, g, b] } or { Color3uint8 = [255, 0, 0] }
		if type(rawVal) == "table" and robloxTypeof(rawVal) == "table" then
			if rawVal.Color3 then
				local c = rawVal.Color3
				return Color3.new(c[1], c[2], c[3])
			elseif rawVal.Color3uint8 then
				local c = rawVal.Color3uint8
				return Color3.fromRGB(c[1], c[2], c[3])
			elseif rawVal.Vector3 then
				local v = rawVal.Vector3
				return Vector3.new(v[1], v[2], v[3])
			elseif rawVal.Vector2 then
				local v = rawVal.Vector2
				return Vector2.new(v[1], v[2])
			elseif rawVal.CFrame then
				local cf = rawVal.CFrame
				if cf.position and cf.orientation then
					local p = cf.position
					local o = cf.orientation
					return CFrame.new(
						p[1],
						p[2],
						p[3],
						o[1][1],
						o[1][2],
						o[1][3],
						o[2][1],
						o[2][2],
						o[2][3],
						o[3][1],
						o[3][2],
						o[3][3]
					)
				elseif #cf >= 12 then
					return CFrame.new(table.unpack(cf, 1, 12))
				elseif #cf == 3 then
					return CFrame.new(cf[1], cf[2], cf[3])
				end
			elseif rawVal.UDim2 then
				local u = rawVal.UDim2
				if type(u[1]) == "table" then
					return UDim2.new(u[1][1], u[1][2], u[2][1], u[2][2])
				end
				return UDim2.new(u[1], u[2], u[3], u[4])
			elseif rawVal.Enum then
				return rawVal.Enum
			elseif rawVal.Bool ~= nil then
				return rawVal.Bool
			elseif rawVal.Float32 ~= nil then
				return rawVal.Float32
			elseif rawVal.Float64 ~= nil then
				return rawVal.Float64
			elseif rawVal.Int32 ~= nil then
				return rawVal.Int32
			elseif rawVal.Int64 ~= nil then
				return rawVal.Int64
			elseif rawVal.String ~= nil then
				return rawVal.String
			elseif rawVal.Tags and type(rawVal.Tags) == "table" then
				for _, tag in ipairs(rawVal.Tags) do
					inst:AddTag(tostring(tag))
				end
				return nil
			end

			-- Implicit Rojo shorthand arrays
			if COLOR_PROPS[propName] and #rawVal == 3 then
				local a, b, c = rawVal[1], rawVal[2], rawVal[3]
				if a > 1 or b > 1 or c > 1 then
					return Color3.fromRGB(a, b, c)
				end
				return Color3.new(a, b, c)
			elseif propName == "CFrame" then
				if #rawVal >= 12 then
					return CFrame.new(table.unpack(rawVal, 1, 12))
				elseif #rawVal == 3 then
					return CFrame.new(rawVal[1], rawVal[2], rawVal[3])
				end
			elseif propName == "Size" and inst:IsA("GuiObject") and #rawVal == 4 then
				return UDim2.new(rawVal[1], rawVal[2], rawVal[3], rawVal[4])
			elseif propName == "Position" and inst:IsA("GuiObject") and #rawVal == 4 then
				return UDim2.new(rawVal[1], rawVal[2], rawVal[3], rawVal[4])
			elseif VEC3_PROPS[propName] and #rawVal == 3 then
				return Vector3.new(rawVal[1], rawVal[2], rawVal[3])
			elseif (propName == "CanvasSize" or propName == "AnchorPoint") and #rawVal == 2 then
				return Vector2.new(rawVal[1], rawVal[2])
			elseif #rawVal == 4 and (propName == "UDim2" or inst:IsA("GuiBase2d")) then
				return UDim2.new(rawVal[1], rawVal[2], rawVal[3], rawVal[4])
			end
		elseif type(rawVal) == "string" then
			if propName == "Material" then
				return Enum.Material[rawVal]
			elseif propName == "Shape" then
				return Enum.PartType[rawVal]
			elseif propName == "Font" then
				return Enum.Font[rawVal]
			elseif propName == "Face" then
				return Enum.NormalId[rawVal]
			elseif propName == "SizingMode" then
				return Enum.SurfaceGuiSizingMode[rawVal]
			elseif propName == "AmbientReverb" then
				return Enum.ReverbType[rawVal]
			end
		end
		return rawVal
	end

	local function applyMetadataToInstance(inst: any, metaNode: { [string]: any })
		local props = metaNode["$properties"] or metaNode.Properties
		if type(props) == "table" then
			for propName, rawVal in pairs(props) do
				if propName == "Tags" and type(rawVal) == "table" then
					local list = rawVal.Tags or rawVal
					for _, t in ipairs(list) do
						inst:AddTag(tostring(t))
					end
				elseif propName == "Attributes" and type(rawVal) == "table" then
					local map = rawVal.Attributes or rawVal
					for attrK, attrV in pairs(map) do
						if type(attrV) == "table" and next(attrV) ~= nil then
							local _, unwrapped = next(attrV)
							inst:SetAttribute(attrK, unwrapped)
						else
							inst:SetAttribute(attrK, attrV)
						end
					end
				else
					local decoded = decodeRojoPropertyValue(inst, propName, rawVal)
					if decoded ~= nil then
						inst[propName] = decoded
					end
				end
			end
		end
		local attrs = metaNode["$attributes"] or metaNode.Attributes
		if type(attrs) == "table" then
			for attrK, attrV in pairs(attrs) do
				if
					type(attrV) == "table"
					and next(attrV) ~= nil
					and robloxTypeof(attrV) == "table"
				then
					local k1, v1 = next(attrV)
					if
						k1 == "String"
						or k1 == "Float64"
						or k1 == "Float32"
						or k1 == "Int32"
						or k1 == "Int64"
						or k1 == "Bool"
					then
						inst:SetAttribute(attrK, v1)
					else
						inst:SetAttribute(attrK, attrV)
					end
				else
					inst:SetAttribute(attrK, attrV)
				end
			end
		end
		local tags = metaNode["$tags"] or metaNode.Tags
		if type(tags) == "table" then
			for _, tag in ipairs(tags) do
				inst:AddTag(tostring(tag))
			end
		end
	end

	local function buildModelJsonNode(
		node: { [string]: any },
		defaultName: string,
		parent: any
	): any
		local className = node.ClassName or node["$className"] or "Folder"
		local inst = createInstance(className, nil)
		inst.Name = node.Name or defaultName
		applyMetadataToInstance(inst, node)

		if type(node.Children) == "table" then
			for i, childNode in ipairs(node.Children) do
				local childName = childNode.Name or ("Child_" .. tostring(i))
				buildModelJsonNode(childNode, childName, inst)
			end
		end
		for k, v in pairs(node) do
			if
				type(k) == "string"
				and string.sub(k, 1, 1) ~= "$"
				and k ~= "ClassName"
				and k ~= "Name"
				and k ~= "Properties"
				and k ~= "Attributes"
				and k ~= "Tags"
				and k ~= "Children"
				and type(v) == "table"
			then
				buildModelJsonNode(v, k, inst)
			end
		end
		setParentInternal(inst, parent)
		return inst
	end

	-- Pure-Luau Base64 decoder for .rbxmx <BinaryString name="Tags">
	local B64_ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
	local B64_LOOKUP: { [string]: number } = {}
	for idx = 1, #B64_ALPHABET do
		B64_LOOKUP[string.sub(B64_ALPHABET, idx, idx)] = idx - 1
	end

	local function decodeBase64(b64: string): string
		local cleaned = string.gsub(b64, "[^%w%+/=]", "")
		local out = {}
		local i = 1
		local len = #cleaned
		while i <= len do
			local c1 = string.sub(cleaned, i, i)
			local c2 = string.sub(cleaned, i + 1, i + 1)
			local c3 = string.sub(cleaned, i + 2, i + 2)
			local c4 = string.sub(cleaned, i + 3, i + 3)
			local v1 = B64_LOOKUP[c1] or 0
			local v2 = B64_LOOKUP[c2] or 0
			local v3 = B64_LOOKUP[c3] or 0
			local v4 = B64_LOOKUP[c4] or 0
			local triple =
				bit32.bor(bit32.lshift(v1, 18), bit32.lshift(v2, 12), bit32.lshift(v3, 6), v4)
			table.insert(out, string.char(bit32.band(bit32.rshift(triple, 16), 0xFF)))
			if c3 ~= "=" and c3 ~= "" then
				table.insert(out, string.char(bit32.band(bit32.rshift(triple, 8), 0xFF)))
			end
			if c4 ~= "=" and c4 ~= "" then
				table.insert(out, string.char(bit32.band(triple, 0xFF)))
			end
			i += 4
		end
		return table.concat(out)
	end

	-- Lightweight .rbxmx XML Item loader so static XML models in src/Workspace also load cleanly
	local function loadRbxmxInto(xmlText: string, parent: any, fallbackName: string?)
		local pos = 1
		local stack = { parent }
		local currentPropsTarget: any = nil

		while pos <= #xmlText do
			local lt = string.find(xmlText, "<", pos, true)
			if not lt then
				break
			end
			local gt = string.find(xmlText, ">", lt + 1, true)
			if not gt then
				break
			end
			local tagContent = string.sub(xmlText, lt + 1, gt - 1)
			pos = gt + 1

			if string.sub(tagContent, 1, 5) == "Item " then
				local cls = string.match(tagContent, 'class="([^"]+)"') or "Folder"
				local inst = createInstance(cls, stack[#stack])
				if #stack == 1 and fallbackName then
					inst.Name = fallbackName
				end
				table.insert(stack, inst)
			elseif tagContent == "/Item" then
				if #stack > 1 then
					table.remove(stack)
				end
				currentPropsTarget = nil
			elseif tagContent == "Properties" then
				currentPropsTarget = stack[#stack]
			elseif tagContent == "/Properties" then
				currentPropsTarget = nil
			elseif
				currentPropsTarget ~= nil
				and string.sub(tagContent, 1, 1) ~= "/"
				and string.sub(tagContent, -1) ~= "/"
			then
				local propTag, propName = string.match(tagContent, '^([%w_]+)%s+name="([^"]+)"')
				if propTag and propName then
					local closeNeedle = "</" .. propTag .. ">"
					local closeStart, closeEnd = string.find(xmlText, closeNeedle, pos, true)
					if closeStart then
						local inner = string.sub(xmlText, pos, closeStart - 1)
						pos = closeEnd + 1
						if propTag == "string" or propTag == "ProtectedString" then
							local cdata = string.match(inner, "^<!%[CDATA%[(.*)%]%]>$")
							local s = cdata or inner
							s = string.gsub(s, "&amp;", "&")
							s = string.gsub(s, "&lt;", "<")
							s = string.gsub(s, "&gt;", ">")
							s = string.gsub(s, "&quot;", '"')
							currentPropsTarget[propName] = s
						elseif propTag == "bool" then
							currentPropsTarget[propName] = (inner == "true")
						elseif
							propTag == "float"
							or propTag == "double"
							or propTag == "int"
							or propTag == "int64"
							or propTag == "token"
						then
							local num = tonumber(inner)
							if num ~= nil then
								currentPropsTarget[propName] = num
							end
						elseif propTag == "Vector2" then
							local vx = tonumber(string.match(inner, "<X>([^<]+)</X>")) or 0
							local vy = tonumber(string.match(inner, "<Y>([^<]+)</Y>")) or 0
							currentPropsTarget[propName] = Vector2.new(vx, vy)
						elseif propTag == "Vector3" then
							local vx = tonumber(string.match(inner, "<X>([^<]+)</X>")) or 0
							local vy = tonumber(string.match(inner, "<Y>([^<]+)</Y>")) or 0
							local vz = tonumber(string.match(inner, "<Z>([^<]+)</Z>")) or 0
							currentPropsTarget[propName] = Vector3.new(vx, vy, vz)
						elseif propTag == "UDim2" then
							local xs = tonumber(string.match(inner, "<XS>([^<]+)</XS>")) or 0
							local xo = tonumber(string.match(inner, "<XO>([^<]+)</XO>")) or 0
							local ys = tonumber(string.match(inner, "<YS>([^<]+)</YS>")) or 0
							local yo = tonumber(string.match(inner, "<YO>([^<]+)</YO>")) or 0
							currentPropsTarget[propName] = UDim2.new(xs, xo, ys, yo)
						elseif propTag == "CoordinateFrame" then
							local vx = tonumber(string.match(inner, "<X>([^<]+)</X>")) or 0
							local vy = tonumber(string.match(inner, "<Y>([^<]+)</Y>")) or 0
							local vz = tonumber(string.match(inner, "<Z>([^<]+)</Z>")) or 0
							local r00 = tonumber(string.match(inner, "<R00>([^<]+)</R00>")) or 1
							local r01 = tonumber(string.match(inner, "<R01>([^<]+)</R01>")) or 0
							local r02 = tonumber(string.match(inner, "<R02>([^<]+)</R02>")) or 0
							local r10 = tonumber(string.match(inner, "<R10>([^<]+)</R10>")) or 0
							local r11 = tonumber(string.match(inner, "<R11>([^<]+)</R11>")) or 1
							local r12 = tonumber(string.match(inner, "<R12>([^<]+)</R12>")) or 0
							local r20 = tonumber(string.match(inner, "<R20>([^<]+)</R20>")) or 0
							local r21 = tonumber(string.match(inner, "<R21>([^<]+)</R21>")) or 0
							local r22 = tonumber(string.match(inner, "<R22>([^<]+)</R22>")) or 1
							currentPropsTarget[propName] =
								CFrame.new(vx, vy, vz, r00, r01, r02, r10, r11, r12, r20, r21, r22)
						elseif propTag == "Color3" then
							local cr = tonumber(string.match(inner, "<R>([^<]+)</R>"))
							local cg = tonumber(string.match(inner, "<G>([^<]+)</G>"))
							local cb = tonumber(string.match(inner, "<B>([^<]+)</B>"))
							if cr and cg and cb then
								currentPropsTarget[propName] = Color3.new(cr, cg, cb)
							end
						elseif propTag == "Color3uint8" then
							local packed = tonumber(inner)
							if packed then
								local cr = bit32.band(bit32.rshift(packed, 16), 0xFF)
								local cg = bit32.band(bit32.rshift(packed, 8), 0xFF)
								local cb = bit32.band(packed, 0xFF)
								currentPropsTarget[propName] = Color3.fromRGB(cr, cg, cb)
							end
						elseif propTag == "BinaryString" and propName == "Tags" then
							local rawBytes = decodeBase64(inner)
							for tag in string.gmatch(rawBytes, "[^%z]+") do
								if #tag > 0 then
									currentPropsTarget:AddTag(tag)
								end
							end
						end
					end
				end
			end
		end
	end

	local function loadPathInto(
		fsPath: string,
		instanceName: string,
		parent: any,
		existingTarget: any?
	): any
		if not fs.isFile(fsPath) and not fs.isDir(fsPath) then
			return existingTarget
		end

		if fs.isFile(fsPath) then
			if
				string.match(fsPath, "%.spec%.luau$")
				or string.match(fsPath, "%.md$")
				or string.match(fsPath, "%.gitkeep$")
			then
				return nil
			end
			if string.match(fsPath, "%.model%.json$") then
				local parsed = serde.decode("json", fs.readFile(fsPath))
				return buildModelJsonNode(parsed, instanceName, parent)
			elseif string.match(fsPath, "%.rbxmx$") then
				loadRbxmxInto(fs.readFile(fsPath), parent, instanceName)
				return parent:FindFirstChild(instanceName)
			elseif
				string.match(fsPath, "%.server%.luau$") or string.match(fsPath, "%.server%.lua$")
			then
				local inst = createInstance("Script", parent)
				inst.Name = instanceName
				inst.Source = fs.readFile(fsPath)
				inst.__filePath = fsPath
				return inst
			elseif
				string.match(fsPath, "%.client%.luau$") or string.match(fsPath, "%.client%.lua$")
			then
				local inst = createInstance("LocalScript", parent)
				inst.Name = instanceName
				inst.Source = fs.readFile(fsPath)
				inst.__filePath = fsPath
				return inst
			elseif string.match(fsPath, "%.luau$") or string.match(fsPath, "%.lua$") then
				local inst = createInstance("ModuleScript", parent)
				inst.Name = instanceName
				inst.Source = fs.readFile(fsPath)
				inst.__filePath = fsPath
				return inst
			elseif
				string.match(fsPath, "%.json$") and not string.match(fsPath, "%.meta%.json$")
			then
				local inst = createInstance("ModuleScript", parent)
				inst.Name = instanceName
				inst.Source = "return " .. string.format("%q", fs.readFile(fsPath))
				inst.__filePath = fsPath
				return inst
			end
			return nil
		end

		-- Directory loading
		local entries = fs.readDir(fsPath)
		table.sort(entries)

		local initFile: string? = nil
		local initClass = "Folder"
		for _, entry in ipairs(entries) do
			if entry == "init.server.luau" or entry == "init.server.lua" then
				initFile = fsPath .. "/" .. entry
				initClass = "Script"
				break
			elseif entry == "init.client.luau" or entry == "init.client.lua" then
				initFile = fsPath .. "/" .. entry
				initClass = "LocalScript"
				break
			elseif entry == "init.luau" or entry == "init.lua" then
				initFile = fsPath .. "/" .. entry
				initClass = "ModuleScript"
				break
			end
		end

		local container = existingTarget
		if container == nil then
			container = createInstance(initClass, parent)
			container.Name = instanceName
		elseif initFile ~= nil and container.ClassName == "Folder" then
			-- Upgrade Folder to Script/LocalScript/ModuleScript if init.luau exists
			local upgraded = createInstance(initClass, parent)
			upgraded.Name = container.Name
			for _, ch in ipairs(container:GetChildren()) do
				ch.Parent = upgraded
			end
			container:Destroy()
			container = upgraded
		end

		if initFile ~= nil then
			container.Source = fs.readFile(initFile)
			container.__filePath = initFile
		end

		local metaFiles: { [string]: string } = {}
		for _, entry in ipairs(entries) do
			if entry == "init.meta.json" then
				local meta = serde.decode("json", fs.readFile(fsPath .. "/" .. entry))
				applyMetadataToInstance(container, meta)
			elseif string.match(entry, "%.meta%.json$") then
				local stem = string.gsub(entry, "%.meta%.json$", "")
				metaFiles[stem] = fsPath .. "/" .. entry
			end
		end

		for _, entry in ipairs(entries) do
			if
				entry ~= ".gitkeep"
				and entry ~= ".worktrees"
				and entry ~= "init.luau"
				and entry ~= "init.lua"
				and entry ~= "init.server.luau"
				and entry ~= "init.server.lua"
				and entry ~= "init.client.luau"
				and entry ~= "init.client.lua"
				and not string.match(entry, "%.meta%.json$")
				and not string.match(entry, "%.spec%.luau$")
				and not string.match(entry, "%.md$")
			then
				local full = fsPath .. "/" .. entry
				local childName = entry
				if fs.isFile(full) then
					childName = string.gsub(childName, "%.model%.json$", "")
					childName = string.gsub(childName, "%.rbxmx$", "")
					childName = string.gsub(childName, "%.server%.luau$", "")
					childName = string.gsub(childName, "%.server%.lua$", "")
					childName = string.gsub(childName, "%.client%.luau$", "")
					childName = string.gsub(childName, "%.client%.lua$", "")
					childName = string.gsub(childName, "%.luau$", "")
					childName = string.gsub(childName, "%.lua$", "")
				end
				local childInst = loadPathInto(full, childName, container, nil)
				if childInst ~= nil and metaFiles[childName] then
					local meta = serde.decode("json", fs.readFile(metaFiles[childName]))
					applyMetadataToInstance(childInst, meta)
				end
			end
		end

		return container
	end

	function runtime:LoadRojoProject(projectPath: string?)
		local projFile = projectPath or "default.project.json"
		assert(fs.isFile(projFile), "Rojo project file not found: " .. projFile)
		local baseDir = string.match(projFile, "^(.*)/[^/]+$") or "."
		local project = serde.decode("json", fs.readFile(projFile))
		if type(project.name) == "string" then
			game.Name = project.name
		end

		local function walkProjectTree(node: { [string]: any }, targetInst: any)
			applyMetadataToInstance(targetInst, node)
			if type(node["$path"]) == "string" then
				local relPath = baseDir .. "/" .. node["$path"]
				loadPathInto(relPath, targetInst.Name, targetInst.Parent, targetInst)
			end
			local keys = {}
			for k in pairs(node) do
				if type(k) == "string" and string.sub(k, 1, 1) ~= "$" then
					table.insert(keys, k)
				end
			end
			table.sort(keys)
			for _, childKey in ipairs(keys) do
				local childNode = node[childKey]
				if type(childNode) == "table" then
					local existingChild = targetInst:FindFirstChild(childKey)
					if existingChild == nil and targetInst == game and services[childKey] then
						existingChild = services[childKey]
					end
					if existingChild == nil then
						local cls = childNode["$className"]
						if cls ~= nil then
							existingChild = createInstance(cls, targetInst)
							existingChild.Name = childKey
						elseif type(childNode["$path"]) == "string" then
							local relPath = baseDir .. "/" .. childNode["$path"]
							existingChild = loadPathInto(relPath, childKey, targetInst, nil)
							if existingChild ~= nil then
								applyMetadataToInstance(existingChild, childNode)
							end
						else
							existingChild = createInstance("Folder", targetInst)
							existingChild.Name = childKey
						end
					end
					if
						existingChild ~= nil
						and not (
							childNode["$className"] == nil
							and type(childNode["$path"]) == "string"
						)
					then
						walkProjectTree(childNode, existingChild)
					end
				end
			end
		end

		if type(project.tree) == "table" then
			walkProjectTree(project.tree, game)
		end
		return game
	end

	-- ========================================================================
	-- Headless 20-Player Simulation Controls
	-- ========================================================================
	local nextAutoUserId = 1000

	function runtime:BootServer()
		local serverScripts = {}
		for _, desc in ipairs(self.ServerScriptService:GetDescendants()) do
			if desc.ClassName == "Script" then
				table.insert(serverScripts, desc)
			end
		end
		for _, desc in ipairs(self.Workspace:GetDescendants()) do
			if desc.ClassName == "Script" then
				table.insert(serverScripts, desc)
			end
		end
		for _, scr in ipairs(serverScripts) do
			self:ExecuteScript(scr, nil)
		end
		self:FlushDeferred()
		return #serverScripts
	end

	function runtime:FindSpawnCFrame(playerIndex: number): any
		local spawns = {}
		for _, desc in ipairs(self.Workspace:GetDescendants()) do
			if desc.ClassName == "SpawnLocation" or desc:HasTag("FikomSpawn") then
				if desc:IsA("BasePart") then
					table.insert(spawns, desc)
				end
			end
		end
		if #spawns > 0 then
			local chosen = spawns[((playerIndex - 1) % #spawns) + 1]
			return chosen.CFrame + Vector3.new(0, 3.5, 0)
		end
		return CFrame.new((playerIndex - 1) * 3, 5, 0)
	end

	function runtime:SpawnPlayer(name: string?, userId: number?, bootClientScripts: boolean?)
		nextAutoUserId += 1
		local uid = userId or nextAutoUserId
		local playerCount = #self.Players:GetPlayers() + 1
		local plrName = name or string.format("Mahasiswa_%02d", playerCount)

		local plr = createInstance("Player", nil)
		local pst = instanceStates[plr]
		pst.props.Name = plrName
		pst.props.DisplayName = plrName
		pst.props.UserId = uid
		pst.props.AccountAge = 420
		pst.props.Neutral = true
		pst.props.Team = nil
		pst.props.Character = nil
		pst.signals.CharacterAdded = createSignal("Player.CharacterAdded")
		pst.signals.CharacterRemoving = createSignal("Player.CharacterRemoving")
		pst.signals.Chatted = createSignal("Player.Chatted")

		local playerGui = createInstance("PlayerGui", plr)
		playerGui.Name = "PlayerGui"
		local backpack = createInstance("Backpack", plr)
		backpack.Name = "Backpack"
		local playerScripts = createInstance("PlayerScripts", plr)
		playerScripts.Name = "PlayerScripts"

		pst.methods.Kick = function(selfPlr, reason: string?)
			local msg = reason or "Kicked by Server"
			runtime.kicks[selfPlr] = msg
			selfPlr:SetAttribute("__KickReason", msg)
		end
		pst.methods.GetMouse = function()
			return {
				Hit = CFrame.new(0, 0, -10),
				Target = nil,
				X = 960,
				Y = 540,
				Button1Down = createSignal("Mouse.Button1Down"),
				Button1Up = createSignal("Mouse.Button1Up"),
				Move = createSignal("Mouse.Move"),
			}
		end
		pst.methods.DistanceFromCharacter = function(selfPlr, point)
			local char = selfPlr.Character
			if char and char.PrimaryPart then
				return (char.PrimaryPart.Position - point).Magnitude
			end
			return 0
		end
		pst.methods.LoadCharacter = function(selfPlr)
			if selfPlr.Character then
				pst.signals.CharacterRemoving:Fire(selfPlr.Character)
				selfPlr.Character:Destroy()
			end
			local char = createInstance("Model", runtime.Workspace)
			char.Name = selfPlr.Name
			local spawnCF = runtime:FindSpawnCFrame(playerCount)

			local hrp = createInstance("Part", char)
			hrp.Name = "HumanoidRootPart"
			hrp.Size = Vector3.new(2, 2, 1)
			hrp.Transparency = 1
			hrp.Anchored = true
			hrp.CanCollide = true
			hrp.CFrame = spawnCF

			local head = createInstance("Part", char)
			head.Name = "Head"
			head.Size = Vector3.new(1.2, 1.2, 1.2)
			head.Anchored = true
			head.CFrame = spawnCF + Vector3.new(0, 1.5, 0)

			local torso = createInstance("Part", char)
			torso.Name = "UpperTorso"
			torso.Size = Vector3.new(2, 2, 1)
			torso.Anchored = true
			torso.CFrame = spawnCF

			local hum = createInstance("Humanoid", char)
			hum.Name = "Humanoid"
			char.PrimaryPart = hrp
			pst.props.Character = char
			pst.signals.CharacterAdded:Fire(char)
			return char
		end

		setParentInternal(plr, self.Players)
		plr:LoadCharacter()
		self.Players.PlayerAdded:Fire(plr)
		self:FlushDeferred()

		if bootClientScripts ~= false then
			for _, guiTemplate in ipairs(self.StarterGui:GetChildren()) do
				local clonedGui = guiTemplate:Clone()
				if clonedGui then
					clonedGui.Parent = playerGui
				end
			end
			local spsFolder = self.StarterPlayer:FindFirstChild("StarterPlayerScripts")
			if spsFolder then
				for _, child in ipairs(spsFolder:GetChildren()) do
					local cloned = child:Clone()
					if cloned then
						cloned.Parent = playerScripts
					end
				end
			end
			for _, desc in ipairs(playerScripts:GetDescendants()) do
				if desc.ClassName == "LocalScript" then
					self:ExecuteScript(desc, plr)
				end
			end
			for _, desc in ipairs(playerGui:GetDescendants()) do
				if desc.ClassName == "LocalScript" then
					self:ExecuteScript(desc, plr)
				end
			end
			self:FlushDeferred()
		end

		return plr
	end

	function runtime:SpawnLobby(playerCount: number, bootClientScripts: boolean?): { any }
		local spawned = {}
		for i = 1, playerCount do
			local plr =
				self:SpawnPlayer(string.format("Mahasiswa_%02d", i), 2000 + i, bootClientScripts)
			table.insert(spawned, plr)
		end
		return spawned
	end

	function runtime:RemovePlayer(plr: any)
		local pst = instanceStates[plr]
		if not pst or pst.destroyed then
			return
		end
		self.Players.PlayerRemoving:Fire(plr)
		if plr.Character then
			pst.signals.CharacterRemoving:Fire(plr.Character)
			plr.Character:Destroy()
		end
		self.clientModuleCaches[plr] = nil
		plr:Destroy()
		self:FlushDeferred()
	end

	function runtime:MovePlayerTo(plr: any, targetPosOrCF: any)
		local char = plr and plr.Character
		if not char then
			return
		end
		local cf = if robloxTypeof(targetPosOrCF) == "CFrame"
			then targetPosOrCF
			else CFrame.new(targetPosOrCF.X, targetPosOrCF.Y, targetPosOrCF.Z)
		char:PivotTo(cf)
	end

	function runtime:FireServerAs(plr: any, remoteInst: any, ...)
		assert(plr ~= nil, "FireServerAs requires a Player")
		assert(
			remoteInst ~= nil and remoteInst:IsA("BaseRemoteEvent"),
			"FireServerAs requires a RemoteEvent"
		)
		self:SpawnWithOwner(plr, function(...)
			remoteInst:FireServer(...)
		end, ...)
		self:FlushDeferred()
	end

	function runtime:InvokeServerAs(plr: any, remoteFn: any, ...)
		assert(plr ~= nil, "InvokeServerAs requires a Player")
		local results
		self:SpawnWithOwner(plr, function(...)
			results = table.pack(remoteFn:InvokeServer(...))
		end, ...)
		self:FlushDeferred()
		if results then
			return table.unpack(results, 1, results.n)
		end
		return nil
	end

	function runtime:TriggerPrompt(promptInst: any, plr: any)
		assert(promptInst and promptInst.ClassName == "ProximityPrompt", "Expected ProximityPrompt")
		if not promptInst.Enabled then
			return false
		end
		if promptInst.HoldDuration and promptInst.HoldDuration > 0 then
			promptInst.PromptButtonHoldBegan:Fire(plr)
			self.ProximityPromptService.PromptButtonHoldBegan:Fire(promptInst, plr)
			promptInst.PromptButtonHoldEnded:Fire(plr)
			self.ProximityPromptService.PromptButtonHoldEnded:Fire(promptInst, plr)
		end
		promptInst.Triggered:Fire(plr)
		self.ProximityPromptService.PromptTriggered:Fire(promptInst, plr)
		self:FlushDeferred()
		return true
	end

	function runtime:Step(dt: number?)
		local delta = dt or 0.1
		self.clock += delta

		-- 1. Advance active Tweens
		for i = #self.activeTweens, 1, -1 do
			local rec = self.activeTweens[i]
			if not rec.active then
				table.remove(self.activeTweens, i)
			else
				rec.elapsed += delta
				local alpha = if rec.duration > 0
					then math.clamp(rec.elapsed / rec.duration, 0, 1)
					else 1
				for propName, goalVal in pairs(rec.goalProps) do
					local startVal = rec.startProps[propName]
					if type(goalVal) == "number" and type(startVal) == "number" then
						rec.target[propName] = startVal + (goalVal - startVal) * alpha
					elseif
						(
							robloxTypeof(goalVal) == "Vector3"
							or robloxTypeof(goalVal) == "CFrame"
							or robloxTypeof(goalVal) == "Color3"
							or robloxTypeof(goalVal) == "UDim2"
						) and startVal ~= nil
					then
						rec.target[propName] = startVal:Lerp(goalVal, alpha)
					elseif alpha >= 1 then
						rec.target[propName] = goalVal
					end
				end
				if alpha >= 1 then
					rec.active = false
					table.remove(self.activeTweens, i)
					local tst = instanceStates[rec.tween]
					if tst then
						tst.props.PlaybackState = Enum.PlaybackState.Completed
						tst.signals.Completed:Fire(Enum.PlaybackState.Completed)
					end
				end
			end
		end

		-- 2. Wake sleeping threads due at or before runtime.clock
		local due = {}
		local remaining = {}
		for _, item in ipairs(self.sleepingThreads) do
			if item.cancelled or self.cancelledThreads[item.thread] then
				-- drop cancelled
			elseif item.wakeAt <= self.clock + 1e-9 then
				table.insert(due, item)
			else
				table.insert(remaining, item)
			end
		end
		self.sleepingThreads = remaining

		for _, item in ipairs(due) do
			if not item.cancelled and not self.cancelledThreads[item.thread] then
				if coroutine.status(item.thread) == "suspended" then
					local ok, err
					if item.args ~= nil then
						ok, err =
							coroutine.resume(item.thread, table.unpack(item.args, 1, item.args.n))
					else
						ok, err =
							coroutine.resume(item.thread, self.clock - item.startClock, self.clock)
					end
					if not ok then
						self:RecordError(
							"task.wait/delay",
							debug.traceback(item.thread, tostring(err))
						)
					end
				end
			end
		end

		-- 3. Fire RunService simulation signals
		self.RunService.PreSimulation:Fire(delta)
		self.RunService.Stepped:Fire(self.clock, delta)
		self.RunService.PostSimulation:Fire(delta)
		self.RunService.Heartbeat:Fire(delta)
		self.RunService.RenderStepped:Fire(delta)
		for _, binding in ipairs(table.clone(self.renderStepBindings)) do
			local ok, err = pcall(binding.fn, delta)
			if not ok then
				self:RecordError("BindToRenderStep:" .. binding.name, err)
			end
		end

		-- 4. Flush deferred tasks
		self:FlushDeferred()
	end

	function runtime:AdvanceTime(totalSeconds: number, stepDt: number?)
		local step = stepDt or 0.1
		local steps = math.max(1, math.floor((totalSeconds / step) + 0.5))
		for _ = 1, steps do
			self:Step(step)
		end
	end

	function runtime:ResetNetworkStats()
		self.networkStats.totalServerEgressBytes = 0
		self.networkStats.totalRawServerEgressBytes = 0
		self.networkStats.totalClientToServerBytes = 0
		self.networkStats.totalServerPackets = 0
		self.networkStats.totalClientPackets = 0
		table.clear(self.networkStats.perClientEgressBytes)
		table.clear(self.networkStats.perClientRawEgressBytes)
		table.clear(self.networkStats.remoteBytes)
		table.clear(self.networkStats.remotePackets)
	end

	return runtime
end

MockRoblox.typeof = robloxTypeof
MockRoblox.Vector2 = Vector2
MockRoblox.Vector3 = Vector3
MockRoblox.CFrame = CFrame
MockRoblox.Color3 = Color3
MockRoblox.BrickColor = BrickColor
MockRoblox.UDim = UDim
MockRoblox.UDim2 = UDim2
MockRoblox.Enum = Enum
MockRoblox.TweenInfo = TweenInfo
MockRoblox.RaycastParams = RaycastParams
MockRoblox.OverlapParams = OverlapParams

return MockRoblox
