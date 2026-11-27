local vape = shared.vape
local Run = function(Func: () -> ())
    Func()
end
local cloneref: (<T>(T) -> T) | (<a>(a) -> a) = cloneref or function(Reference: any) return Reference end

local Players: Players = cloneref(game:GetService("Players"))
local ReplicatedStorage: ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))
local RunService: RunService = cloneref(game:GetService("RunService"))
local Stats: Stats = cloneref(game:GetService("Stats"))
local LogService: LogService = cloneref(game:GetService("LogService"))

local LocalPlayer: Player = Players.LocalPlayer
local SessionInfo = vape.Libraries.sessioninfo
local Shots = SessionInfo:AddItem("Shots")
local GetVapeAsset = vape.Libraries.getvapeasset
local UIPallet = vape.Libraries.uipallet
local Characters: Instance = workspace:WaitForChild("Characters")
local Inputs: Instance = ReplicatedStorage:WaitForChild("Aero"):WaitForChild("AeroRemoteServices"):WaitForChild("InputService")
local FlatMask: Vector3 = Vector3.new(1, 0, 1)
local MeterPeak: number = 1.488
local MeterSlope: number = 2.9

type MeterState = {
    PeakAt: number?,
    Origin: number,
    Count: number,
    SumT: number,
    SumV: number,
    SumTT: number,
    SumTV: number,
    Last: number
}

local Meter: MeterState = {
    Origin = 0,
    Count = 0,
    SumT = 0,
    SumV = 0,
    SumTT = 0,
    SumTV = 0,
    Last = 0
}

local function Fire(Name: string, ...: any)
    local Remote: Instance? = Inputs:FindFirstChild(Name)
    if Remote then
        Remote:FireServer(...)
    end
end

local function GetRoundTrip(): number
    return Stats.PerformanceStats.Ping:GetValue() / 1000
end

local function GetPlayers(): {Model}
    local List: {Model} = {}
    for _, v: Instance in Characters:GetChildren() do
        if v:IsA("Model") and v:GetAttribute("OnCourt") and v:FindFirstChild("HumanoidRootPart") then
            table.insert(List, v)
        end
    end

    return List
end

local function GetHolder(): Model?
    local Balls: Instance? = workspace:FindFirstChild("Basketballs")
    local Holder: Model?, Nearest: number = nil, 4.5
    for _, Ball: Instance in Balls and Balls:GetChildren() or {} do
        if not Ball:GetAttribute("Active") or Ball:GetAttribute("MidShot") or not Ball:IsA("BasePart") then
            continue
        end

        for _, v: Model in GetPlayers() do
            local Distance: number = ((v.HumanoidRootPart.Position - Ball.Position) * FlatMask).Magnitude
            if Distance < Nearest then
                Holder, Nearest = v, Distance
            end
        end
    end

    return Holder
end

local function ResetMeter()
    Meter.PeakAt = nil
    Meter.Origin, Meter.Count, Meter.Last = 0, 0, 0
    Meter.SumT, Meter.SumV, Meter.SumTT, Meter.SumTV = 0, 0, 0, 0
end

local function WatchCharacter(Character: Instance)
    if Character.Name ~= LocalPlayer.Name then
        return
    end

    ResetMeter()
    vape:Clean(Character:GetAttributeChangedSignal("Action"):Connect(function()
        if Character:GetAttribute("Action") == "Shooting" then
            ResetMeter()
            Shots:Increment()
        end
    end))
    vape:Clean(Character:GetAttributeChangedSignal("meterOffset"):Connect(function()
        local Offset: Vector2? = Character:GetAttribute("meterOffset")
        local Value: number = Offset and math.abs(Offset.Y) or 0

        if Value > Meter.Last and Character:GetAttribute("Action") == "Shooting" then
            local Now: number = os.clock()
            if Meter.Count == 0 then
                Meter.Origin = Now
            end

            local Time: number = Now - Meter.Origin
            Meter.Count += 1
            Meter.SumT += Time
            Meter.SumV += Value
            Meter.SumTT += Time * Time
            Meter.SumTV += Time * Value

            local Spread: number = Meter.Count * Meter.SumTT - Meter.SumT * Meter.SumT
            local Slope: number = MeterSlope
            if Meter.Count > 2 and Spread > 0.0001 then
                Slope = math.clamp((Meter.Count * Meter.SumTV - Meter.SumT * Meter.SumV) / Spread, 1.5, 6)
            end

            Meter.PeakAt = Meter.Origin + (MeterPeak - (Meter.SumV - Slope * Meter.SumT) / Meter.Count) / Slope
        end

        Meter.Last = Value
    end))
end

vape:Clean(Characters.ChildAdded:Connect(WatchCharacter))
for _, v: Instance in Characters:GetChildren() do
    WatchCharacter(v)
end

for _, v: string in {"Fly", "Speed", "HighJump", "LongJump", "InfiniteJump", "Phase", "Spider", "Swim", "Jesus", "MouseTP", "AntiFall", "Blink", "Invisible", "SpinBot", "TargetStrafe", "Killaura", "HitBoxes", "Reach", "TriggerBot", "SilentAim", "AimAssist", "AutoClicker", "MurderMystery", "Desync", "Disabler", "StateSpoofer", "AntiRagdoll", "Parkour", "SafeWalk", "Wallhop", "Gravity"} do
    vape:Remove(v)
end

Run(function()
	local AutoPass
	local Pressure
	local Open
	local Style
	local Delay
	
	local Last: number = 0
	
	AutoPass = vape.Categories.Combat:CreateModule({
	    Name = "AutoPass",
	    Function = function(Callback: boolean)
	        if Callback then
	            AutoPass:Clean(RunService.Heartbeat:Connect(function()
	                local Character: Model? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Root: BasePart? = Character and Character:FindFirstChild("HumanoidRootPart")
	                if not Character or not Root or tick() < Last or GetHolder() ~= Character then
	                    return
	                end
	
	                local Action: string? = Character:GetAttribute("Action")
	                if Action == "Passing" or Action == "Shooting" then
	                    return
	                end
	
	                local Team: number? = Character:GetAttribute("Team")
	                local Mates: {Model}, Rivals: {Model} = {}, {}
	                for _, v: Model in GetPlayers() do
	                    if v == Character then
	                        continue
	                    end
	
	                    table.insert(v:GetAttribute("Team") == Team and Mates or Rivals, v)
	                end
	
	                local Pressed: boolean = false
	                for _, v: Model in Rivals do
	                    if ((v.HumanoidRootPart.Position - Root.Position) * FlatMask).Magnitude <= Pressure.Value then
	                        Pressed = true
	                        break
	                    end
	                end
	
	                if not Pressed then
	                    return
	                end
	
	                local Best: Model?, BestGap: number = nil, Open.Value
	                for _, v: Model in Mates do
	                    local Gap: number = math.huge
	                    for _, Rival: Model in Rivals do
	                        Gap = math.min(Gap, ((Rival.HumanoidRootPart.Position - v.HumanoidRootPart.Position) * FlatMask).Magnitude)
	                    end
	
	                    if Gap >= BestGap then
	                        Best, BestGap = v, Gap
	                    end
	                end
	
	                if not Best then
	                    return
	                end
	
	                Last = tick() + Delay.Value
	                Fire("Pass", {
	                    Player = Best.Name,
	                    PassType = Style.Value == "Lob" and 4 or 1
	                })
	            end))
	        end
	    end,
	    Tooltip = "Passes to your most open teammate when a defender gets on top of you"
	})
	
	Pressure = AutoPass:CreateSlider({
	    Name = "Pressure range",
	    Min = 2,
	    Max = 10,
	    Default = 5,
	    Decimal = 10,
	    Suffix = function(Value: number)
	        return Value > 1 and "studs" or "stud"
	    end,
	    Tooltip = "A defender this close makes you pass"
	})
	Open = AutoPass:CreateSlider({
	    Name = "Open range",
	    Min = 4,
	    Max = 20,
	    Default = 8,
	    Suffix = function(Value: number)
	        return Value > 1 and "studs" or "stud"
	    end,
	    Tooltip = "The teammate needs at least this much space around them"
	})
	Style = AutoPass:CreateDropdown({
	    Name = "Pass",
	    List = {"Chest", "Lob"}
	})
	Delay = AutoPass:CreateSlider({
	    Name = "Delay",
	    Min = 0.3,
	    Max = 4,
	    Default = 1,
	    Decimal = 10,
	    Suffix = "s",
	    Tooltip = "Waits this long between passes"
	})
end)

Run(function()
	local Sprint
	local MinStamina
	local Resume
	
	local Sprinting: boolean = false
	local Last: Vector3?
	
	Sprint = vape.Categories.Combat:CreateModule({
	    Name = "Sprint",
	    Function = function(Callback: boolean)
	        if Callback then
	            Sprint:Clean(RunService.Heartbeat:Connect(function(Step: number)
	                local Character: Model? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Root: BasePart? = Character and Character:FindFirstChild("HumanoidRootPart")
	                if not Character or not Root then
	                    Last = nil
	                    return
	                end
	
	                local Moving: boolean = Last ~= nil and ((Root.Position - Last) * FlatMask).Magnitude / Step > 3
	                Last = Root.Position
	
	                local Stamina: number = Character:GetAttribute("Stamina") or 0
	                local Wanted: boolean = Moving and Stamina > (Sprinting and MinStamina.Value or Resume.Value)
	                if Wanted ~= Sprinting then
	                    Sprinting = Wanted
	                    Fire("Sprint", Wanted)
	                end
	            end))
	        else
	            Last = nil
	            if Sprinting then
	                Sprinting = false
	                Fire("Sprint", false)
	            end
	        end
	    end,
	    Tooltip = "Sprints while you move"
	})
	
	MinStamina = Sprint:CreateSlider({
	    Name = "Rest below",
	    Min = 5,
	    Max = 90,
	    Default = 25,
	    Suffix = "%"
	})
	Resume = Sprint:CreateSlider({
	    Name = "Resume above",
	    Min = 10,
	    Max = 100,
	    Default = 60,
	    Suffix = "%"
	})
end)

Run(function()
	local AutoSteal
	local Range
	local Delay
	local Facing
	
	local Last: number = 0
	
	AutoSteal = vape.Categories.Combat:CreateModule({
	    Name = "AutoSteal",
	    Function = function(Callback: boolean)
	        if Callback then
	            AutoSteal:Clean(RunService.Heartbeat:Connect(function()
	                local Character: Model? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Root: BasePart? = Character and Character:FindFirstChild("HumanoidRootPart")
	                if not Character or not Root or tick() < Last then
	                    return
	                end
	
	                local Holder: Model? = GetHolder()
	                if not Holder or Holder == Character or Holder:GetAttribute("Team") == Character:GetAttribute("Team") then
	                    return
	                end
	
	                local Offset: Vector3 = (Holder.HumanoidRootPart.Position - Root.Position) * FlatMask
	                if Offset.Magnitude > Range.Value or Facing.Enabled and Root.CFrame.LookVector:Dot(Offset.Unit) < 0.3 then
	                    return
	                end
	
	                Last = tick() + Delay.Value
	                Fire("Steal")
	            end))
	        end
	    end,
	    Tooltip = "Reaches for the ball when an opponent holding it is close"
	})
	
	Range = AutoSteal:CreateSlider({
	    Name = "Range",
	    Min = 2,
	    Max = 8,
	    Default = 5,
	    Decimal = 10,
	    Suffix = function(Value: number)
	        return Value > 1 and "studs" or "stud"
	    end
	})
	Delay = AutoSteal:CreateSlider({
	    Name = "Delay",
	    Min = 0.3,
	    Max = 3,
	    Default = 0.8,
	    Decimal = 10,
	    Suffix = "s",
	    Tooltip = "Waits this long between steal attempts"
	})
	Facing = AutoSteal:CreateToggle({
	    Name = "Facing only",
	    Default = true,
	    Tooltip = "Only reaches for a ball handler you are facing"
	})
end)

Run(function()
	local DribbleCombo
	local Sequence
	local Delay
	
	local Index: number = 1
	local Last: number = 0
	local Previous: Vector3?
	
	DribbleCombo = vape.Categories.Combat:CreateModule({
	    Name = "DribbleCombo",
	    Function = function(Callback: boolean)
	        if Callback then
	            Index = 1
	            DribbleCombo:Clean(RunService.Heartbeat:Connect(function()
	                local Character: Model? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Root: BasePart? = Character and Character:FindFirstChild("HumanoidRootPart")
	                local Direction: Vector3 = Root and Previous and (Root.Position - Previous) * FlatMask or Vector3.zero
	                Previous = Root and Root.Position
	                if not Character or not Root or tick() < Last or GetHolder() ~= Character then
	                    return
	                end
	
	                local Action: string? = Character:GetAttribute("Action")
	                if Action == "Passing" or Action == "Shooting" then
	                    return
	                end
	
	                local Keys: {string} = Sequence.Value:split(" ")
	                Index = Index % #Keys + 1
	                Last = tick() + Delay.Value
	                Fire("Dribble", Keys[Index], false, Direction.Magnitude > 0.05 and Direction.Unit or Vector3.zero)
	            end))
	        else
	            Previous = nil
	        end
	    end,
	    Tooltip = "Chains your dribble moves automatically while you hold the ball"
	})
	
	Sequence = DribbleCombo:CreateDropdown({
	    Name = "Sequence",
	    List = {"Z X C V", "Z X", "C V", "X Z X C", "V C X Z"}
	})
	Delay = DribbleCombo:CreateSlider({
	    Name = "Delay",
	    Min = 0.2,
	    Max = 1.5,
	    Default = 0.6,
	    Decimal = 100,
	    Suffix = "s",
	    Tooltip = "Waits this long between moves"
	})
end)

Run(function()
	local AutoGreen
	local PerfectChance
	local Window
	local Lead
	local Adjust
	local AutoShoot
	local Delay
	
	local Wanted: number = 0
	local Bias: number = 0
	local NextShot: number = 0
	local Fired: boolean, Rolled: boolean, Intended: boolean = false, false, false
	local Watching: Instance?
	
	AutoGreen = vape.Categories.Blatant:CreateModule({
	    Name = "AutoGreen",
	    Function = function(Callback: boolean)
	        if Callback then
	            Fired, Rolled, Intended = false, false, false
	            Watching = nil
	            AutoGreen:Clean(RunService.Heartbeat:Connect(function(Step: number)
	                local Character: Instance? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Root: Instance? = Character and Character:FindFirstChild("HumanoidRootPart")
	                if not Character or not Root then
	                    return
	                end
	
	                local Feedback: Instance? = Root:FindFirstChild("ShotFeedback")
	                if Feedback and Feedback ~= Watching then
	                    Watching = Feedback
	                    AutoGreen:Clean(Feedback:GetPropertyChangedSignal("Enabled"):Connect(function()
	                        local Label: Instance? = Feedback:FindFirstChild("ReleaseTiming", true)
	                        if not Feedback.Enabled or not Label or not Intended or not Adjust.Enabled or Label.Text:find("Perfect") then
	                            return
	                        end
	
	                        Intended = false
	                        local Size: number = Label.Text:find("Very") and 40 or Label.Text:find("Slightly") and 8 or Label.Text:find("Good") and 20 or 25
	                        Bias = math.clamp(Bias + (Label.Text:find("Early") and 1 or -1) * Size * 0.75, -80, 80)
	                    end))
	                end
	
	                if Character:GetAttribute("Action") ~= "Shooting" then
	                    Fired, Rolled = false, false
	                    if AutoShoot.Enabled and tick() > NextShot and GetHolder() == Character then
	                        NextShot = tick() + Delay.Value
	                        Fire("Shoot", {
	                            Shoot = true,
	                            Input = "E"
	                        })
	                    end
	
	                    return
	                end
	
	                if Fired or not Meter.PeakAt then
	                    return
	                end
	
	                if not Rolled then
	                    Rolled = true
	                    Intended = math.random() * 100 <= PerfectChance.Value
	                    if Intended then
	                        Wanted = (math.random() * 2 - 1) * Window.Value / 1000
	                    else
	                        Wanted = (math.random() < 0.5 and -1 or 1) * (0.03 + math.random() * 0.05)
	                    end
	                end
	
	                if os.clock() + Step / 2 < Meter.PeakAt - GetRoundTrip() - Step + Wanted + (Lead.Value + Bias) / 1000 then
	                    return
	                end
	
	                Fired = true
	                Fire("Shoot", {
	                    Shoot = false
	                })
	            end))
	        end
	    end,
	    Tooltip = "Releases your shot on the green for you"
	})
	
	PerfectChance = AutoGreen:CreateSlider({
	    Name = "Perfect chance",
	    Min = 0,
	    Max = 100,
	    Default = 70,
	    Suffix = "%",
	    Tooltip = "How many shots land on the green, the rest are a little early or late so your record doesn't look perfect"
	})
	Window = AutoGreen:CreateSlider({
	    Name = "Spread",
	    Min = 0,
	    Max = 20,
	    Default = 8,
	    Suffix = "ms",
	    Tooltip = "How far the green shots can drift around the perfect moment, keep it low or they stop being green"
	})
	Lead = AutoGreen:CreateSlider({
	    Name = "Timing offset",
	    Min = -100,
	    Max = 100,
	    Default = -3,
	    Suffix = "ms",
	    Tooltip = "Shifts the release earlier (negative) or later (positive) if your shots land early or late"
	})
	Adjust = AutoGreen:CreateToggle({
	    Name = "Auto adjust",
	    Default = true,
	    Tooltip = "Learns from the game's release feedback and nudges the timing so your green shots stay green on laggy servers"
	})
	AutoShoot = AutoGreen:CreateToggle({
	    Name = "Auto shoot",
	    Tooltip = "Also starts the shot for you whenever you hold the ball, off by default because it shoots at bad times"
	})
	Delay = AutoGreen:CreateSlider({
	    Name = "Shot delay",
	    Min = 0.5,
	    Max = 5,
	    Default = 1.5,
	    Decimal = 10,
	    Suffix = "s",
	    Tooltip = "Waits this long between auto shots"
	})
end)

Run(function()
	local AutoPickup
	local Range
	
	local Moving: boolean = false
	local Last: number = 0
	
	AutoPickup = vape.Categories.Blatant:CreateModule({
	    Name = "AutoPickup",
	    Function = function(Callback: boolean)
	        if Callback then
	            AutoPickup:Clean(RunService.Heartbeat:Connect(function()
	                local Character: Model? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Root: BasePart? = Character and Character:FindFirstChild("HumanoidRootPart")
	                local Balls: Instance? = workspace:FindFirstChild("Basketballs")
	                if not Character or not Root or not Balls or tick() < Last then
	                    return
	                end
	
	                local Action: string? = Character:GetAttribute("Action")
	                local Target: BasePart?, Nearest: number = nil, Range.Value
	                if Action ~= "Shooting" and Action ~= "Passing" and not GetHolder() then
	                    for _, v: Instance in Balls:GetChildren() do
	                        if not v:IsA("BasePart") or not v:GetAttribute("Active") or v:GetAttribute("MidShot") then
	                            continue
	                        end
	
	                        local Distance: number = ((v.Position - Root.Position) * FlatMask).Magnitude
	                        if Distance < Nearest then
	                            Target, Nearest = v, Distance
	                        end
	                    end
	                end
	
	                if not Target and not Moving then
	                    return
	                end
	
	                Last = tick() + 0.1
	                Moving = Target ~= nil
	                Fire("MoveDirection", Target and ((Target.Position - Root.Position) * FlatMask).Unit or Vector3.zero)
	            end))
	        elseif Moving then
	            Moving = false
	            Fire("MoveDirection", Vector3.zero)
	        end
	    end,
	    Tooltip = "Runs to a loose ball for you"
	})
	
	Range = AutoPickup:CreateSlider({
	    Name = "Range",
	    Min = 5,
	    Max = 60,
	    Default = 25,
	    Suffix = function(Value: number)
	        return Value > 1 and "studs" or "stud"
	    end
	})
end)

Run(function()
	local BallESP
	local Color
	local Fill
	
	local Objects: {[Instance]: Highlight} = {}
	
	BallESP = vape.Categories.Render:CreateModule({
	    Name = "BallESP",
	    Function = function(Callback: boolean)
	        if Callback then
	            repeat
	                local Balls: Instance? = workspace:FindFirstChild("Basketballs")
	                for _, v: Instance in Balls and Balls:GetChildren() or {} do
	                    if v:GetAttribute("Active") and not Objects[v] then
	                        local Light: Highlight = Instance.new("Highlight")
	                        Light.FillColor = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
	                        Light.FillTransparency = Fill.Value
	                        Light.OutlineColor = Light.FillColor
	                        Light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	                        Light.Adornee = v
	                        Light.Parent = v
	                        BallESP:Clean(Light)
	
	                        Objects[v] = Light
	                    elseif not v:GetAttribute("Active") and Objects[v] then
	                        Objects[v]:Destroy()
	                        Objects[v] = nil
	                    end
	                end
	
	                task.wait(0.25)
	            until not BallESP.Enabled
	        else
	            for _, v: Highlight in Objects do
	                v:Destroy()
	            end
	
	            table.clear(Objects)
	        end
	    end,
	    Tooltip = "Outlines the ball and it's owner through walls"
	})
	
	Color = BallESP:CreateColorSlider({
	    Name = "Color",
	    DefaultHue = 0.08,
	    Function = function(Hue: number, Sat: number, Val: number)
	        for _, v: Highlight in Objects do
	            v.FillColor = Color3.fromHSV(Hue, Sat, Val)
	            v.OutlineColor = v.FillColor
	        end
	    end
	})
	Fill = BallESP:CreateSlider({
	    Name = "Fill",
	    Min = 0,
	    Max = 1,
	    Default = 0.5,
	    Decimal = 10,
	    Function = function(Value: number)
	        for _, v: Highlight in Objects do
	            v.FillTransparency = Value
	        end
	    end
	})
end)

Run(function()
	local AutoPlayerPick
	local Position
	local RandomPick
	local Delay
	
	local Positions: {string} = {"PG", "SG", "SF", "PF", "C"}
	
	local function Pick()
	    if workspace:GetAttribute("GameState") ~= "PlayerSelection" then
	        return
	    end
	
	    local Folder: Instance? = Inputs.Parent:FindFirstChild("InterfaceService")
	    local Remote: Instance? = Folder and Folder:FindFirstChild("SelectPlayNowCharacter")
	    if not Remote then
	        return
	    end
	
	    task.delay(Delay.Value, function()
	        if AutoPlayerPick.Enabled and workspace:GetAttribute("GameState") == "PlayerSelection" then
	            pcall(Remote.InvokeServer, Remote, RandomPick.Enabled and Positions[math.random(1, #Positions)] or Position.Value)
	        end
	    end)
	end
	
	AutoPlayerPick = vape.Categories.Utility:CreateModule({
	    Name = "AutoPlayerPick",
	    Function = function(Callback: boolean)
	        if Callback then
	            AutoPlayerPick:Clean(workspace:GetAttributeChangedSignal("GameState"):Connect(Pick))
	            Pick()
	        end
	    end,
	    Tooltip = "Picks your player for you"
	})
	
	Position = AutoPlayerPick:CreateDropdown({
	    Name = "Position",
	    List = Positions
	})
	RandomPick = AutoPlayerPick:CreateToggle({
	    Name = "Random",
	    Tooltip = "Picks a random position instead of the one above"
	})
	Delay = AutoPlayerPick:CreateSlider({
	    Name = "Delay",
	    Min = 0,
	    Max = 8,
	    Default = 1,
	    Decimal = 10,
	    Suffix = "s",
	    Tooltip = "Waits this long after the screen opens before picking"
	})
end)

Run(function()
	local ReleaseCoach
	local Label: TextLabel
	
	ReleaseCoach = vape.Legit:CreateModule({
	    Name = "ReleaseCoach",
	    Category = "HUD",
	    Icon = GetVapeAsset(`{vape.Directory}/assets/new/legit_ping.png`),
	    Function = function(Callback: boolean)
	        if Callback then
	            ReleaseCoach:Clean(RunService.Heartbeat:Connect(function()
	                local Character: Instance? = Characters:FindFirstChild(LocalPlayer.Name)
	                local Text: string = `Lead {math.floor(GetRoundTrip() * 1000)} ms`
	                local Color: Color3 = Color3.new(1, 1, 1)
	                if Character and Character:GetAttribute("Action") == "Shooting" and Meter.PeakAt then
	                    local Remaining: number = Meter.PeakAt - GetRoundTrip() - os.clock()
	                    if math.abs(Remaining) <= 0.03 then
	                        Text = "RELEASE"
	                        Color = Color3.fromRGB(85, 255, 127)
	                    elseif Remaining > 0 then
	                        Text = `Release in {math.floor(Remaining * 1000)} ms`
	                    else
	                        Text = `Late {math.floor(-Remaining * 1000)} ms`
	                        Color = Color3.fromRGB(255, 85, 85)
	                    end
	                end
	
	                if Label.Text ~= Text then
	                    Label.Text = Text
	                end
	                if Label.TextColor3 ~= Color then
	                    Label.TextColor3 = Color
	                end
	            end))
	        end
	    end,
	    Size = UDim2.fromOffset(150, 41),
	    Tooltip = "Counts down to the best moment to release your shot"
	})
	
	ReleaseCoach:CreateFont({
	    Name = "Font",
	    Blacklist = "Gotham",
	    Function = function(Val: Font)
	        Label.FontFace = Val
	    end
	})
	ReleaseCoach:CreateColorSlider({
	    Name = "Color",
	    DefaultValue = 0,
	    DefaultOpacity = 0.5,
	    Function = function(Hue: number, Sat: number, Val: number, Opacity: number)
	        Label.BackgroundColor3 = Color3.fromHSV(Hue, Sat, Val)
	        Label.BackgroundTransparency = 1 - Opacity
	    end
	})
	Label = Instance.new("TextLabel")
	Label.Size = UDim2.new(0, 150, 0, 41)
	Label.BackgroundTransparency = 0.5
	Label.TextSize = 15
	Label.FontFace = UIPallet.Font
	Label.Text = "Lead 0 ms"
	Label.TextColor3 = Color3.new(1, 1, 1)
	Label.BackgroundColor3 = Color3.new()
	Label.Parent = ReleaseCoach.Children
	local Corner: UICorner = Instance.new("UICorner")
	Corner.CornerRadius = UDim.new(0, 4)
	Corner.Parent = Label
end)

Run(function()
	local ShotInfo
	local Label: TextLabel
	
	ShotInfo = vape.Legit:CreateModule({
	    Name = "ShotInfo",
	    Category = "HUD",
	    Icon = GetVapeAsset(`{vape.Directory}/assets/new/legit_ping.png`),
	    Function = function(Callback: boolean)
	        if Callback then
	            ShotInfo:Clean(LogService.MessageOut:Connect(function(Message: string)
	                local Kind: string?, Contest: string?, Chance: string? = Message:match("Shot Type %- (%w+)%s*%]%[ Contest %- ([%d%.]+)%s*%]%[ Percentage %- ([%d%.]+)")
	                if Kind then
	                    Label.Text = `{(Kind:gsub("Shot$", ""))} {math.floor(tonumber(Chance) or 0)}% · {math.floor(tonumber(Contest) or 0)}% contested`
	                    Label.TextColor3 = (tonumber(Chance) or 0) >= 60 and Color3.fromRGB(85, 255, 127) or Color3.fromRGB(255, 85, 85)
	                end
	            end))
	        end
	    end,
	    Size = UDim2.fromOffset(240, 41),
	    Tooltip = "Shows the type and make chance of your last shot"
	})
	
	ShotInfo:CreateFont({
	    Name = "Font",
	    Blacklist = "Gotham",
	    Function = function(Val: Font)
	        Label.FontFace = Val
	    end
	})
	ShotInfo:CreateColorSlider({
	    Name = "Color",
	    DefaultValue = 0,
	    DefaultOpacity = 0.5,
	    Function = function(Hue: number, Sat: number, Val: number, Opacity: number)
	        Label.BackgroundColor3 = Color3.fromHSV(Hue, Sat, Val)
	        Label.BackgroundTransparency = 1 - Opacity
	    end
	})
	Label = Instance.new("TextLabel")
	Label.Size = UDim2.new(0, 240, 0, 41)
	Label.BackgroundTransparency = 0.5
	Label.TextSize = 15
	Label.FontFace = UIPallet.Font
	Label.Text = "No shot yet"
	Label.TextColor3 = Color3.new(1, 1, 1)
	Label.BackgroundColor3 = Color3.new()
	Label.Parent = ShotInfo.Children
	local Corner: UICorner = Instance.new("UICorner")
	Corner.CornerRadius = UDim.new(0, 4)
	Corner.Parent = Label
end)