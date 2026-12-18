local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

local GUI_NAME = "RED_Hub_Premium"
local LOGO_ID = "rbxassetid://74022165722855"

local oldGui = PlayerGui:FindFirstChild(GUI_NAME)
if oldGui then
    oldGui:Destroy()
end

local Theme = {
    Background = Color3.fromRGB(12, 9, 13),
    Surface = Color3.fromRGB(22, 15, 21),
    Surface2 = Color3.fromRGB(31, 19, 28),
    Surface3 = Color3.fromRGB(43, 22, 32),
    Red = Color3.fromRGB(224, 35, 75),
    DeepRed = Color3.fromRGB(130, 16, 45),
    Pink = Color3.fromRGB(255, 105, 145),
    Gold = Color3.fromRGB(244, 194, 92),
    White = Color3.fromRGB(250, 241, 245),
    Muted = Color3.fromRGB(166, 143, 153),
    Green = Color3.fromRGB(112, 224, 160),
}

local function create(className, properties, parent)
    local object = Instance.new(className)
    for property, value in pairs(properties or {}) do
        object[property] = value
    end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius or 12) }, parent)
end

local function outline(parent, color, thickness, transparency)
    return create("UIStroke", {
        Color = color or Theme.Red,
        Thickness = thickness or 1,
        Transparency = transparency or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, parent)
end

local function gradient(parent, colorA, colorB, rotation)
    return create("UIGradient", {
        Color = ColorSequence.new(colorA, colorB),
        Rotation = rotation or 0,
    }, parent)
end

local function label(parent, text, size, position, font, color)
    return create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text or "",
        TextColor3 = color or Theme.White,
        TextSize = size or 14,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Position = position or UDim2.new(),
        Size = UDim2.new(1, 0, 0, 22),
        TextWrapped = false,
    }, parent)
end

local function button(parent, text, size, position, background)
    local control = create("TextButton", {
        AutoButtonColor = false,
        Text = text or "",
        TextColor3 = Theme.White,
        TextSize = 12,
        Font = Enum.Font.GothamSemibold,
        BackgroundColor3 = background or Theme.Surface2,
        BorderSizePixel = 0,
        Size = size,
        Position = position,
    }, parent)
    corner(control, 10)
    return control
end

local function tween(object, duration, properties, style)
    local animation = TweenService:Create(
        object,
        TweenInfo.new(duration, style or Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        properties
    )
    animation:Play()
    return animation
end

local Screen = create("ScreenGui", {
    Name = GUI_NAME,
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 90,
}, PlayerGui)

local Main = create("Frame", {
    Name = "MainWindow",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.new(0.5, 0, 0.5, 0),
    Size = UDim2.new(0.92, 0, 0.62, 0),
    BackgroundColor3 = Theme.Background,
    BorderSizePixel = 0,
    ClipsDescendants = true,
}, Screen)
corner(Main, 18)
local MainConstraint = create("UISizeConstraint", {
    MinSize = Vector2.new(290, 340),
    MaxSize = Vector2.new(780, 480),
}, Main)
local MainStroke = outline(Main, Theme.Red, 1.5, 0.12)
gradient(Main, Color3.fromRGB(20, 10, 17), Color3.fromRGB(9, 9, 13), 35)

local TopBar = create("Frame", {
    Name = "TopBar",
    Size = UDim2.new(1, 0, 0, 62),
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
}, Main)
corner(TopBar, 18)
create("Frame", {
    BackgroundColor3 = Theme.Surface,
    BorderSizePixel = 0,
    Position = UDim2.new(0, 0, 1, -16),
    Size = UDim2.new(1, 0, 0, 16),
}, TopBar)

local BrandMark = create("Frame", {
    Position = UDim2.new(0, 17, 0.5, -18),
    Size = UDim2.fromOffset(36, 36),
    BackgroundColor3 = Theme.DeepRed,
    BorderSizePixel = 0,
}, TopBar)
corner(BrandMark, 11)
outline(BrandMark, Theme.Pink, 1, 0.25)
gradient(BrandMark, Theme.Red, Theme.DeepRed, 45)
local BrandLetter = label(BrandMark, "R", 22, UDim2.new(), Enum.Font.GothamBlack, Theme.White)
BrandLetter.TextXAlignment = Enum.TextXAlignment.Center
BrandLetter.Size = UDim2.fromScale(1, 1)

local BrandTitle = label(TopBar, "RED Hub", 19, UDim2.new(0, 63, 0, 9), Enum.Font.GothamBold, Theme.White)
BrandTitle.Size = UDim2.new(0, 150, 0, 24)
local BrandSub = label(TopBar, "GIAO DIỆN ĐIỀU KHIỂN CAO CẤP", 8, UDim2.new(0, 64, 0, 34), Enum.Font.GothamSemibold, Theme.Muted)
BrandSub.Size = UDim2.new(0, 180, 0, 13)
BrandSub.TextTransparency = 0.1

local StatusChip = create("Frame", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -99, 0.5, 0),
    Size = UDim2.fromOffset(91, 25),
    BackgroundColor3 = Color3.fromRGB(20, 42, 31),
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
}, TopBar)
corner(StatusChip, 20)
local StatusDot = create("Frame", {
    Position = UDim2.new(0, 9, 0.5, -3),
    Size = UDim2.fromOffset(6, 6),
    BackgroundColor3 = Theme.Green,
    BorderSizePixel = 0,
}, StatusChip)
corner(StatusDot, 6)
local StatusText = label(StatusChip, "SẴN SÀNG", 9, UDim2.new(0, 21, 0, 0), Enum.Font.GothamBold, Theme.Green)
StatusText.Size = UDim2.new(1, -24, 1, 0)

local MinimizeButton = button(TopBar, "—", UDim2.fromOffset(29, 29), UDim2.new(1, -67, 0.5, -14), Theme.Surface3)
MinimizeButton.TextSize = 16
MinimizeButton.TextColor3 = Theme.Gold
local CloseButton = button(TopBar, "×", UDim2.fromOffset(29, 29), UDim2.new(1, -33, 0.5, -14), Color3.fromRGB(75, 21, 37))
CloseButton.TextSize = 20
CloseButton.TextColor3 = Theme.Pink

local DragArea = create("Frame", {
    Name = "DragArea",
    BackgroundTransparency = 1,
    Position = UDim2.new(0, 0, 0, 0),
    Size = UDim2.new(0.68, 0, 1, 0),
    Active = true,
    ZIndex = 1,
}, TopBar)

local Navigation = create("Frame", {
    Name = "Navigation",
    Position = UDim2.new(0, 15, 0, 70),
    Size = UDim2.new(1, -30, 0, 39),
    BackgroundColor3 = Color3.fromRGB(18, 13, 18),
    BorderSizePixel = 0,
}, Main)
corner(Navigation, 11)
outline(Navigation, Color3.fromRGB(84, 39, 54), 1, 0.55)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, Navigation)
create("UIPadding", {
    PaddingLeft = UDim.new(0, 5),
    PaddingRight = UDim.new(0, 5),
}, Navigation)

local Content = create("Frame", {
    Name = "Content",
    Position = UDim2.new(0, 16, 0, 120),
    Size = UDim2.new(1, -32, 1, -135),
    BackgroundTransparency = 1,
    ClipsDescendants = true,
}, Main)

local Pages = {}
local TabButtons = {}
local ActivePage = "HOME"
local AnimationsEnabled = true
local GlowEnabled = true
local StatusEnabled = true

local function createPage(name)
    local page = create("Frame", {
        Name = name .. "Page",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
    }, Content)
    Pages[name] = page
    return page
end

local function makeCard(parent, position, size, accent)
    local card = create("Frame", {
        Position = position,
        Size = size,
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
    }, parent)
    corner(card, 13)
    outline(card, accent or Color3.fromRGB(91, 42, 57), 1, 0.58)
    return card
end

local function statCard(parent, x, title, initialValue, accent)
    local card = makeCard(parent, UDim2.new(x, 0, 0, 0), UDim2.new(1 / 3, -7, 1, 0), accent)
    local top = create("Frame", {
        Position = UDim2.new(0, 12, 0, 12),
        Size = UDim2.fromOffset(23, 3),
        BackgroundColor3 = accent or Theme.Red,
        BorderSizePixel = 0,
    }, card)
    corner(top, 4)
    local titleLabel = label(card, title, 9, UDim2.new(0, 12, 0, 23), Enum.Font.GothamSemibold, Theme.Muted)
    titleLabel.Size = UDim2.new(1, -20, 0, 15)
    local valueLabel = label(card, initialValue, 18, UDim2.new(0, 12, 0, 39), Enum.Font.GothamBold, Theme.White)
    valueLabel.Size = UDim2.new(1, -20, 0, 25)
    return valueLabel
end

local function makeToggle(parent, titleText, descriptionText, initialState, callback)
    local row = create("Frame", {
        Size = UDim2.new(1, 0, 0, 65),
        BackgroundColor3 = Theme.Surface,
        BorderSizePixel = 0,
    }, parent)
    corner(row, 12)
    outline(row, Color3.fromRGB(89, 43, 58), 1, 0.62)

    local title = label(row, titleText, 12, UDim2.new(0, 14, 0, 10), Enum.Font.GothamSemibold, Theme.White)
    title.Size = UDim2.new(1, -100, 0, 19)
    local description = label(row, descriptionText, 9, UDim2.new(0, 14, 0, 32), Enum.Font.Gotham, Theme.Muted)
    description.Size = UDim2.new(1, -105, 0, 16)

    local state = initialState
    local toggle = button(row, state and "ON" or "OFF", UDim2.fromOffset(55, 27), UDim2.new(1, -69, 0.5, -13), state and Theme.DeepRed or Theme.Surface3)
    toggle.TextSize = 10
    local toggleStroke = outline(toggle, state and Theme.Pink or Color3.fromRGB(91, 73, 82), 1, 0.25)

    local function setState(value)
        state = value
        toggle.Text = state and "ON" or "OFF"
        tween(toggle, 0.18, { BackgroundColor3 = state and Theme.DeepRed or Theme.Surface3 })
        toggleStroke.Color = state and Theme.Pink or Color3.fromRGB(91, 73, 82)
        if callback then
            callback(state)
        end
    end

    toggle.Activated:Connect(function()
        setState(not state)
    end)
    return setState
end

local HomePage = createPage("HOME")
local Hero = makeCard(HomePage, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 108), Theme.Red)
Hero.BackgroundColor3 = Color3.fromRGB(41, 13, 27)
gradient(Hero, Color3.fromRGB(91, 17, 43), Color3.fromRGB(24, 13, 20), 0)
local HeroAccent = create("Frame", {
    Position = UDim2.new(1, -5, 0, 12),
    Size = UDim2.new(0, 3, 1, -24),
    BackgroundColor3 = Theme.Gold,
    BorderSizePixel = 0,
}, Hero)
corner(HeroAccent, 4)
local HeroEyebrow = label(Hero, "XIN CHÀO", 9, UDim2.new(0, 17, 0, 14), Enum.Font.GothamBold, Theme.Gold)
HeroEyebrow.Size = UDim2.new(0.8, 0, 0, 15)
local HeroTitle = label(Hero, "Trải nghiệm RED Hub", 20, UDim2.new(0, 16, 0, 33), Enum.Font.GothamBold, Theme.White)
HeroTitle.Size = UDim2.new(0.9, 0, 0, 29)
local HeroDescription = label(Hero, "Giao diện điều khiển tinh gọn, mượt mà cho trải nghiệm của bạn.", 9, UDim2.new(0, 17, 0, 68), Enum.Font.Gotham, Color3.fromRGB(224, 190, 202))
HeroDescription.Size = UDim2.new(0.92, 0, 0, 17)

local StatsRow = create("Frame", {
    Position = UDim2.new(0, 0, 0, 120),
    Size = UDim2.new(1, 0, 0, 78),
    BackgroundTransparency = 1,
}, HomePage)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 10),
}, StatsRow)
local FPSValue = statCard(StatsRow, 0, "FPS HIỆN TẠI", "--", Theme.Pink)
local PlayerCountValue = statCard(StatsRow, 1 / 3, "NGƯỜI CHƠI", tostring(#Players:GetPlayers()), Theme.Gold)
local MemoryValue = statCard(StatsRow, 2 / 3, "BỘ NHỚ", "-- MB", Theme.Red)

local HomeFooter = makeCard(HomePage, UDim2.new(0, 0, 0, 212), UDim2.new(1, 0, 0, 65), Color3.fromRGB(105, 54, 69))
local FooterIcon = label(HomeFooter, "✦", 20, UDim2.new(0, 14, 0, 13), Enum.Font.GothamBold, Theme.Gold)
FooterIcon.Size = UDim2.fromOffset(25, 28)
local FooterTitle = label(HomeFooter, "THIẾT KẾ THEO PHONG CÁCH CAO CẤP", 10, UDim2.new(0, 46, 0, 10), Enum.Font.GothamBold, Theme.White)
FooterTitle.Size = UDim2.new(1, -58, 0, 18)
local FooterDesc = label(HomeFooter, "Bố cục gọn  •  Chuyển động mượt  •  Hỗ trợ di động", 9, UDim2.new(0, 46, 0, 31), Enum.Font.Gotham, Theme.Muted)
FooterDesc.Size = UDim2.new(1, -58, 0, 17)

local PlayerPage = createPage("PLAYER")
local ProfileCard = makeCard(PlayerPage, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 91), Theme.Pink)
local Avatar = create("ImageLabel", {
    Position = UDim2.new(0, 14, 0.5, -29),
    Size = UDim2.fromOffset(58, 58),
    BackgroundColor3 = Theme.Surface3,
    BorderSizePixel = 0,
    Image = "",
}, ProfileCard)
corner(Avatar, 15)
outline(Avatar, Theme.Pink, 1.2, 0.25)
local ProfileName = label(ProfileCard, Player.DisplayName, 15, UDim2.new(0, 84, 0, 23), Enum.Font.GothamBold, Theme.White)
ProfileName.Size = UDim2.new(1, -99, 0, 22)
local ProfileUser = label(ProfileCard, "@" .. Player.Name, 10, UDim2.new(0, 85, 0, 49), Enum.Font.Gotham, Theme.Muted)
ProfileUser.Size = UDim2.new(1, -100, 0, 17)

local PlayerStatsRow = create("Frame", {
    Position = UDim2.new(0, 0, 0, 103),
    Size = UDim2.new(1, 0, 0, 78),
    BackgroundTransparency = 1,
}, PlayerPage)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 10),
}, PlayerStatsRow)
local HealthValue = statCard(PlayerStatsRow, 0, "SỨC KHỎE", "--", Theme.Green)
local SpeedValue = statCard(PlayerStatsRow, 1 / 3, "TỐC ĐỘ", "--", Theme.Pink)
local AgeValue = statCard(PlayerStatsRow, 2 / 3, "TUỔI TÀI KHOẢN", tostring(Player.AccountAge) .. "d", Theme.Gold)

local PlayerInfoCard = makeCard(PlayerPage, UDim2.new(0, 0, 0, 194), UDim2.new(1, 0, 0, 83), Color3.fromRGB(105, 54, 69))
local PlayerInfoTitle = label(PlayerInfoCard, "THÔNG TIN NGƯỜI CHƠI", 10, UDim2.new(0, 14, 0, 10), Enum.Font.GothamBold, Theme.Gold)
PlayerInfoTitle.Size = UDim2.new(1, -28, 0, 18)
local UserIdText = label(PlayerInfoCard, "User ID   •   " .. tostring(Player.UserId), 10, UDim2.new(0, 14, 0, 34), Enum.Font.Gotham, Theme.Muted)
UserIdText.Size = UDim2.new(1, -28, 0, 18)
local PlayerInfoHint = label(PlayerInfoCard, "Thông số tự cập nhật khi nhân vật của bạn xuất hiện.", 9, UDim2.new(0, 14, 0, 55), Enum.Font.Gotham, Theme.Muted)
PlayerInfoHint.Size = UDim2.new(1, -28, 0, 16)

local VisualPage = createPage("VISUAL")
local VisualHeading = label(VisualPage, "BẢNG MÀU CHỦ ĐẠO", 11, UDim2.new(0, 2, 0, 0), Enum.Font.GothamBold, Theme.Gold)
VisualHeading.Size = UDim2.new(1, 0, 0, 20)
local VisualSub = label(VisualPage, "Bảng màu lấy cảm hứng từ nhận diện RED Hub.", 9, UDim2.new(0, 2, 0, 21), Enum.Font.Gotham, Theme.Muted)
VisualSub.Size = UDim2.new(1, 0, 0, 17)

local PaletteCard = makeCard(VisualPage, UDim2.new(0, 0, 0, 49), UDim2.new(1, 0, 0, 104), Theme.Red)
local paletteColors = {
    { Theme.Red, "ĐỎ CHỦ ĐẠO" },
    { Theme.Pink, "HỒNG NHẸ" },
    { Theme.Gold, "VÀNG GOLD" },
    { Theme.Background, "ĐEN ĐÊM" },
}
for index, item in ipairs(paletteColors) do
    local swatch = create("Frame", {
        Position = UDim2.new((index - 1) * 0.25, 10, 0, 15),
        Size = UDim2.new(0.25, -20, 0, 42),
        BackgroundColor3 = item[1],
        BorderSizePixel = 0,
    }, PaletteCard)
    corner(swatch, 9)
    outline(swatch, Color3.fromRGB(255, 255, 255), 1, 0.82)
    local swatchName = label(PaletteCard, item[2], 7, UDim2.new((index - 1) * 0.25, 4, 0, 65), Enum.Font.GothamBold, Theme.Muted)
    swatchName.Size = UDim2.new(0.25, -8, 0, 15)
    swatchName.TextXAlignment = Enum.TextXAlignment.Center
end
local VisualNote = makeCard(VisualPage, UDim2.new(0, 0, 0, 166), UDim2.new(1, 0, 0, 73), Color3.fromRGB(105, 54, 69))
local VisualNoteTitle = label(VisualNote, "THIẾT KẾ TỐI GIẢN", 10, UDim2.new(0, 14, 0, 12), Enum.Font.GothamBold, Theme.White)
VisualNoteTitle.Size = UDim2.new(1, -28, 0, 18)
local VisualNoteText = label(VisualNote, "Tương phản hài hòa, phân cấp rõ ràng và bố cục ngang thích ứng với màn hình di động.", 9, UDim2.new(0, 14, 0, 34), Enum.Font.Gotham, Theme.Muted)
VisualNoteText.Size = UDim2.new(1, -28, 0, 27)
VisualNoteText.TextWrapped = true

local SettingsPage = createPage("SETTINGS")
local SettingsHeading = label(SettingsPage, "CÀI ĐẶT GIAO DIỆN", 11, UDim2.new(0, 2, 0, 0), Enum.Font.GothamBold, Theme.Gold)
SettingsHeading.Size = UDim2.new(1, 0, 0, 20)
local SettingsSub = label(SettingsPage, "Tùy chỉnh cửa sổ RED Hub.", 9, UDim2.new(0, 2, 0, 21), Enum.Font.Gotham, Theme.Muted)
SettingsSub.Size = UDim2.new(1, 0, 0, 17)

local SettingsList = create("Frame", {
    Position = UDim2.new(0, 0, 0, 49),
    Size = UDim2.new(1, 0, 0, 216),
    BackgroundTransparency = 1,
}, SettingsPage)
create("UIListLayout", {
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    Padding = UDim.new(0, 9),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, SettingsList)

makeToggle(SettingsList, "Hiệu ứng chuyển động", "Bật hiệu ứng chuyển trang và nút bấm.", true, function(value)
    AnimationsEnabled = value
end)

makeToggle(SettingsList, "Viền phát sáng", "Hiển thị viền đỏ nổi bật quanh cửa sổ.", true, function(value)
    GlowEnabled = value
    tween(MainStroke, 0.2, { Transparency = value and 0.12 or 0.72 })
end)

makeToggle(SettingsList, "Trạng thái sẵn sàng", "Hiện hoặc ẩn trạng thái trên thanh tiêu đề.", true, function(value)
    StatusEnabled = value
    StatusChip.Visible = value
end)

local ResetPositionButton = button(SettingsPage, "ĐẶT LẠI VỊ TRÍ CỬA SỔ", UDim2.new(1, 0, 0, 37), UDim2.new(0, 0, 0, 278), Color3.fromRGB(69, 20, 38))
ResetPositionButton.TextColor3 = Theme.Gold
ResetPositionButton.TextSize = 10
outline(ResetPositionButton, Theme.Red, 1, 0.3)

local TabDefinitions = {
    { Key = "HOME", Text = "⌂  TỔNG QUAN" },
    { Key = "PLAYER", Text = "◈  NGƯỜI CHƠI" },
    { Key = "VISUAL", Text = "✦  GIAO DIỆN" },
    { Key = "SETTINGS", Text = "⚙  CÀI ĐẶT" },
}

local function showPage(pageName)
    ActivePage = pageName
    for name, page in pairs(Pages) do
        page.Visible = name == pageName
        if name == pageName and AnimationsEnabled then
            page.Position = UDim2.new(0, 7, 0, 0)
            tween(page, 0.22, { Position = UDim2.new(0, 0, 0, 0) })
        else
            page.Position = UDim2.new(0, 0, 0, 0)
        end
    end

    for name, tab in pairs(TabButtons) do
        local selected = name == pageName
        tween(tab, 0.16, {
            BackgroundColor3 = selected and Color3.fromRGB(91, 19, 43) or Color3.fromRGB(18, 13, 18),
        })
        tab.TextColor3 = selected and Theme.White or Theme.Muted
        local tabStroke = tab:FindFirstChildOfClass("UIStroke")
        if tabStroke then
            tabStroke.Transparency = selected and 0.25 or 0.9
            tabStroke.Color = selected and Theme.Pink or Theme.Surface
        end
    end
end

for index, definition in ipairs(TabDefinitions) do
    local tab = create("TextButton", {
        Name = definition.Key .. "Tab",
        LayoutOrder = index,
        Size = UDim2.new(0.25, -7, 1, -8),
        BackgroundColor3 = Color3.fromRGB(18, 13, 18),
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = definition.Text,
        TextColor3 = Theme.Muted,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
    }, Navigation)
    corner(tab, 8)
    outline(tab, Theme.Pink, 1, 0.9)
    TabButtons[definition.Key] = tab
    tab.Activated:Connect(function()
        showPage(definition.Key)
    end)
end

local Launcher = create("ImageButton", {
    Name = "REDHubLauncher",
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 20, 0.5, 0),
    Size = UDim2.fromOffset(58, 58),
    BackgroundColor3 = Color3.fromRGB(28, 12, 20),
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Image = LOGO_ID,
    ScaleType = Enum.ScaleType.Fit,
    Visible = false,
    ZIndex = 20,
}, Screen)
corner(Launcher, 18)
outline(Launcher, Theme.Pink, 1.6, 0.12)

local LauncherGlow = create("Frame", {
    Name = "LauncherAccent",
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, -3),
    Size = UDim2.new(0.55, 0, 0, 2),
    BackgroundColor3 = Theme.Gold,
    BorderSizePixel = 0,
    ZIndex = 21,
}, Launcher)
corner(LauncherGlow, 3)

local MainOpen = true
local BaseSize = Main.Size

local function collapseWindow()
    if not MainOpen then
        return
    end
    MainOpen = false
    if AnimationsEnabled then
        local shrink = UDim2.new(BaseSize.X.Scale * 0.96, 0, BaseSize.Y.Scale * 0.96, 0)
        tween(Main, 0.16, { Size = shrink, BackgroundTransparency = 0.2 })
        task.delay(0.17, function()
            if Screen.Parent then
                Main.Visible = false
                Main.Size = BaseSize
                Main.BackgroundTransparency = 0
                Launcher.Visible = true
            end
        end)
    else
        Main.Visible = false
        Launcher.Visible = true
    end
end

local function openWindow()
    if MainOpen then
        return
    end
    MainOpen = true
    Launcher.Visible = false
    Main.Visible = true
    if AnimationsEnabled then
        Main.Size = UDim2.new(BaseSize.X.Scale * 0.96, 0, BaseSize.Y.Scale * 0.96, 0)
        Main.BackgroundTransparency = 0.2
        tween(Main, 0.18, { Size = BaseSize, BackgroundTransparency = 0 })
    else
        Main.Size = BaseSize
        Main.BackgroundTransparency = 0
    end
end

MinimizeButton.Activated:Connect(collapseWindow)
CloseButton.Activated:Connect(collapseWindow)
Launcher.Activated:Connect(openWindow)
ResetPositionButton.Activated:Connect(function()
    Main.Position = UDim2.new(0.5, 0, 0.5, 0)
    Launcher.Position = UDim2.new(0, 20, 0.5, 0)
    tween(ResetPositionButton, 0.12, { BackgroundColor3 = Color3.fromRGB(105, 28, 52) })
    task.delay(0.18, function()
        if ResetPositionButton.Parent then
            tween(ResetPositionButton, 0.18, { BackgroundColor3 = Color3.fromRGB(69, 20, 38) })
        end
    end)
end)

local function makeDraggable(handle, target)
    local dragging = false
    local dragStart = nil
    local startPosition = nil
    local activeInput = nil

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPosition = target.Position
            activeInput = input
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                    activeInput = nil
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            activeInput = input
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input == activeInput) then
            local delta = input.Position - dragStart
            target.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

makeDraggable(DragArea, Main)
makeDraggable(Launcher, Launcher)

showPage("HOME")

local frameCounter = 0
local lastFrameUpdate = os.clock()
RunService.RenderStepped:Connect(function()
    frameCounter += 1
    local now = os.clock()
    if now - lastFrameUpdate >= 1 then
        FPSValue.Text = tostring(math.floor(frameCounter / (now - lastFrameUpdate) + 0.5))
        frameCounter = 0
        lastFrameUpdate = now
        PlayerCountValue.Text = tostring(#Players:GetPlayers())
        local ok, memory = pcall(function()
            return Stats:GetTotalMemoryUsageMb()
        end)
        if ok and type(memory) == "number" then
            MemoryValue.Text = string.format("%.0f MB", memory)
        end
    end
end)

local function updatePlayerValues()
    local character = Player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        HealthValue.Text = string.format("%d%%", math.floor((humanoid.Health / math.max(humanoid.MaxHealth, 1)) * 100 + 0.5))
        SpeedValue.Text = string.format("%.0f", humanoid.WalkSpeed)
    else
        HealthValue.Text = "--"
        SpeedValue.Text = "--"
    end
end

task.spawn(function()
    while Screen.Parent do
        updatePlayerValues()
        task.wait(0.5)
    end
end)

Players.PlayerAdded:Connect(function()
    PlayerCountValue.Text = tostring(#Players:GetPlayers())
end)
Players.PlayerRemoving:Connect(function()
    task.defer(function()
        PlayerCountValue.Text = tostring(#Players:GetPlayers())
    end)
end)

task.spawn(function()
    local ok, image = pcall(function()
        return Players:GetUserThumbnailAsync(Player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
    end)
    if ok and Avatar.Parent then
        Avatar.Image = image
    end
end)

Main:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize
    if viewport then
        Main.Position = UDim2.new(
            math.clamp(Main.Position.X.Scale, 0, 1),
            math.clamp(Main.Position.X.Offset, -Main.AbsoluteSize.X + 40, viewport.X - 40),
            math.clamp(Main.Position.Y.Scale, 0, 1),
            math.clamp(Main.Position.Y.Offset, -Main.AbsoluteSize.Y + 40, viewport.Y - 40)
        )
    end
end)
