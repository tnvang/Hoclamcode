local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CoreGui = game:GetService("CoreGui")
local SoundService = game:GetService("SoundService")
local LocalPlayer = Players.LocalPlayer

local DEFAULT_API_KEY = "DAN_API_KEY_CUA_BAN_VAO_DAY"
local API_KEY = DEFAULT_API_KEY
local API_PROVIDER = "Gemini"
local API_URL = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
local API_MODEL = "gemini-3.8-flash"
local AUTO_RESET_INTERVAL = 600
local VOICE_ENABLED = true
local BACON_ENABLED = true

local PRESETS = {
    Gemini = {
        url = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
        model = "gemini-3.8-flash"
    },
    Groq = {
        url = "https://api.groq.com/openai/v1/chat/completions",
        model = "llama-3.3-70b-versatile"
    },
    OpenRouter = {
        url = "https://openrouter.ai/api/v1/chat/completions",
        model = "openrouter/free"
    }
}

local requestFunction = request or http_request
if not requestFunction and syn and syn.request then
    requestFunction = syn.request
end

local configFolder = "TvanVangAI"
local configPath = configFolder .. "/config.json"

local function trim(text)
    return tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function hasValidKey(key)
    local cleaned = trim(key)
    return cleaned ~= "" and cleaned ~= DEFAULT_API_KEY
end

local function loadConfig()
    pcall(function()
        if isfile and isfile(configPath) and readfile then
            local raw = readfile(configPath)
            local ok, data = pcall(function()
                return HttpService:JSONDecode(raw)
            end)
            if ok and type(data) == "table" then
                if type(data.apiKey) == "string" and trim(data.apiKey) ~= "" then
                    API_KEY = trim(data.apiKey)
                end
                if type(data.provider) == "string" and trim(data.provider) ~= "" then
                    API_PROVIDER = trim(data.provider)
                end
                if type(data.apiUrl) == "string" and trim(data.apiUrl) ~= "" then
                    API_URL = trim(data.apiUrl)
                end
                if type(data.apiModel) == "string" and trim(data.apiModel) ~= "" then
                    API_MODEL = trim(data.apiModel)
                end
                if type(data.voiceEnabled) == "boolean" then
                    VOICE_ENABLED = data.voiceEnabled
                end
            end
        end
    end)
end

local function saveConfig()
    local saved = false
    pcall(function()
        if makefolder and (not isfolder or not isfolder(configFolder)) then
            makefolder(configFolder)
        end
        if writefile then
            writefile(configPath, HttpService:JSONEncode({
                apiKey = trim(API_KEY),
                provider = trim(API_PROVIDER),
                apiUrl = trim(API_URL),
                apiModel = trim(API_MODEL),
                voiceEnabled = VOICE_ENABLED
            }))
            saved = true
        end
    end)
    return saved
end

loadConfig()

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties or {}) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

local function corner(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, object)
end

local function stroke(object, color, thickness, transparency)
    make("UIStroke", {
        Color = color or Color3.fromRGB(63, 72, 95),
        Thickness = thickness or 1,
        Transparency = transparency or 0
    }, object)
end

local function button(parent, text, size, position, color)
    local item = make("TextButton", {
        Size = size,
        Position = position,
        BackgroundColor3 = color or Color3.fromRGB(41, 48, 66),
        BorderSizePixel = 0,
        AutoButtonColor = true,
        Text = text,
        TextColor3 = Color3.fromRGB(245, 247, 255),
        TextSize = 13,
        Font = Enum.Font.GothamSemibold
    }, parent)
    corner(item, 8)
    return item
end

local function label(parent, text, size, position, textSize, color)
    return make("TextLabel", {
        Size = size,
        Position = position,
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color or Color3.fromRGB(230, 234, 245),
        TextSize = textSize or 13,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center
    }, parent)
end

local function getGuiParent()
    local parent = CoreGui
    pcall(function()
        if gethui then
            parent = gethui()
        end
    end)
    return parent
end

local oldGui = getGuiParent():FindFirstChild("TANVANG_AI_GUI")
if oldGui then
    oldGui:Destroy()
end

local gui = make("ScreenGui", {
    Name = "TANVANG_AI_GUI",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 999999,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, getGuiParent())

local intro = make("Frame", {
    Size = UDim2.fromOffset(270, 72),
    Position = UDim2.new(0.5, -135, 0.35, 0),
    BackgroundColor3 = Color3.fromRGB(17, 21, 34),
    BackgroundTransparency = 0.04,
    BorderSizePixel = 0
}, gui)
corner(intro, 14)
stroke(intro, Color3.fromRGB(239, 190, 75), 1.4, 0.12)
label(intro, "T Ấ N  V À N G", UDim2.new(1, -20, 1, 0), UDim2.new(0, 10, 0, 0), 23, Color3.fromRGB(255, 215, 115)).TextXAlignment = Enum.TextXAlignment.Center

local robot = make("TextButton", {
    Name = "TvanRobot",
    Size = UDim2.fromOffset(44, 44),
    Position = UDim2.new(1, -68, 1, -145),
    BackgroundColor3 = Color3.fromRGB(28, 36, 57),
    BorderSizePixel = 0,
    Text = "🤖",
    TextSize = 25,
    Font = Enum.Font.GothamBold,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    AutoButtonColor = true,
    ZIndex = 20
}, gui)
corner(robot, 22)
stroke(robot, Color3.fromRGB(255, 205, 93), 1.7, 0.08)

local bubble = make("TextLabel", {
    Size = UDim2.fromOffset(190, 42),
    Position = UDim2.new(1, -265, 1, -195),
    BackgroundColor3 = Color3.fromRGB(25, 31, 47),
    BorderSizePixel = 0,
    Text = "Xin chào! Mình là Tấn Vàng.",
    TextColor3 = Color3.fromRGB(240, 243, 250),
    TextSize = 12,
    Font = Enum.Font.Gotham,
    TextWrapped = true,
    Visible = false,
    ZIndex = 19
}, gui)
corner(bubble, 10)
stroke(bubble, Color3.fromRGB(85, 101, 136), 1, 0.15)

local main = make("Frame", {
    Name = "MainWindow",
    Size = UDim2.fromOffset(610, 455),
    Position = UDim2.new(0.5, -305, 0.5, -227),
    BackgroundColor3 = Color3.fromRGB(17, 21, 33),
    BorderSizePixel = 0,
    Visible = false,
    ClipsDescendants = true,
    ZIndex = 5
}, gui)
corner(main, 14)
stroke(main, Color3.fromRGB(80, 91, 121), 1.2, 0.1)

local scale = make("UIScale", {Scale = 1}, main)
local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end
    local viewport = camera.ViewportSize
    scale.Scale = math.clamp(math.min(viewport.X / 660, viewport.Y / 520), 0.58, 1)
end
updateScale()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateScale)
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

local topbar = make("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(25, 31, 47),
    BorderSizePixel = 0,
    ZIndex = 6
}, main)
label(topbar, "TẤN VÀNG AI", UDim2.new(1, -120, 1, 0), UDim2.fromOffset(16, 0), 16, Color3.fromRGB(255, 213, 119)).Font = Enum.Font.GothamBold
label(topbar, "ROBLOX COMPANION", UDim2.new(1, -150, 0, 14), UDim2.fromOffset(17, 29), 8, Color3.fromRGB(145, 157, 184))
local closeButton = button(topbar, "×", UDim2.fromOffset(34, 32), UDim2.new(1, -44, 0, 8), Color3.fromRGB(130, 49, 59))
closeButton.TextSize = 22

local side = make("Frame", {
    Size = UDim2.new(0, 125, 1, -48),
    Position = UDim2.fromOffset(0, 48),
    BackgroundColor3 = Color3.fromRGB(21, 26, 40),
    BorderSizePixel = 0,
    ZIndex = 6
}, main)

local content = make("Frame", {
    Size = UDim2.new(1, -137, 1, -62),
    Position = UDim2.fromOffset(130, 54),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 6
}, main)

local pages = {}
local function createPage(name)
    local page = make("Frame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 7
    }, content)
    pages[name] = page
    return page
end

local chatPage = createPage("Chat")
local playersPage = createPage("Players")
local characterPage = createPage("Character")
local settingsPage = createPage("Settings")

local currentPage = "Chat"
local function showPage(name)
    currentPage = name
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
    end
end

local navButtons = {}
local navData = {
    {"Chat", "CHAT"},
    {"Players", "NGƯỜI CHƠI"},
    {"Character", "NHÂN VẬT"},
    {"Settings", "CÀI ĐẶT"}
}
for index, item in ipairs(navData) do
    local nav = button(side, item[2], UDim2.new(1, -16, 0, 38), UDim2.fromOffset(8, 14 + (index - 1) * 47), Color3.fromRGB(37, 45, 63))
    nav.TextSize = 11
    navButtons[item[1]] = nav
    nav.MouseButton1Click:Connect(function()
        showPage(item[1])
    end)
end
label(side, "TẤN VÀNG", UDim2.new(1, -16, 0, 25), UDim2.new(0, 8, 1, -42), 11, Color3.fromRGB(255, 210, 105)).TextXAlignment = Enum.TextXAlignment.Center

local chatTitle = label(chatPage, "Trò chuyện cùng AI", UDim2.new(1, -8, 0, 25), UDim2.fromOffset(4, 0), 16, Color3.fromRGB(255, 218, 139))
chatTitle.Font = Enum.Font.GothamBold
local chatScroll = make("ScrollingFrame", {
    Size = UDim2.new(1, -4, 1, -82),
    Position = UDim2.fromOffset(2, 30),
    BackgroundColor3 = Color3.fromRGB(21, 27, 42),
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, chatPage)
corner(chatScroll, 9)
local chatLayout = make("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder
}, chatScroll)
make("UIPadding", {
    PaddingTop = UDim.new(0, 9),
    PaddingBottom = UDim.new(0, 9),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8)
}, chatScroll)

local inputBox = make("TextBox", {
    Size = UDim2.new(1, -83, 0, 42),
    Position = UDim2.new(0, 2, 1, -46),
    BackgroundColor3 = Color3.fromRGB(31, 39, 57),
    BorderSizePixel = 0,
    Text = "",
    PlaceholderText = "Nhập câu hỏi hoặc nội dung cần dịch...",
    PlaceholderColor3 = Color3.fromRGB(139, 149, 170),
    TextColor3 = Color3.fromRGB(245, 247, 252),
    TextSize = 12,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left
}, chatPage)
corner(inputBox, 9)
make("UIPadding", {PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 8)}, inputBox)
local sendButton = button(chatPage, "GỬI", UDim2.fromOffset(73, 42), UDim2.new(1, -75, 1, -46), Color3.fromRGB(177, 128, 43))

local history = {}
local busy = false
local voiceSound
local voiceFolder = "TvanVangAI"
local voicePath = voiceFolder .. "/voice.mp3"

local function showBubble(text, duration)
    bubble.Text = text
    bubble.Visible = true
    task.delay(duration or 4, function()
        if bubble and bubble.Parent then
            bubble.Visible = false
        end
    end)
end

local function speakText(text)
    if not VOICE_ENABLED or not requestFunction then
        return
    end
    local cleanText = tostring(text or ""):gsub("[%c]", " "):sub(1, 180)
    if cleanText == "" then
        return
    end
    task.spawn(function()
        local ok, result = pcall(function()
            local url = "https://translate.google.com/translate_tts?ie=UTF-8&client=tw-ob&tl=vi&q=" .. HttpService:UrlEncode(cleanText)
            return requestFunction({Url = url, Method = "GET", Headers = { ["User-Agent"] = "Mozilla/5.0" }})
        end)
        if not ok or type(result) ~= "table" then
            return
        end
        local audioData = result.Body or result.body
        if type(audioData) ~= "string" or #audioData < 100 then
            return
        end
        local canPlay = false
        pcall(function()
            if not isfolder or not isfolder(voiceFolder) then
                if makefolder then
                    makefolder(voiceFolder)
                end
            end
            if writefile then
                writefile(voicePath, audioData)
                canPlay = true
            end
        end)
        if not canPlay then
            return
        end
        local assetFunction = getcustomasset or getsynasset
        if not assetFunction then
            return
        end
        local assetOk, asset = pcall(function()
            return assetFunction(voicePath)
        end)
        if not assetOk or not asset then
            return
        end
        if voiceSound then
            pcall(function()
                voiceSound:Stop()
                voiceSound:Destroy()
            end)
        end
        voiceSound = make("Sound", {
            SoundId = asset,
            Volume = 0.8,
            PlaybackSpeed = 1
        }, SoundService)
        pcall(function()
            voiceSound:Play()
        end)
    end)
end

local function addMessage(speaker, message)
    local isUser = speaker == "Bạn"
    local frame = make("Frame", {
        Size = UDim2.new(1, -2, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = isUser and Color3.fromRGB(52, 67, 94) or Color3.fromRGB(34, 42, 61),
        BorderSizePixel = 0,
        LayoutOrder = #chatScroll:GetChildren()
    }, chatScroll)
    corner(frame, 9)
    make("TextLabel", {
        Size = UDim2.new(1, -18, 0, 0),
        Position = UDim2.fromOffset(9, 7),
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Text = speaker .. "\n" .. tostring(message),
        TextColor3 = isUser and Color3.fromRGB(247, 249, 255) or Color3.fromRGB(226, 232, 246),
        TextSize = 12,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top
    }, frame)
    make("UIPadding", {
        PaddingBottom = UDim.new(0, 7)
    }, frame)
    task.defer(function()
        chatScroll.CanvasPosition = Vector2.new(0, math.max(0, chatLayout.AbsoluteContentSize.Y))
    end)
end

local systemPrompt = "Bạn là TẤN VÀNG AI, một trợ lý thân thiện đồng hành cùng người chơi Roblox. Trả lời chủ yếu bằng tiếng Việt tự nhiên, rõ ràng và dễ hiểu. Bạn giỏi Roblox: hướng dẫn cách chơi, cơ chế game, vật phẩm, nhiệm vụ, cách sử dụng tính năng, đọc và giải thích code Roblox Lua/Luau, sửa lỗi code và tối ưu script hợp lệ. Khi người dùng yêu cầu dịch, hãy dịch chính xác Anh sang Việt hoặc Việt sang Anh, giữ nguyên tên game, tên vật phẩm, tên hàm và thuật ngữ kỹ thuật khi cần; chỉ thêm giải thích khi hữu ích. Bạn cũng có thể trò chuyện nhẹ nhàng về cuộc sống, sở thích và giúp người dùng nghĩ ra việc vui để làm khi buồn chán. Không bịa thông tin về game; nếu không chắc, hãy nói rõ điều chưa chắc. Khi viết code, ưu tiên code sạch, chạy được, nêu giới hạn tương thích ngắn gọn và không chèn comment vào code trừ khi người dùng yêu cầu. Không yêu cầu người dùng gửi mật khẩu, API key hoặc thông tin riêng tư."

local function sendToAI(userText)
    if busy then
        return
    end
    if not hasValidKey(API_KEY) then
        addMessage("Tấn Vàng", "Bạn chưa nhập API key. Hãy vào tab CÀI ĐẶT để chọn nhà cung cấp miễn phí (Gemini hoặc Groq) và dán API key của bạn vào nhé!")
        return
    end
    if not requestFunction then
        addMessage("Tấn Vàng", "Executor hiện không có hàm HTTP request. Hãy dùng môi trường có hỗ trợ request và bật quyền HTTP.")
        return
    end
    busy = true
    sendButton.Text = "..."

    local url = trim(API_URL)
    local model = trim(API_MODEL)
    local key = trim(API_KEY)
    local isResponsesApi = url:find("/responses", 1, true) ~= nil

    local payload
    if isResponsesApi then
        local requestInput = {}
        for _, item in ipairs(history) do
            table.insert(requestInput, {role = item.role, content = item.content})
        end
        table.insert(requestInput, {role = "user", content = userText})
        payload = {
            model = model,
            instructions = systemPrompt,
            input = requestInput,
            max_output_tokens = 850
        }
    else
        local messages = {
            {role = "system", content = systemPrompt}
        }
        for _, item in ipairs(history) do
            table.insert(messages, {role = item.role, content = item.content})
        end
        table.insert(messages, {role = "user", content = userText})
        payload = {
            model = model,
            messages = messages,
            max_tokens = 850
        }
    end

    task.spawn(function()
        local answer
        local requestBody = HttpService:JSONEncode(payload)
        local response
        local requestError
        for attempt = 1, 3 do
            local ok, result = pcall(function()
                return requestFunction({
                    Url = url,
                    Method = "POST",
                    Headers = {
                        ["Content-Type"] = "application/json",
                        ["Accept"] = "application/json",
                        ["Authorization"] = "Bearer " .. key
                    },
                    Body = requestBody,
                    Timeout = 60
                })
            end)
            if ok and type(result) == "table" then
                response = result
                local statusCode = tonumber(result.StatusCode or result.Status or result.status_code)
                if statusCode and (statusCode == 429 or statusCode >= 500) and attempt < 3 then
                    task.wait(attempt * 2)
                else
                    break
                end
            else
                requestError = tostring(result)
                if attempt < 3 then
                    task.wait(attempt * 2)
                end
            end
        end

        if not response then
            answer = "Không kết nối được máy chủ AI sau 3 lần thử. Lỗi: " .. tostring(requestError or "Không có phản hồi") .. ". Kiểm tra mạng và quyền HTTP của executor."
        else
            local status = tonumber(response.StatusCode or response.Status or response.status_code or 200)
            local body = response.Body or response.body
            local decoded
            if type(body) == "string" then
                local decodeOk, data = pcall(function()
                    return HttpService:JSONDecode(body)
                end)
                if decodeOk then
                    decoded = data
                end
            end
            if status and status >= 400 then
                local detail = decoded and decoded.error and decoded.error.message
                if not detail and type(decoded) == "table" and decoded[1] and decoded[1].error then
                    detail = decoded[1].error.message
                end
                answer = "API báo lỗi " .. tostring(status) .. ": " .. tostring(detail or body or "Không có thông tin lỗi.")
            elseif decoded and type(decoded.choices) == "table" and decoded.choices[1] then
                local choice = decoded.choices[1]
                if type(choice.message) == "table" then
                    if type(choice.message.content) == "string" then
                        answer = choice.message.content
                    elseif type(choice.message.content) == "table" then
                        local parts = {}
                        for _, part in ipairs(choice.message.content) do
                            if type(part) == "table" and type(part.text) == "string" then
                                table.insert(parts, part.text)
                            end
                        end
                        if #parts > 0 then
                            answer = table.concat(parts, "\n")
                        end
                    end
                elseif type(choice.text) == "string" then
                    answer = choice.text
                end
            elseif decoded and type(decoded.output_text) == "string" and decoded.output_text ~= "" then
                answer = decoded.output_text
            elseif decoded and type(decoded.output) == "table" then
                local outputParts = {}
                for _, outputItem in ipairs(decoded.output) do
                    if outputItem.type == "message" and outputItem.role == "assistant" and type(outputItem.content) == "table" then
                        for _, contentItem in ipairs(outputItem.content) do
                            if contentItem.type == "output_text" and type(contentItem.text) == "string" then
                                table.insert(outputParts, contentItem.text)
                            end
                        end
                    end
                end
                if #outputParts > 0 then
                    answer = table.concat(outputParts, "\n")
                end
            end
            if not answer then
                answer = "Máy chủ đã phản hồi nhưng không đọc được nội dung. Hãy kiểm tra model, API key và endpoint."
            end
        end

        answer = tostring(answer or "Không có nội dung trả về.")
        local successful = response ~= nil and tonumber(response.StatusCode or response.Status or response.status_code or 200) < 400 and not answer:find("Máy chủ đã phản hồi", 1, true)
        if successful then
            table.insert(history, {role = "user", content = userText})
            table.insert(history, {role = "assistant", content = answer})
            while #history > 12 do
                table.remove(history, 1)
            end
        end
        addMessage("Tấn Vàng", answer)
        if successful then
            showBubble("Mình vừa trả lời bạn nè!", 3)
            speakText(answer)
        end
        busy = false
        sendButton.Text = "GỬI"
    end)
end

local function submitMessage()
    local text = trim(inputBox.Text)
    if text == "" or busy then
        return
    end
    inputBox.Text = ""
    addMessage("Bạn", text)
    sendToAI(text)
end
sendButton.MouseButton1Click:Connect(submitMessage)
inputBox.FocusLost:Connect(function(enterPressed)
    if enterPressed then
        submitMessage()
    end
end)

local playerHeader = label(playersPage, "HỆ THỐNG NGƯỜI CHƠI", UDim2.new(1, -100, 0, 26), UDim2.fromOffset(4, 0), 15, Color3.fromRGB(255, 218, 139))
playerHeader.Font = Enum.Font.GothamBold
local refreshPlayers = button(playersPage, "LÀM MỚI", UDim2.fromOffset(78, 28), UDim2.new(1, -82, 0, 0), Color3.fromRGB(57, 77, 105))
local playerSummary = label(playersPage, "", UDim2.new(1, -8, 0, 44), UDim2.fromOffset(4, 32), 11, Color3.fromRGB(174, 188, 211))
playerSummary.TextYAlignment = Enum.TextYAlignment.Top
local playerScroll = make("ScrollingFrame", {
    Size = UDim2.new(1, -4, 1, -86),
    Position = UDim2.fromOffset(2, 78),
    BackgroundColor3 = Color3.fromRGB(21, 27, 42),
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, playersPage)
corner(playerScroll, 9)
make("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}, playerScroll)
make("UIPadding", {PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8)}, playerScroll)

local function accountDate(player)
    local unix = os.time() - (player.AccountAge * 86400)
    local ok, result = pcall(function()
        return DateTime.fromUnixTimestamp(unix):FormatLocalTime("DD/MM/YYYY", "vi-vn")
    end)
    return ok and result or "Khoảng " .. tostring(player.AccountAge) .. " ngày trước"
end

local function refreshPlayerList()
    for _, child in ipairs(playerScroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end
    local allPlayers = Players:GetPlayers()
    playerSummary.Text = "Đang có " .. tostring(#allPlayers) .. " người chơi trong server.\nTài khoản của bạn: " .. LocalPlayer.DisplayName .. " (@" .. LocalPlayer.Name .. ")"
    for index, player in ipairs(allPlayers) do
        local card = make("Frame", {
            Size = UDim2.new(1, -2, 0, 64),
            BackgroundColor3 = Color3.fromRGB(34, 42, 61),
            BorderSizePixel = 0,
            LayoutOrder = index
        }, playerScroll)
        corner(card, 8)
        local nameText = label(card, player.DisplayName .. "  (@" .. player.Name .. ")", UDim2.new(1, -14, 0, 22), UDim2.fromOffset(8, 5), 12, Color3.fromRGB(250, 220, 151))
        nameText.Font = Enum.Font.GothamSemibold
        label(card, "UserId: " .. tostring(player.UserId) .. "  •  AccountAge: " .. tostring(player.AccountAge) .. " ngày", UDim2.new(1, -14, 0, 17), UDim2.fromOffset(8, 28), 10, Color3.fromRGB(194, 204, 222))
        label(card, "Ngày tạo ước tính: " .. accountDate(player), UDim2.new(1, -14, 0, 16), UDim2.fromOffset(8, 45), 10, Color3.fromRGB(153, 169, 194))
    end
end
refreshPlayers.MouseButton1Click:Connect(refreshPlayerList)

local characterTitle = label(characterPage, "ĐIỀU KHIỂN NHÂN VẬT", UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 0), 15, Color3.fromRGB(255, 218, 139))
characterTitle.Font = Enum.Font.GothamBold
local characterInfo = label(characterPage, "Tùy chỉnh chỉ áp dụng phía client và có thể bị game ghi đè.", UDim2.new(1, -8, 0, 33), UDim2.fromOffset(4, 28), 10, Color3.fromRGB(168, 183, 207))
characterInfo.TextYAlignment = Enum.TextYAlignment.Top
local speedValue = 32
local jumpValue = 80
local speedEnabled = false
local jumpEnabled = false
local autoResetEnabled = false
local baconEnabled = false
local currentBacon
local baconConnection

local speedStatus = label(characterPage, "Tốc độ: 16", UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 66), 12, Color3.fromRGB(235, 239, 248))
local speedButtons = {}
for index, value in ipairs({16, 24, 32, 40, 50}) do
    local item = button(characterPage, tostring(value), UDim2.new(0, 48, 0, 31), UDim2.fromOffset(4 + (index - 1) * 53, 91), Color3.fromRGB(48, 61, 84))
    speedButtons[index] = item
    item.MouseButton1Click:Connect(function()
        speedValue = value
        speedStatus.Text = "Tốc độ: " .. tostring(value)
    end)
end
local speedApply = button(characterPage, "ÁP DỤNG TỐC ĐỘ", UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 128), Color3.fromRGB(53, 102, 83))
local speedOff = button(characterPage, "MẶC ĐỊNH", UDim2.new(0, 100, 0, 30), UDim2.new(1, -104, 0, 128), Color3.fromRGB(65, 70, 86))

local jumpStatus = label(characterPage, "Lực nhảy: 50", UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 168), 12, Color3.fromRGB(235, 239, 248))
for index, value in ipairs({50, 65, 80, 100, 120}) do
    local item = button(characterPage, tostring(value), UDim2.new(0, 48, 0, 31), UDim2.fromOffset(4 + (index - 1) * 53, 193), Color3.fromRGB(48, 61, 84))
    item.MouseButton1Click:Connect(function()
        jumpValue = value
        jumpStatus.Text = "Lực nhảy: " .. tostring(value)
    end)
end
local jumpApply = button(characterPage, "ÁP DỤNG NHẢY", UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 230), Color3.fromRGB(53, 102, 83))
local jumpOff = button(characterPage, "MẶC ĐỊNH", UDim2.new(0, 100, 0, 30), UDim2.new(1, -104, 0, 230), Color3.fromRGB(65, 70, 86))

local resetButton = button(characterPage, "RESET NHÂN VẬT", UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 272), Color3.fromRGB(130, 57, 67))
local autoResetButton = button(characterPage, "TỰ RESET: TẮT", UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 310), Color3.fromRGB(57, 77, 105))
local baconButton = button(characterPage, "BACON ĐI THEO: TẮT", UDim2.new(1, -8, 0, 32), UDim2.fromOffset(4, 348), Color3.fromRGB(114, 82, 48))

local function getHumanoid()
    local character = LocalPlayer.Character
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function applySpeed(value)
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.WalkSpeed = value
        speedEnabled = value ~= 16
    end
end

local function applyJump(value)
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.UseJumpPower = true
        humanoid.JumpPower = value
        jumpEnabled = value ~= 50
    end
end

speedApply.MouseButton1Click:Connect(function()
    applySpeed(speedValue)
    showBubble("Đã thử đặt tốc độ " .. tostring(speedValue) .. ".", 2.5)
end)
speedOff.MouseButton1Click:Connect(function()
    applySpeed(16)
    speedEnabled = false
    speedValue = 16
    speedStatus.Text = "Tốc độ: 16"
end)
jumpApply.MouseButton1Click:Connect(function()
    applyJump(jumpValue)
    showBubble("Đã thử đặt lực nhảy " .. tostring(jumpValue) .. ".", 2.5)
end)
jumpOff.MouseButton1Click:Connect(function()
    applyJump(50)
    jumpEnabled = false
    jumpValue = 50
    jumpStatus.Text = "Lực nhảy: 50"
end)
resetButton.MouseButton1Click:Connect(function()
    local humanoid = getHumanoid()
    if humanoid then
        humanoid.Health = 0
    end
end)
autoResetButton.MouseButton1Click:Connect(function()
    autoResetEnabled = not autoResetEnabled
    autoResetButton.Text = autoResetEnabled and "TỰ RESET: BẬT (10 PHÚT)" or "TỰ RESET: TẮT"
end)

local function createBacon()
    if currentBacon then
        currentBacon:Destroy()
    end
    local model = make("Model", {Name = "TvanBaconCompanion"}, workspace)
    local parts = {}
    local function addPart(name, size, offset, color, material)
        local part = make("Part", {
            Name = name,
            Size = size,
            Anchored = true,
            CanCollide = false,
            CanTouch = false,
            CanQuery = false,
            CastShadow = false,
            Material = material or Enum.Material.SmoothPlastic,
            Color = color,
            TopSurface = Enum.SurfaceType.Smooth,
            BottomSurface = Enum.SurfaceType.Smooth
        }, model)
        table.insert(parts, {part = part, offset = offset})
        return part
    end
    local skin = Color3.fromRGB(235, 190, 148)
    local shirt = Color3.fromRGB(44, 119, 179)
    local pants = Color3.fromRGB(52, 64, 91)
    local hair = Color3.fromRGB(120, 76, 42)
    addPart("Torso", Vector3.new(0.62, 0.76, 0.34), Vector3.new(0, 0.76, 0), shirt)
    addPart("Head", Vector3.new(0.62, 0.62, 0.55), Vector3.new(0, 1.48, 0), skin)
    addPart("HairTop", Vector3.new(0.67, 0.20, 0.61), Vector3.new(0, 1.84, -0.01), hair)
    addPart("HairLeft", Vector3.new(0.19, 0.35, 0.58), Vector3.new(-0.22, 1.66, -0.02), hair)
    addPart("HairRight", Vector3.new(0.19, 0.31, 0.58), Vector3.new(0.23, 1.65, -0.02), hair)
    addPart("HairFringe", Vector3.new(0.42, 0.19, 0.14), Vector3.new(0, 1.71, -0.30), hair)
    addPart("ArmLeft", Vector3.new(0.20, 0.66, 0.22), Vector3.new(-0.42, 0.77, 0), skin)
    addPart("ArmRight", Vector3.new(0.20, 0.66, 0.22), Vector3.new(0.42, 0.77, 0), skin)
    addPart("LegLeft", Vector3.new(0.24, 0.52, 0.28), Vector3.new(-0.17, 0.13, 0), pants)
    addPart("LegRight", Vector3.new(0.24, 0.52, 0.28), Vector3.new(0.17, 0.13, 0), pants)
    local face = make("SurfaceGui", {
        Face = Enum.NormalId.Front,
        AlwaysOnTop = true,
        LightInfluence = 0,
        SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
        PixelsPerStud = 80
    }, parts[2].part)
    make("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "•ᴗ•",
        TextColor3 = Color3.fromRGB(40, 36, 34),
        TextSize = 25,
        Font = Enum.Font.GothamBold
    }, face)
    currentBacon = model
    baconConnection = RunService.Heartbeat:Connect(function()
        if not baconEnabled or not model.Parent then
            return
        end
        local character = LocalPlayer.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end
        local bob = math.sin(os.clock() * 5) * 0.035
        local base = root.CFrame * CFrame.new(1.9, -2.7 + bob, 2.6)
        for _, item in ipairs(parts) do
            if item.part and item.part.Parent then
                item.part.CFrame = base * CFrame.new(item.offset)
            end
        end
    end)
end

local function setBacon(enabled)
    baconEnabled = enabled
    if baconConnection then
        baconConnection:Disconnect()
        baconConnection = nil
    end
    if enabled then
        createBacon()
    else
        if currentBacon then
            currentBacon:Destroy()
            currentBacon = nil
        end
    end
    baconButton.Text = enabled and "BACON ĐI THEO: BẬT" or "BACON ĐI THEO: TẮT"
end
baconButton.MouseButton1Click:Connect(function()
    setBacon(not baconEnabled)
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(1)
    local humanoid = getHumanoid()
    if humanoid then
        if speedEnabled then
            humanoid.WalkSpeed = speedValue
        end
        if jumpEnabled then
            humanoid.UseJumpPower = true
            humanoid.JumpPower = jumpValue
        end
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(1)
        if autoResetEnabled then
            local start = os.clock()
            while autoResetEnabled and os.clock() - start < AUTO_RESET_INTERVAL do
                task.wait(1)
            end
            if autoResetEnabled then
                local humanoid = getHumanoid()
                if humanoid then
                    humanoid.Health = 0
                end
            end
        end
    end
end)

local settingsTitle = label(settingsPage, "CÀI ĐẶT TRỢ LÝ", UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 0), 15, Color3.fromRGB(255, 218, 139))
settingsTitle.Font = Enum.Font.GothamBold

local settingsScroll = make("ScrollingFrame", {
    Size = UDim2.new(1, -4, 1, -32),
    Position = UDim2.fromOffset(2, 30),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, settingsPage)

local apiStatus = label(settingsScroll, "", UDim2.new(1, -8, 0, 22), UDim2.fromOffset(4, 2), 11, Color3.fromRGB(177, 191, 213))

local providerLabel = label(settingsScroll, "Chọn nhà cung cấp API miễn phí:", UDim2.new(1, -8, 0, 18), UDim2.fromOffset(4, 26), 11, Color3.fromRGB(220, 226, 240))
local providerButtons = {}
local providerNames = {"Gemini", "Groq", "OpenRouter"}

local apiKeyBox = make("TextBox", {
    Size = UDim2.new(1, -8, 0, 32),
    Position = UDim2.fromOffset(4, 86),
    BackgroundColor3 = Color3.fromRGB(31, 39, 57),
    BorderSizePixel = 0,
    Text = hasValidKey(API_KEY) and API_KEY or "",
    PlaceholderText = "Dán API Key miễn phí vào đây...",
    PlaceholderColor3 = Color3.fromRGB(139, 149, 170),
    TextColor3 = Color3.fromRGB(245, 247, 252),
    TextSize = 11,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left
}, settingsScroll)
corner(apiKeyBox, 8)
make("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, apiKeyBox)

local modelBox = make("TextBox", {
    Size = UDim2.new(1, -110, 0, 30),
    Position = UDim2.fromOffset(4, 124),
    BackgroundColor3 = Color3.fromRGB(31, 39, 57),
    BorderSizePixel = 0,
    Text = API_MODEL,
    PlaceholderText = "Model (VD: gemini-3.8-flash)",
    PlaceholderColor3 = Color3.fromRGB(139, 149, 170),
    TextColor3 = Color3.fromRGB(245, 247, 252),
    TextSize = 11,
    Font = Enum.Font.Gotham,
    ClearTextOnFocus = false,
    TextXAlignment = Enum.TextXAlignment.Left
}, settingsScroll)
corner(modelBox, 8)
make("UIPadding", {PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9)}, modelBox)

local saveApiButton = button(settingsScroll, "LƯU API", UDim2.fromOffset(96, 30), UDim2.new(1, -100, 0, 124), Color3.fromRGB(53, 122, 86))

local function refreshApiStatus()
    local statusText = hasValidKey(API_KEY) and "Đã có API key" or "Chưa có API key"
    apiStatus.Text = "API: " .. API_PROVIDER .. " (" .. API_MODEL .. ")  •  " .. statusText
    for name, btn in pairs(providerButtons) do
        btn.BackgroundColor3 = (name == API_PROVIDER) and Color3.fromRGB(177, 128, 43) or Color3.fromRGB(48, 61, 84)
    end
end

for index, name in ipairs(providerNames) do
    local btn = button(settingsScroll, name, UDim2.new(0, 144, 0, 30), UDim2.fromOffset(4 + (index - 1) * 150, 48), Color3.fromRGB(48, 61, 84))
    btn.TextSize = 11
    providerButtons[name] = btn
    btn.MouseButton1Click:Connect(function()
        API_PROVIDER = name
        API_URL = PRESETS[name].url
        API_MODEL = PRESETS[name].model
        modelBox.Text = API_MODEL
        refreshApiStatus()
        saveConfig()
        showBubble("Đã chọn " .. name .. " (" .. API_MODEL .. ").", 2.5)
    end)
end

saveApiButton.MouseButton1Click:Connect(function()
    local newKey = trim(apiKeyBox.Text)
    local newModel = trim(modelBox.Text)
    if newKey ~= "" then
        API_KEY = newKey
    else
        API_KEY = DEFAULT_API_KEY
    end
    if newModel ~= "" then
        API_MODEL = newModel
    end
    refreshApiStatus()
    local saved = saveConfig()
    if hasValidKey(API_KEY) then
        showBubble(saved and "Đã lưu API key vào máy!" or "Đã áp dụng API key cho phiên này!", 3)
    else
        showBubble("Bạn chưa nhập API key.", 2.5)
    end
end)

refreshApiStatus()

local voiceToggle = button(settingsScroll, VOICE_ENABLED and "GIỌNG NÓI: BẬT" or "GIỌNG NÓI: TẮT", UDim2.new(1, -8, 0, 34), UDim2.fromOffset(4, 164), Color3.fromRGB(57, 77, 105))
voiceToggle.MouseButton1Click:Connect(function()
    VOICE_ENABLED = not VOICE_ENABLED
    voiceToggle.Text = VOICE_ENABLED and "GIỌNG NÓI: BẬT" or "GIỌNG NÓI: TẮT"
    saveConfig()
end)

local clearChat = button(settingsScroll, "XÓA LỊCH SỬ CHAT", UDim2.new(1, -8, 0, 34), UDim2.fromOffset(4, 204), Color3.fromRGB(110, 62, 72))
clearChat.MouseButton1Click:Connect(function()
    history = {}
    for _, child in ipairs(chatScroll:GetChildren()) do
        if child:IsA("Frame") then
            child:Destroy()
        end
    end
    addMessage("Tấn Vàng", "Đã xóa lịch sử trò chuyện. Mình bắt đầu cuộc trò chuyện mới nhé!")
    showPage("Chat")
end)

local helpText = label(settingsScroll, "CÁCH LẤY API MIỄN PHÍ (KHÔNG CẦN THẺ)\n• Gemini: vào aistudio.google.com -> Get API key -> Create API key.\n• Groq: vào console.groq.com/keys -> Create API Key.\n• OpenRouter: vào openrouter.ai/keys -> Create Key.\nSau đó dán key vào ô trên và bấm LƯU API.\n\nGIỌNG NÓI\nÂm thanh cần executor hỗ trợ request, writefile và getcustomasset/getsynasset. Nếu thiếu, chat chữ vẫn hoạt động.", UDim2.new(1, -12, 0, 150), UDim2.fromOffset(6, 246), 11, Color3.fromRGB(182, 194, 215))
helpText.TextYAlignment = Enum.TextYAlignment.Top

local lastTap = 0
local function openWindow()
    main.Visible = not main.Visible
    if main.Visible then
        showPage(currentPage)
        refreshPlayerList()
    end
end
robot.MouseButton1Click:Connect(function()
    local now = os.clock()
    if now - lastTap <= 0.38 then
        openWindow()
    else
        showBubble("Chạm robot hai lần để mở khung chat nhé!", 2.5)
    end
    lastTap = now
end)
closeButton.MouseButton1Click:Connect(function()
    main.Visible = false
end)

local dragging = false
local dragInput
local dragStart
local startPosition
topbar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)
topbar.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    end
end)

Players.PlayerAdded:Connect(function()
    if currentPage == "Players" then
        refreshPlayerList()
    end
end)
Players.PlayerRemoving:Connect(function()
    if currentPage == "Players" then
        task.defer(refreshPlayerList)
    end
end)

addMessage("Tấn Vàng", "Xin chào " .. LocalPlayer.DisplayName .. "! Mình có thể giúp bạn hỏi đáp Roblox, giải thích code Luau, dịch Anh–Việt hoặc trò chuyện khi bạn cần người đồng hành. Vào tab CÀI ĐẶT để dán API key miễn phí (Gemini/Groq) nhé!")
if BACON_ENABLED then
    setBacon(true)
end

task.delay(3.5, function()
    if intro and intro.Parent then
        intro:Destroy()
    end
end)

task.spawn(function()
    task.wait(8)
    while gui.Parent do
        task.wait(math.random(65, 110))
        if gui.Parent then
            local greetings = {
                "Xin chào! Hôm nay bạn chơi game gì?",
                "Bạn cần mình giúp gì trong Roblox không?",
                "Đừng ngại hỏi mình nhé!",
                "Muốn mình gợi ý một việc vui để làm không?"
            }
            local greeting = greetings[math.random(1, #greetings)]
            showBubble(greeting, 5)
            speakText(greeting)
        end
    end
end)

showBubble("Xin chào! Mình là Tấn Vàng.", 4)
