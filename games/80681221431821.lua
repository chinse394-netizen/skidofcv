local vape = shared.vape
local Run = function(Func: () -> ())
    Func()
end
local cloneref: (<T>(T) -> T) | (<a>(a) -> a) = cloneref or function(Reference: any) return Reference end

local ReplicatedStorage: ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))

local Services: Instance = ReplicatedStorage:WaitForChild("Aero"):WaitForChild("AeroRemoteServices")

local function Call(Service: string, Name: string, ...: any): (boolean, ...any)
    local Folder: Instance? = Services:FindFirstChild(Service)
    local Remote: Instance? = Folder and Folder:FindFirstChild(Name)
    if not Remote then
        return false
    end

    return pcall(Remote.InvokeServer, Remote, ...)
end

for _, v: string in {"Fly", "Speed", "HighJump", "LongJump", "InfiniteJump", "Phase", "Spider", "Swim", "Jesus", "MouseTP", "AntiFall", "Blink", "Invisible", "SpinBot", "TargetStrafe", "Killaura", "HitBoxes", "Reach", "TriggerBot", "SilentAim", "AimAssist", "AutoClicker", "MurderMystery", "Desync", "Disabler", "StateSpoofer", "AntiRagdoll", "Parkour", "SafeWalk", "Wallhop", "Gravity"} do
    vape:Remove(v)
end

Run(function()
	local AutoClaim
	local Rewards
	local Tasks
	local Delay
	
	AutoClaim = vape.Categories.Utility:CreateModule({
	    Name = "AutoClaim",
	    Function = function(Callback: boolean)
	        if Callback then
	            repeat
	                if Rewards.Enabled then
	                    local Success: boolean, State: any = Call("LoginRewardService", "GetState")
	                    if Success and type(State) == "table" and State.CanClaim then
	                        Call("LoginRewardService", "Claim")
	                    end
	                end
	
	                if Tasks.Enabled then
	                    local Success: boolean, Data: any = Call("DailyTaskService", "GetTasks")
	                    if Success and type(Data) == "table" and type(Data.Tasks) == "table" then
	                        for _, v: any in Data.Tasks do
	                            if v.Completed and not v.Claimed then
	                                Call("DailyTaskService", "ClaimTask", v.Index)
	                            end
	                        end
	                    end
	                end
	
	                task.wait(Delay.Value)
	            until not AutoClaim.Enabled
	        end
	    end,
	    Tooltip = "Claims your daily login reward and any finished daily tasks"
	})
	
	Rewards = AutoClaim:CreateToggle({
	    Name = "Daily reward",
	    Default = true
	})
	Tasks = AutoClaim:CreateToggle({
	    Name = "Daily tasks",
	    Default = true
	})
	Delay = AutoClaim:CreateSlider({
	    Name = "Check every",
	    Min = 10,
	    Max = 600,
	    Default = 60,
	    Suffix = "s"
	})
end)

Run(function()
	local AutoQueue
	local Mode
	local Delay
	
	AutoQueue = vape.Categories.Utility:CreateModule({
	    Name = "AutoQueue",
	    Function = function(Callback: boolean)
	        if Callback then
	            local Created: boolean = false
	            repeat
	                local Success: boolean, Result: any
	                local Waiting: boolean = false
	                if Mode.Value == "Private lobby" and Created then
	                    Success, Result = Call("MatchmakingService", "StartGame")
	                    Waiting = Success and Result and true or false
	                elseif Mode.Value == "Private lobby" then
	                    Success, Result = Call("MatchmakingService", "CreatePrivateLobby")
	                    Created = Success and Result ~= nil
	                else
	                    Success, Result = Call("TeleportService", "JoinPlayNow", "Random")
	                    Waiting = Success and Result and true or false
	                end
	
	                task.wait(Waiting and 20 or Delay.Value)
	            until not AutoQueue.Enabled
	        end
	    end,
	    Tooltip = "Keeps trying to get you into a Play Now game until the teleport goes through"
	})
	
	Mode = AutoQueue:CreateDropdown({
	    Name = "Mode",
	    List = {"Play Now", "Private lobby"},
	    Tooltip = "Private lobby starts a game with only you and the AI players"
	})
	Delay = AutoQueue:CreateSlider({
	    Name = "Delay",
	    Min = 1,
	    Max = 30,
	    Default = 3,
	    Suffix = "s",
	    Tooltip = "Waits this long between tries"
	})
end)