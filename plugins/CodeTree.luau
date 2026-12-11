local Explorer = getgenv().Explorer or loadstring(game:HttpGet("https://github.com/lqdxt/LqExplorer/releases/latest/download/Explorer.luau"))()

local function GetPath(inst)
	local ok, fullName = pcall(inst.GetFullName, inst)
	if not ok or type(fullName) ~= "string" or fullName == "" then
		return nil
	end

	local segments = string.split(fullName, ".")
	if #segments == 0 then
		return nil
	end

	local root
	local startIdx = 1
	local serviceOk, service = pcall(game.GetService, game, segments[1])
	if serviceOk and service then
		root = string.format('game:GetService(%q)', segments[1])
		startIdx = 2
	else
		root = segments[1]:match("^[%a_][%w_]*$") and segments[1] or string.format("[%q]", segments[1])
	end

	local out = root
	for i = startIdx, #segments do
		local seg = segments[i]
		if seg:match("^[%a_][%w_]*$") then
			out ..= "." .. seg
		else
			out ..= string.format("[%q]", seg)
		end
	end

	return out
end

local function Serialize(v, typeName, depth, varMap)
	depth = depth or 0
	if depth > 6 then
		return "nil --[[max depth]]", false
	end

	local t = typeName or typeof(v)

	if t == "string" then
		return string.format("%q", v), true
	elseif t == "number" then
		if v ~= v then
			return "0/0", true
		end
		if v == math.huge then
			return "math.huge", true
		end
		if v == -math.huge then
			return "-math.huge", true
		end
		return tostring(v), true
	elseif t == "boolean" or t == "nil" then
		return tostring(v), true
	elseif t == "Instance" then
		if varMap and varMap[v] then
			return varMap[v], true
		end
		local path = GetPath(v)
		if path then
			return path, true
		end
		return "nil --[[Instance]]", false
	elseif t == "Vector3" then
		if v == Vector3.zero then
			return "Vector3.zero", true
		end
		if v == Vector3.one then
			return "Vector3.one", true
		end
		if v == Vector3.xAxis then
			return "Vector3.xAxis", true
		end
		if v == Vector3.yAxis then
			return "Vector3.yAxis", true
		end
		if v == Vector3.zAxis then
			return "Vector3.zAxis", true
		end
		return string.format("Vector3.new(%g, %g, %g)", v.X, v.Y, v.Z), true
	elseif t == "Vector2" then
		if v == Vector2.zero then
			return "Vector2.zero", true
		end
		if v == Vector2.one then
			return "Vector2.one", true
		end
		if v == Vector2.xAxis then
			return "Vector2.xAxis", true
		end
		if v == Vector2.yAxis then
			return "Vector2.yAxis", true
		end
		return string.format("Vector2.new(%g, %g)", v.X, v.Y), true
	elseif t == "Vector3int16" then
		return string.format("Vector3int16.new(%d, %d, %d)", v.X, v.Y, v.Z), true
	elseif t == "Vector2int16" then
		return string.format("Vector2int16.new(%d, %d)", v.X, v.Y), true
	elseif t == "CFrame" then
		if v == CFrame.identity then
			return "CFrame.identity", true
		end
		local c = { v:GetComponents() }
		return "CFrame.new(" .. table.concat(c, ", ") .. ")", true
	elseif t == "Color3" then
		return string.format(
			"Color3.fromRGB(%d, %d, %d)",
			math.floor(v.R * 255 + 0.5),
			math.floor(v.G * 255 + 0.5),
			math.floor(v.B * 255 + 0.5)
		), true
	elseif t == "ColorSequence" then
		local kps = {}
		for _, kp in ipairs(v.Keypoints) do
			local s = Serialize(kp, "ColorSequenceKeypoint", depth + 1, varMap)
			table.insert(kps, s)
		end
		return "ColorSequence.new({\n"
			.. string.rep("  ", depth + 1)
			.. table.concat(kps, ",\n" .. string.rep("  ", depth + 1))
			.. "\n"
			.. string.rep("  ", depth)
			.. "})", true
	elseif t == "ColorSequenceKeypoint" then
		local colStr = Serialize(v.Value, "Color3", depth + 1, varMap)
		return string.format("ColorSequenceKeypoint.new(%g, %s)", v.Time, colStr), true
	elseif t == "NumberSequence" then
		local kps = {}
		for _, kp in ipairs(v.Keypoints) do
			local s = Serialize(kp, "NumberSequenceKeypoint", depth + 1, varMap)
			table.insert(kps, s)
		end
		return "NumberSequence.new({" .. table.concat(kps, ", ") .. "})", true
	elseif t == "NumberSequenceKeypoint" then
		if v.Envelope ~= 0 then
			return string.format("NumberSequenceKeypoint.new(%g, %g, %g)", v.Time, v.Value, v.Envelope), true
		end
		return string.format("NumberSequenceKeypoint.new(%g, %g)", v.Time, v.Value), true
	elseif t == "UDim" then
		return string.format("UDim.new(%g, %g)", v.Scale, v.Offset), true
	elseif t == "UDim2" then
		return string.format("UDim2.new(%g, %g, %g, %g)", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset), true
	elseif t == "NumberRange" then
		return string.format("NumberRange.new(%g, %g)", v.Min, v.Max), true
	elseif t == "BrickColor" then
		return string.format('BrickColor.new("%s")', v.Name), true
	elseif t == "Rect" then
		return string.format("Rect.new(%g, %g, %g, %g)", v.Min.X, v.Min.Y, v.Max.X, v.Max.Y), true
	elseif t == "Ray" then
		local originStr = Serialize(v.Origin, "Vector3", depth, varMap)
		local dirStr = Serialize(v.Direction, "Vector3", depth, varMap)
		return string.format("Ray.new(%s, %s)", originStr, dirStr), true
	elseif t == "TweenInfo" then
		return string.format(
			"TweenInfo.new(%g, %s, %s, %d, %s, %g)",
			v.Time,
			tostring(v.EasingStyle),
			tostring(v.EasingDirection),
			v.RepeatCount,
			tostring(v.Reverses),
			v.DelayTime
		), true
	elseif t == "DateTime" then
		return string.format("DateTime.fromUnixTimestampMillis(%d)", v.UnixTimestampMillis), true
	elseif t == "Axes" then
		local axes = {}
		if v.X then
			table.insert(axes, "Enum.Axis.X")
		end
		if v.Y then
			table.insert(axes, "Enum.Axis.Y")
		end
		if v.Z then
			table.insert(axes, "Enum.Axis.Z")
		end
		return "Axes.new(" .. table.concat(axes, ", ") .. ")", true
	elseif t == "Faces" then
		local faces = {}
		if v.Top then
			table.insert(faces, "Enum.NormalId.Top")
		end
		if v.Bottom then
			table.insert(faces, "Enum.NormalId.Bottom")
		end
		if v.Left then
			table.insert(faces, "Enum.NormalId.Left")
		end
		if v.Right then
			table.insert(faces, "Enum.NormalId.Right")
		end
		if v.Front then
			table.insert(faces, "Enum.NormalId.Front")
		end
		if v.Back then
			table.insert(faces, "Enum.NormalId.Back")
		end
		return "Faces.new(" .. table.concat(faces, ", ") .. ")", true
	elseif t == "PathWaypoint" then
		local posStr = Serialize(v.Position, "Vector3", depth, varMap)
		return string.format("PathWaypoint.new(%s, %s, %q)", posStr, tostring(v.Action), v.Label), true
	elseif t == "EnumItem" then
		return tostring(v), true
	elseif t == "PhysicalProperties" then
		return string.format(
			"PhysicalProperties.new(%g, %g, %g, %g, %g)",
			v.Density,
			v.Friction,
			v.Elasticity,
			v.FrictionWeight,
			v.ElasticityWeight
		), true
	elseif t == "Font" then
		return string.format("Font.new(%q, %s, %s)", v.Family, tostring(v.Weight), tostring(v.Style)), true
	elseif t == "buffer" then
		return string.format("buffer.fromstring(%q)", buffer.tostring(v)), true
	elseif t == "table" then
		local parts = {}
		local isArray = true
		local count = 0
		for k in pairs(v) do
			count = count + 1
			if type(k) ~= "number" or k < 1 or k % 1 ~= 0 then
				isArray = false
			end
		end
		if count == 0 then
			return "{}", true
		end
		if isArray then
			for i = 1, count do
				if v[i] == nil then
					isArray = false
					break
				end
			end
		end
		local indent = string.rep("  ", depth + 1)
		if isArray then
			for _, item in ipairs(v) do
				local itemStr = Serialize(item, nil, depth + 1, varMap)
				table.insert(parts, indent .. itemStr)
			end
		else
			for k, val in pairs(v) do
				local keyStr
				if type(k) == "string" and k:match("^[%a_][%w_]*$") then
					keyStr = k
				else
					local kSerialized = Serialize(k, nil, depth + 1, varMap)
					keyStr = "[" .. kSerialized .. "]"
				end
				local valStr = Serialize(val, nil, depth + 1, varMap)
				table.insert(parts, indent .. keyStr .. " = " .. valStr)
			end
		end
		return "{\n" .. table.concat(parts, ",\n") .. "\n" .. string.rep("  ", depth) .. "}", true
	elseif t == "function" then
		return "function", false
	else
		local ok, s = pcall(tostring, v)
		local strVal = ok and string.format("%q", s) or t
		return strVal, false
	end
end

local MAX_INSTANCES = 5000
local TABLE_THRESHOLD = 150
local SKIP_PROPS = {
	Parent = true,
	Position = true,
	Orientation = true,
	Rotation = true,
	AssemblyLinearVelocity = true,
	AssemblyAngularVelocity = true,
	Velocity = true,
	RotVelocity = true,
}
local KEYWORDS = {}
for _, k in
	ipairs({
		"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in",
		"local", "nil", "not", "or", "repeat", "return", "then", "true", "until", "while", "continue", "type", "export",
	})
do
	KEYWORDS[k] = true
end

local function IsService(real)
	if real.Parent ~= game then
		return false
	end
	local ok, service = pcall(game.GetService, game, real.ClassName)
	return ok and service == real
end

local function ResolveSelection(inst, sel)
	local reals, set = {}, {}
	for _, node in ipairs(#sel > 0 and sel or { inst }) do
		if node.Real then
			set[node.Real] = true
			table.insert(reals, node.Real)
		end
	end
	local roots = {}
	for _, real in ipairs(reals) do
		local nested = false
		local cur = real.Parent
		while cur do
			if set[cur] then
				nested = true
				break
			end
			cur = cur.Parent
		end
		if not nested then
			table.insert(roots, real)
		end
	end
	return roots
end

local function BuildCode(roots)
	local api = Explorer.API
	if not api or not api.PropsFor then
		return nil, "API dump unavailable"
	end

	local entries, varMap, defaults = {}, {}, {}
	local truncated = false

	local function Walk(real, parent)
		if #entries >= MAX_INSTANCES then
			truncated = true
			return
		end
		local entry = { real = real, parent = parent }
		table.insert(entries, entry)
		if IsService(real) then
			entry.existing = true
		else
			local ok, fresh = pcall(Instance.new, real.ClassName)
			if ok then
				defaults[real.ClassName] = defaults[real.ClassName] or fresh
				if defaults[real.ClassName] ~= fresh then
					fresh:Destroy()
				end
			else
				entry.existing = true
			end
		end
		for _, child in ipairs(real:GetChildren()) do
			Walk(child, real)
		end
	end

	for _, root in ipairs(roots) do
		Walk(root, nil)
	end

	local useTable = #entries > TABLE_THRESHOLD
	local used = {}
	local index = 0
	for _, entry in ipairs(entries) do
		local real = entry.real
		if entry.existing then
			varMap[real] = GetPath(real) or "nil"
		elseif useTable then
			index += 1
			varMap[real] = string.format("o[%d]", index)
		else
			local base = real.Name:gsub("[^%w_]", "_")
			if base == "" or base:match("^%d") then
				base = "_" .. base
			end
			if KEYWORDS[base] then
				base ..= "_"
			end
			local name, n = base, 1
			while used[name] do
				n += 1
				name = base .. n
			end
			used[name] = true
			varMap[real] = name
		end
	end

	local lines = {}
	local refLines = {}
	local parentLines = {}
	if useTable then
		table.insert(lines, "local o = {}")
	end

	for _, entry in ipairs(entries) do
		local real = entry.real
		local var = varMap[real]
		if not entry.existing then
			table.insert(lines, string.format("%s%s = Instance.new(%q)", useTable and "" or "local ", var, real.ClassName))
			local default = defaults[real.ClassName]
			for _, prop in ipairs(api.PropsFor(real.ClassName) or {}) do
				if
					not SKIP_PROPS[prop.Name]
					and not prop.ReadOnly
					and not prop.NotScriptable
					and not prop.Hidden
				then
					local okV, value = pcall(function()
						return real[prop.Name]
					end)
					local okD, defValue = pcall(function()
						return default[prop.Name]
					end)
					if okV and okD and value ~= nil then
						local isRef = prop.TypeCat == "Class"
						local str, ok = Serialize(value, nil, 0, varMap)
						if ok then
							local defStr = Serialize(defValue, nil, 0, varMap)
							if str ~= defStr then
								local line = string.format("%s.%s = %s", var, prop.Name, str)
								table.insert(isRef and refLines or lines, line)
							end
						end
					end
				end
			end

			local okA, attrs = pcall(real.GetAttributes, real)
			if okA then
				for k, v in pairs(attrs) do
					local str, ok = Serialize(v, nil, 0, varMap)
					if ok then
						table.insert(lines, string.format("%s:SetAttribute(%q, %s)", var, k, str))
					end
				end
			end
			local okT, tags = pcall(function()
				return game:GetService("CollectionService"):GetTags(real)
			end)
			if okT then
				for _, tag in ipairs(tags) do
					table.insert(lines, string.format('game:GetService("CollectionService"):AddTag(%s, %q)', var, tag))
				end
			end

			if entry.parent then
				table.insert(parentLines, string.format("%s.Parent = %s", var, varMap[entry.parent]))
			else
				local parentPath = real.Parent and Serialize(real.Parent, "Instance", 0, varMap)
				if parentPath and not parentPath:find("nil", 1, true) then
					table.insert(parentLines, string.format("%s.Parent = %s", var, parentPath))
				end
			end
		end
	end

	for _, default in pairs(defaults) do
		default:Destroy()
	end

	local out = {}
	for _, group in ipairs({ lines, refLines, parentLines }) do
		for _, line in ipairs(group) do
			table.insert(out, line)
		end
	end
	if truncated then
		table.insert(out, 1, string.format("-- truncated at %d instances", MAX_INSTANCES))
	end
	return table.concat(out, "\n")
end

Explorer.RegisterContextItem({
	Id = "CodeTree.CopyAsCode",
	Label = "Code",
	Menu = "Copy As",
	Visible = function(inst)
		return inst.Real ~= nil
	end,
	Callback = function(inst, sel)
		local code, err = BuildCode(ResolveSelection(inst, sel))
		if not code then
			warn("CodeTree: " .. tostring(err))
			return
		end
		pcall(setclipboard, code)
	end,
})
