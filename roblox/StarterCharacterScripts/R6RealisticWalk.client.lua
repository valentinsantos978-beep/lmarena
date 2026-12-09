-- Recommended: place this LocalScript in StarterPlayer > StarterCharacterScripts.
-- Also supports StarterPlayer > StarterPlayerScripts (PlayerScripts): in that
-- location it binds to CharacterAdded and handles respawns automatically.
-- Procedural R6 idle/walk cycle. R6 legs are single rigid parts, so the hip
-- joints can be animated but a true, visible knee bend requires a segmented rig.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
print("[R6RealisticWalk] custom procedural R6 animation v2 loaded from " .. script:GetFullName())
local BIND_NAME = "R6RealisticWalk_" .. player.UserId
local activeCharacter = nil
local activeCleanup = nil
local characterAddedConnection = nil

local function startCharacter(character)
	if activeCharacter == character then
		return
	end
	if activeCleanup then
		activeCleanup()
		activeCleanup = nil
	end
	activeCharacter = character

	local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
	if not humanoid then
		warn("R6 Realistic Walk: no Humanoid found in character.")
		return
	end
	if humanoid.RigType ~= Enum.HumanoidRigType.R6 then
		warn("R6 Realistic Walk: this LocalScript only supports R6 characters.")
		return
	end

	local root = character:WaitForChild("HumanoidRootPart", 10)
	local torso = character:WaitForChild("Torso", 10)
	if not root or not torso then
		warn("R6 Realistic Walk: character is missing HumanoidRootPart or Torso.")
		return
	end

	local function findJoint(parent, name)
		local joint = parent:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then
			return joint
		end
		return nil
	end

	local joints = {
		Root = findJoint(root, "RootJoint") or findJoint(torso, "RootJoint"),
		Neck = findJoint(torso, "Neck"),
		LeftShoulder = findJoint(torso, "Left Shoulder"),
		RightShoulder = findJoint(torso, "Right Shoulder"),
		LeftHip = findJoint(torso, "Left Hip"),
		RightHip = findJoint(torso, "Right Hip"),
	}

	for name, joint in pairs(joints) do
		if not joint then
			warn(("R6 Realistic Walk: missing Motor6D %q; animation was not started."):format(name))
			return
		end
	end

	local animator = humanoid:FindFirstChildOfClass("Animator")
	local phase = 0
	local smoothedSpeed = 0
	local currentPose = {}
	local alive = true

	local function angle(x, y, z)
		return CFrame.Angles(x, y, z)
	end

	local function blendPose(target, alpha)
		for name, joint in pairs(joints) do
			local previous = currentPose[name] or CFrame.identity
			local nextPose = target[name] or CFrame.identity
			local result = previous:Lerp(nextPose, alpha)
			currentPose[name] = result
			joint.Transform = result
		end
	end

	local function hasActionAnimation()
		if not animator then
			return false
		end
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			local priority = track.Priority
			local isAction = priority == Enum.AnimationPriority.Action
				or priority == Enum.AnimationPriority.Action2
				or priority == Enum.AnimationPriority.Action3
				or priority == Enum.AnimationPriority.Action4
			if track.IsPlaying and isAction then
				return true
			end
		end
		return false
	end

	local function onStep(deltaTime)
		if not alive or humanoid.Health <= 0 then
			return
		end

		-- Leave jump/fall/climb/swim/sit and Action animations to Roblox.
		local state = humanoid:GetState()
		if state == Enum.HumanoidStateType.Jumping
			or state == Enum.HumanoidStateType.Freefall
			or state == Enum.HumanoidStateType.Climbing
			or state == Enum.HumanoidStateType.Swimming
			or state == Enum.HumanoidStateType.Seated
			or hasActionAnimation() then
			return
		end

		local move = humanoid.MoveDirection
		local moving = move.Magnitude > 0.06 and humanoid.FloorMaterial ~= Enum.Material.Air
		local localMove = root.CFrame:VectorToObjectSpace(move)
		local backward = math.abs(localMove.Z) > math.abs(localMove.X) * 0.65 and localMove.Z > 0.12
		local strideDirection = backward and -1 or 1

		local velocity = root.AssemblyLinearVelocity
		local horizontalSpeed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local targetSpeed = moving and math.clamp(horizontalSpeed / math.max(humanoid.WalkSpeed, 1), 0, 1) or 0
		local smoothing = 1 - math.exp(-deltaTime * 12)
		smoothedSpeed += (targetSpeed - smoothedSpeed) * smoothing

		local walkAmount = smoothedSpeed
		if moving and walkAmount < 0.12 then
			-- MoveDirection can update a frame before assembly velocity.
			walkAmount = 0.12
		end
		local stepRate = 1.2 + 1.35 * walkAmount
		if moving then
			phase += deltaTime * stepRate * math.pi * 2
		end

		local stride = math.sin(phase) * math.rad(27) * walkAmount * strideDirection
		local oppositeStride = -stride
		local liftLeft = math.max(0, math.sin(phase) * strideDirection) * math.rad(5) * walkAmount
		local liftRight = math.max(0, -math.sin(phase) * strideDirection) * math.rad(5) * walkAmount
		local bob = moving and math.abs(math.sin(phase * 2)) * 0.045 * walkAmount or 0
		local breath = math.sin(os.clock() * 1.6) * 0.012

		-- Positive X rotates a downward R6 leg toward forward (-Z).
		local target = {
			Root = CFrame.new(0, bob + breath, 0)
				* angle(-math.rad(3) * walkAmount, 0, math.sin(phase) * math.rad(1.5) * walkAmount),
			Neck = angle(math.rad(1.5) * walkAmount, 0, -math.sin(phase) * math.rad(1.2) * walkAmount),
			LeftHip = angle(stride + liftLeft, 0, math.rad(1.2) * walkAmount),
			RightHip = angle(oppositeStride + liftRight, 0, -math.rad(1.2) * walkAmount),
			LeftShoulder = angle(oppositeStride * 0.62 - math.rad(2) * walkAmount, 0, -math.rad(2)),
			RightShoulder = angle(stride * 0.62 - math.rad(2) * walkAmount, 0, math.rad(2)),
		}

		-- Bind after the default Animator so this procedural pose drives locomotion.
		blendPose(target, 1 - math.exp(-deltaTime * 20))
	end

	RunService:BindToRenderStep(BIND_NAME, Enum.RenderPriority.Last.Value + 1, onStep)

	local function cleanup()
		if not alive then
			return
		end
		alive = false
		RunService:UnbindFromRenderStep(BIND_NAME)
		for _, joint in pairs(joints) do
			if joint.Parent then
				joint.Transform = CFrame.identity
			end
		end
	end

	activeCleanup = cleanup
	humanoid.Died:Connect(cleanup)
end

local function stop()
	if activeCleanup then
		activeCleanup()
		activeCleanup = nil
	end
	activeCharacter = nil
	if characterAddedConnection then
		characterAddedConnection:Disconnect()
		characterAddedConnection = nil
	end
end

-- A LocalScript in StarterCharacterScripts is parented to the character Model.
-- A LocalScript in StarterPlayerScripts is parented to PlayerScripts instead.
if script.Parent:IsA("Model") then
	startCharacter(script.Parent)
else
	if player.Character then
		task.spawn(startCharacter, player.Character)
	end
	characterAddedConnection = player.CharacterAdded:Connect(startCharacter)
end

script.Destroying:Connect(stop)
