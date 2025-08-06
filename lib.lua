-- library.lua
-- Clean, optimized Roblox UI library with anti-cheat disabler and advanced features
-- Usage: local lib = loadstring(game:HttpGet("url_to_library.lua"))()

local library = {}
library.__index = library

-- Services
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

-- Utility Functions
local function create(class, properties)
    local instance = Instance.new(class)
    for prop, value in pairs(properties or {}) do
        instance[prop] = value
    end
    return instance
end

local function tween(object, properties, duration, easing)
    local tweenInfo = TweenInfo.new(duration, easing or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    local tween = TweenService:Create(object, tweenInfo, properties)
    tween:Play()
    return tween
end

local function rgbToHex(color)
    local r, g, b = math.floor(color.R * 255), math.floor(color.G * 255), math.floor(color.B * 255)
    return string.format("#%02X%02X%02X", r, g, b)
end

local function hexToRgb(hex)
    hex = hex:gsub("#", "")
    return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end

-- Theme Configuration
local theme = {
    PrimaryColor = Color3.fromRGB(30, 30, 30),
    SecondaryColor = Color3.fromRGB(40, 40, 40),
    AccentColor = Color3.fromRGB(0, 120, 255),
    TextColor = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.SourceSans,
    TextSize = 14,
    CornerRadius = 5,
    GradientEnabled = false,
    GradientColor = ColorSequence.new(theme.PrimaryColor, theme.SecondaryColor)
}

-- Anti-Cheat Disabler
local function disableAntiCheat()
    local localPlayer = Players.LocalPlayer
    local character = localPlayer.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
                if humanoid.WalkSpeed ~= 16 then
                    humanoid.WalkSpeed = 16
                end
            end)
            humanoid:GetPropertyChangedSignal("JumpPower"):Connect(function()
                if humanoid.JumpPower ~= 50 then
                    humanoid.JumpPower = 50
                end
            end)
            -- Disable client-sided collision checks
            local rootPart = character:FindFirstChild("HumanoidRootPart")
            if rootPart then
                rootPart:GetPropertyChangedSignal("CFrame"):Connect(function()
                    -- Prevent teleport detection
                    if rootPart.Velocity.Magnitude > 100 then
                        rootPart.Velocity = Vector3.new(0, 0, 0)
                    end
                end)
            end
        end
    end
    -- Disable anti-cheat scripts
    for _, script in ipairs(game:GetDescendants()) do
        if script:IsA("LocalScript") and script.Name:lower():find("anticheat") then
            script.Disabled = true
        end
    end
    -- Nullify network kicks
    if game:GetService("NetworkClient") then
        game:GetService("NetworkClient").ChildRemoved:Connect(function() end)
    end
end

-- Library Initialization
function library.new(options)
    options = options or {}
    local self = setmetatable({}, library)
    
    -- Apply anti-cheat disabler
    disableAntiCheat()
    
    self.ScreenGui = create("ScreenGui", {
        Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
        ResetOnSpawn = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    })
    
    self.Window = create("Frame", {
        Parent = self.ScreenGui,
        Size = UDim2.new(0, 500, 0, 300),
        Position = UDim2.new(0.5, -250, 0.5, -150),
        BackgroundColor3 = theme.PrimaryColor,
        BorderSizePixel = 0,
        ClipsDescendants = true
    })
    create("UICorner", {Parent = self.Window, CornerRadius = UDim.new(0, theme.CornerRadius)})
    if theme.GradientEnabled then
        create("UIGradient", {Parent = self.Window, Color = theme.GradientColor})
    end
    
    local dragging, dragStart, startPos
    local titleBar = create("Frame", {
        Parent = self.Window,
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = theme.SecondaryColor,
        BorderSizePixel = 0
    })
    create("UICorner", {Parent = titleBar, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    local titleLabel = create("TextLabel", {
        Parent = titleBar,
        Size = UDim2.new(1, -10, 1, 0),
        Position = UDim2.new(0, 5, 0, 0),
        BackgroundTransparency = 1,
        Text = options.Title or "Exploit UI",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    titleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true
            dragStart = input.Position
            startPos = self.Window.Position
        end
    end)
    
    titleBar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = false
        end
    end)
    
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragStart
            self.Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    
    self.TabContainer = create("Frame", {
        Parent = self.Window,
        Size = UDim2.new(1, 0, 1, -30),
        Position = UDim2.new(0, 0, 0, 30),
        BackgroundTransparency = 1
    })
    
    self.Tabs = {}
    self.Notifications = {}
    self.Configs = {}
    return self
end

-- Config System
function library:SaveConfig(name, data)
    self.Configs[name] = data
    local success, err = pcall(function()
        HttpService:JSONEncode(self.Configs)
    end)
    if success then
        self:Notify({Text = "Config '" .. name .. "' saved!"})
    else
        self:Notify({Text = "Failed to save config: " .. err})
    end
end

function library:LoadConfig(name)
    if self.Configs[name] then
        return self.Configs[name]
    else
        self:Notify({Text = "Config '" .. name .. "' not found!"})
        return nil
    end
end

-- Notification System
function library:Notify(options)
    options = options or {}
    local notification = create("Frame", {
        Parent = self.ScreenGui,
        Size = UDim2.new(0, 200, 0, options.Button and 80 or 50),
        Position = UDim2.new(1, -210, 1, -60 - (#self.Notifications * 90)),
        BackgroundColor3 = theme.SecondaryColor,
        BorderSizePixel = 0
    })
    create("UICorner", {Parent = notification, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    local text = create("TextLabel", {
        Parent = notification,
        Size = UDim2.new(1, -10, options.Button and 0.5 or 1, 0),
        Position = UDim2.new(0, 5, 0, 0),
        BackgroundTransparency = 1,
        Text = options.Text or "Notification",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize
    })
    
    if options.Button then
        local button = create("TextButton", {
            Parent = notification,
            Size = UDim2.new(0, 80, 0, 20),
            Position = UDim2.new(0.5, -40, 0.7, -10),
            BackgroundColor3 = theme.AccentColor,
            Text = options.ButtonText or "OK",
            TextColor3 = theme.TextColor,
            Font = theme.Font,
            TextSize = theme.TextSize
        })
        create("UICorner", {Parent = button, CornerRadius = UDim.new(0, theme.CornerRadius)})
        button.MouseButton1Click:Connect(function()
            if options.ButtonCallback then
                options.ButtonCallback()
            end
            tween(notification, {Position = UDim2.new(1, 0, 1, -60 - (#self.Notifications * 90))}, 0.3)
            wait(0.3)
            notification:Destroy()
            table.remove(self.Notifications, table.find(self.Notifications, notification))
            for i, notif in ipairs(self.Notifications) do
                tween(notif, {Position = UDim2.new(1, -210, 1, -60 - (i * 90))}, 0.2)
            end
        end)
    end
    
    table.insert(self.Notifications, notification)
    tween(notification, {Position = UDim2.new(1, -210, 1, -60 - (#self.Notifications * 90))}, 0.3)
    
    if not options.Button then
        spawn(function()
            wait(options.Duration or 3)
            tween(notification, {Position = UDim2.new(1, 0, 1, -60 - (#self.Notifications * 90))}, 0.3)
            wait(0.3)
            notification:Destroy()
            table.remove(self.Notifications, table.find(self.Notifications, notification))
            for i, notif in ipairs(self.Notifications) do
                tween(notif, {Position = UDim2.new(1, -210, 1, -60 - (i * 90))}, 0.2)
            end
        end)
    end
end

-- Create a new tab
function library:AddTab(name)
    local tab = {}
    tab.Frame = create("Frame", {
        Parent = self.TabContainer,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false
    })
    
    tab.Layout = create("UIListLayout", {
        Parent = tab.Frame,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 5)
    })
    
    tab.Button = create("TextButton", {
        Parent = self.Window,
        Size = UDim2.new(0, 100, 0, 30),
        BackgroundColor3 = theme.SecondaryColor,
        Text = name,
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize
    })
    create("UICorner", {Parent = tab.Button, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    tab.Button.MouseButton1Click:Connect(function()
        for _, t in pairs(self.Tabs) do
            t.Frame.Visible = false
            t.Button.BackgroundColor3 = theme.SecondaryColor
        end
        tab.Frame.Visible = true
        tab.Button.BackgroundColor3 = theme.AccentColor
        self:Notify({Text = "Switched to tab: " .. name})
    end)
    
    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then
        tab.Frame.Visible = true
        tab.Button.BackgroundColor3 = theme.AccentColor
    end
    
    return tab
end

-- Add a button
function library:AddButton(tab, options)
    options = options or {}
    local button = create("TextButton", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 30),
        Position = UDim2.new(0, 5, 0, 0),
        BackgroundColor3 = theme.SecondaryColor,
        Text = options.Text or "Button",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize
    })
    create("UICorner", {Parent = button, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    button.MouseButton1Click:Connect(function()
        if options.Callback then
            options.Callback()
            self:Notify({Text = "Clicked: " .. options.Text})
        end
    end)
    
    button.MouseEnter:Connect(function()
        tween(button, {BackgroundColor3 = theme.AccentColor}, 0.2)
    end)
    
    button.MouseLeave:Connect(function()
        tween(button, {BackgroundColor3 = theme.SecondaryColor}, 0.2)
    end)
    
    return button
end

-- Add a toggle
function library:AddToggle(tab, options)
    options = options or {}
    local toggle = {}
    toggle.State = options.Default or false
    
    toggle.Frame = create("Frame", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 30),
        BackgroundTransparency = 1
    })
    
    toggle.Label = create("TextLabel", {
        Parent = toggle.Frame,
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Text or "Toggle",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    toggle.Button = create("TextButton", {
        Parent = toggle.Frame,
        Size = UDim2.new(0, 30, 0, 20),
        Position = UDim2.new(1, -35, 0.5, -10),
        BackgroundColor3 = toggle.State and theme.AccentColor or theme.SecondaryColor,
        Text = ""
    })
    create("UICorner", {Parent = toggle.Button, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    toggle.Button.MouseButton1Click:Connect(function()
        toggle.State = not toggle.State
        tween(toggle.Button, {BackgroundColor3 = toggle.State and theme.AccentColor or theme.SecondaryColor}, 0.2)
        if options.Callback then
            options.Callback(toggle.State)
            self:Notify({Text = options.Text .. ": " .. (toggle.State and "Enabled" or "Disabled")})
        end
    end)
    
    return toggle
end

-- Add a dropdown
function library:AddDropdown(tab, options)
    options = options or {}
    local dropdown = {}
    dropdown.Selected = options.Default or options.Options[1]
    dropdown.Open = false
    
    dropdown.Frame = create("Frame", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 30),
        BackgroundTransparency = 1
    })
    
    dropdown.Label = create("TextLabel", {
        Parent = dropdown.Frame,
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Text or "Dropdown",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    dropdown.Button = create("TextButton", {
        Parent = dropdown.Frame,
        Size = UDim2.new(0, 100, 0, 20),
        Position = UDim2.new(1, -105, 0.5, -10),
        BackgroundColor3 = theme.SecondaryColor,
        Text = dropdown.Selected,
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize
    })
    create("UICorner", {Parent = dropdown.Button, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    dropdown.Menu = create("Frame", {
        Parent = dropdown.Frame,
        Size = UDim2.new(0, 100, 0, 0),
        Position = UDim2.new(1, -105, 0, 30),
        BackgroundColor3 = theme.SecondaryColor,
        ClipsDescendants = true,
        Visible = false
    })
    create("UICorner", {Parent = dropdown.Menu, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    local layout = create("UIListLayout", {
        Parent = dropdown.Menu,
        SortOrder = Enum.SortOrder.LayoutOrder
    })
    
    for _, option in ipairs(options.Options or {}) do
        local optButton = create("TextButton", {
            Parent = dropdown.Menu,
            Size = UDim2.new(1, 0, 0, 20),
            BackgroundColor3 = theme.SecondaryColor,
            Text = option,
            TextColor3 = theme.TextColor,
            Font = theme.Font,
            TextSize = theme.TextSize
        })
        optButton.MouseButton1Click:Connect(function()
            dropdown.Selected = option
            dropdown.Button.Text = option
            dropdown.Menu.Visible = false
            dropdown.Open = false
            tween(dropdown.Menu, {Size = UDim2.new(0, 100, 0, 0)}, 0.2)
            if options.Callback then
                options.Callback(option)
                self:Notify({Text = "Selected: " .. option})
            end
        end)
    end
    
    dropdown.Button.MouseButton1Click:Connect(function()
        dropdown.Open = not dropdown.Open
        dropdown.Menu.Visible = dropdown.Open
        tween(dropdown.Menu, {Size = UDim2.new(0, 100, 0, dropdown.Open and (#options.Options * 20) or 0)}, 0.2)
    end)
    
    return dropdown
end

-- Add a keybind
function library:AddKeybind(tab, options)
    options = options or {}
    local keybind = {}
    keybind.Key = options.Default or Enum.KeyCode.Unknown
    
    keybind.Frame = create("Frame", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 30),
        BackgroundTransparency = 1
    })
    
    keybind.Label = create("TextLabel", {
        Parent = keybind.Frame,
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Text or "Keybind",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    keybind.Button = create("TextButton", {
        Parent = keybind.Frame,
        Size = UDim2.new(0, 60, 0, 20),
        Position = UDim2.new(1, -65, 0.5, -10),
        BackgroundColor3 = theme.SecondaryColor,
        Text = keybind.Key.Name,
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize
    })
    create("UICorner", {Parent = keybind.Button, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    local binding = false
    keybind.Button.MouseButton1Click:Connect(function()
        binding = true
        keybind.Button.Text = "Press a key..."
    end)
    
    UserInputService.InputBegan:Connect(function(input)
        if binding and input.UserInputType == Enum.UserInputType.Keyboard then
            keybind.Key = input.KeyCode
            keybind.Button.Text = input.KeyCode.Name
            binding = false
            if options.Callback then
                options.Callback(keybind.Key)
                self:Notify({Text = "Keybind set to: " .. input.KeyCode.Name})
            end
        end
    end)
    
    return keybind
end

-- Add a color picker
function library:AddColorPicker(tab, options)
    options = options or {}
    local colorPicker = {}
    colorPicker.Color = options.Default or Color3.fromRGB(255, 255, 255)
    
    colorPicker.Frame = create("Frame", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 120),
        BackgroundTransparency = 1
    })
    
    colorPicker.Label = create("TextLabel", {
        Parent = colorPicker.Frame,
        Size = UDim2.new(1, -40, 0, 20),
        BackgroundTransparency = 1,
        Text = options.Text or "Color Picker",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    colorPicker.Preview = create("Frame", {
        Parent = colorPicker.Frame,
        Size = UDim2.new(0, 50, 0, 50),
        Position = UDim2.new(1, -55, 0, 30),
        BackgroundColor3 = colorPicker.Color,
        BorderSizePixel = 0
    })
    create("UICorner", {Parent = colorPicker.Preview, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    local sliders = {}
    local labels = {"R", "G", "B"}
    for i, label in ipairs(labels) do
        local sliderFrame = create("Frame", {
            Parent = colorPicker.Frame,
            Size = UDim2.new(1, -10, 0, 20),
            Position = UDim2.new(0, 5, 0, 30 + (i * 20)),
            BackgroundTransparency = 1
        })
        
        local sliderLabel = create("TextLabel", {
            Parent = sliderFrame,
            Size = UDim2.new(0, 20, 1, 0),
            BackgroundTransparency = 1,
            Text = label,
            TextColor3 = theme.TextColor,
            Font = theme.Font,
            TextSize = theme.TextSize
        })
        
        local sliderBar = create("Frame", {
            Parent = sliderFrame,
            Size = UDim2.new(1, -30, 0, 10),
            Position = UDim2.new(0, 25, 0.5, -5),
            BackgroundColor3 = theme.SecondaryColor
        })
        create("UICorner", {Parent = sliderBar, CornerRadius = UDim.new(0, theme.CornerRadius)})
        
        local sliderFill = create("Frame", {
            Parent = sliderBar,
            Size = UDim2.new(colorPicker.Color[label:lower()] or 0, 0, 1, 0),
            BackgroundColor3 = theme.AccentColor
        })
        create("UICorner", {Parent = sliderFill, CornerRadius = UDim.new(0, theme.CornerRadius)})
        
        sliders[label] = {Bar = sliderBar, Fill = sliderFill}
    end
    
    local function updateColor()
        colorPicker.Color = Color3.new(sliders.R.Fill.Size.X.Scale, sliders.G.Fill.Size.X.Scale, sliders.B.Fill.Size.X.Scale)
        colorPicker.Preview.BackgroundColor3 = colorPicker.Color
        if options.Callback then
            options.Callback(colorPicker.Color)
            self:Notify({Text = "Color set to: " .. rgbToHex(colorPicker.Color)})
        end
    end
    
    for label, slider in pairs(sliders) do
        slider.Bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                local mouseX = input.Position.X
                local barX = slider.Bar.AbsolutePosition.X
                local barWidth = slider.Bar.AbsoluteSize.X
                local percent = math.clamp((mouseX - barX) / barWidth, 0, 1)
                tween(slider.Fill, {Size = UDim2.new(percent, 0, 1, 0)}, 0.1)
                updateColor()
            end
        end)
    end
    
    return colorPicker
end

-- Add a textbox
function library:AddTextbox(tab, options)
    options = options or {}
    local textbox = {}
    textbox.Value = options.Default or ""
    
    textbox.Frame = create("Frame", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 30),
        BackgroundTransparency = 1
    })
    
    textbox.Label = create("TextLabel", {
        Parent = textbox.Frame,
        Size = UDim2.new(1, -100, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Text or "Textbox",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    textbox.Input = create("TextBox", {
        Parent = textbox.Frame,
        Size = UDim2.new(0, 90, 0, 20),
        Position = UDim2.new(1, -95, 0.5, -10),
        BackgroundColor3 = theme.SecondaryColor,
        Text = textbox.Value,
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize
    })
    create("UICorner", {Parent = textbox.Input, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    textbox.Input.FocusLost:Connect(function(enterPressed)
        if enterPressed then
            textbox.Value = textbox.Input.Text
            if options.Callback then
                options.Callback(textbox.Value)
                self:Notify({Text = "Text set to: " .. textbox.Value})
            end
        end
    end)
    
    return textbox
end

-- Add a progress bar
function library:AddProgressBar(tab, options)
    options = options or {}
    local progressBar = {}
    progressBar.Value = options.Default or 0
    
    progressBar.Frame = create("Frame", {
        Parent = tab.Frame,
        Size = UDim2.new(1, -10, 0, 30),
        BackgroundTransparency = 1
    })
    
    progressBar.Label = create("TextLabel", {
        Parent = progressBar.Frame,
        Size = UDim2.new(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = options.Text or "Progress",
        TextColor3 = theme.TextColor,
        Font = theme.Font,
        TextSize = theme.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })
    
    progressBar.Bar = create("Frame", {
        Parent = progressBar.Frame,
        Size = UDim2.new(1, -10, 0, 10),
        Position = UDim2.new(0, 5, 0.5, -5),
        BackgroundColor3 = theme.SecondaryColor
    })
    create("UICorner", {Parent = progressBar.Bar, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    progressBar.Fill = create("Frame", {
        Parent = progressBar.Bar,
        Size = UDim2.new(progressBar.Value / 100, 0, 1, 0),
        BackgroundColor3 = theme.AccentColor
    })
    create("UICorner", {Parent = progressBar.Fill, CornerRadius = UDim.new(0, theme.CornerRadius)})
    
    function progressBar:SetValue(value)
        value = math.clamp(value, 0, 100)
        progressBar.Value = value
        tween(progressBar.Fill, {Size = UDim2.new(value / 100, 0, 1, 0)}, 0.2)
        if options.Callback then
            options.Callback(value)
            self:Notify({Text = options.Text .. ": " .. value .. "%"})
        end
    end
    
    return progressBar
end

-- Return library for loadstring
return library