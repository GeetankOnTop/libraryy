-- ============================================================================
--  Space Library | By GeetankOnTop
-- ============================================================================

local SpaceLibrary = {}
SpaceLibrary.__index = SpaceLibrary

-----------------------------------------------------------------------------|
--  Services
-----------------------------------------------------------------------------|
local UIS  = game:GetService("UserInputService")
local TS   = game:GetService("TweenService")
local RS   = game:GetService("RunService")
local HS   = game:GetService("HttpService")
local PLRS = game:GetService("Players")

-----------------------------------------------------------------------------|
--  Fast locals
-----------------------------------------------------------------------------|
local C3  = Color3.fromRGB
local U2  = UDim2.new
local UD  = UDim.new
local IN  = Instance.new
local CF  = CFrame.new
local V3  = Vector3.new

-----------------------------------------------------------------------------|
--  Theme
-----------------------------------------------------------------------------|
local THEME = {
    Primary    = C3(20,20,20),
    Secondary  = C3(30,30,30),
    Accent     = C3(50,50,50),
    Text       = C3(200,200,200),
    Font       = Enum.Font.SourceSans,
    TextSize   = 14,
    Corner     = 5,
    Trans      = 0,
    Shadow     = true
}

-----------------------------------------------------------------------------|
--  Utilities
-----------------------------------------------------------------------------|
local function create(class, props)
    local obj = IN(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    return obj
end

local function tween(obj, props, dur, easing)
    local info = TweenInfo.new(dur or .3, easing or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    TS:Create(obj, info, props):Play()
end

local function rgbToHex(c)
    return string.format("#%02X%02X%02X", c.R*255, c.G*255, c.B*255)
end

-----------------------------------------------------------------------------|
--  Anti-cheat bypass
-----------------------------------------------------------------------------|
local function disableAntiCheat()
    local lp = PLRS.LocalPlayer
    local char = lp.Character or lp.CharacterAdded:Wait()
    local hum  = char:WaitForChild("Humanoid")
    local root = char:WaitForChild("HumanoidRootPart")

    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if hum.WalkSpeed ~= 16 then hum.WalkSpeed = 16 end
    end)
    hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
        if hum.JumpPower ~= 50 then hum.JumpPower = 50 end
    end)
    root:GetPropertyChangedSignal("Velocity"):Connect(function()
        if root.Velocity.Magnitude > 100 then root.Velocity = V3() end
    end)

    for _, s in ipairs(game:GetDescendants()) do
        if s:IsA("LocalScript") and s.Name:lower():find("anticheat") then
            s.Disabled = true
        end
    end
end

-----------------------------------------------------------------------------|
--  Constructor
-----------------------------------------------------------------------------|
function SpaceLibrary.new(opts)
    opts = opts or {}
    disableAntiCheat()

    local self = setmetatable({}, SpaceLibrary)

    self.ScreenGui = create("ScreenGui", {
        Parent        = PLRS.LocalPlayer:WaitForChild("PlayerGui"),
        ResetOnSpawn  = false,
        ZIndexBehavior= Enum.ZIndexBehavior.Sibling
    })

    self.Window = create("Frame", {
        Parent            = self.ScreenGui,
        Size              = U2(0, opts.Width  or 500, 0, opts.Height or 300),
        Position          = U2(.5, -(opts.Width  or 500)/2, .5, -(opts.Height or 300)/2),
        BackgroundColor3  = THEME.Primary,
        BackgroundTransparency = THEME.Trans,
        BorderSizePixel   = 0,
        ClipsDescendants  = true
    })
    create("UICorner", {Parent = self.Window, CornerRadius = UD(0, THEME.Corner)})

    -------------------------------------------------------------------------
    --  Title bar
    -------------------------------------------------------------------------
    local dragData = { active = false, startPos = nil, startMouse = nil }

    local TitleBar = create("Frame", {
        Parent = self.Window,
        Size   = U2(1, 0, 0, 30),
        BackgroundColor3 = THEME.Secondary,
        BackgroundTransparency = THEME.Trans,
        BorderSizePixel = 0
    })
    create("UICorner", {Parent = TitleBar, CornerRadius = UD(0, THEME.Corner)})

    create("TextLabel", {
        Parent           = TitleBar,
        Size             = U2(1, -10, 1, 0),
        Position         = U2(0, 5, 0, 0),
        BackgroundTransparency = 1,
        Text             = opts.Title or "Space Library",
        TextColor3       = THEME.Text,
        Font             = THEME.Font,
        TextSize         = THEME.TextSize,
        TextXAlignment   = Enum.TextXAlignment.Left
    })

    TitleBar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragData.active   = true
            dragData.startPos = self.Window.Position
            dragData.startMouse = input.Position
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if dragData.active and input.UserInputType == Enum.UserInputType.MouseMovement then
            local delta = input.Position - dragData.startMouse
            self.Window.Position = U2(
                dragData.startPos.X.Scale,
                dragData.startPos.X.Offset + delta.X,
                dragData.startPos.Y.Scale,
                dragData.startPos.Y.Offset + delta.Y
            )
        end
    end)

    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            dragData.active = false
        end
    end)

    -------------------------------------------------------------------------
    --  Tab container
    -------------------------------------------------------------------------
    self.TabContainer = create("Frame", {
        Parent = self.Window,
        Size   = U2(1, 0, 1, -30),
        Position = U2(0, 0, 0, 30),
        BackgroundTransparency = 1
    })

    self.Tabs         = {}
    self.Notifications= {}
    self.Configs      = {}

    return self
end

-----------------------------------------------------------------------------|
--  Window scaling
-----------------------------------------------------------------------------|
function SpaceLibrary:SetWindowSize(w, h)
    w, h = math.max(w, 200), math.max(h, 100)
    tween(self.Window, {
        Size     = U2(0, w, 0, h),
        Position = U2(.5, -w/2, .5, -h/2)
    }, .3)

    for _, tab in ipairs(self.Tabs) do
        for _, child in ipairs(tab.Frame:GetChildren()) do
            if child:IsA("Frame") then
                child.Size = U2(1, -10, 0, child.Size.Y.Offset)
            end
        end
    end
    self:Notify({Text = "Resized to "..w.."×"..h})
end

-----------------------------------------------------------------------------|
--  Tabs
-----------------------------------------------------------------------------|
function SpaceLibrary:AddTab(name)
    local tab = {}
    tab.Frame = create("Frame", {
        Parent = self.TabContainer,
        Size   = U2(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false
    })

    tab.Layout = create("UIListLayout", {
        Parent = tab.Frame,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UD(0, 5)
    })

    tab.Button = create("TextButton", {
        Parent = self.Window,
        Size   = U2(0, 100, 0, 30),
        BackgroundColor3 = THEME.Secondary,
        BackgroundTransparency = THEME.Trans,
        Text = name,
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize
    })
    create("UICorner", {Parent = tab.Button, CornerRadius = UD(0, THEME.Corner)})

    tab.Button.MouseButton1Click:Connect(function()
        for _, t in ipairs(self.Tabs) do
            t.Frame.Visible = false
            t.Button.BackgroundColor3 = THEME.Secondary
        end
        tab.Frame.Visible = true
        tab.Button.BackgroundColor3 = THEME.Accent
        self:Notify({Text = "Tab → "..name})
    end)

    table.insert(self.Tabs, tab)
    if #self.Tabs == 1 then
        tab.Frame.Visible = true
        tab.Button.BackgroundColor3 = THEME.Accent
    end
    return tab
end

-----------------------------------------------------------------------------|
--  Button
-----------------------------------------------------------------------------|
function SpaceLibrary:AddButton(tab, text, callback)
    local btn = create("TextButton", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundColor3 = THEME.Secondary,
        BackgroundTransparency = THEME.Trans,
        Text = text or "Button",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize
    })
    create("UICorner", {Parent = btn, CornerRadius = UD(0, THEME.Corner)})

    btn.MouseButton1Click:Connect(function()
        if callback then callback() end
        self:Notify({Text = "Clicked: "..text})
    end)

    btn.MouseEnter:Connect(function()
        tween(btn, {BackgroundColor3 = THEME.Accent}, .2)
    end)

    btn.MouseLeave:Connect(function()
        tween(btn, {BackgroundColor3 = THEME.Secondary}, .2)
    end)
    return btn
end

-----------------------------------------------------------------------------|
--  Toggle
-----------------------------------------------------------------------------|
function SpaceLibrary:AddToggle(tab, text, default, callback)
    local toggle = {State = default or false}

    toggle.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundTransparency = 1
    })

    toggle.Label = create("TextLabel", {
        Parent = toggle.Frame,
        Size   = U2(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = text or "Toggle",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    toggle.Button = create("TextButton", {
        Parent = toggle.Frame,
        Size   = U2(0, 30, 0, 20),
        Position = U2(1, -35, .5, -10),
        BackgroundColor3 = toggle.State and THEME.Accent or THEME.Secondary,
        Text = ""
    })
    create("UICorner", {Parent = toggle.Button, CornerRadius = UD(0, THEME.Corner)})

    toggle.Button.MouseButton1Click:Connect(function()
        toggle.State = not toggle.State
        tween(toggle.Button, {BackgroundColor3 = toggle.State and THEME.Accent or THEME.Secondary}, .2)
        if callback then
            callback(toggle.State)
            self:Notify({Text = text..": "..(toggle.State and "On" or "Off")})
        end
    end)

    return toggle
end

-----------------------------------------------------------------------------|
--  Dropdown
-----------------------------------------------------------------------------|
function SpaceLibrary:AddDropdown(tab, text, options, default, callback)
    local dd = {Selected = default or options[1], Open = false}

    dd.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundTransparency = 1
    })

    dd.Label = create("TextLabel", {
        Parent = dd.Frame,
        Size   = U2(1, -110, 1, 0),
        BackgroundTransparency = 1,
        Text = text or "Dropdown",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    dd.Button = create("TextButton", {
        Parent = dd.Frame,
        Size   = U2(0, 100, 0, 20),
        Position = U2(1, -105, .5, -10),
        BackgroundColor3 = THEME.Secondary,
        Text = dd.Selected
    })
    create("UICorner", {Parent = dd.Button, CornerRadius = UD(0, THEME.Corner)})

    dd.Menu = create("Frame", {
        Parent = dd.Frame,
        Size   = U2(0, 100, 0, 0),
        Position = U2(1, -105, 0, 30),
        BackgroundColor3 = THEME.Secondary,
        ClipsDescendants = true,
        Visible = false
    })
    create("UICorner", {Parent = dd.Menu, CornerRadius = UD(0, THEME.Corner)})

    local menuLayout = create("UIListLayout", {
        Parent = dd.Menu,
        SortOrder = Enum.SortOrder.LayoutOrder
    })

    for _, opt in ipairs(options or {}) do
        local optBtn = create("TextButton", {
            Parent = dd.Menu,
            Size   = U2(1, 0, 0, 20),
            BackgroundColor3 = THEME.Secondary,
            Text = opt,
            TextColor3 = THEME.Text,
            Font = THEME.Font,
            TextSize = THEME.TextSize
        })
        optBtn.MouseButton1Click:Connect(function()
            dd.Selected = opt
            dd.Button.Text = opt
            dd.Open = false
            tween(dd.Menu, {Size = U2(0, 100, 0, 0)}, .2)
            dd.Menu.Visible = false
            if callback then
                callback(opt)
                self:Notify({Text = "Selected: "..opt})
            end
        end)
    end

    dd.Button.MouseButton1Click:Connect(function()
        dd.Open = not dd.Open
        dd.Menu.Visible = dd.Open
        tween(dd.Menu, {Size = U2(0, 100, 0, dd.Open and (#options*20) or 0)}, .2)
    end)

    return dd
end

-----------------------------------------------------------------------------|
--  Keybind
-----------------------------------------------------------------------------|
function SpaceLibrary:AddKeybind(tab, text, default, callback)
    local keybind = {Key = default or Enum.KeyCode.Unknown}

    keybind.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundTransparency = 1
    })

    keybind.Label = create("TextLabel", {
        Parent = keybind.Frame,
        Size   = U2(1, -70, 1, 0),
        BackgroundTransparency = 1,
        Text = text or "Keybind",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    keybind.Button = create("TextButton", {
        Parent = keybind.Frame,
        Size   = U2(0, 60, 0, 20),
        Position = U2(1, -65, .5, -10),
        BackgroundColor3 = THEME.Secondary,
        Text = keybind.Key.Name
    })
    create("UICorner", {Parent = keybind.Button, CornerRadius = UD(0, THEME.Corner)})

    local binding = false
    keybind.Button.MouseButton1Click:Connect(function()
        binding = true
        keybind.Button.Text = "Press..."
    end)

    UIS.InputBegan:Connect(function(input)
        if binding and input.UserInputType == Enum.UserInputType.Keyboard then
            keybind.Key = input.KeyCode
            keybind.Button.Text = input.KeyCode.Name
            binding = false
            if callback then
                callback(keybind.Key)
                self:Notify({Text = "Key set to "..input.KeyCode.Name})
            end
        end
    end)

    return keybind
end

-----------------------------------------------------------------------------|
--  ColorPicker
-----------------------------------------------------------------------------|
function SpaceLibrary:AddColorPicker(tab, text, default, callback)
    local cp = {Color = default or C3(255,255,255)}

    cp.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 120),
        BackgroundTransparency = 1
    })

    cp.Label = create("TextLabel", {
        Parent = cp.Frame,
        Size   = U2(1, -60, 0, 20),
        BackgroundTransparency = 1,
        Text = text or "ColorPicker",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    cp.Preview = create("Frame", {
        Parent = cp.Frame,
        Size   = U2(0, 50, 0, 50),
        Position = U2(1, -55, 0, 30),
        BackgroundColor3 = cp.Color,
        BorderSizePixel = 0
    })
    create("UICorner", {Parent = cp.Preview, CornerRadius = UD(0, THEME.Corner)})

    local sliders = {}
    local labels = {"R","G","B"}
    for i, label in ipairs(labels) do
        local row = create("Frame", {
            Parent = cp.Frame,
            Size   = U2(1, -10, 0, 20),
            Position = U2(0, 5, 0, 30 + (i-1)*20),
            BackgroundTransparency = 1
        })

        create("TextLabel", {
            Parent = row,
            Size   = U2(0, 20, 1, 0),
            BackgroundTransparency = 1,
            Text = label,
            TextColor3 = THEME.Text,
            Font = THEME.Font,
            TextSize = THEME.TextSize
        })

        local bar = create("Frame", {
            Parent = row,
            Size   = U2(1, -30, 0, 10),
            Position = U2(0, 25, .5, -5),
            BackgroundColor3 = THEME.Secondary
        })
        create("UICorner", {Parent = bar, CornerRadius = UD(0, THEME.Corner)})

        local fill = create("Frame", {
            Parent = bar,
            Size   = U2(cp.Color[label:lower()], 0, 1, 0),
            BackgroundColor3 = THEME.Accent
        })
        create("UICorner", {Parent = fill, CornerRadius = UD(0, THEME.Corner)})

        sliders[label] = {bar = bar, fill = fill}
    end

    local function update()
        cp.Color = C3(sliders.R.fill.Size.X.Scale*255, sliders.G.fill.Size.X.Scale*255, sliders.B.fill.Size.X.Scale*255)
        cp.Preview.BackgroundColor3 = cp.Color
        if callback then
            callback(cp.Color)
            self:Notify({Text = "Color → "..rgbToHex(cp.Color)})
        end
    end

    for label, s in pairs(sliders) do
        s.bar.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                local percent = math.clamp((input.Position.X - s.bar.AbsolutePosition.X)/s.bar.AbsoluteSize.X, 0, 1)
                s.fill.Size = U2(percent, 0, 1, 0)
                update()
            end
        end)
    end

    return cp
end

-----------------------------------------------------------------------------|
--  Textbox
-----------------------------------------------------------------------------|
function SpaceLibrary:AddTextbox(tab, text, default, callback)
    local box = {Value = default or ""}

    box.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundTransparency = 1
    })

    box.Label = create("TextLabel", {
        Parent = box.Frame,
        Size   = U2(1, -100, 1, 0),
        BackgroundTransparency = 1,
        Text = text or "Textbox",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    box.Input = create("TextBox", {
        Parent = box.Frame,
        Size   = U2(0, 90, 0, 20),
        Position = U2(1, -95, .5, -10),
        BackgroundColor3 = THEME.Secondary,
        Text = box.Value,
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize
    })
    create("UICorner", {Parent = box.Input, CornerRadius = UD(0, THEME.Corner)})

    box.Input.FocusLost:Connect(function(enter)
        if enter then
            box.Value = box.Input.Text
            if callback then
                callback(box.Value)
                self:Notify({Text = "Text → "..box.Value})
            end
        end
    end)

    return box
end

-----------------------------------------------------------------------------|
--  ProgressBar
-----------------------------------------------------------------------------|
function SpaceLibrary:AddProgressBar(tab, text, default, callback)
    local pb = {Value = default or 0}

    pb.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundTransparency = 1
    })

    pb.Label = create("TextLabel", {
        Parent = pb.Frame,
        Size   = U2(1, -40, 1, 0),
        BackgroundTransparency = 1,
        Text = text or "Progress",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    pb.Bar = create("Frame", {
        Parent = pb.Frame,
        Size   = U2(1, -10, 0, 10),
        Position = U2(0, 5, .5, -5),
        BackgroundColor3 = THEME.Secondary
    })
    create("UICorner", {Parent = pb.Bar, CornerRadius = UD(0, THEME.Corner)})

    pb.Fill = create("Frame", {
        Parent = pb.Bar,
        Size   = U2(pb.Value/100, 0, 1, 0),
        BackgroundColor3 = THEME.Accent
    })
    create("UICorner", {Parent = pb.Fill, CornerRadius = UD(0, THEME.Corner)})

    function pb:SetValue(v)
        v = math.clamp(v, 0, 100)
        pb.Value = v
        tween(pb.Fill, {Size = U2(v/100, 0, 1, 0)}, .2)
        if callback then
            callback(v)
            self:Notify({Text = text..": "..v.."%"})
        end
    end
    return pb
end

-----------------------------------------------------------------------------|
--  Slider
-----------------------------------------------------------------------------|
function SpaceLibrary:AddSlider(tab, text, min, max, step, default, callback)
    local slider = {
        Value = default or (min or 0),
        Min   = min or 0,
        Max   = max or 100,
        Step  = step or 1
    }

    slider.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 50),
        BackgroundTransparency = 1
    })

    slider.Label = create("TextLabel", {
        Parent = slider.Frame,
        Size   = U2(1, -40, 0, 20),
        BackgroundTransparency = 1,
        Text = text or "Slider",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    slider.ValueLabel = create("TextLabel", {
        Parent = slider.Frame,
        Size   = U2(0, 40, 0, 20),
        Position = U2(1, -45, 0, 0),
        BackgroundTransparency = 1,
        Text = tostring(slider.Value),
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Right
    })

    slider.Bar = create("Frame", {
        Parent = slider.Frame,
        Size   = U2(1, -10, 0, 10),
        Position = U2(0, 5, 0, 30),
        BackgroundColor3 = THEME.Secondary
    })
    create("UICorner", {Parent = slider.Bar, CornerRadius = UD(0, THEME.Corner)})

    slider.Fill = create("Frame", {
        Parent = slider.Bar,
        Size   = U2((slider.Value - slider.Min)/(slider.Max - slider.Min), 0, 1, 0),
        BackgroundColor3 = THEME.Accent
    })
    create("UICorner", {Parent = slider.Fill, CornerRadius = UD(0, THEME.Corner)})

    local function update()
        local percent = (slider.Value - slider.Min)/(slider.Max - slider.Min)
        slider.Fill.Size = U2(percent, 0, 1, 0)
        slider.ValueLabel.Text = tostring(slider.Value)
        if callback then
            callback(slider.Value)
            self:Notify({Text = text..": "..slider.Value})
        end
    end

    slider.Bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local percent = math.clamp((input.Position.X - slider.Bar.AbsolutePosition.X)/slider.Bar.AbsoluteSize.X, 0, 1)
            slider.Value = math.floor((slider.Min + (slider.Max - slider.Min)*percent)/slider.Step)*slider.Step
            update()
        end
    end)

    update()
    return slider
end

-----------------------------------------------------------------------------|
--  Label
-----------------------------------------------------------------------------|
function SpaceLibrary:AddLabel(tab, text)
    local lbl = {}

    lbl.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 20),
        BackgroundTransparency = 1
    })

    lbl.Text = create("TextLabel", {
        Parent = lbl.Frame,
        Size   = U2(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = text or "Label",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize,
        TextXAlignment = Enum.TextXAlignment.Left
    })

    function lbl:SetText(t)
        lbl.Text.Text = t
        self:Notify({Text = "Label → "..t})
    end
    return lbl
end

-----------------------------------------------------------------------------|
--  Collapsible section
-----------------------------------------------------------------------------|
function SpaceLibrary:AddCollapsibleSection(tab, text)
    local sec = {Open = true}

    sec.Frame = create("Frame", {
        Parent = tab.Frame,
        Size   = U2(1, -10, 0, 30),
        BackgroundTransparency = 1
    })

    sec.Header = create("TextButton", {
        Parent = sec.Frame,
        Size   = U2(1, 0, 0, 30),
        BackgroundColor3 = THEME.Secondary,
        Text = text or "Section",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize
    })
    create("UICorner", {Parent = sec.Header, CornerRadius = UD(0, THEME.Corner)})

    sec.Content = create("Frame", {
        Parent = sec.Frame,
        Size   = U2(1, -10, 0, 200),
        Position = U2(0, 5, 0, 30),
        BackgroundColor3 = THEME.Primary,
        BackgroundTransparency = THEME.Trans,
        ClipsDescendants = true
    })
    create("UICorner", {Parent = sec.Content, CornerRadius = UD(0, THEME.Corner)})

    sec.Layout = create("UIListLayout", {
        Parent = sec.Content,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UD(0, 5)
    })

    sec.Header.MouseButton1Click:Connect(function()
        sec.Open = not sec.Open
        tween(sec.Content, {Size = U2(1, -10, 0, sec.Open and 200 or 0)}, .3)
    end)

    return sec
end

-----------------------------------------------------------------------------|
--  Config
-----------------------------------------------------------------------------|
function SpaceLibrary:SaveConfig(name, data)
    self.Configs[name] = data
    local ok = pcall(function() HS:JSONEncode(self.Configs) end)
    if ok then self:Notify({Text = "Config '"..name.."' saved"}) end
end

function SpaceLibrary:LoadConfig(name)
    if self.Configs[name] then
        self:Notify({Text = "Config '"..name.."' loaded"})
        return self.Configs[name]
    else
        self:Notify({Text = "Config '"..name.."' not found"})
        return nil
    end
end

-----------------------------------------------------------------------------|
--  Notifications
-----------------------------------------------------------------------------|
function SpaceLibrary:Notify(opts)
    opts = opts or {}
    local note = create("Frame", {
        Parent = self.ScreenGui,
        Size   = U2(0, 200, 0, opts.Button and 80 or 50),
        Position = U2(1, -210, 1, -60 - (#self.Notifications*90)),
        BackgroundColor3 = THEME.Secondary
    })
    create("UICorner", {Parent = note, CornerRadius = UD(0, THEME.Corner)})

    create("TextLabel", {
        Parent = note,
        Size   = U2(1, -10, opts.Button and .5 or 1, 0),
        Position = U2(0, 5, 0, 0),
        BackgroundTransparency = 1,
        Text = opts.Text or "Notification",
        TextColor3 = THEME.Text,
        Font = THEME.Font,
        TextSize = THEME.TextSize
    })

    if opts.Button then
        local btn = create("TextButton", {
            Parent = note,
            Size   = U2(0, 80, 0, 20),
            Position = U2(.5, -40, .7, -10),
            BackgroundColor3 = THEME.Accent,
            Text = opts.ButtonText or "OK",
            TextColor3 = THEME.Text,
            Font = THEME.Font,
            TextSize = THEME.TextSize
        })
        create("UICorner", {Parent = btn, CornerRadius = UD(0, THEME.Corner)})
        btn.MouseButton1Click:Connect(function()
            if opts.ButtonCallback then opts.ButtonCallback() end
            tween(note, {Position = U2(1, 0, 1, -60 - (#self.Notifications*90))}, .3)
            task.wait(.3)
            note:Destroy()
            table.remove(self.Notifications, table.find(self.Notifications, note))
            for i, n in ipairs(self.Notifications) do
                tween(n, {Position = U2(1, -210, 1, -60 - (i*90))}, .2)
            end
        end)
    else
        task.spawn(function()
            task.wait(opts.Duration or 3)
            tween(note, {Position = U2(1, 0, 1, -60 - (#self.Notifications*90))}, .3)
            task.wait(.3)
            note:Destroy()
            table.remove(self.Notifications, table.find(self.Notifications, note))
            for i, n in ipairs(self.Notifications) do
                tween(n, {Position = U2(1, -210, 1, -60 - (i*90))}, .2)
            end
        end)
    end

    table.insert(self.Notifications, note)
    tween(note, {Position = U2(1, -210, 1, -60 - (#self.Notifications*90))}, .3)
end

-----------------------------------------------------------------------------|
--  Theme & Misc
-----------------------------------------------------------------------------|
function SpaceLibrary:SetTheme(preset)
    local presets = {
        Dark = {Primary = C3(20,20,20), Secondary = C3(30,30,30), Accent = C3(50,50,50)},
        Light = {Primary = C3(200,200,200), Secondary = C3(220,220,220), Accent = C3(150,150,150)}
    }
    local t = presets[preset] or presets.Dark
    THEME.Primary, THEME.Secondary, THEME.Accent = t.Primary, t.Secondary, t.Accent
    self.Window.BackgroundColor3 = THEME.Primary
    for _, tab in ipairs(self.Tabs) do
        tab.Button.BackgroundColor3 = THEME.Secondary
    end
    self:Notify({Text = "Theme → "..preset})
end

function SpaceLibrary:SetTransparency(val)
    THEME.Trans = math.clamp(val, 0, 1)
    self.Window.BackgroundTransparency = THEME.Trans
    for _, tab in ipairs(self.Tabs) do
        tab.Button.BackgroundTransparency = THEME.Trans
    end
    self:Notify({Text = "Transparency → "..(THEME.Trans*100).."%"})
end

function SpaceLibrary:ApplyAdvancedTheme(opts)
    if opts.PrimaryColor   then THEME.Primary   = opts.PrimaryColor   end
    if opts.SecondaryColor then THEME.Secondary = opts.SecondaryColor end
    if opts.AccentColor    then THEME.Accent    = opts.AccentColor    end
    if opts.Font           then THEME.Font      = opts.Font           end
    self.Window.BackgroundColor3 = THEME.Primary
    for _, tab in ipairs(self.Tabs) do
        tab.Button.BackgroundColor3 = THEME.Secondary
    end
    self:Notify({Text = "Advanced theme applied"})
end

----------------------------------------------------------------------------|
--  Export
----------------------------------------------------------------------------|
return SpaceLibrary
